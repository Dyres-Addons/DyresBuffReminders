local addonName, DBR = ...

-- The Drain Life flash, for Warlocks (Dyre, 2026-12-06, from ShadowTech87 on
-- CurseForge): while you channel Drain Life with your health at or above a
-- set percent (optionally only while your mana is also low), the Drain Life
-- icon flashes, so you can stop the channel and do something better.
--
-- In combat on Forever the player's health and mana are secret (found in
-- client, 2026-12-06: UnitHealth and UnitPower are secret while channeling;
-- UnitHealthMax and the channel's spell ID are not). No code here reads,
-- compares, or prints them. A step curve turns the hidden percent into an
-- opacity instead: UnitHealthPercent(unit, usePredicted, curve) gives the
-- curve's value at the health fraction, and that value goes straight into a
-- frame's SetAlpha. Two nested frames: the outer one's alpha is the health
-- curve (0 below the threshold, 1 at or above it); the inner one's is the mana
-- curve (1 at or below the threshold, 0 above it), or 1 with the mana check
-- off. The game multiplies a child's alpha by its parent's, so the icon shows
-- only while both hold.
--
-- The percent comes in 0 to 1 (pinned CurveConstants.lua: ScaleTo100 maps
-- [0, 1] to [0, 100]). Each threshold is a pair of points EDGE apart, so the
-- step falls between them whether the engine holds the left point's value or
-- snaps to the nearest one. The pair sits within EDGE of the threshold, on
-- the side that lets a float a hair off still count: 100% health fires from
-- 99.9% (full health as 0.99999 is still full), 30% mana up to 30.1%.
--
-- Without the curve functions (Classic Era), health and mana are plain
-- numbers: they are compared only when they are not secret, and the alphas
-- are 0 or 1. Gated on the APIs, never on the client version.
--
-- Event driven only: the channel's start and stop, and while channeling, the
-- player's UNIT_HEALTH, UNIT_MAXHEALTH, and UNIT_POWER_UPDATE. A plain frame
-- (no secure parts), so it shows and hides in combat. It is a Dyre's Toolkit
-- widget: placed, sized, and saved by the toolkit, with a sample while the
-- AddOns are unlocked, and click-through while locked.

DBR.DRAIN_LIFE_CLASS = "WARLOCK"
-- Every rank (Classic 1-6, then TBC 7-8); the spell's name catches a rank
-- Forever adds with a new ID.
DBR.DRAIN_LIFE_IDS = {689, 699, 709, 7651, 11699, 11700, 27219, 27220}
DBR.DRAIN_LIFE_HEALTH_MIN, DBR.DRAIN_LIFE_HEALTH_MAX, DBR.DRAIN_LIFE_HEALTH_STEP = 50, 100, 5
-- Full health by default: the request was a flash "with health full".
DBR.DEFAULT_DRAIN_LIFE_HEALTH = 100
DBR.DRAIN_LIFE_MANA_MIN, DBR.DRAIN_LIFE_MANA_MAX, DBR.DRAIN_LIFE_MANA_STEP = 5, 90, 5
DBR.DEFAULT_DRAIN_LIFE_MANA = 30

local ICON_SIZE = 48
local BORDER = 3
local GOLD = {1, 0.82, 0}
local PULSE_SECONDS = 0.5
local PULSE_LOW_ALPHA = 0.2
-- The action bars' proc glow, as the reminders' missing glow (Reminders.lua).
local GLOW_ATLAS = "UI-HUD-ActionBar-Proc-Loop-Flipbook"
local GLOW_ROWS, GLOW_COLUMNS, GLOW_FRAMES = 6, 5, 30
local GLOW_SECONDS = 1
local GLOW_OUTSIDE = 1.4
-- Above the reminder icons' row (130) and under the warning messages (300).
local DEFAULT_POINT = {point = "CENTER", relativePoint = "CENTER", x = 0, y = 190}
local MANA = 0
-- Two points this far apart make each threshold's step (see above).
local EDGE = 0.001
-- Enum.LuaCurveType.Step ("snapping to values exactly"); the pinned docs give 1.
local STEP_FALLBACK = 1
local UPDATE_EVENTS = {"UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_UPDATE"}

local flash = {ids = {}, channeling = false}
for _, id in ipairs(DBR.DRAIN_LIFE_IDS) do
    flash.ids[id] = true
end

local function Percent(value, default, minimum, maximum, step)
    if type(value) ~= "number" or value ~= value then
        return default
    end
    value = math.floor(value / step + 0.5) * step
    return math.max(minimum, math.min(maximum, value))
end

function DBR.SanitizeDrainLife(saved, sanitizePosition)
    saved = type(saved) == "table" and saved or {}
    -- The toolkit clamps the sizes when it makes the widget.
    return {enabled = saved.enabled ~= false,
        health = Percent(saved.health, DBR.DEFAULT_DRAIN_LIFE_HEALTH, DBR.DRAIN_LIFE_HEALTH_MIN,
            DBR.DRAIN_LIFE_HEALTH_MAX, DBR.DRAIN_LIFE_HEALTH_STEP),
        lowMana = saved.lowMana == true,
        mana = Percent(saved.mana, DBR.DEFAULT_DRAIN_LIFE_MANA, DBR.DRAIN_LIFE_MANA_MIN, DBR.DRAIN_LIFE_MANA_MAX,
            DBR.DRAIN_LIFE_MANA_STEP),
        position = sanitizePosition(saved.position), scale = saved.scale, opacity = saved.opacity}
end

-- Drain Life's name in the client's language (any rank's), else nil.
local function SpellName()
    for _, id in ipairs(DBR.DRAIN_LIFE_IDS) do
        local name = C_Spell.GetSpellName(id)
        if type(name) == "string" and not DBR.IsSecret(name) then
            return name
        end
    end
end

-- Whether you know any rank, by ID or by name in your spellbook.
function DBR.DrainLifeKnown()
    for _, id in ipairs(DBR.DRAIN_LIFE_IDS) do
        if C_SpellBook.IsSpellKnown(id) == true then
            return true
        end
    end
    local name = flash.name or SpellName()
    return name ~= nil and DBR.SpellbookHas(name) == true
end

local function IsDrainLife(spellID)
    if DBR.IsSecret(spellID) or type(spellID) ~= "number" then
        return false
    end
    if flash.ids[spellID] then
        return true
    end
    local name = C_Spell.GetSpellName(spellID)
    return flash.name ~= nil and type(name) == "string" and not DBR.IsSecret(name) and name == flash.name
end

local function CurveAPI()
    return type(C_CurveUtil) == "table" and type(C_CurveUtil.CreateCurve) == "function"
end

local function StepType()
    local types = type(Enum) == "table" and Enum.LuaCurveType
    return type(types) == "table" and types.Step or STEP_FALLBACK
end

-- A step curve through the points, in order of x, from 0 to 1.
local function StepCurve(points)
    local curve = C_CurveUtil.CreateCurve()
    curve:SetType(StepType())
    local lastX
    for _, point in ipairs(points) do
        local x = math.max(0, math.min(1, point[1]))
        if x ~= lastX then
            curve:AddPoint(x, point[2])
            lastX = x
        end
    end
    return curve
end

-- 0 below the health threshold, 1 at or above it (from EDGE under it).
local function HealthPoints(threshold)
    if threshold <= 2 * EDGE then
        return {{0, 1}, {1, 1}}
    end
    return {{0, 0}, {threshold - 2 * EDGE, 0}, {threshold - EDGE, 1}, {1, 1}}
end

-- 1 at or below the threshold (to EDGE over it), 0 above it.
local function BelowPoints(threshold)
    if threshold >= 1 then
        return {{0, 1}, {1, 1}}
    end
    return {{0, 1}, {threshold, 1}, {threshold + EDGE, 0}, {1, 0}}
end

-- The step curve for mana at or below a percent (1, else 0), or nil without
-- the curve functions. The low mana warning (LowWarnings.lua) uses it too.
function DBR.ManaCurve(percent)
    if not CurveAPI() or type(UnitPowerPercent) ~= "function" then
        return nil
    end
    return StepCurve(BelowPoints(percent / 100))
end

-- The same for health at or below a percent, for the low health warning.
function DBR.LowHealthCurve(percent)
    if not CurveAPI() or type(UnitHealthPercent) ~= "function" then
        return nil
    end
    return StepCurve(BelowPoints(percent / 100))
end

-- Made again whenever a threshold changes.
local function BuildCurves()
    local saved = DBR.db.drainLife
    flash.healthCurve = nil
    if CurveAPI() and type(UnitHealthPercent) == "function" then
        flash.healthCurve = StepCurve(HealthPoints(saved.health / 100))
    end
    flash.manaCurve = DBR.ManaCurve(saved.mana)
end

-- Classic Era: plain numbers, compared only when readable; unknown is no flash.
local function PlainHealthAlpha(threshold)
    local health, maximum = UnitHealth("player"), UnitHealthMax("player")
    if DBR.IsSecret(health) or DBR.IsSecret(maximum) or type(health) ~= "number" or type(maximum) ~= "number"
            or maximum <= 0 then
        return 0
    end
    return health * 100 >= threshold * maximum and 1 or 0
end

-- Classic Era: 1 at or below the health threshold, else 0; unknown is 0.
function DBR.PlainLowHealthAlpha(threshold)
    local health, maximum = UnitHealth("player"), UnitHealthMax("player")
    if DBR.IsSecret(health) or DBR.IsSecret(maximum) or type(health) ~= "number" or type(maximum) ~= "number"
            or maximum <= 0 then
        return 0
    end
    return health * 100 <= threshold * maximum and 1 or 0
end

function DBR.PlainManaAlpha(threshold)
    local mana, maximum = UnitPower("player", MANA), UnitPowerMax("player", MANA)
    if DBR.IsSecret(mana) or DBR.IsSecret(maximum) or type(mana) ~= "number" or type(maximum) ~= "number"
            or maximum <= 0 then
        return 0
    end
    return mana * 100 <= threshold * maximum and 1 or 0
end

-- The gates' alphas. A curve's value may be secret: it goes straight into
-- SetAlpha and is never kept, compared, or printed.
local function ApplyAlphas()
    local saved = DBR.db.drainLife
    if flash.healthCurve then
        flash.healthGate:SetAlpha(UnitHealthPercent("player", false, flash.healthCurve))
    else
        flash.healthGate:SetAlpha(PlainHealthAlpha(saved.health))
    end
    if not saved.lowMana then
        flash.manaGate:SetAlpha(1)
    elseif flash.manaCurve then
        flash.manaGate:SetAlpha(UnitPowerPercent("player", MANA, false, flash.manaCurve))
    else
        flash.manaGate:SetAlpha(DBR.PlainManaAlpha(saved.mana))
    end
end

local function Listen(on)
    if flash.listening == on then
        return
    end
    flash.listening = on
    for _, event in ipairs(UPDATE_EVENTS) do
        if on then
            flash.events:RegisterUnitEvent(event, "player")
        else
            flash.events:UnregisterEvent(event)
        end
    end
end

local function Animate(on)
    local group = flash.glow.animation
    if on and not group:IsPlaying() then
        group:Play()
    elseif not on and group:IsPlaying() then
        group:Stop()
    end
end

-- Shown while channeling Drain Life with the flash on; unlocked, a sample at
-- full alpha to place it. Events for health and mana only while it can show.
function DBR.RefreshDrainLife()
    if not flash.ready then
        return
    end
    local saved = DBR.db.drainLife
    BuildCurves()
    local on = saved.enabled
    local unlocked = not DBR.db.locked
    local live = on and flash.channeling and not unlocked
    Listen(live)
    if unlocked then
        flash.healthGate:SetAlpha(1)
        flash.manaGate:SetAlpha(1)
    elseif live then
        ApplyAlphas()
    end
    local shown = unlocked or live
    flash.frame:SetShown(shown)
    Animate(shown)
end

local function CreateGlow(parent)
    -- The proc glow when the client has its art, else a pulsing gold border.
    if DBR.GlowArt() then
        local glow = CreateFrame("Frame", nil, parent)
        glow:EnableMouse(false)
        glow:SetPoint("CENTER", parent, "CENTER", 0, 0)
        glow:SetSize(ICON_SIZE * GLOW_OUTSIDE, ICON_SIZE * GLOW_OUTSIDE)
        local art = glow:CreateTexture(nil, "ARTWORK")
        art:SetAllPoints()
        art:SetAtlas(GLOW_ATLAS)
        local group = glow:CreateAnimationGroup()
        group:SetLooping("REPEAT")
        local book = group:CreateAnimation("FlipBook")
        book:SetTarget(art)
        book:SetFlipBookRows(GLOW_ROWS)
        book:SetFlipBookColumns(GLOW_COLUMNS)
        book:SetFlipBookFrames(GLOW_FRAMES)
        book:SetFlipBookFrameWidth(0)
        book:SetFlipBookFrameHeight(0)
        book:SetDuration(GLOW_SECONDS)
        glow.animation = group
        return glow
    end
    local glow = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    glow:EnableMouse(false)
    glow:SetPoint("TOPLEFT", parent, "TOPLEFT", -BORDER - 1, BORDER + 1)
    glow:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", BORDER + 1, -BORDER - 1)
    glow:SetBackdrop({edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = BORDER})
    glow:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3])
    local group = glow:CreateAnimationGroup()
    group:SetLooping("BOUNCE")
    local fade = group:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(PULSE_LOW_ALPHA)
    fade:SetDuration(PULSE_SECONDS)
    glow.animation = group
    return glow
end

local function CreateDisplay()
    local frame = CreateFrame("Frame", "DyresBuffRemindersDrainLife", UIParent)
    frame:SetSize(ICON_SIZE, ICON_SIZE)
    frame:Hide()
    -- The toolkit sets the widget's own alpha (Opacity), so the gates are
    -- children: widget x health x mana.
    local healthGate = CreateFrame("Frame", nil, frame)
    healthGate:SetAllPoints(frame)
    healthGate:EnableMouse(false)
    local manaGate = CreateFrame("Frame", nil, healthGate)
    manaGate:SetAllPoints(healthGate)
    manaGate:EnableMouse(false)
    local icon = manaGate:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints(manaGate)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    icon:SetTexture(C_Spell.GetSpellTexture(DBR.DRAIN_LIFE_IDS[1]))
    flash.frame, flash.healthGate, flash.manaGate, flash.icon = frame, healthGate, manaGate, icon
    flash.glow = CreateGlow(manaGate)
end

local function OnEvent(_, event, unit, _, spellID)
    if unit ~= "player" then
        return
    end
    if event == "UNIT_SPELLCAST_CHANNEL_START" then
        if not IsDrainLife(spellID) then
            return
        end
        flash.channeling = true
        DBR.RefreshDrainLife()
    elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
        if not flash.channeling then
            return
        end
        flash.channeling = false
        DBR.RefreshDrainLife()
    elseif flash.listening and flash.channeling then
        ApplyAlphas()
    end
end

function DBR.InitializeDrainLife(class)
    if class ~= DBR.DRAIN_LIFE_CLASS or flash.ready then
        return
    end
    flash.name = SpellName()
    CreateDisplay()
    DBR.toolkit.CreateWidget({
        addon = addonName, key = "drainLife", title = "Drain Life flash", frame = flash.frame,
        store = DBR.db.drainLife, width = ICON_SIZE, height = ICON_SIZE, point = DEFAULT_POINT,
        sizes = DBR.WIDGET_SIZES,
    })
    flash.events = CreateFrame("Frame")
    flash.events:SetScript("OnEvent", OnEvent)
    flash.events:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
    flash.events:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
    flash.ready = true
    DBR.RefreshDrainLife()
end

-- The flash's widget, for the settings page; nil for other classes.
function DBR.DrainLifeWidget()
    return flash.ready and flash.frame or nil
end

-- /dbr debug: never the health or mana themselves (secret in combat).
function DBR.ReportDrainLifeDebug()
    if not flash.ready then
        return
    end
    local saved = DBR.db.drainLife
    DBR.Report(string.format("debug drainLife on=%s known=%s health=%d lowMana=%s mana=%d channeling=%s "
        .. "listening=%s curves=%s name=%s", tostring(saved.enabled), tostring(DBR.DrainLifeKnown()),
        saved.health, tostring(saved.lowMana), saved.mana, tostring(flash.channeling),
        tostring(flash.listening == true), tostring(flash.healthCurve ~= nil), tostring(flash.name)))
end
