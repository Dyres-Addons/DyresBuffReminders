local _, DBR = ...

-- The Soulstone warning (Dyre, 2026-12-25, from edwin_isme619 on CurseForge):
-- one minute before the Soulstone you put on someone ends, a message on screen
-- (the class warnings' message box, Reminders.lua) and a sound, also in
-- combat. Warlock Tools Forever says in chat when it has ended; DBR has the
-- box and the sounds, so this part lives here.
--
-- Timed from your own cast (UNIT_SPELLCAST_SENT names the target,
-- UNIT_SPELLCAST_SUCCEEDED confirms it), because AddOn code cannot read a
-- group member's buffs in combat. The end is saved per character, so a
-- /reload keeps it. When the buff can be read just after the cast, its real
-- end is used, and only then does DBR trust a later read that finds it gone
-- (used, or cancelled) and stay quiet: a name that never matched must not
-- silence the warning. One C_Timer, no polling.

local CLASS = "WARLOCK"
-- Soulstone Resurrection, the Soulstone item's spell, matched by name; its
-- length on Forever (Wowhead) and in Classic.
local SPELL = 20707
local LASTS = 30 * 60
local LEAD = 60
-- The buff is on the target by then.
local READ_DELAY = 1
-- After a login inside the last minute: past the loading screen.
local LOGIN_DELAY = 5
local TITLE = "Soulstone ending"

DBR.DEFAULT_SOULSTONE_SOUND = "magical"

local stone = {casts = {}, token = 0}

-- The settings: the switch is db.warnings.soulstoneEnding, as every class
-- warning's; here only its sound.
function DBR.SanitizeSoulstone(saved)
    saved = type(saved) == "table" and saved or {}
    return {sound = saved.sound ~= false, soundKey = DBR.SanitizeChimeSound(saved.soundKey, DBR.DEFAULT_SOULSTONE_SOUND)}
end

-- The stone that is up: {name, ends, seen, warned}, or nil.
function DBR.SanitizeSoulstoneUp(saved)
    if type(saved) ~= "table" or type(saved.ends) ~= "number" or saved.ends ~= saved.ends then
        return nil
    end
    return {name = type(saved.name) == "string" and saved.name ~= "" and saved.name or nil, ends = saved.ends,
        seen = saved.seen == true, warned = saved.warned == true}
end

local function Squash(text)
    return (text:gsub("[%s%-]", ""))
end

-- The unit a cast named: you, or a group member. By first and last name
-- (UnitName's second value on Forever).
local function UnitNamed(target)
    if not target then
        return nil
    end
    local units = {"player"}
    if IsInRaid() then
        for index = 1, 40 do
            units[#units + 1] = "raid" .. index
        end
    elseif IsInGroup() then
        for index = 1, 4 do
            units[#units + 1] = "party" .. index
        end
    end
    local wanted = Squash(target)
    for _, unit in ipairs(units) do
        local name, second = UnitName(unit)
        if type(name) == "string" and not DBR.IsSecret(name) then
            local whole = name
            if type(second) == "string" and not DBR.IsSecret(second) then
                whole = name .. second
            end
            if Squash(whole) == wanted then
                return unit
            end
        end
    end
end

-- The buff on its target: true and its seconds left (when readable), false
-- when it is not there, or nil when DBR cannot tell.
local function ReadBuff(up)
    if InCombatLockdown() or DBR.AuraRestriction() then
        return nil
    end
    local unit = UnitNamed(up.name)
    if not unit or not stone.spell then
        return nil
    end
    local dead, visible = UnitIsDeadOrGhost(unit), UnitIsVisible(unit)
    if DBR.IsSecret(dead) or dead or DBR.IsSecret(visible) or not visible then
        return nil
    end
    local aura = C_UnitAuras.GetAuraDataBySpellName(unit, stone.spell, "HELPFUL")
    if DBR.IsSecret(aura) then
        return nil
    end
    if aura == nil then
        return false
    end
    local expires = aura.expirationTime
    if DBR.IsSecret(expires) or type(expires) ~= "number" or expires <= 0 then
        return true
    end
    return true, expires - GetTime()
end

local function Play()
    local saved = DBR.db.soulstone
    local library = saved.sound and DBR.SoundLibrary()
    if library and not library.Play(saved.soundKey, TITLE) then
        library.Play(DBR.DEFAULT_CHIME_SOUND, TITLE)
    end
end

local function Line(up, left)
    local time = left > LEAD - 10 and "1 minute" or "Less than a minute"
    if not up.name then
        return time .. " left on your Soulstone."
    end
    return time .. " left on " .. (UnitNamed(up.name) == "player" and "you" or up.name:gsub("%-", " ")) .. "."
end

local function Warn()
    local up = DBR.db.soulstoneUp
    local left = up and up.ends - time() or 0
    if left <= 0 then
        DBR.db.soulstoneUp = nil
        return
    end
    if up.warned then
        return
    end
    if up.seen and ReadBuff(up) == false then
        DBR.db.soulstoneUp = nil
        return
    end
    up.warned = true
    if DBR.db.enabled and DBR.db.warnings.soulstoneEnding then
        DBR.ShowWarning(TITLE, Line(up, left))
        Play()
    end
end

-- Newer schedules make older timers do nothing.
local function Schedule(least)
    stone.token = stone.token + 1
    local token, up = stone.token, DBR.db.soulstoneUp
    if not up or up.warned then
        return
    end
    C_Timer.After(math.max(least, up.ends - LEAD - time()), function()
        if token == stone.token then
            Warn()
        end
    end)
end

local function Applied(target)
    local up = {name = target, ends = time() + LASTS, seen = false, warned = false}
    DBR.db.soulstoneUp = up
    Schedule(0)
    C_Timer.After(READ_DELAY, function()
        if DBR.db.soulstoneUp ~= up then
            return
        end
        local on, left = ReadBuff(up)
        up.seen = on == true
        if left and left > 0 then
            up.ends = time() + left
            Schedule(0)
        end
    end)
end

local function IsSoulstone(spellID)
    if DBR.IsSecret(spellID) or not stone.spell then
        return false
    end
    local name = C_Spell.GetSpellName(spellID)
    return not DBR.IsSecret(name) and name == stone.spell
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, _, first, second, third)
    if event == "UNIT_SPELLCAST_SENT" then
        local target, castGUID = first, second
        if IsSoulstone(third) and not DBR.IsSecret(castGUID) and castGUID ~= nil
                and not DBR.IsSecret(target) and type(target) == "string" and target ~= "" then
            stone.casts = {[castGUID] = target}
        end
        return
    end
    local castGUID = first
    if IsSoulstone(second) then
        local target = not DBR.IsSecret(castGUID) and castGUID ~= nil and stone.casts[castGUID] or nil
        stone.casts = {}
        Applied(target)
    end
end)

function DBR.InitializeSoulstone(class)
    if class ~= CLASS then
        return
    end
    local name = C_Spell.GetSpellName(SPELL)
    stone.spell = type(name) == "string" and not DBR.IsSecret(name) and name or nil
    events:RegisterUnitEvent("UNIT_SPELLCAST_SENT", "player")
    events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    Schedule(LOGIN_DELAY)
end

-- The settings preview of the chosen sound; never in combat.
function DBR.PreviewSoulstone()
    local library = DBR.SoundLibrary()
    if library and not InCombatLockdown() then
        library.Play(DBR.db.soulstone.soundKey, TITLE)
    end
end

-- The unlocked sample in the message box.
function DBR.SoulstoneSample()
    return TITLE, "1 minute left on your healer."
end

function DBR.ReportSoulstoneDebug()
    if DBR.classFile ~= CLASS then
        return
    end
    local up = DBR.db.soulstoneUp
    DBR.Report(string.format("debug soulstone spell=%s up=%s left=%s seen=%s warned=%s sound=%s=%s",
        DBR.Describe(stone.spell), tostring(up ~= nil), up and tostring(math.floor(up.ends - time())) or "none",
        tostring(up and up.seen), tostring(up and up.warned), tostring(DBR.db.soulstone.sound),
        tostring(DBR.db.soulstone.soundKey)))
end
