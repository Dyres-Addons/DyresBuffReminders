local _, DBR = ...

-- The reactive-ability probe (debug only, author-approved for a test): while
-- `/dbr probe on`, chat says when each of your class's reactive abilities
-- becomes usable or not (C_Spell.IsSpellUsable on SPELL_UPDATE_USABLE), and
-- each spell glow the client sends (SPELL_ACTIVATION_OVERLAY_GLOW_SHOW and
-- _HIDE). It answers whether these are readable in combat, for a later
-- tracker bar. No frames, no settings; event-driven; a secret value is never
-- compared or printed, only reported as "secret". Saved per character, off by
-- default.

-- Classic rank 1 IDs; a spell is asked for by name, so your highest rank counts.
DBR.PROBE_SPELLS = {
    WARRIOR = {7384, 6572, 5308}, -- Overpower, Revenge, Execute
    ROGUE = {14251}, -- Riposte
    HUNTER = {1495, 19306}, -- Mongoose Bite, Counterattack
}
-- At most this many chat lines per window, so a burst of events cannot flood chat.
local LINE_LIMIT = 20
local LINE_WINDOW = 10

local probe = {spells = {}, last = {}, lines = 0, windowStart = 0, paused = false}

local function Combat()
    return InCombatLockdown() and "yes" or "no"
end

-- One chat line, within the cap.
local function Say(text)
    local now = GetTime()
    if now - probe.windowStart >= LINE_WINDOW then
        probe.windowStart, probe.lines, probe.paused = now, 0, false
    end
    if probe.lines >= LINE_LIMIT then
        if not probe.paused then
            probe.paused = true
            DBR.Report("probe: too many lines; quiet for a few seconds.")
        end
        return
    end
    probe.lines = probe.lines + 1
    DBR.Report("probe " .. text)
end

-- A value as text, without ever reading a secret one.
local function Text(value)
    if DBR.IsSecret(value) then
        return "secret"
    end
    return tostring(value)
end

-- The spells you know, by name.
local function KnownSpells(classFile)
    local spells = {}
    for _, id in ipairs(DBR.PROBE_SPELLS[classFile] or {}) do
        local name = C_Spell.GetSpellName(id)
        if name and not DBR.IsSecret(name) and C_SpellBook.IsSpellKnown(id) == true then
            spells[#spells + 1] = name
        end
    end
    return spells
end

-- Each spell's usable state; a line only when it changes. The state is kept as
-- text ("secret" for a secret value), so nothing secret is ever compared.
local function CheckUsable()
    if type(C_Spell.IsSpellUsable) ~= "function" then
        return
    end
    for _, name in ipairs(probe.spells) do
        local usable, noMana = C_Spell.IsSpellUsable(name)
        local secret = DBR.IsSecret(usable) or DBR.IsSecret(noMana)
        local state = Text(usable) .. "/" .. Text(noMana)
        if probe.last[name] ~= state then
            probe.last[name] = state
            Say(string.format("%s usable=%s noMana=%s secret=%s combat=%s", name, Text(usable), Text(noMana),
                secret and "yes" or "no", Combat()))
        end
    end
end

local function Glow(kind, spellID)
    local name
    if not DBR.IsSecret(spellID) and type(spellID) == "number" then
        name = C_Spell.GetSpellName(spellID)
    end
    Say(string.format("glow %s spellID=%s name=%s combat=%s", kind, Text(spellID), Text(name), Combat()))
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, spellID)
    if event == "SPELL_UPDATE_USABLE" then
        CheckUsable()
    elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" then
        Glow("show", spellID)
    elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" then
        Glow("hide", spellID)
    elseif event == "SPELLS_CHANGED" then
        probe.spells = KnownSpells(DBR.classFile)
    end
end)

local PROBE_EVENTS = {"SPELL_UPDATE_USABLE", "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW",
    "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", "SPELLS_CHANGED"}

local function Start()
    probe.spells, probe.last = KnownSpells(DBR.classFile), {}
    for _, event in ipairs(PROBE_EVENTS) do
        events:RegisterEvent(event)
    end
    local list = #probe.spells > 0 and table.concat(probe.spells, ", ") or "none known"
    DBR.Report("probe on: " .. list .. ". Lines show when one becomes usable or not, and each spell glow. "
        .. "Type /dbr probe off to stop.")
    CheckUsable()
end

local function Stop()
    for _, event in ipairs(PROBE_EVENTS) do
        events:UnregisterEvent(event)
    end
end

-- /dbr probe on and /dbr probe off.
function DBR.SetProbe(on)
    DBR.db.probe = on
    if on then
        Start()
    else
        Stop()
        DBR.Report("probe off.")
    end
end

function DBR.ProbeOn()
    DBR.SetProbe(true)
end

function DBR.ProbeOff()
    DBR.SetProbe(false)
end

function DBR.InitializeProbe()
    if DBR.db.probe then
        Start()
    end
end

function DBR.ReportProbeDebug()
    DBR.Report(string.format("debug probe on=%s spells=%s", tostring(DBR.db and DBR.db.probe),
        #probe.spells > 0 and table.concat(probe.spells, ",") or "none"))
end

-- The stack probe (`/dbr sprobe`; Dyre, 2026-12-17): the useful parts of the
-- throwaway Dyre's Stack Probe that found the stack counters' facts (vmem
-- #39293). Debug only. `/dbr sprobe` prints a report; `/dbr sprobe watch`
-- (off at login, not saved) prints one line per kind and state as events
-- come. A secret value is never compared or printed, only "<secret>".

local SPROBE_AURA_SECONDS = 60
local SPROBE_MAX_AURAS = 40
local sprobe = {watching = false, said = {}, combat = false}
local sprobeEvents

-- A value as text; a secret one as "<secret>".
local function Show(value)
    if DBR.IsSecret(value) then
        return "<secret>"
    end
    return tostring(value)
end

local function SprobeSay(text)
    DBR.Report("sprobe " .. text)
end

-- Once per key, so a watch result is one line, not one per event.
local function Once(key, text)
    if not sprobe.said[key] then
        sprobe.said[key] = true
        SprobeSay(text)
    end
end

local function InCombat()
    if sprobe.watching then
        return sprobe.combat
    end
    return InCombatLockdown() == true
end

local function CombatWords()
    return InCombat() and "in combat" or "out of combat"
end

local function ComboType()
    return type(Enum) == "table" and Enum.PowerType and Enum.PowerType.ComboPoints or 4
end

-- The combo count as the combo chimes read it (a secret one as it is).
local function ComboCount()
    if type(DBR.ComboStacks) == "function" then
        return DBR.ComboStacks()
    end
    return type(UnitPower) == "function" and UnitPower("player", ComboType()) or nil
end

local function ReportAuras()
    if InCombatLockdown() then
        SprobeSay("auras: read out of combat only")
        return
    end
    if type(C_UnitAuras) ~= "table" or type(C_UnitAuras.GetAuraDataByIndex) ~= "function" then
        SprobeSay("auras: this client has no C_UnitAuras.GetAuraDataByIndex")
        return
    end
    local listed = 0
    for _, filter in ipairs({"HARMFUL", "HELPFUL"}) do
        for index = 1, SPROBE_MAX_AURAS do
            local aura = C_UnitAuras.GetAuraDataByIndex("player", index, filter)
            if DBR.IsSecret(aura) then
                SprobeSay(filter .. " auras: <secret>")
                break
            end
            if not aura then
                break
            end
            local duration = aura.duration
            local short = not DBR.IsSecret(duration) and type(duration) == "number" and duration > 0
                and duration <= SPROBE_AURA_SECONDS
            if filter == "HARMFUL" or short then
                listed = listed + 1
                SprobeSay(string.format("%s aura: %s id %s stacks %s duration %s", filter, Show(aura.name),
                    Show(aura.spellId), Show(aura.applications), Show(duration)))
            end
        end
    end
    if listed == 0 then
        SprobeSay("no debuff or short buff on you now")
    end
end

-- The report: client, engine, Arcane Blast, auras, combo points.
function DBR.StackProbeReport()
    local version, build, _, interface
    if type(GetBuildInfo) == "function" then
        version, build, _, interface = GetBuildInfo()
    end
    SprobeSay(string.format("client %s build %s interface %s, %s", Show(version), Show(build), Show(interface),
        InCombatLockdown() and "in combat" or "out of combat"))
    local toolkit = rawget(_G, "DyresToolkit")
    local engine = type(toolkit) == "table" and type(toolkit.AuraEngineKind) == "function"
        and toolkit.AuraEngineKind() or (type(DBR.AuraEngineKind) == "function" and DBR.AuraEngineKind())
    SprobeSay("aura engine: " .. Show(engine or "none"))
    local id = DBR.ARCANE_BLAST_SPELL or 1239696
    local name = C_Spell.GetSpellName(id)
    local known = type(C_SpellBook) == "table" and type(C_SpellBook.IsSpellKnown) == "function"
        and C_SpellBook.IsSpellKnown(id)
    SprobeSay(string.format("Arcane Blast %d: name %s, known %s", id, Show(name), Show(known)))
    -- By the spell's own name in the client's language, so a rank's ID shows.
    if type(name) == "string" and not DBR.IsSecret(name) and type(C_Spell.GetSpellInfo) == "function" then
        local info = C_Spell.GetSpellInfo(name)
        local byName = type(info) == "table" and not DBR.IsSecret(info) and info.spellID or nil
        SprobeSay(string.format("by name \"%s\": %s", name, byName ~= nil and Show(byName) or "not found"))
    end
    if name and type(C_Spell.GetSpellDescription) == "function" then
        SprobeSay(id .. " says: " .. Show(C_Spell.GetSpellDescription(id)))
    end
    ReportAuras()
    local most = type(UnitPowerMax) == "function" and UnitPowerMax("player", ComboType()) or nil
    SprobeSay(string.format("combo points: now %s, most %s", Show(ComboCount()), Show(most)))
    SprobeSay("watch " .. (sprobe.watching and "on" or "off"))
end

-- Watch ----------------------------------------------------------------------------

local function WatchAura(info)
    if type(info) ~= "table" or DBR.IsSecret(info) or DBR.IsSecret(info.addedAuras)
            or type(info.addedAuras) ~= "table" then
        if info ~= nil then
            Once("aura-info-secret-" .. CombatWords(), "new aura info on you is secret, " .. CombatWords())
        end
        return
    end
    for _, aura in ipairs(info.addedAuras) do
        local id = aura.spellId
        if DBR.IsSecret(id) then
            Once("aura-id-secret-" .. CombatWords(), "a new aura's ID is secret, " .. CombatWords())
        elseif type(id) == "number" then
            Once("aura-" .. id, string.format("new aura on you: %s id %d stacks %s duration %s%s", Show(aura.name),
                id, Show(aura.applications), Show(aura.duration), aura.isHarmful == true and " (debuff)" or ""))
        end
    end
end

local function WatchCast(spellID)
    local kind = DBR.IsSecret(spellID) and "secret" or "readable"
    Once("cast-" .. kind .. "-" .. CombatWords(), "your cast's spell ID is " .. kind .. ", " .. CombatWords()
        .. (kind == "readable" and " (" .. Show(spellID) .. ")" or ""))
end

local function WatchCombo(why)
    local kind = DBR.IsSecret(ComboCount()) and "secret" or "readable"
    Once("combo-" .. kind .. "-" .. CombatWords(), "combo count is " .. kind .. ", " .. CombatWords() .. " ("
        .. why .. ")")
end

local SPROBE_EVENTS = {"PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED"}
local SPROBE_UNIT_EVENTS = {"UNIT_AURA", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_POWER_UPDATE"}

local function SprobeEvent(_, event, unit, second, third)
    if event == "PLAYER_REGEN_DISABLED" then
        sprobe.combat = true
        WatchCombo(event)
    elseif event == "PLAYER_REGEN_ENABLED" then
        sprobe.combat = false
        WatchCombo(event)
        -- Right after combat: an aura that outlives the fight shows its ID.
        DBR.StackProbeReport()
    elseif event == "UNIT_AURA" then
        WatchAura(second)
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        WatchCast(third)
    else
        WatchCombo(event)
    end
end

function DBR.SetStackProbeWatch(on)
    on = on == true
    if not sprobeEvents then
        sprobeEvents = CreateFrame("Frame")
        sprobeEvents:SetScript("OnEvent", SprobeEvent)
    end
    sprobe.watching = on
    if on then
        sprobe.said = {}
        sprobe.combat = InCombatLockdown() == true
        for _, event in ipairs(SPROBE_EVENTS) do
            sprobeEvents:RegisterEvent(event)
        end
        for _, event in ipairs(SPROBE_UNIT_EVENTS) do
            sprobeEvents:RegisterUnitEvent(event, "player")
        end
    else
        for _, event in ipairs(SPROBE_EVENTS) do
            sprobeEvents:UnregisterEvent(event)
        end
        for _, event in ipairs(SPROBE_UNIT_EVENTS) do
            sprobeEvents:UnregisterEvent(event)
        end
    end
    SprobeSay("watch " .. (on and "on: one line per kind as it happens" or "off"))
end

function DBR.StackProbe()
    DBR.StackProbeReport()
end

function DBR.StackProbeWatch()
    DBR.SetStackProbeWatch(not sprobe.watching)
end

function DBR.StackProbeWatching()
    return sprobe.watching
end
