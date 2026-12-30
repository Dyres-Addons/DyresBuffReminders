local addonName, DBR = ...

-- The Fire Blast arc, for Mages (Dyre, 2026-12-29, from user_kknnzo4ewmlh406z
-- on CurseForge): a small arc of flames over or under your character, in combat
-- only, while Fire Blast is ready.
--
-- In combat a cooldown is secret, so no code here reads one. Chimes.lua times
-- each of your class's chime spells from your own cast, with its chime on or
-- off, and tells this file (DBR.ReadyArcCooldown). Range and mana do not count.
--
-- Our own plain frame and texture, never under an engine container, so it may
-- show and hide in combat. Events and one timer per cast only.
--
-- It sits in Dyre's Toolkit's arc ring, in the procs lane beside the proc arcs
-- (Dyre, 2026-12-29: "laid out in the arcs widget properly, not free to move"),
-- at the top or the bottom, so the ring's one place and size are its own. A
-- toolkit before 2.31.0 cannot share a lane (ARC_LANE_SHARED): no arc then.
DBR.READY_ARC = {chime = "fireblast", spell = 2136, class = "MAGE",
    texture = "Interface\\AddOns\\" .. addonName .. "\\Textures\\FireArcTop"}
DBR.READY_ARC_SIDES = {{key = "top", label = "Top"}, {key = "bottom", label = "Bottom"}}
DBR.DEFAULT_READY_ARC_SIDE = "bottom"
local LANE_USER = "readyArc"
-- The art (scripts/make_ready_arc.py), in the proc arcs' texels: 256 x 64, its
-- outer edge 234 from the ring's center.
local ART_WIDTH, ART_HEIGHT, ART_TOP = 256, 64, 234

local arc = {generation = 0, cooling = false, combat = false, known = false}

function DBR.SanitizeReadyArc(saved)
    saved = type(saved) == "table" and saved or {}
    -- On by default (Dyre, 2026-12-29).
    return {enabled = saved.enabled ~= false, side = saved.side == "top" and "top" or DBR.DEFAULT_READY_ARC_SIDE}
end

-- Whether you know Fire Blast, any rank.
local function Known()
    if C_SpellBook.IsSpellKnown(DBR.READY_ARC.spell) == true then
        return true
    end
    local name = C_Spell.GetSpellName(DBR.READY_ARC.spell)
    return type(name) == "string" and not DBR.IsSecret(name) and DBR.SpellbookHas(name) == true
end

function DBR.ReadyArcKnown()
    return arc.known
end

-- The top art, flipped for the bottom.
local function Place(side)
    if arc.side == side then
        return
    end
    arc.side = side
    local unit = DBR.PROC_ARC_SIZE.height / 512
    local sign = side == "top" and 1 or -1
    arc.frame:ClearAllPoints()
    arc.frame:SetPoint("CENTER", arc.lane.frame, "CENTER", 0, sign * (ART_TOP - ART_HEIGHT / 2) * unit)
    arc.texture:SetTexCoord(0, 1, side == "top" and 0 or 1, side == "top" and 1 or 0)
end

-- Shown in combat while ready; unlocked with the switch on, a sample. The
-- Procs section's Enable turns it off too. The lane takes room from the
-- settings and the spell only, never as the arc comes and goes.
function DBR.RefreshReadyArc()
    if not arc.ready then
        return
    end
    local on = DBR.db.readyArc.enabled and arc.known and DBR.ProcsOn()
    Place(DBR.db.readyArc.side)
    arc.lane:SetActive(on, LANE_USER)
    arc.frame:SetShown(on and (arc.combat and not arc.cooling or not DBR.db.locked))
end

-- From Chimes.lua: the spell's cooldown runs this many seconds from now; nil:
-- it was reset. A newer call replaces the last one.
function DBR.ReadyArcCooldown(key, seconds)
    if not arc.ready or key ~= DBR.READY_ARC.chime then
        return
    end
    arc.generation = arc.generation + 1
    arc.cooling = seconds ~= nil and seconds > 0
    if arc.cooling then
        local generation = arc.generation
        C_Timer.After(seconds, function()
            if arc.generation == generation then
                arc.cooling = false
                DBR.RefreshReadyArc()
            end
        end)
    end
    DBR.RefreshReadyArc()
end

local function OnEvent(_, event)
    if event == "SPELLS_CHANGED" then
        arc.known = Known()
    else
        arc.combat = event == "PLAYER_REGEN_DISABLED"
    end
    DBR.RefreshReadyArc()
end

function DBR.InitializeReadyArc(class)
    if class ~= DBR.READY_ARC.class or arc.ready or DBR.toolkit.ARC_LANE_SHARED ~= true then
        return
    end
    -- As the proc engine asks, so the ring takes the proc arcs' old place
    -- whichever is first.
    local cues = DBR.db.procCues or {}
    arc.lane = DBR.toolkit.ArcLane("procs", {adopt = {position = cues.position, scale = cues.scale}})
    local frame = CreateFrame("Frame", "DyresBuffRemindersReadyArc", arc.lane.frame)
    local unit = DBR.PROC_ARC_SIZE.height / 512
    frame:SetSize(ART_WIDTH * unit, ART_HEIGHT * unit)
    frame:EnableMouse(false)
    frame:Hide()
    local texture = frame:CreateTexture(nil, "ARTWORK")
    texture:SetAllPoints(frame)
    texture:SetTexture(DBR.READY_ARC.texture)
    arc.frame, arc.texture = frame, texture
    arc.events = CreateFrame("Frame")
    arc.events:SetScript("OnEvent", OnEvent)
    arc.events:RegisterEvent("PLAYER_REGEN_DISABLED")
    arc.events:RegisterEvent("PLAYER_REGEN_ENABLED")
    arc.events:RegisterEvent("SPELLS_CHANGED")
    arc.known = Known()
    -- A reload in a fight.
    arc.combat = InCombatLockdown() == true
    arc.ready = true
    DBR.RefreshReadyArc()
end

-- Whether this character has the arc, for the settings page.
function DBR.HasReadyArc()
    return arc.ready == true
end

function DBR.ReportReadyArcDebug()
    if arc.ready then
        DBR.Report(string.format("debug readyArc on=%s side=%s known=%s combat=%s cooling=%s shown=%s",
            tostring(DBR.db.readyArc.enabled), tostring(arc.side), tostring(arc.known), tostring(arc.combat),
            tostring(arc.cooling), tostring(arc.frame:IsShown())))
    end
end
