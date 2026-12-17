local addonName, DBR = ...

-- The low mana and low health warnings. Both are off until you turn them on
-- (Dyre, 2026-12-16).
--
-- Low mana (Dyre, 2026-12-16, from FreedomIsntFree on CurseForge): "Low
-- mana" on screen while your mana is at or below a set percent, so you can
-- drink before the next pull, and a sound when a fight starts with it that
-- low. For every class with mana; a Druid's mana counts in any form (power
-- type 0).
--
-- Low health (Dyre, 2026-12-16): the same for your health, for every class.
-- The sound also plays only when a fight starts (Dyre chose this over a
-- repeating sound in the fight).
--
-- Mana and health can be secret on Forever, also out of combat: the pinned
-- SecretPredicatesDocumentation.lua gives UnitPower no combat condition,
-- UnitDocumentation.lua gives UnitHealth and UnitHealthPercent secret returns
-- always, and a pet's happiness (UnitPower) read as secret out of combat
-- (Dyre, in client). So the last readable value cannot be kept for the
-- fight's start. Nothing here reads, compares, or prints a secret:
--   - The warning: a step curve's value (1 at or below the level, 0 above)
--     goes straight into SetAlpha, as the Drain Life flash (DrainLife.lua).
--   - The sound: the same value becomes a hidden text, "Low mana" for 1 and
--     empty for 0, which the game's voice says. SpeakText takes a secret text
--     but no secret volume, and no sound function takes one
--     (VoiceChatDocumentation.lua, SoundDocumentation.lua), so there the
--     sound is always the voice. TruncateWhenZero, WrapString, and
--     StripHyperlinks take secrets from AddOns (StringUtilDocumentation.lua).
-- Where the value is readable (Classic Era) it is compared, and any sound
-- plays.
--
-- Events only: no OnUpdate, no timers. Plain frames (nothing secure).

DBR.LOW_MANA_MIN, DBR.LOW_MANA_MAX, DBR.LOW_MANA_STEP = 5, 90, 1
DBR.DEFAULT_LOW_MANA = 33
DBR.DEFAULT_LOW_MANA_SOUND = "voice"
DBR.LOW_MANA_TEXT = "Low mana"
DBR.LOW_HEALTH_MIN, DBR.LOW_HEALTH_MAX, DBR.LOW_HEALTH_STEP = 5, 90, 1
DBR.DEFAULT_LOW_HEALTH = 30
DBR.DEFAULT_LOW_HEALTH_SOUND = "voice"
DBR.LOW_HEALTH_TEXT = "Low health"
-- A fight that starts this soon after the last start that asked for the sound
-- is the same one (dropping in and out of combat): no second sound.
DBR.LOW_MANA_SOUND_GAP = 10
DBR.LOW_HEALTH_SOUND_GAP = DBR.LOW_MANA_SOUND_GAP
DBR.NO_MANA_CLASSES = {WARRIOR = true, ROGUE = true}

local MANA = 0
local WIDTH, HEIGHT = 200, 36
local PULSE_SECONDS, PULSE_LOW_ALPHA = 0.8, 0.45
local EVENTS = {"PLAYER_ENTERING_WORLD", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_CONTROL_LOST",
    "PLAYER_CONTROL_GAINED", "PLAYER_REGEN_DISABLED"}

-- Whether your class has mana; an unknown class counts as having it.
function DBR.HasMana()
    return DBR.NO_MANA_CLASSES[DBR.classFile or ""] ~= true
end

local function Always()
    return true
end

local function SanitizeLevel(value, default, min, max, step)
    if type(value) ~= "number" or value ~= value then
        return default
    end
    value = math.floor(value / step + 0.5) * step
    return math.max(min, math.min(max, value))
end

local function Sanitize(saved, sanitizePosition, sanitizeLevel, defaultSound)
    saved = type(saved) == "table" and saved or {}
    -- The toolkit clamps the sizes when it makes the widget.
    return {enabled = saved.enabled == true, level = sanitizeLevel(saved.level),
        warning = saved.warning ~= false, sound = saved.sound ~= false,
        soundKey = DBR.SanitizeChimeSound(saved.soundKey, defaultSound),
        position = sanitizePosition(saved.position), scale = saved.scale, opacity = saved.opacity}
end

-- Dead, a ghost, or on a flight path: nothing to do. A secret answer counts
-- as no.
local function Away()
    local dead = type(UnitIsDeadOrGhost) == "function" and UnitIsDeadOrGhost("player")
    if not DBR.IsSecret(dead) and dead == true then
        return true
    end
    local taxi = type(UnitOnTaxi) == "function" and UnitOnTaxi("player")
    return not DBR.IsSecret(taxi) and taxi == true
end

-- "Low mana" for 1, empty for 0, from a secret number. The digit sits in a
-- link's hidden part, which StripHyperlinks drops.
local function HiddenSpeech(flag, text)
    if type(C_StringUtil) ~= "table" or type(C_StringUtil.TruncateWhenZero) ~= "function"
            or type(C_StringUtil.WrapString) ~= "function" or type(C_StringUtil.StripHyperlinks) ~= "function" then
        return nil
    end
    return C_StringUtil.StripHyperlinks(C_StringUtil.WrapString(C_StringUtil.TruncateWhenZero(flag),
        text .. "|Hdbr:", "|h|h"))
end

-- One warning. spec: key (the db and widget key), title, text, color, point,
-- frameName, valueEvents, applies(), readable(), curve(level), value(curve)
-- (the curve's 1 or 0 for the player, secret where the game hides it),
-- plain(level) (the same from readable numbers), gap.
local function NewWarning(spec)
    local warning = {}
    local w = {}

    local function Flag()
        if w.curve then
            return spec.value(w.curve)
        end
        return spec.plain(DBR.db[spec.key].level)
    end

    local function Listen(on)
        if w.listening == on then
            return
        end
        w.listening = on
        for _, event in ipairs(spec.valueEvents) do
            if on then
                w.events:RegisterUnitEvent(event, "player")
            else
                w.events:UnregisterEvent(event)
            end
        end
    end

    -- The curve again (the level can change), and the warning shown or hidden.
    function warning.Refresh()
        if not w.ready then
            return
        end
        local saved = DBR.db[spec.key]
        w.curve = spec.curve(saved.level)
        local on = saved.enabled and saved.warning
        local unlocked = not DBR.db.locked
        local live = on and not unlocked and not Away()
        Listen(live)
        if unlocked then
            w.gate:SetAlpha(1)
        elseif live then
            w.gate:SetAlpha(Flag())
        end
        local shown = unlocked and on or live
        w.frame:SetShown(shown)
        if shown ~= w.pulse:IsPlaying() then
            if shown then
                w.pulse:Play()
            else
                w.pulse:Stop()
            end
        end
    end

    -- A fight starts: the sound, when the value is at or below the level.
    local function FightStarts()
        local saved = DBR.db[spec.key]
        if not saved.enabled or not saved.sound or Away() then
            return
        end
        local now = GetTime()
        if w.askedAt and now - w.askedAt < spec.gap then
            return
        end
        local library = DBR.SoundLibrary()
        if not library then
            return
        end
        local flag = Flag()
        if DBR.IsSecret(flag) then
            local speech = HiddenSpeech(flag, spec.text)
            if speech ~= nil then
                w.askedAt = now
                library.Play("voice", speech)
            end
        elseif flag == 1 then
            w.askedAt = now
            library.Play(saved.soundKey, spec.text)
        end
    end

    -- The settings preview of the chosen sound; never in combat.
    function warning.Preview()
        local library = DBR.SoundLibrary()
        if library and not InCombatLockdown() then
            library.Play(DBR.db[spec.key].soundKey, spec.text)
        end
    end

    local function CreateDisplay()
        local frame = CreateFrame("Frame", spec.frameName, UIParent)
        frame:SetSize(WIDTH, HEIGHT)
        frame:Hide()
        -- The toolkit sets the frame's own alpha (Opacity), so the gate is a
        -- child, and the pulse a child of the gate: the game multiplies them.
        local gate = CreateFrame("Frame", nil, frame)
        gate:SetAllPoints(frame)
        gate:EnableMouse(false)
        local pulsing = CreateFrame("Frame", nil, gate)
        pulsing:SetAllPoints(gate)
        pulsing:EnableMouse(false)
        local text = pulsing:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
        text:SetPoint("CENTER")
        text:SetText(spec.text)
        text:SetTextColor(spec.color[1], spec.color[2], spec.color[3])
        local group = pulsing:CreateAnimationGroup()
        group:SetLooping("BOUNCE")
        local fade = group:CreateAnimation("Alpha")
        fade:SetFromAlpha(1)
        fade:SetToAlpha(PULSE_LOW_ALPHA)
        fade:SetDuration(PULSE_SECONDS)
        w.frame, w.gate, w.text, w.pulse = frame, gate, text, group
    end

    function warning.Initialize()
        if w.ready or not spec.applies() then
            return
        end
        CreateDisplay()
        DBR.toolkit.CreateWidget({
            addon = addonName, key = spec.key, title = spec.title, frame = w.frame,
            store = DBR.db[spec.key], width = WIDTH, height = HEIGHT, point = spec.point, sizes = DBR.WIDGET_SIZES,
        })
        w.events = CreateFrame("Frame")
        w.events:SetScript("OnEvent", function(_, event)
            if event == "PLAYER_REGEN_DISABLED" then
                FightStarts()
            elseif spec.isValueEvent[event] then
                if w.listening then
                    w.gate:SetAlpha(Flag())
                end
            else
                warning.Refresh()
            end
        end)
        for _, event in ipairs(EVENTS) do
            w.events:RegisterEvent(event)
        end
        -- First drawn at PLAYER_ENTERING_WORLD, right after login: the value
        -- is known by then.
        w.ready = true
    end

    -- The warning's widget, for the settings page; nil where it does not apply.
    function warning.Widget()
        return w.ready and w.frame or nil
    end

    -- /dbr debug: never the value itself.
    function warning.Debug(extra)
        local saved = DBR.db[spec.key]
        DBR.Report(string.format("debug %s on=%s %slevel=%d warning=%s sound=%s=%s readable=%s curve=%s "
            .. "listening=%s away=%s", spec.key, tostring(saved.enabled), extra, saved.level,
            tostring(saved.warning), tostring(saved.sound), tostring(saved.soundKey), tostring(spec.readable()),
            tostring(w.curve ~= nil), tostring(w.listening == true), tostring(Away())))
    end

    spec.isValueEvent = {}
    for _, event in ipairs(spec.valueEvents) do
        spec.isValueEvent[event] = true
    end
    return warning
end

-- Low mana --------------------------------------------------------------------

function DBR.SanitizeLowManaLevel(value)
    return SanitizeLevel(value, DBR.DEFAULT_LOW_MANA, DBR.LOW_MANA_MIN, DBR.LOW_MANA_MAX, DBR.LOW_MANA_STEP)
end

function DBR.SanitizeLowMana(saved, sanitizePosition)
    return Sanitize(saved, sanitizePosition, DBR.SanitizeLowManaLevel, DBR.DEFAULT_LOW_MANA_SOUND)
end

-- Whether this client lets DBR read your mana now, so any sound can play.
function DBR.LowManaReadable()
    if type(C_Secrets) == "table" and type(C_Secrets.ShouldUnitPowerBeSecret) == "function" then
        return C_Secrets.ShouldUnitPowerBeSecret("player", MANA) ~= true
    end
    return type(UnitPower) == "function" and not DBR.IsSecret(UnitPower("player", MANA))
end

local lowMana = NewWarning({
    key = "lowMana", title = "Low mana warning", text = DBR.LOW_MANA_TEXT, color = {0.35, 0.7, 1},
    -- Between the Drain Life flash (190) and the warning messages (300).
    point = {point = "CENTER", relativePoint = "CENTER", x = 0, y = 245},
    frameName = "DyresBuffRemindersLowMana", valueEvents = {"UNIT_POWER_UPDATE", "UNIT_MAXPOWER"},
    applies = DBR.HasMana, readable = DBR.LowManaReadable, gap = DBR.LOW_MANA_SOUND_GAP,
    curve = function(level) return DBR.ManaCurve(level) end,
    value = function(curve) return UnitPowerPercent("player", MANA, false, curve) end,
    plain = function(level) return DBR.PlainManaAlpha(level) end,
})

DBR.InitializeLowMana = lowMana.Initialize
DBR.RefreshLowMana = lowMana.Refresh
DBR.PreviewLowMana = lowMana.Preview
DBR.LowManaWidget = lowMana.Widget

function DBR.ReportLowManaDebug()
    lowMana.Debug("hasMana=" .. tostring(DBR.HasMana()) .. " ")
end

-- Low health ------------------------------------------------------------------

function DBR.SanitizeLowHealthLevel(value)
    return SanitizeLevel(value, DBR.DEFAULT_LOW_HEALTH, DBR.LOW_HEALTH_MIN, DBR.LOW_HEALTH_MAX,
        DBR.LOW_HEALTH_STEP)
end

function DBR.SanitizeLowHealth(saved, sanitizePosition)
    return Sanitize(saved, sanitizePosition, DBR.SanitizeLowHealthLevel, DBR.DEFAULT_LOW_HEALTH_SOUND)
end

-- Whether this client lets DBR read your health now, so any sound can play.
function DBR.LowHealthReadable()
    return type(UnitHealth) == "function" and not DBR.IsSecret(UnitHealth("player"))
end

local lowHealth = NewWarning({
    key = "lowHealth", title = "Low health warning", text = DBR.LOW_HEALTH_TEXT, color = {1, 0.25, 0.2},
    -- Just under the low mana warning, so both fit. It shares a place with
    -- the Drain Life flash, which shows only at high health.
    point = {point = "CENTER", relativePoint = "CENTER", x = 0, y = 209},
    frameName = "DyresBuffRemindersLowHealth", valueEvents = {"UNIT_HEALTH", "UNIT_MAXHEALTH"},
    applies = Always, readable = DBR.LowHealthReadable, gap = DBR.LOW_HEALTH_SOUND_GAP,
    curve = function(level) return DBR.LowHealthCurve(level) end,
    value = function(curve) return UnitHealthPercent("player", false, curve) end,
    plain = function(level) return DBR.PlainLowHealthAlpha(level) end,
})

DBR.InitializeLowHealth = lowHealth.Initialize
DBR.RefreshLowHealth = lowHealth.Refresh
DBR.PreviewLowHealth = lowHealth.Preview
DBR.LowHealthWidget = lowHealth.Widget

function DBR.ReportLowHealthDebug()
    lowHealth.Debug("")
end
