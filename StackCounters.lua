local addonName, DBR = ...

-- Stack counters (Dyre, 2026-12-17, vmem #39290): a hard-to-miss count of a
-- Mage's Arcane Blast stacks, and of a Rogue's or a Druid's (Cat Form) combo
-- points. Dyre's Toolkit 2.30.0 draws them (StackCounter.lua there,
-- STACK_COUNTER_VERSION 1); DBR owns the features, their settings, and the
-- Arcane Blast notes. Both are on until you turn them off.
--
-- Arcane Blast (Forever only; Classic Era has no such spell, so no rows):
--   - The stacks are a harmful aura on you (400573, up to 4, 18 s from the
--     first cast, never refreshed; Dyre's Stack Probe, 2026-12-17, vmem
--     #39293). The game's aura engine shows them in combat; it refuses spell
--     IDs for a harmful aura on you, so the counter matches "HARMFUL|PLAYER"
--     with a longest duration of 18 s, which showed the stacks in client.
--   - The aura's own duration restarts with each stack, so the timer is
--     DBR's: the first Arcane Blast of a round (UNIT_SPELLCAST_SUCCEEDED, by
--     name, any rank) starts 18 s; later casts in the round do not. After a
--     /reload mid-round the timer waits for the next round.
--   - A rising note for each stack (Dyre, 2026-12-17: the aura sound "Chime
--     one plays every time. That won't work."; C_UnitAuras.AddAuraSound has
--     no stack condition). DBR counts its own casts in the timer's round: 1
--     at the first, +1 per cast, at most 4, reset when the round ends. Stack
--     n plays the combo chimes' note set's note n, the most its held "full"
--     note, through Dyre's Sounds' Play with the combo chimes' sax fallback
--     (DBR.PlayComboNote). A cast at 4 stacks plays nothing. After a /reload
--     mid-round the count starts again at the next fresh round.
-- Combo points (Rogue and Druid, both clients): the value feed, from the
--   combo chimes' own reading (DBR.ComboStacks, Procs.lua). Shown in combat
--   or with a hostile target; a Druid only in Cat Form, as the chimes. A
--   secret count goes to the Toolkit as is: it lights the cells through
--   UnitPowerPercent step curves and is never read here. The combo chimes
--   are the sounds.
--
-- Each counter follows its own switch only, never the Reminders switch
-- (DBR.db.enabled): a player who turned Reminders off lost the counter, its
-- notes, and its preview, with its own switch still on (CurseForge,
-- 2026-12-24).
--
-- Events only: no OnUpdate. Nothing secure.

DBR.ARCANE_BLAST_SPELL = 1239696
DBR.ARCANE_BLAST_AURA = 400573
DBR.ARCANE_BLAST_SECONDS = 18
-- The note sets for Arcane Blast's stacks: the combo chimes' own.
DBR.ARCANE_BLAST_NOTE_SETS = {"bell", "bassoon", "sax"}
DBR.DEFAULT_ARCANE_BLAST_NOTES = "bell"

local MIN_TOOLKIT = 1
local COMBO_POWER = 4

-- Dyre's Threat and Combat Tools' swing timer frame.
DBR.SWING_TIMER_FRAME = "DyresCombatToolsSwingTimer"

-- Each counter: key (its db key, widget key, and settings section key),
-- cells, the default target, the classes it is for, and its default place
-- (none: the Toolkit's). The combo point bar starts on the swing timer's top
-- edge when Dyre's Threat and Combat Tools is installed (Dyre, 2026-12-17:
-- "position it right on the top edge of the swing-timer if it's installed"),
-- else at the Toolkit's place; it follows the swing timer until dragged.
DBR.STACK_COUNTERS = {
    arcaneBlastCounter = {key = "arcaneBlastCounter", title = "Arcane Blast counter", cells = 4, target = 2,
        classes = {MAGE = true}, sound = true},
    comboCounter = {key = "comboCounter", title = "Combo point counter", cells = 5, target = 5,
        classes = {ROGUE = true, DRUID = true},
        point = {point = "BOTTOM", relativePoint = "TOP", x = 0, y = 0, relativeTo = DBR.SWING_TIMER_FRAME}},
}
DBR.STACK_COUNTER_ORDER = {"arcaneBlastCounter", "comboCounter"}

local THEMES = {bar = true, arcUp = true, arcDown = true}
local SIDES = {left = true, right = true}

local counters = {}
local state = {round = nil, stacks = 0, combat = false}

local function Toolkit()
    local toolkit = DBR.toolkit or rawget(_G, "DyresToolkit")
    return type(toolkit) == "table" and toolkit or nil
end

-- Whether Dyre's Toolkit can draw the counters.
function DBR.StackCountersSupported()
    local toolkit = Toolkit()
    return toolkit ~= nil and (tonumber(toolkit.STACK_COUNTER_VERSION) or 0) >= MIN_TOOLKIT
        and type(toolkit.CreateStackCounter) == "function"
end

-- Whether the client has Arcane Blast at all (Forever's spell).
function DBR.ArcaneBlastExists()
    return C_Spell.GetSpellName(DBR.ARCANE_BLAST_SPELL) ~= nil
end

-- Whether this character knows Arcane Blast, by ID or by its spellbook name.
function DBR.ArcaneBlastKnown()
    return DBR.ChimeKnown({spell = DBR.ARCANE_BLAST_SPELL})
end

-- Whether a counter is for your class (and, for Arcane Blast, your client).
function DBR.StackCounterApplies(key)
    local spec = DBR.STACK_COUNTERS[key]
    if not spec or not spec.classes[DBR.classFile or ""] then
        return false
    end
    return key ~= "arcaneBlastCounter" or DBR.ArcaneBlastExists()
end

-- Whether a counter can be used now: the Toolkit draws it and, for Arcane
-- Blast, you know the spell. Its rows are greyed otherwise.
function DBR.StackCounterUsable(key)
    if not DBR.StackCountersSupported() then
        return false
    end
    return key ~= "arcaneBlastCounter" or DBR.ArcaneBlastKnown()
end

local function Whole(value, low, high, default)
    if type(value) ~= "number" or value ~= value then
        return default
    end
    return math.max(low, math.min(high, math.floor(value + 0.5)))
end

local function SanitizeOne(saved, spec, sanitizePosition)
    saved = type(saved) == "table" and saved or {}
    local toolkit = Toolkit()
    local result
    if toolkit and type(toolkit.SanitizeStackCounter) == "function" then
        result = toolkit.SanitizeStackCounter(saved, spec.cells, spec.target)
    else
        result = {theme = THEMES[saved.theme] and saved.theme or "bar",
            side = SIDES[saved.side] and saved.side or "left",
            target = Whole(saved.target, 1, spec.cells, spec.target)}
    end
    -- The toolkit clamps the sizes when it makes the widget.
    -- On unless turned off (Dyre, 2026-12-18: "Both on by default").
    local repaired = {enabled = saved.enabled ~= false, theme = result.theme, side = result.side,
        target = result.target, position = sanitizePosition(saved.position), scale = saved.scale,
        opacity = saved.opacity}
    if spec.sound then
        repaired.sound = saved.sound ~= false
        -- soundKey (the aura sound's file, before the notes) is dropped.
        local set = saved.noteSet
        local known = type(set) == "string" and DBR.COMBO_SETS[set]
        repaired.noteSet = known and known.full and set or DBR.DEFAULT_ARCANE_BLAST_NOTES
    end
    return repaired
end

-- Repairs both counters' saved settings in db.
function DBR.SanitizeStackCounters(db, sanitizePosition)
    -- 1.24.0 started both counters off and saved that at the first login.
    -- Turn them on once, so the new default reaches those characters too.
    if db.stackCountersOn ~= true then
        for _, key in ipairs(DBR.STACK_COUNTER_ORDER) do
            if type(db[key]) == "table" then
                db[key].enabled = nil
            end
        end
        db.stackCountersOn = true
    end
    for _, key in ipairs(DBR.STACK_COUNTER_ORDER) do
        db[key] = SanitizeOne(db[key], DBR.STACK_COUNTERS[key], sanitizePosition)
    end
end

-- Arcane Blast's notes ----------------------------------------------------------

-- The note for stack n of most: the set's note n, its held note at the most.
function DBR.ArcaneBlastNote(stack, most, noteSet)
    local set = DBR.COMBO_SETS[noteSet] or DBR.COMBO_SETS[DBR.DEFAULT_ARCANE_BLAST_NOTES]
    if stack >= most then
        return set.full
    end
    return set.notes[math.min(stack, #set.notes)]
end

-- The settings preview of a note set: its held note; never in combat.
function DBR.PreviewArcaneBlastNotes()
    if not InCombatLockdown() then
        DBR.PlayComboNote(DBR.ArcaneBlastNote(1, 1, DBR.db.arcaneBlastCounter.noteSet), "Arcane Blast")
    end
end

-- The counters -----------------------------------------------------------------

-- Combo points: shown in combat or with a hostile target; a Druid only in
-- Cat Form. A secret answer counts as no.
local function ComboActive()
    if not DBR.ComboCounts() then
        return false
    end
    if state.combat then
        return true
    end
    if type(UnitCanAttack) ~= "function" or type(UnitExists) ~= "function" then
        return false
    end
    local exists = UnitExists("target")
    if DBR.IsSecret(exists) or exists ~= true then
        return false
    end
    local hostile = UnitCanAttack("player", "target")
    return not DBR.IsSecret(hostile) and hostile == true
end

local function UpdateCombo()
    local counter = counters.comboCounter
    if not counter then
        return
    end
    local active = DBR.db.comboCounter.enabled and ComboActive()
    counter.SetActive(active)
    if active then
        local count = DBR.ComboStacks()
        counter.SetValue(count ~= nil and count or 0)
    end
end

-- The first Arcane Blast of a round starts the 18 s timer and the count;
-- each cast in the round adds a stack, up to the most, with its note.
local function ArcaneBlastCast(spellID)
    local counter = counters.arcaneBlastCounter
    if not counter or DBR.IsSecret(spellID) or type(spellID) ~= "number" then
        return
    end
    local name = C_Spell.GetSpellName(spellID)
    local wanted = C_Spell.GetSpellName(DBR.ARCANE_BLAST_SPELL)
    if DBR.IsSecret(name) or type(name) ~= "string" or name ~= wanted then
        return
    end
    local now = GetTime()
    local most = DBR.STACK_COUNTERS.arcaneBlastCounter.cells
    if state.round and now < state.round then
        if state.stacks >= most then
            return
        end
        state.stacks = state.stacks + 1
    else
        state.round, state.stacks = now + DBR.ARCANE_BLAST_SECONDS, 1
        counter.StartTimer(DBR.ARCANE_BLAST_SECONDS, now)
    end
    local saved = DBR.db.arcaneBlastCounter
    if saved.enabled and saved.sound then
        DBR.PlayComboNote(DBR.ArcaneBlastNote(state.stacks, most, saved.noteSet), tostring(state.stacks))
    end
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, _, _, spellID)
    if event == "PLAYER_REGEN_DISABLED" then
        state.combat = true
    elseif event == "PLAYER_REGEN_ENABLED" then
        state.combat = false
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        ArcaneBlastCast(spellID)
        return
    end
    UpdateCombo()
end)

-- One counter's saved table: the one its widget holds. A profile copy can
-- put a new table in db; its values go into the widget's table.
local function Store(key)
    local counter = counters[key]
    local saved = DBR.db[key]
    if counter and counter.store ~= saved then
        for field in pairs(counter.store) do
            counter.store[field] = nil
        end
        for field, value in pairs(saved) do
            counter.store[field] = value
        end
        DBR.db[key] = counter.store
    end
    return DBR.db[key]
end

-- A counter on or off (Toolkit 2.30.0's SetEnabled: off hides it and frees
-- its lane in the arc ring), from settings only, never from a fight's
-- events. Its own widget shows only for an enabled bar: an arc theme draws in
-- the arc ring, which has the place and size.
local function ApplyEnabled(key)
    local counter = counters[key]
    local saved = DBR.db[key]
    local on = saved.enabled
    if type(counter.SetEnabled) == "function" then
        counter.SetEnabled(on)
    end
    counter.widget:SetShown(on and saved.theme == "bar")
end

-- After a settings change or a profile copy: shown or hidden, new frames
-- (the aura feed's wait out combat).
function DBR.RefreshStackCounters()
    for _, key in ipairs(DBR.STACK_COUNTER_ORDER) do
        local counter = counters[key]
        if counter then
            Store(key)
            counter.Rebuild()
            ApplyEnabled(key)
        end
    end
    UpdateCombo()
end

local function Create(key)
    local spec = DBR.STACK_COUNTERS[key]
    local feed = {}
    if key == "arcaneBlastCounter" then
        feed.aura = {filter = "HARMFUL|PLAYER", candidateFilters = {maxDuration = DBR.ARCANE_BLAST_SECONDS},
            unit = "player"}
    else
        local power = type(Enum) == "table" and Enum.PowerType and Enum.PowerType.ComboPoints or COMBO_POWER
        feed.power = {unit = "player", powerType = power}
    end
    local counter, missing = Toolkit().CreateStackCounter({addon = addonName, key = key, title = spec.title,
        store = DBR.db[key], cells = spec.cells, aura = feed.aura, power = feed.power, point = spec.point})
    if not counter then
        state.missing = state.missing or {}
        state.missing[key] = tostring(missing)
        return
    end
    counters[key] = counter
    ApplyEnabled(key)
end

function DBR.InitializeStackCounters()
    if not DBR.StackCountersSupported() then
        return
    end
    local any = false
    for _, key in ipairs(DBR.STACK_COUNTER_ORDER) do
        if DBR.StackCounterApplies(key) then
            Create(key)
            any = any or counters[key] ~= nil
        end
    end
    if not any then
        return
    end
    for _, event in ipairs({"PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED"}) do
        events:RegisterEvent(event)
    end
    -- A /reload in a fight.
    state.combat = InCombatLockdown() == true
    if counters.arcaneBlastCounter then
        events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    end
    if counters.comboCounter then
        events:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
        events:RegisterUnitEvent("UNIT_POWER_FREQUENT", "player")
        events:RegisterUnitEvent("UNIT_MAXPOWER", "player")
        for _, event in ipairs({"PLAYER_TARGET_CHANGED", "UPDATE_SHAPESHIFT_FORM", "PLAYER_ENTERING_WORLD"}) do
            events:RegisterEvent(event)
        end
        local valid = rawget(_G, "C_EventUtils")
        if type(valid) == "table" and type(valid.IsEventValid) == "function"
                and valid.IsEventValid("COMBO_TARGET_CHANGED") == true then
            events:RegisterEvent("COMBO_TARGET_CHANGED")
        end
        UpdateCombo()
    end
end

-- A counter's widget, for the settings page; nil without one.
function DBR.StackCounterWidget(key)
    return counters[key] and counters[key].widget or nil
end

-- /dbr debug: never a count itself.
function DBR.ReportStackCountersDebug()
    for _, key in ipairs(DBR.STACK_COUNTER_ORDER) do
        if DBR.StackCounterApplies(key) then
            local saved = DBR.db[key]
            local counter = counters[key]
            DBR.Report(string.format("debug counter %s supported=%s usable=%s on=%s target=%d theme=%s side=%s made=%s "
                .. "kind=%s missing=%s", key, tostring(DBR.StackCountersSupported()),
                tostring(DBR.StackCounterUsable(key)), tostring(saved.enabled), saved.target, tostring(saved.theme),
                tostring(saved.side), tostring(counter ~= nil), tostring(counter and counter.Kind() or "none"),
                tostring(state.missing and state.missing[key] or "none")))
        end
    end
    if DBR.StackCounterApplies("arcaneBlastCounter") then
        DBR.Report(string.format("debug counter arcaneBlastCounter sound=%s noteSet=%s stacks=%d roundLeft=%s",
            tostring(DBR.db.arcaneBlastCounter.sound), tostring(DBR.db.arcaneBlastCounter.noteSet), state.stacks,
            state.round and string.format("%.1f", math.max(0, state.round - GetTime())) or "none"))
    end
    if counters.comboCounter then
        DBR.Report(string.format("debug counter comboCounter combat=%s active=%s", tostring(state.combat),
            tostring(ComboActive())))
    end
end
