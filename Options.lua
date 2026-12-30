local addonName, DBR = ...

-- One settings page under Dyre's Toolkit's "Dyre's AddOns", in Blizzard's
-- vertical layout, with proxy settings that read and write
-- DyresBuffRemindersDB directly: the buff reminders, each widget's size and
-- opacity (the toolkit's sliders), then the cooldown chimes (author-approved:
-- Dyre's Cooldown Chimes merged into DBR, with its own switch) and the proc
-- sounds. Only your class's buffs and spells show.
local TITLE = "Dyre's Buff Reminders"
local UNAVAILABLE = "The AddOn settings page is unavailable on this client. Use /dbr unlock, /dbr lock, "
    .. "and /dbr reset."

local REQUIRED_SETTINGS = {
    "RegisterProxySetting", "CreateCheckbox", "CreateSlider", "CreateSliderOptions", "OpenToCategory",
}

local NO_CHIME_SPELLS = "Your class has no chime spells yet."

local category, layout
-- The page being built: its context (Dyre's Toolkit 2.17.0's settings
-- sections) and the setting variable for a name. On a host's page (Mage or
-- Warlock Tools Forever) every variable gets the host's prefix, as Blizzard
-- refuses a variable registered twice; on DBR's own page names stay.
local page
local function Var(name)
    return page and page.variable(name) or name
end

-- Blizzard re-checks a row's greying only when its direct parent's setting
-- changes (Blizzard_SettingControls.lua, SettingsListElementMixin:Init and
-- OnParentSettingValueChanged), so a grandchild stayed bright with Enable off
-- (Dyre, 2026-11-27: "This one only disables some"). Each row's predicate
-- checks its whole chain; and when a switch changes, every row under it that
-- has rows of its own is notified too, so theirs re-check, down the tree.
local parentRows, childRows = {}, {}

local function RowVariable(row)
    local data = type(row.GetData) == "function" and row:GetData() or row.data
    local setting = type(data) == "table" and (data.setting or data.cbSetting) or row.setting
    if type(setting) ~= "table" then
        return nil
    end
    if type(setting.GetVariable) == "function" then
        return setting:GetVariable()
    end
    return setting.variable
end

local function Cascade(row)
    for _, child in ipairs(childRows[row] or {}) do
        if childRows[child] then
            local variable = RowVariable(child)
            if variable and type(Settings.NotifyUpdate) == "function" then
                Settings.NotifyUpdate(variable)
            end
            Cascade(child)
        end
    end
end

local function Register(variable, varType, name, default, getValue, setValue)
    local full = Var(variable)
    return Settings.RegisterProxySetting(category, full, varType, name, default, getValue, function(value)
        setValue(value)
        if parentRows[full] then
            Cascade(parentRows[full])
        end
    end)
end

-- The page's part (Toolkit settings sections 3): "all" (DBR's own page),
-- "master" (only the section's Enable, on a host's top page), or "rest"
-- (all but it, on the host's sub-page: rows under it are greyed while it is
-- off, though it is not on that page).
local function Part()
    return page and page.part or "all"
end

-- A section's Enable: "Enable" under its heading; on a host's top page (part
-- "master") the three sit together, so each names its feature (Toolkit lead,
-- 2026-11-27). Its tooltip is the same one sentence: the host's sub-page sits
-- right under it (Dyre, 2026-11-27: "MTF - fix this one").
local function MasterLabel(name, tooltip)
    if Part() == "master" then
        return name, tooltip
    end
    return "Enable", tooltip
end

-- A section's filter (the host's, as given): nil shows every row of the
-- class; a list of keys (or one key) shows only those.
local function Wanted(filter, key)
    if type(filter) == "string" then
        return filter == key
    end
    if type(filter) ~= "table" then
        return true
    end
    for _, wanted in ipairs(filter) do
        if wanted == key then
            return true
        end
    end
    return false
end

local function Own()
    return not page or page.own ~= false
end

local function Picked(list, filter)
    local picked = {}
    for _, entry in ipairs(list) do
        if Wanted(filter, entry.key) then
            picked[#picked + 1] = entry
        end
    end
    return picked
end

local function HasSettingsAPI()
    if type(Settings) ~= "table" or type(Settings.VarType) ~= "table" then
        return false
    end
    for _, name in ipairs(REQUIRED_SETTINGS) do
        if type(Settings[name]) ~= "function" then
            return false
        end
    end
    return true
end

-- A checkbox for db[group][key] (or db[key] without a group); onChange runs
-- after the value is stored.
local function Flag(variable, name, group, key, default, tooltip, onChange)
    local function Table()
        return group and DBR.db[group] or DBR.db
    end
    local setting = Register(variable, Settings.VarType.Boolean, name, default,
        function() return Table()[key] end,
        function(value)
            Table()[key] = value == true
            onChange()
        end)
    return Settings.CreateCheckbox(category, setting, tooltip)
end

-- Without a parent row, a row re-checks its predicate live when one of the
-- watched settings changes (Toolkit 2.17.0's WatchSettings: Blizzard's
-- AddEvaluateStateCVar, which takes any setting variable); names as given.
local function Watch(row, names)
    local toolkit = DBR.toolkit
    if type(toolkit) ~= "table" or type(toolkit.WatchSettings) ~= "function" then
        return
    end
    local variables = {}
    for _, name in ipairs(names) do
        variables[#variables + 1] = Var(name)
    end
    toolkit.WatchSettings(row, variables)
end

-- predicate checks the whole chain above the row (every switch, the
-- section's Enable included). Without the parent on this page (part "rest",
-- or a size row), the predicate alone greys it. Either way it is re-checked
-- live as watch (a list of setting names) changes: Blizzard re-checks a row
-- only when its direct parent's setting changes (Blizzard_SettingControls.lua,
-- OnParentSettingValueChanged), so a predicate that reads another setting
-- (Side reads Theme) needs the watch too (Dyre, 2026-12-17: "The 'side'
-- doesn't unlock when you pick arc"). SetParentInitializer already adds the
-- predicate as a modify predicate (Blizzard_SettingControls.lua 139-150).
local function Nest(child, parent, predicate, watch)
    if type(child) ~= "table" then
        return
    end
    if parent and type(child.SetParentInitializer) == "function" then
        child:SetParentInitializer(parent, predicate)
        childRows[parent] = childRows[parent] or {}
        table.insert(childRows[parent], child)
        local variable = RowVariable(parent)
        if variable then
            parentRows[variable] = parent
        end
        -- The parent's own switch needs no watch: Blizzard re-checks for it.
        local others = {}
        for _, name in ipairs(watch or {}) do
            if Var(name) ~= variable then
                others[#others + 1] = name
            end
        end
        if #others > 0 then
            Watch(child, others)
        end
    elseif predicate and type(child.AddModifyPredicate) == "function" then
        child:AddModifyPredicate(predicate)
        if watch then
            Watch(child, watch)
        end
    end
end

-- The toolkit's size rows, greyed while modify gives false (Toolkit settings
-- sections 3; ignored before it).
local function WidgetSettings(widget, labels, modify, watch, skip)
    local variables = {}
    for _, name in ipairs(watch) do
        variables[#variables + 1] = Var(name)
    end
    DBR.toolkit.AddWidgetSettings(category, layout, widget, {labels = labels, modify = modify, variable = Var,
        watch = variables, skip = skip})
end

-- The value on the right; a percent slider shows it with "%" (author: "this
-- way, everything looks consistent"), as the toolkit's do. No end labels
-- (found in client: they crowded the next row).
local function SliderOptions(minValue, maxValue, step, percent)
    local options = Settings.CreateSliderOptions(minValue, maxValue, step)
    if type(MinimalSliderWithSteppersMixin) == "table" and type(options.SetLabelFormatter) == "function" then
        local labels = MinimalSliderWithSteppersMixin.Label
        if percent then
            options:SetLabelFormatter(labels.Right, function(value) return string.format("%d%%", value) end)
        else
            options:SetLabelFormatter(labels.Right)
        end
    end
    return options
end

-- A section heading, where the client offers them.
local function Heading(text)
    if type(CreateSettingsListSectionHeaderInitializer) == "function" and type(layout) == "table"
            and type(layout.AddInitializer) == "function" then
        layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(text))
    end
end

-- Blizzard's checkbox-and-dropdown row, with Dyre's Sounds' nested menu in it
-- (SetupCheckboxMenu, from Dyre's Sounds 0.1.2-beta), when both are there.
local function HasCheckboxDropdown(library)
    return type(CreateSettingsCheckboxDropdownInitializer) == "function" and type(layout) == "table"
        and type(layout.AddInitializer) == "function" and type(library.SetupCheckboxMenu) == "function"
end

-- One chime spell under the chimes' switch: its switch and, when Dyre's Sounds
-- is installed, its sound on the same row (author-approved: one row per
-- spell; Blizzard's control greys the sound while the switch is off). With an
-- older Dyre's Sounds or client, the sound sits on its own row under the
-- switch. The settings and their saved keys are the same either way.
-- A spell you have not learned is listed with its rows greyed (Dyre,
-- 2026-11-27); its saved choices stay.
local function GreyUntilKnown(row, chime)
    if type(row) == "table" and type(row.AddModifyPredicate) == "function" then
        row:AddModifyPredicate(function() return DBR.ChimeKnown(chime) end)
    end
    return row
end

local function AddChime(chime, library, chimesSwitch)
    local variable = "DBR_CHIME_" .. chime.key:upper()
    local tooltip = "Play a sound just before " .. chime.label .. " is ready again."
    local setting = Register(variable, Settings.VarType.Boolean, chime.label,
        chime.on,
        function() return DBR.db.chimes.spells[chime.key] end,
        function(value) DBR.db.chimes.spells[chime.key] = value == true end)
    local function ChimesOn() return DBR.db.chimes.enabled end
    if not library or (type(Settings.CreateDropdown) ~= "function" and not HasCheckboxDropdown(library)) then
        Nest(GreyUntilKnown(Settings.CreateCheckbox(category, setting, tooltip), chime), chimesSwitch, ChimesOn,
            {"DBR_CHIMES_ENABLED"})
        return
    end
    local sound = Register(variable .. "_SOUND", Settings.VarType.String, "Sound",
        chime.sound or DBR.DEFAULT_CHIME_SOUND,
        function() return DBR.db.chimes.sounds[chime.key] end,
        function(value)
            local key = library.Resolve(value)
            if key then
                DBR.db.chimes.sounds[chime.key] = key
                DBR.PreviewChime(chime.key)
                DBR.RefreshSpokenText()
            end
        end)
    local soundTooltip = "The sound for " .. chime.label .. "; Text to Speech says what you set under Spoken text."
    if HasCheckboxDropdown(library) then
        local row = CreateSettingsCheckboxDropdownInitializer(setting, chime.label, tooltip, sound,
            library.Choices(), "Sound", soundTooltip)
        layout:AddInitializer(row)
        library.SetupCheckboxMenu(row)
        GreyUntilKnown(row, chime)
        Nest(row, chimesSwitch, ChimesOn, {"DBR_CHIMES_ENABLED"})
        return
    end
    local switch = GreyUntilKnown(Settings.CreateCheckbox(category, setting, tooltip), chime)
    Nest(switch, chimesSwitch, ChimesOn, {"DBR_CHIMES_ENABLED"})
    local dropdown = GreyUntilKnown(Settings.CreateDropdown(category, sound, library.Choices(), soundTooltip), chime)
    library.SetupMenu(dropdown)
    Nest(dropdown, switch, function() return DBR.db.chimes.enabled and DBR.db.chimes.spells[chime.key] end)
end

-- One proc under the procs' switch: its switch and its sound (aura sounds
-- only, the files the game can play for a buff) on one row, or two rows with
-- an older Dyre's Sounds or client. The settings and saved keys are the same.
local function AddProc(proc, library, procsSwitch)
    local variable = "DBR_PROC_" .. proc.key:upper()
    local tooltip = "Play a sound the moment " .. (proc.buff or "") .. " appears on you."
    -- A reactive ability: DBR plays it, so any sound.
    local filter = "aura"
    if proc.reactive then
            tooltip = "Play a sound the moment " .. proc.label .. " becomes usable."
        filter = nil
    end
    -- Another Dyre's AddOn can play it with its proc arcs (Toolkit 2.11.0's
    -- proc engine), also after this page is built: then the row is greyed and
    -- its tooltip names that AddOn; read each time the row draws or shows.
    local plain = tooltip
    local toolkit = DBR.toolkit
    local canYield = not proc.reactive and type(toolkit) == "table" and type(toolkit.PROC_KIND_PREFIX) == "string"
    if canYield then
        tooltip = function()
            local owner = DBR.ProcOwner(proc)
            if owner then
                return plain .. "\n\nGreyed out: " .. DBR.ProcOwnerTitle(owner) .. " plays this sound now."
            end
            return plain
        end
    end
    local function Live(row)
        if canYield and type(row) == "table" and type(row.AddModifyPredicate) == "function" then
            row:AddModifyPredicate(function() return not DBR.ProcOwner(proc) end)
        end
        return row
    end
    local setting = Register(variable, Settings.VarType.Boolean, proc.label, proc.on,
        function() return DBR.db.procs.spells[proc.key] end,
        function(value)
            DBR.db.procs.spells[proc.key] = value == true
            DBR.ApplyProcSounds()
        end)
    local function ProcsOn() return DBR.db.procs.enabled end
    if not library or (type(Settings.CreateDropdown) ~= "function" and not HasCheckboxDropdown(library)) then
        Nest(Live(Settings.CreateCheckbox(category, setting, tooltip)), procsSwitch, ProcsOn, {"DBR_PROCS_ENABLED"})
        return
    end
    local sound = Register(variable .. "_SOUND", Settings.VarType.String, "Sound",
        proc.sound or DBR.DEFAULT_PROC_SOUND,
        function() return DBR.db.procs.sounds[proc.key] end,
        function(value)
            local key = library.Resolve(value)
            if key and (not filter or library.AuraSound(key)) then
                DBR.db.procs.sounds[proc.key] = key
                DBR.ApplyProcSounds()
                DBR.PreviewProc(proc.key)
            end
        end)
    local soundTooltip = "The sound for " .. proc.label .. "."
    if HasCheckboxDropdown(library) then
        local row = CreateSettingsCheckboxDropdownInitializer(setting, proc.label, tooltip, sound,
            library.Choices(filter), "Sound", soundTooltip)
        layout:AddInitializer(row)
        library.SetupCheckboxMenu(row, filter)
        Nest(Live(row), procsSwitch, ProcsOn, {"DBR_PROCS_ENABLED"})
        return
    end
    local switch = Live(Settings.CreateCheckbox(category, setting, tooltip))
    Nest(switch, procsSwitch, ProcsOn, {"DBR_PROCS_ENABLED"})
    local dropdown = Live(Settings.CreateDropdown(category, sound, library.Choices(filter), soundTooltip))
    library.SetupMenu(dropdown, filter)
    Nest(dropdown, switch, function() return DBR.db.procs.enabled and DBR.db.procs.spells[proc.key] end)
end

-- The proc cues (1.13.0, Dyre's Toolkit's proc engine 2): the engine's rows,
-- a "Procs" header and per proc its arc and sound switches and its sound,
-- then the arcs' size; then, with SpellActivationOverlay loaded, the switch
-- to show the arcs beside it (from DSU 1.4; applies after a /reload). While
-- the arcs step aside for it, each arc switch is greyed.
local SAO_ROW = "Show proc arcs with SpellActivationOverlay"
local SAO_TOOLTIP = "You also use SpellActivationOverlay, so only the sounds play; tick this to show the arcs too "
    .. "(after a /reload)."

-- On a host's page the toolkit's rows need Toolkit settings sections 2
-- (AddProcSettings with opts.variable and opts.keys); before it, nothing, so
-- the host keeps its link to this page.
local HOST_PROC_ROWS = 2

-- The engine's master switch (Toolkit 2.17.0's AddProcMasterSetting; Dyre,
-- 2026-11-27: "Add the Procs master switch"): every arc and sound gives way
-- while it is off, each proc's own switches keep their values.
local PROC_MASTER_TOOLTIP = "Shows an arc and plays a chime when a proc makes an important spell or ability ready."

local function ProcKeys(filter)
    return type(filter) == "string" and {filter} or type(filter) == "table" and filter or nil
end

local function AnyProcListed(handle, keys)
    for _, proc in ipairs(handle.List()) do
        if Wanted(keys, proc.key) then
            return true
        end
    end
    return false
end

local function AddProcCuesSection(filter)
    local handle = DBR.ProcCuesHandle()
    local toolkit = DBR.toolkit
    if not handle or type(toolkit.AddProcSettings) ~= "function" then
        return false
    end
    local keys = not Own() and ProcKeys(filter) or nil
    local hasMaster = type(toolkit.AddProcMasterSetting) == "function"
        and (tonumber(toolkit.SETTINGS_SECTIONS_VERSION) or 0) >= 3
    if not Own() and (tonumber(toolkit.SETTINGS_SECTIONS_VERSION) or 0) < HOST_PROC_ROWS then
        return false
    end
    if Part() == "master" then
        -- A top page: the switch alone, named, for a class with these procs.
        if not hasMaster or not AnyProcListed(handle, keys) then
            return false
        end
        local label, text = MasterLabel("Procs", PROC_MASTER_TOOLTIP)
        return toolkit.AddProcMasterSetting(category, layout, handle, {label = label, tooltip = text,
            variable = Var}) ~= nil
    end
    -- The heading on DBR's page; a host names its own section. With the
    -- master, the toolkit draws it under the heading, shown as the heading is.
    local opts = {header = Own() and "Procs" or false, variable = not Own() and Var or nil, keys = keys}
    if Part() == "all" and hasMaster then
        opts.master = {label = "Enable", tooltip = PROC_MASTER_TOOLTIP}
    end
    local rows = DBR.toolkit.AddProcSettings(category, layout, handle, opts)
    if type(rows) ~= "table" then
        return false
    end
    if DBR.ProcArcsSteppedAside() then
        for _, row in pairs(rows) do
            if type(row) == "table" and type(row.arc) == "table" and type(row.arc.AddModifyPredicate) == "function" then
                row.arc:AddModifyPredicate(function() return false end)
            end
        end
    end
    if not DBR.SpellActivationOverlayLoaded() then
        return true
    end
    local setting = Register("DBR_PROCS_WITH_SAO", Settings.VarType.Boolean,
        SAO_ROW, false,
        function() return DBR.db.procsWithSAO end,
        function(value)
            local wanted = value == true
            if wanted ~= DBR.db.procsWithSAO then
                DBR.db.procsWithSAO = wanted
                DBR.Report("Your proc arc choice applies after a /reload.")
            end
        end)
    Settings.CreateCheckbox(category, setting, SAO_TOOLTIP)
    return true
end

-- The proc sounds section, for a class with procs on a client that can play them.
local function AddProcRows(filter)
    if DBR.procEngine then
        return AddProcCuesSection(filter)
    end
    local spells = Picked(DBR.ClassProcs(DBR.classFile), filter)
    if #spells == 0 or not DBR.HasProcSounds() then
        return false
    end
    local library = DBR.SoundLibrary()
    if Own() and Part() == "all" then
        Heading("Procs")
    end
    local tooltip = "Play a sound the moment a proc appears on you, such as Clearcasting."
    if not library then
            tooltip = tooltip .. " Install Dyre's Sounds to hear them."
    end
    local procsSwitch
    if Part() ~= "rest" then
        local label, text = MasterLabel("Procs", tooltip)
        procsSwitch = Flag("DBR_PROCS_ENABLED", label, "procs", "enabled", true, text, DBR.ApplyProcSounds)
        if Part() == "master" then
            return true
        end
    end
    for _, proc in ipairs(spells) do
        AddProc(proc, library, procsSwitch)
    end
    return true
end

-- The Fire Blast arc (ReadyArc.lua), after the proc arcs (Dyre, 2026-12-29,
-- of its first place under Chimes: "it doesn't chime, why is it there?"). The
-- section's Enable turns it off too. Greyed until Fire Blast is learned.
local function AddReadyArc()
    local watch = {"DYRE_DYRESBUFFREMINDERS_PROCS_ENABLED", "DBR_PROCS_ENABLED"}
    local function Usable() return DBR.ReadyArcKnown() and DBR.ProcsOn() end
    local row = Flag("DBR_READY_ARC", "Fire Blast arc", "readyArc", "enabled", true,
        "Show a small arc of flames by your character in combat while Fire Blast is ready.", DBR.RefreshReadyArc)
    Nest(row, nil, Usable, watch)
    if type(Settings.CreateDropdown) ~= "function" or type(Settings.CreateControlTextContainer) ~= "function" then
        return
    end
    local side = Register("DBR_READY_ARC_SIDE", Settings.VarType.String, "Position", DBR.DEFAULT_READY_ARC_SIDE,
        function() return DBR.db.readyArc.side end,
        function(value)
            DBR.db.readyArc.side = value == "top" and "top" or DBR.DEFAULT_READY_ARC_SIDE
            DBR.RefreshReadyArc()
        end)
    local function Choices()
        local container = Settings.CreateControlTextContainer()
        for _, choice in ipairs(DBR.READY_ARC_SIDES) do
            container:Add(choice.key, choice.label)
        end
        return container:GetData()
    end
    Nest(Settings.CreateDropdown(category, side, Choices, "Whether the Fire Blast arc is above or below your character."),
        row, function() return DBR.db.readyArc.enabled and Usable() end, watch)
end

local function AddProcsSection(filter)
    local added = AddProcRows(filter)
    if Part() == "master" or not DBR.HasReadyArc() or not Wanted(filter, DBR.READY_ARC.chime) then
        return added
    end
    if not Own() and (not added or (tonumber(DBR.toolkit.SETTINGS_SECTIONS_VERSION) or 0) < 2) then
        return added
    end
    if not added then
        Heading("Procs")
    end
    AddReadyArc()
    return true
end

-- One cast chime under its section's switch: its switch and its sound on one
-- row, or two with an older Dyre's Sounds or client (as a chime).
local function AddCast(cast, library, castsSwitch)
    local variable = "DBR_CAST_" .. cast.key:upper()
    local tooltip = "Play a sound just after you cast " .. cast.label .. "."
    if cast.form then
            tooltip = "Play a sound just after you shift into " .. cast.label .. "."
    end
    local setting = Register(variable, Settings.VarType.Boolean, cast.label, cast.on,
        function() return DBR.db.casts.spells[cast.key] end,
        function(value) DBR.db.casts.spells[cast.key] = value == true end)
    local function CastsOn() return DBR.db.casts.enabled end
    if not library or (type(Settings.CreateDropdown) ~= "function" and not HasCheckboxDropdown(library)) then
        Nest(Settings.CreateCheckbox(category, setting, tooltip), castsSwitch, CastsOn)
        return
    end
    local sound = Register(variable .. "_SOUND", Settings.VarType.String, "Sound",
        cast.sound or DBR.DEFAULT_CAST_SOUND,
        function() return DBR.db.casts.sounds[cast.key] end,
        function(value)
            local key = library.Resolve(value)
            if key then
                DBR.db.casts.sounds[cast.key] = key
                DBR.PreviewCast(cast.key)
            end
        end)
    local soundTooltip = "The sound for " .. cast.label .. "; Text to Speech says \"" .. (cast.speech or DBR.CAST_SPEECH)
        .. "\"."
    if HasCheckboxDropdown(library) then
        local row = CreateSettingsCheckboxDropdownInitializer(setting, cast.label, tooltip, sound,
            library.Choices(), "Sound", soundTooltip)
        layout:AddInitializer(row)
        library.SetupCheckboxMenu(row)
        Nest(row, castsSwitch, CastsOn)
        return
    end
    local switch = Settings.CreateCheckbox(category, setting, tooltip)
    Nest(switch, castsSwitch, CastsOn)
    local dropdown = Settings.CreateDropdown(category, sound, library.Choices(), soundTooltip)
    library.SetupMenu(dropdown)
    Nest(dropdown, switch, function() return DBR.db.casts.enabled and DBR.db.casts.spells[cast.key] end)
end

-- A combo point sound: its switch and its sound on one row, or two with an
-- older Dyre's Sounds or client (as a chime).
local function AddComboSound(which, label, tooltip, default, comboSwitch)
    local saved = DBR.db.combo
    local soundKey = which .. "Sound"
    local variable = "DBR_COMBO_" .. which:upper()
    local library = DBR.SoundLibrary()
    local setting = Register(variable, Settings.VarType.Boolean, label, true,
        function() return saved[which] end,
        function(value) saved[which] = value == true end)
    local function ComboOn() return saved.enabled end
    if not library or (type(Settings.CreateDropdown) ~= "function" and not HasCheckboxDropdown(library)) then
        Nest(Settings.CreateCheckbox(category, setting, tooltip), comboSwitch, ComboOn)
        return
    end
    local sound = Register(variable .. "_SOUND", Settings.VarType.String, "Sound",
        default, function() return saved[soundKey] end,
        function(value)
            local key = library.Resolve(value)
            if key then
                saved[soundKey] = key
                DBR.PreviewCombo(which)
            end
        end)
    local soundTooltip = "The sound for " .. label .. "."
    if HasCheckboxDropdown(library) then
        local row = CreateSettingsCheckboxDropdownInitializer(setting, label, tooltip, sound, library.Choices(),
            "Sound", soundTooltip)
        layout:AddInitializer(row)
        library.SetupCheckboxMenu(row)
        Nest(row, comboSwitch, ComboOn)
        return
    end
    local switch = Settings.CreateCheckbox(category, setting, tooltip)
    Nest(switch, comboSwitch, ComboOn)
    local dropdown = Settings.CreateDropdown(category, sound, library.Choices(), soundTooltip)
    library.SetupMenu(dropdown)
    Nest(dropdown, switch, function() return saved.enabled and saved[which] end)
end

-- The combo point chimes (author, 1.6.0), for Rogues and Druids: rows inside
-- the Combo point counter's section, where Arcane Blast's counter has its
-- notes (Dyre, 2026-12-29). Their switch is their own: the counter's Enable
-- does not grey them, so the chimes work with the counter off.
local function AddComboRows()
    if not DBR.HasComboChimes() then
        return
    end
    local tooltip = "Play a note for each combo point you earn, and a sound when you spend them."
    if not DBR.SoundLibrary() then
        tooltip = tooltip .. " Install Dyre's Sounds to hear them."
    end
    local comboSwitch = Flag("DBR_COMBO_ENABLED", "Sound for each point", "combo", "enabled", true, tooltip, function() end)
    local function ComboOn() return DBR.db.combo.enabled end
    AddComboSound("full", "Full", "Play a sound when you reach the most combo points.", DBR.COMBO_FULL_SOUND,
        comboSwitch)
    AddComboSound("spend", "Spend", "Play a sound when you spend your combo points.", DBR.COMBO_SPEND_SOUND,
        comboSwitch)
    Nest(Flag("DBR_COMBO_ONLYFULL", "Only when full", "combo", "onlyFull", false, "Play only Full's sound (and "
        .. "Spend's), not a note for each point.", function() end), comboSwitch, ComboOn)
    if type(Settings.CreateDropdown) ~= "function" or type(Settings.CreateControlTextContainer) ~= "function" then
        return
    end
    -- The note set (author, 1.7.0): Full and Spend follow it, unless chosen.
    local setting = Register("DBR_COMBO_NOTESET", Settings.VarType.String, "Note set",
        DBR.COMBO_DEFAULT_SET, function() return DBR.db.combo.noteSet end,
        function(value)
            DBR.SetComboNoteSet(value)
            Settings.NotifyUpdate(Var("DBR_COMBO_FULL_SOUND"))
            Settings.NotifyUpdate(Var("DBR_COMBO_SPEND_SOUND"))
            -- The set's held note, as Arcane Blast's Note set row plays it.
            DBR.PreviewCombo("full")
        end)
    local function Choices()
        local container = Settings.CreateControlTextContainer()
        for _, key in ipairs(DBR.COMBO_SET_ORDER) do
            container:Add(key, DBR.COMBO_SETS[key].label)
        end
        return container:GetData()
    end
    Nest(Settings.CreateDropdown(category, setting, Choices, "The notes played for each combo point."), comboSwitch,
        ComboOn)
end

-- The cast chimes section (author, 1.4.0), for a class with any.
local function AddCastsSection()
    local spells = DBR.ClassCasts(DBR.classFile)
    if #spells == 0 then
        return
    end
    local library = DBR.SoundLibrary()
    Heading("Cast Chimes")
    local tooltip = "Play a sound just after you cast a travel spell, Charge, and others, or shift into a Druid "
        .. "form."
    if not library then
            tooltip = tooltip .. " Install Dyre's Sounds to hear them."
    end
    local castsSwitch = Flag("DBR_CASTS_ENABLED", "Enable", "casts", "enabled", true, tooltip, function() end)
    for _, cast in ipairs(spells) do
        local known = not cast.whenKnown
        for _, id in ipairs(cast.whenKnown and cast.spells or {}) do
            known = known or C_SpellBook.IsSpellKnown(id) == true
        end
        if known then
            AddCast(cast, library, castsSwitch)
        end
    end
end

-- "Spoken text" (FlagsForEveryoneBeFairNow on CurseForge, 2026-12-01; Dyre:
-- "Let's fix both"): what each chime says when its sound is Text to Speech.
-- Blizzard's vertical layout has no text field, so a button on the Chimes
-- section opens this small window: one edit box per chime spell of your class,
-- greyed (never hidden) while that chime's sound is not Text to Speech. Enter
-- or leaving the box keeps an edit, Escape undoes it (as MTF's Announce page).
-- Never opened in combat, and closed when combat starts.
local SPEECH_WIDTH, SPEECH_LABEL, SPEECH_ROW, SPEECH_PAD = 420, 150, 26, 16
local SPEECH_TOOLTIP = "What the voice says when this chime plays."
local PLAY_TOOLTIP = "Plays what the voice will say."
local PLAY_WIDTH = 48
local speechPanel

local function RefreshSpeechPanel()
    for _, row in ipairs(speechPanel.rows) do
        local speaks = DBR.ChimeSpeaks(row.chime)
        row.edit:SetText(DBR.ChimeSpeech(row.chime))
        row.edit:SetCursorPosition(0)
        row.edit:SetEnabled(speaks)
        row.play:SetEnabled(speaks and DBR.CanSpeak())
        local color = speaks and HIGHLIGHT_FONT_COLOR or GRAY_FONT_COLOR
        if color then
            row.label:SetTextColor(color.r, color.g, color.b)
        end
    end
end

local function SpeechPanel()
    if speechPanel then
        return speechPanel
    end
    local frame = CreateFrame("Frame", "DyresBuffRemindersSpokenText", UIParent, "BackdropTemplate")
    frame:SetFrameStrata("DIALOG")
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    frame:SetBackdrop({bgFile = "Interface\Tooltips\UI-Tooltip-Background",
        edgeFile = "Interface\Tooltips\UI-Tooltip-Border", edgeSize = 16,
        insets = {left = 4, right = 4, top = 4, bottom = 4}})
    frame:SetBackdropColor(0, 0, 0, 0.9)
    frame:EnableMouse(true)
    frame:Hide()
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", SPEECH_PAD, -SPEECH_PAD)
    title:SetText("Spoken text")
    local help = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    help:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    help:SetWidth(SPEECH_WIDTH - 2 * SPEECH_PAD)
    help:SetJustifyH("LEFT")
    help:SetText("What each chime says when its sound is Text to Speech. Press Enter to keep an edit, "
        .. "Escape to undo it. Leave it empty to hear the spell's name and \"ready\".")
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)
    frame.rows = {}
    local top = SPEECH_PAD + 58
    for index, chime in ipairs(DBR.ClassChimes(DBR.classFile)) do
        local y = -(top + (index - 1) * SPEECH_ROW)
        local label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        label:SetPoint("TOPLEFT", SPEECH_PAD, y - 4)
        label:SetWidth(SPEECH_LABEL)
        label:SetJustifyH("LEFT")
        label:SetText(chime.label)
        local edit = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
        edit:SetSize(SPEECH_WIDTH - SPEECH_LABEL - 2 * SPEECH_PAD - PLAY_WIDTH - 16, 20)
        edit:SetPoint("TOPLEFT", SPEECH_PAD + SPEECH_LABEL + 8, y)
        edit:SetAutoFocus(false)
        edit:SetMaxBytes(DBR.CHIME_SPEECH_MAX + 1)
        local function Commit(self)
            DBR.SetChimeSpeech(chime, self:GetText())
            self:SetText(DBR.ChimeSpeech(chime))
        end
        edit:SetScript("OnEnterPressed", function(self)
            Commit(self)
            self:ClearFocus()
        end)
        edit:SetScript("OnEditFocusLost", Commit)
        edit:SetScript("OnEscapePressed", function(self)
            self:SetText(DBR.ChimeSpeech(chime))
            self:ClearFocus()
        end)
        edit:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(chime.label, 1, 0.82, 0)
            GameTooltip:AddLine(SPEECH_TOOLTIP, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        edit:SetScript("OnLeave", function() GameTooltip:Hide() end)
        -- Speaks the box's text as it is now, else "<Spell> ready".
        local play = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
        play:SetSize(PLAY_WIDTH, 20)
        play:SetPoint("LEFT", edit, "RIGHT", 8, 0)
        play:SetText("Play")
        play:SetScript("OnClick", function() DBR.PreviewSpeech(chime, edit:GetText()) end)
        play:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(PLAY_TOOLTIP, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        play:SetScript("OnLeave", function() GameTooltip:Hide() end)
        frame.rows[#frame.rows + 1] = {chime = chime, label = label, edit = edit, play = play}
    end
    frame:SetSize(SPEECH_WIDTH, top + #frame.rows * SPEECH_ROW + SPEECH_PAD)
    -- Escape closes it, as Blizzard's own windows.
    if type(UISpecialFrames) == "table" then
        table.insert(UISpecialFrames, frame:GetName())
    end
    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:SetScript("OnEvent", function(self) self:Hide() end)
    frame:SetScript("OnShow", RefreshSpeechPanel)
    speechPanel = frame
    return frame
end

-- A sound chosen while it is open greys or ungreys its row.
function DBR.RefreshSpokenText()
    if speechPanel and speechPanel:IsShown() then
        RefreshSpeechPanel()
    end
end

-- Opens the Spoken text window; out of combat only (no popups in combat).
function DBR.OpenSpokenText()
    if InCombatLockdown() then
        DBR.Report("You can change the spoken text after combat.")
        return
    end
    local frame = SpeechPanel()
    frame:Show()
    RefreshSpeechPanel()
end

-- The cooldown chimes section: its own switch, the lead, then your class's spells.
local function AddChimesSection(filter)
    local spells = Picked(DBR.ClassChimes(DBR.classFile), filter)
    if #spells == 0 and not Own() then
        return false
    end
    local library = DBR.SoundLibrary()
    if Own() and Part() == "all" then
        Heading("Chimes")
    end
    local tooltip = "Play a sound just before your chosen spells are ready again."
    if not library then
            tooltip = tooltip .. " Install Dyre's Sounds to hear them."
    end
    local chimesSwitch
    if Part() ~= "rest" then
        local label, text = MasterLabel("Chimes", tooltip)
        chimesSwitch = Flag("DBR_CHIMES_ENABLED", label, "chimes", "enabled", true, text, function() end)
        if Part() == "master" then
            return true
        end
    end
    local lead = Register("DBR_CHIME_LEAD", Settings.VarType.Number,
        "Chime early (seconds)", DBR.DEFAULT_CHIME_LEAD,
        function() return DBR.db.chimes.lead end,
        function(value) DBR.db.chimes.lead = DBR.SanitizeChimeLead(value) end)
    local leadSlider = Settings.CreateSlider(category, lead,
        SliderOptions(DBR.CHIME_LEAD_MIN, DBR.CHIME_LEAD_MAX, DBR.CHIME_LEAD_STEP),
        "How long before a cooldown ends the chime plays.")
    if type(DBR.toolkit.AddDefaultTick) == "function" then
        DBR.toolkit.AddDefaultTick(leadSlider, {min = DBR.CHIME_LEAD_MIN, max = DBR.CHIME_LEAD_MAX,
            default = DBR.DEFAULT_CHIME_LEAD})
    end
    Nest(leadSlider, chimesSwitch, function() return DBR.db.chimes.enabled end, {"DBR_CHIMES_ENABLED"})
    if library and #DBR.ClassChimes(DBR.classFile) > 0 and type(CreateSettingsButtonInitializer) == "function"
            and type(layout) == "table" and type(layout.AddInitializer) == "function" then
        local spoken = CreateSettingsButtonInitializer("Spoken text", "Edit", DBR.OpenSpokenText,
            "Choose what Text to Speech says for each chime.", true)
        Nest(spoken, nil, function() return DBR.db.chimes.enabled end, {"DBR_CHIMES_ENABLED"})
        if type(DBR.toolkit.GreyButtonLabel) == "function" then
            DBR.toolkit.GreyButtonLabel(spoken)
        end
        layout:AddInitializer(spoken)
    end
    if #spells == 0 and Own() then
        Heading(NO_CHIME_SPELLS)
    end
    for _, chime in ipairs(spells) do
        AddChime(chime, library, chimesSwitch)
    end
    return true
end

-- Each widget's Size and Opacity, then "Reset size" (Dyre's Toolkit's
-- sliders, with a gold mark at the default). Moving them is the toolkit's
-- unlock: /dbr unlock, /dyre unlock, or "Unlock frames" on Dyre's AddOns.
-- One Size and one Opacity for every buff icon (author-approved), then
-- "Reset size": each buff widget keeps its own saved table (toolkit owner:
-- one store per widget), and these set the same value on all of them.
local function AddBuffSizes(widgets)
    local first = widgets[1]
    local function Slider(name, label, tooltip)
        local range = DBR.WIDGET_SIZES[name]
        if range == true then
            range = {min = 10, max = 100, step = 5, default = 100}
        end
        local setting = Register("DBR_BUFF_ICONS_" .. name:upper(),
            Settings.VarType.Number, label, range.default,
            function() return first:GetSetting(name) end,
            function(value)
                for _, widget in ipairs(widgets) do
                    widget:SetSetting(name, value)
                end
            end)
        local options = SliderOptions(range.min, range.max, range.step, true)
        local slider = Settings.CreateSlider(category, setting, options, tooltip)
        if type(DBR.toolkit.AddDefaultTick) == "function" then
            DBR.toolkit.AddDefaultTick(slider, range)
        end
        Nest(slider, nil, function() return DBR.db.enabled end, {"DBR_ENABLED"})
    end
    Slider("scale", "Reminder icons: size", "The size of every reminder icon.")
    Slider("opacity", "Reminder icons: opacity", "How solid every reminder icon is.")
    if type(CreateSettingsButtonInitializer) == "function" and type(layout) == "table"
            and type(layout.AddInitializer) == "function" then
        local reset = CreateSettingsButtonInitializer("Reminder icons", "Reset size", function()
            for _, widget in ipairs(widgets) do
                widget:ResetSize()
            end
            Settings.NotifyUpdate(Var("DBR_BUFF_ICONS_SCALE"))
        end, "Put every reminder icon back to its default size.", true)
        Nest(reset, nil, function() return DBR.db.enabled end, {"DBR_ENABLED"})
        -- A greyed button keeps its gold label on Forever; the toolkit greys it.
        if type(DBR.toolkit.GreyButtonLabel) == "function" then
            DBR.toolkit.GreyButtonLabel(reset)
        end
        layout:AddInitializer(reset)
    end
end

-- At the end of Reminders (author: "the size settings should be in the area
-- of the thing they are resizing"): the reminder icons' Size and Opacity,
-- then the seal timer's.
local function AddReminderSizes()
    local buffs = DBR.BuffWidgets()
    if #buffs > 0 then
        AddBuffSizes(buffs)
    end
    -- The Aspect reminder has its own size (Dyre: "resizable (scale from 50% -
    -- 200%, default 100%)").
    local aspectWidget = DBR.AspectReminderWidget()
    if aspectWidget then
        WidgetSettings(aspectWidget, {scale = "Aspect reminder: size", opacity = "Aspect reminder: opacity"},
            function() return DBR.db.enabled and DBR.db.aspectMode ~= "off" end,
            {"DBR_ENABLED", "DBR_ASPECT_MODE", "DBR_BUFF_ASPECT"})
    end
    local sealWidget = DBR.SealWidget()
    if sealWidget then
        WidgetSettings(sealWidget, {scale = "Seal timer: size", opacity = "Seal timer: opacity"},
            function() return DBR.db.enabled and DBR.db.seal.enabled end, {"DBR_ENABLED", "DBR_SEAL"})
    end
    local warningWidget = _G.DyresBuffRemindersWarning
    if warningWidget and #DBR.ClassWarnings() > 0 then
        WidgetSettings(warningWidget, {scale = "Warning messages: size"}, function() return DBR.db.enabled end,
            {"DBR_ENABLED"})
    end
end

-- The Aspect reminder's mode (Dyre, 1.8.0), in place of its switch:
-- Normal, Speed-Running, or Disabled. Without the dropdown API, a switch
-- (on: Normal).
local ASPECT_MODE_TOOLTIP = "When the Aspect reminder shows: Normal (no aspect up, or Cheetah or Pack in combat), "
    .. "Speed-Running (Cheetah is fine in combat), or Disabled."

local function AddAspectMode(reminder)
    local key = reminder.key
    local function Set(value)
        if not DBR.ASPECT_MODE_LABELS[value] then
            return
        end
        DBR.db.aspectMode = value
        DBR.db.spells[key] = value ~= "off"
        DBR.RefreshReminders()
    end
    if type(Settings.CreateDropdown) ~= "function" or type(Settings.CreateControlTextContainer) ~= "function" then
        local setting = Register("DBR_BUFF_" .. key:upper(), Settings.VarType.Boolean,
            reminder.label, true, function() return DBR.db.aspectMode ~= "off" end,
            function(value) Set(value and "normal" or "off") end)
        return Settings.CreateCheckbox(category, setting, ASPECT_MODE_TOOLTIP)
    end
    local setting = Register("DBR_ASPECT_MODE", Settings.VarType.String,
        reminder.label, "normal", function() return DBR.db.aspectMode end, Set)
    local function Choices()
        local container = Settings.CreateControlTextContainer()
        for _, mode in ipairs(DBR.ASPECT_MODE_ORDER) do
            container:Add(mode, DBR.ASPECT_MODE_LABELS[mode])
        end
        return container:GetData()
    end
    return Settings.CreateDropdown(category, setting, Choices, ASPECT_MODE_TOOLTIP)
end

-- Under the Aspect reminder's mode: its sound when combat starts with a
-- problem (its own switch and choice, Dyre's Sounds) on one row, or two
-- with an older Dyre's Sounds or client, or the switch alone without it.
local function AddCombatAspect(combat)
    local function CombatOn()
        return DBR.db.enabled and DBR.db.aspectMode ~= "off"
    end
    local saved = DBR.db.combatAspect
    local label, tooltip = "Sound at combat start", "Play a sound when combat starts with no aspect up, or with "
        .. "Cheetah or Pack up."
    local setting = Register("DBR_COMBAT_ASPECT_SOUND_ON", Settings.VarType.Boolean,
        label, true, function() return saved.soundOn end,
        function(value) saved.soundOn = value == true end)
    local library = DBR.SoundLibrary()
    if not library or (type(Settings.CreateDropdown) ~= "function" and not HasCheckboxDropdown(library)) then
        Nest(Settings.CreateCheckbox(category, setting, tooltip), combat, CombatOn)
        return
    end
    local sound = Register("DBR_COMBAT_ASPECT_SOUND", Settings.VarType.String, "Sound",
        DBR.DEFAULT_CHIME_SOUND, function() return saved.sound end,
        function(value)
            local resolved = library.Resolve(value)
            if resolved then
                saved.sound = resolved
                DBR.PreviewCombatAspect()
            end
        end)
    local soundTooltip = "The sound at combat start; Text to Speech says which aspect is up."
    if HasCheckboxDropdown(library) then
        local row = CreateSettingsCheckboxDropdownInitializer(setting, label, tooltip, sound, library.Choices(),
            "Sound", soundTooltip)
        layout:AddInitializer(row)
        library.SetupCheckboxMenu(row)
        Nest(row, combat, CombatOn)
        return
    end
    local switch = Settings.CreateCheckbox(category, setting, tooltip)
    Nest(switch, combat, CombatOn)
    local dropdown = Settings.CreateDropdown(category, sound, library.Choices(), soundTooltip)
    library.SetupMenu(dropdown)
    Nest(dropdown, switch, function() return CombatOn() and saved.soundOn end)
end

-- The aspect bar (1.8.0), for a Hunter: Enable (on at first), Layout
-- (Toolkit 2.18.0's row, "Horizontal" or "Vertical", as every Dyre's button
-- bar; before it, DBR's own Vertical), then its Size and Opacity. With
-- Toolkit 2.19.0 (BAR_OPACITY_VERSION) the Layout row brings "Opacity out of
-- combat", the same value as the plain Opacity slider, and "Opacity in
-- combat"; the plain slider is then left out, so it shows once.
-- The aspect bar's Show (Dyre, 2026-12-04, from Neoila on CurseForge):
-- "Always" (nil, the default) or "When missing" (hidden while an aspect is
-- up, out of combat). A checkbox where the client has no dropdown.
local ASPECT_BAR_SHOW_TOOLTIP = "Show the bar all the time, or only while no aspect is up; a fight that starts with Cheetah or Pack up shows it too."

local function AddAspectBarShow(saved, master, Enabled)
    local function Set(value)
        saved.show = value == "missing" and "missing" or nil
        DBR.RefreshAspectBar()
    end
    local row
    if type(Settings.CreateDropdown) ~= "function" or type(Settings.CreateControlTextContainer) ~= "function" then
        local setting = Register("DBR_ASPECT_BAR_SHOW", Settings.VarType.Boolean, "Only when no aspect is up",
            false, function() return saved.show == "missing" end,
            function(value) Set(value and "missing" or "always") end)
        row = Settings.CreateCheckbox(category, setting, ASPECT_BAR_SHOW_TOOLTIP)
    else
        local setting = Register("DBR_ASPECT_BAR_SHOW", Settings.VarType.String, "Show", "always",
            function() return saved.show or "always" end, Set)
        local function Choices()
            local container = Settings.CreateControlTextContainer()
            container:Add("always", "Always")
            container:Add("missing", "When missing")
            return container:GetData()
        end
        row = Settings.CreateDropdown(category, setting, Choices, ASPECT_BAR_SHOW_TOOLTIP)
    end
    Nest(row, master, Enabled, {"DBR_ASPECT_BAR"})
end

local ASPECT_BAR_TITLE = "Aspect bar"

local function AddAspectBarSection()
    local widget = DBR.AspectBarWidget()
    -- On a host page only with sections version 2, which maps the size rows'
    -- variables, so none is registered twice.
    if not widget or not Own() and (tonumber(DBR.toolkit.SETTINGS_SECTIONS_VERSION) or 0) < 2 then
        return false
    end
    if Own() then
        Heading(ASPECT_BAR_TITLE)
    end
    local saved = DBR.db.aspectBar
    local watched = {"DBR_ASPECT_BAR"}
    local master
    if Part() ~= "rest" then
        local label, text = MasterLabel(ASPECT_BAR_TITLE,
            "Show a bar with a button for each aspect you know; click one to swap to it.")
        master = Flag("DBR_ASPECT_BAR", label, "aspectBar", "enabled", true, text, DBR.RefreshAspectBar)
        if Part() == "master" then
            return true
        end
    end
    local function Enabled() return saved.enabled end
    local skip
    if DBR.AspectBarUsesToolkitLayout() and type(DBR.toolkit.AddBarLayoutSetting) == "function" then
        local row = DBR.toolkit.AddBarLayoutSetting(category, layout, widget,
            {variable = Var, tooltip = "Lay the aspect buttons out in a row or a column.", modify = Enabled,
                watch = {Var("DBR_ASPECT_BAR")}})
        if master then
            Nest(row, master, Enabled)
        end
        if type(DBR.toolkit.BAR_OPACITY_VERSION) == "number" then
            skip = {"opacity"}
        end
    else
        local vertical = Register("DBR_ASPECT_BAR_VERTICAL", Settings.VarType.Boolean, "Vertical", false,
            function() return saved.orientation == "vertical" end,
            function(value)
                saved.orientation = value and "vertical" or nil
                DBR.RefreshAspectBar()
            end)
        local row = Settings.CreateCheckbox(category, vertical,
            "Stack the buttons top to bottom instead of left to right.")
        Nest(row, master, Enabled, watched)
    end
    AddAspectBarShow(saved, master, Enabled)
    WidgetSettings(widget, {scale = "Aspect bar: size", opacity = "Aspect bar: opacity"},
        function() return saved.enabled end, watched, skip)
    return true
end

-- The demon bar (Dyre, 2026-11-29), for a Warlock: the Pet reminder's
-- buttons. Layout (Toolkit 2.18.0's row; before it, DBR's own Vertical),
-- then its own Size and Opacity, greyed while Reminders or the Pet switch is
-- off (the switch stays under Reminders). With Toolkit 2.19.0 the Layout row
-- brings both opacities, so the plain slider is left out, as for the aspect bar.
local function AddDemonBarSection()
    local widget = DBR.DemonBarWidget()
    if not widget then
        return
    end
    Heading("Demon bar")
    local function On() return DBR.db.enabled and DBR.db.spells.warlockPet == true end
    local watch = {"DBR_ENABLED", "DBR_BUFF_WARLOCKPET"}
    local skip
    if DBR.DemonBarUsesToolkitLayout() and type(DBR.toolkit.AddBarLayoutSetting) == "function" then
        DBR.toolkit.AddBarLayoutSetting(category, layout, widget,
            {variable = Var, tooltip = "Lay the demon buttons out in a row or a column.", modify = On,
                watch = {Var("DBR_ENABLED"), Var("DBR_BUFF_WARLOCKPET")}})
        if type(DBR.toolkit.BAR_OPACITY_VERSION) == "number" then
            skip = {"opacity"}
        end
    else
        local saved = DBR.db.buffs.warlockPet
        local vertical = Register("DBR_DEMON_BAR_VERTICAL", Settings.VarType.Boolean, "Vertical", false,
            function() return saved.orientation == "vertical" end,
            function(value)
                saved.orientation = value and "vertical" or nil
                DBR.RefreshReminders()
            end)
        local row = Settings.CreateCheckbox(category, vertical,
            "Stack the demon buttons top to bottom instead of left to right.")
        Nest(row, nil, On, watch)
    end
    WidgetSettings(widget, {scale = "Demon bar: size", opacity = "Demon bar: opacity"}, On, watch, skip)
end

-- The Drain Life flash (Dyre, 2026-12-06, from ShadowTech87 on CurseForge),
-- for a Warlock: its switch (greyed until you know Drain Life), Health at or
-- above, Only when mana is low and its Mana at or below, then its size. A
-- settings section, so Warlock Tools Forever can show it on its own page; the
-- size rows name their variables through Var, so a host needs settings
-- sections 2 (opts.variable), else the host keeps its link.
local DRAIN_LIFE_TITLE = "Drain Life flash"
local DRAIN_LIFE_TOOLTIP = "Flash the Drain Life icon while you channel it with your health high."

local function PercentSlider(variable, label, key, minimum, maximum, step, default, tooltip)
    local saved = DBR.db.drainLife
    local setting = Register(variable, Settings.VarType.Number, label, default,
        function() return saved[key] end,
        function(value)
            if type(value) ~= "number" then
                return
            end
            saved[key] = math.max(minimum, math.min(maximum, math.floor(value / step + 0.5) * step))
            DBR.RefreshDrainLife()
        end)
    local slider = Settings.CreateSlider(category, setting, SliderOptions(minimum, maximum, step, true), tooltip)
    if type(DBR.toolkit.AddDefaultTick) == "function" then
        DBR.toolkit.AddDefaultTick(slider, {min = minimum, max = maximum, default = default})
    end
    return slider
end

local function AddDrainLifeSection()
    local widget = DBR.DrainLifeWidget()
    if not widget then
        return false
    end
    if not Own() and (tonumber(DBR.toolkit.SETTINGS_SECTIONS_VERSION) or 0) < 2 then
        return false
    end
    local saved = DBR.db.drainLife
    local function On() return saved.enabled and DBR.DrainLifeKnown() end
    local watch = {"DBR_DRAIN_LIFE"}
    if Own() and Part() == "all" then
        Heading(DRAIN_LIFE_TITLE)
    end
    local master
    if Part() ~= "rest" then
        local label, text = MasterLabel(DRAIN_LIFE_TITLE, DRAIN_LIFE_TOOLTIP)
        master = Flag("DBR_DRAIN_LIFE", label, "drainLife", "enabled", true, text, DBR.RefreshDrainLife)
        if type(master) == "table" and type(master.AddModifyPredicate) == "function" then
            master:AddModifyPredicate(DBR.DrainLifeKnown)
        end
        if Part() == "master" then
            return true
        end
    end
    local health = PercentSlider("DBR_DRAIN_LIFE_HEALTH", "Health at or above", "health",
        DBR.DRAIN_LIFE_HEALTH_MIN, DBR.DRAIN_LIFE_HEALTH_MAX, DBR.DRAIN_LIFE_HEALTH_STEP,
        DBR.DEFAULT_DRAIN_LIFE_HEALTH, "The flash shows only while your health is at or above this.")
    Nest(health, master, On, watch)
    local lowMana = Flag("DBR_DRAIN_LIFE_LOW_MANA", "Only when mana is low", "drainLife", "lowMana", false,
        "Flash only while your mana is also low.", DBR.RefreshDrainLife)
    Nest(lowMana, master, On, watch)
    local mana = PercentSlider("DBR_DRAIN_LIFE_MANA", "Mana at or below", "mana",
        DBR.DRAIN_LIFE_MANA_MIN, DBR.DRAIN_LIFE_MANA_MAX, DBR.DRAIN_LIFE_MANA_STEP,
        DBR.DEFAULT_DRAIN_LIFE_MANA, "The flash shows only while your mana is at or below this.")
    Nest(mana, lowMana, function() return On() and saved.lowMana end)
    WidgetSettings(widget, {scale = "Drain Life flash: size", opacity = "Drain Life flash: opacity"}, On, watch)
    return true
end

-- The low mana and low health warnings (Dyre, 2026-12-16; low mana from
-- FreedomIsntFree on CurseForge): its switch, the level, the warning and the
-- sound each with a switch, then its size. Both are off by default. Greyed,
-- never hidden, where it does not apply (low mana for a class without mana);
-- no size rows there, as there is no widget. Where the game hides the value
-- (Forever) the sound is always the game's voice (LowWarnings.lua), so no
-- choice.
local LOW_MANA_TITLE = "Low mana warning"
local LOW_HEALTH_TITLE = "Low health warning"

local function AddLowWarningSection(spec)
    local sections = tonumber(DBR.toolkit.SETTINGS_SECTIONS_VERSION) or 0
    if not Own() and sections < 2 then
        return false
    end
    local saved = DBR.db[spec.key]
    local function On() return saved.enabled and spec.applies() end
    local prefix = spec.prefix
    local watch = {prefix}
    if Own() and Part() == "all" then
        Heading(spec.title)
    end
    local master
    if Part() ~= "rest" then
        local label, text = MasterLabel(spec.title, spec.tooltip)
        master = Flag(prefix, label, spec.key, "enabled", false, text, spec.refresh)
        if type(master) == "table" and type(master.AddModifyPredicate) == "function" then
            master:AddModifyPredicate(spec.applies)
        end
        if Part() == "master" then
            return true
        end
    end
    local level = Register(prefix .. "_LEVEL", Settings.VarType.Number, spec.levelLabel, spec.default,
        function() return saved.level end,
        function(value)
            saved.level = spec.sanitizeLevel(value)
            spec.refresh()
        end)
    local slider = Settings.CreateSlider(category, level, SliderOptions(spec.min, spec.max, spec.step, true),
        spec.levelTooltip)
    if type(DBR.toolkit.AddDefaultTick) == "function" then
        DBR.toolkit.AddDefaultTick(slider, {min = spec.min, max = spec.max, default = spec.default})
    end
    Nest(slider, master, On, watch)
    Nest(Flag(prefix .. "_WARNING", "Show it on screen", spec.key, "warning", true,
        "Show \"" .. spec.text .. "\" on screen while your " .. spec.noun .. " is that low.", spec.refresh),
        master, On, watch)
    local label = "Sound when a fight starts"
    local library = DBR.SoundLibrary()
    if not library or not spec.readable() or not HasCheckboxDropdown(library) then
        Nest(Flag(prefix .. "_SOUND", label, spec.key, "sound", true,
            "Hear \"" .. spec.text .. "\" when a fight starts while your " .. spec.noun .. " is that low.",
            function() end), master, On, watch)
    else
        local switch = Register(prefix .. "_SOUND", Settings.VarType.Boolean, label, true,
            function() return saved.sound end,
            function(value) saved.sound = value == true end)
        local sound = Register(prefix .. "_SOUND_KEY", Settings.VarType.String, "Sound", spec.defaultSound,
            function() return saved.soundKey end,
            function(value)
                local key = library.Resolve(value)
                if key then
                    saved.soundKey = key
                    spec.preview()
                end
            end)
        local row = CreateSettingsCheckboxDropdownInitializer(switch, label,
            "Play a sound when a fight starts while your " .. spec.noun .. " is that low.", sound, library.Choices(),
            "Sound", "The sound to play; Text to Speech says \"" .. spec.text .. "\".")
        layout:AddInitializer(row)
        library.SetupCheckboxMenu(row)
        Nest(row, master, On, watch)
    end
    if spec.widget() then
        WidgetSettings(spec.widget(), {scale = spec.title .. ": size", opacity = spec.title .. ": opacity"}, On, watch)
    end
    return true
end

local function AddLowManaSection()
    return AddLowWarningSection({key = "lowMana", prefix = "DBR_LOW_MANA", title = LOW_MANA_TITLE,
        tooltip = "Warn you while your mana is low, so you can drink before the next fight.",
        text = DBR.LOW_MANA_TEXT, noun = "mana", levelLabel = "Mana at or below",
        levelTooltip = "How low your mana gets before you are warned.",
        min = DBR.LOW_MANA_MIN, max = DBR.LOW_MANA_MAX, step = DBR.LOW_MANA_STEP, default = DBR.DEFAULT_LOW_MANA,
        defaultSound = DBR.DEFAULT_LOW_MANA_SOUND, sanitizeLevel = DBR.SanitizeLowManaLevel,
        applies = DBR.HasMana, readable = DBR.LowManaReadable, refresh = DBR.RefreshLowMana,
        preview = DBR.PreviewLowMana, widget = DBR.LowManaWidget})
end

local function AddLowHealthSection()
    return AddLowWarningSection({key = "lowHealth", prefix = "DBR_LOW_HEALTH", title = LOW_HEALTH_TITLE,
        tooltip = "Warn you while your health is low, so you can heal up before the next fight.",
        text = DBR.LOW_HEALTH_TEXT, noun = "health", levelLabel = "Health at or below",
        levelTooltip = "How low your health gets before you are warned.",
        min = DBR.LOW_HEALTH_MIN, max = DBR.LOW_HEALTH_MAX, step = DBR.LOW_HEALTH_STEP,
        default = DBR.DEFAULT_LOW_HEALTH, defaultSound = DBR.DEFAULT_LOW_HEALTH_SOUND,
        sanitizeLevel = DBR.SanitizeLowHealthLevel, applies = function() return true end,
        readable = DBR.LowHealthReadable, refresh = DBR.RefreshLowHealth, preview = DBR.PreviewLowHealth,
        widget = DBR.LowHealthWidget})
end

-- Consumables (Part B), for a class with any (DBR.CONSUMABLES): Enable, then
-- Ammo and its Warn at (bow, gun, and crossbow classes), then each reagent
-- whose spell you know at login, with its own Warn at.
local function AddReagent(reagent, master)
    local key = reagent.key
    local saved = DBR.db.consumables
    local items = {}
    for _, rank in ipairs(reagent.ranks) do
        items[#items + 1] = rank.name
    end
    local on = Register("DBR_REAGENT_" .. key:upper(), Settings.VarType.Boolean,
        reagent.label .. " reagent", true, function() return saved.reagents[key].on end,
        function(value)
            saved.reagents[key].on = value == true
            DBR.RefreshConsumables()
        end)
    local plain = "Show how many of " .. reagent.label .. "'s reagent you carry (" .. table.concat(items, ", ") .. ")."
    local switch = Settings.CreateCheckbox(category, on, function()
        return DBR.ReagentsFree() and plain .. "\n\nGreyed out: Reagent Economy makes this spell free." or plain
    end)
    -- Greyed, never hidden, while Reagent Economy makes the spell free.
    local function Needed() return saved.enabled and not DBR.ReagentsFree() end
    local range = reagent.warn
    local warn = Register("DBR_REAGENT_WARN_" .. key:upper(), Settings.VarType.Number,
        "Warn at", range.default, function() return saved.reagents[key].warn end,
        function(value)
            saved.reagents[key].warn = DBR.SanitizeReagentWarn(reagent, value)
            DBR.RefreshConsumables()
        end)
    local slider = Settings.CreateSlider(category, warn, SliderOptions(range.min, range.max, range.step),
        "The " .. reagent.label .. " reagent count that turns red and pulses.")
    if type(DBR.toolkit.AddDefaultTick) == "function" then
        DBR.toolkit.AddDefaultTick(slider, range)
    end
    Nest(switch, master, Needed, {"DBR_CONSUMABLES_ENABLED"})
    Nest(slider, switch, function() return Needed() and saved.reagents[key].on end)
end

local CONSUMABLES_TITLE = "Consumables"

local function AddConsumablesSection()
    local list = DBR.ClassConsumables()
    local known = {}
    for _, reagent in ipairs(list and list.reagents or {}) do
        if DBR.ReagentRank(reagent) then
            known[#known + 1] = reagent
        end
    end
    if not list then
        return false
    end
    local saved = DBR.db.consumables
    local watch = {"DBR_CONSUMABLES_ENABLED"}
    local function On() return saved.enabled end
    if Own() then
        Heading(CONSUMABLES_TITLE)
    end
    local master
    if Part() ~= "rest" then
        local label, text = MasterLabel(CONSUMABLES_TITLE, "Show the ammo and reagents you have left, and the food, oil, and stones you're missing.")
        master = Flag("DBR_CONSUMABLES_ENABLED", label, "consumables", "enabled", true, text, DBR.RefreshConsumables)
        if Part() == "master" then
            return true
        end
    end
    -- Food is for every class; oil for one with mana, greyed for the others.
    Nest(Flag("DBR_CONSUMABLE_WELL_FED", "Well Fed", "consumables", "wellFed", false,
        "Show an icon while you have no food buff.", DBR.RefreshConsumables), master, On, watch)
    Nest(Flag("DBR_CONSUMABLE_OIL", "Weapon oil", "consumables", "weaponOil", true,
        "Show an icon while your weapon has no oil and you carry a wizard or mana oil; click it to put one on.", DBR.RefreshConsumables),
        master, function() return saved.enabled and DBR.OilApplies() end, watch)
    Nest(Flag("DBR_CONSUMABLE_STONE", "Weapon stone", "consumables", "weaponStone", true,
        "Show an icon while your weapon has no sharpening stone or weightstone and you carry or can make one; click it to put one on.",
        DBR.RefreshConsumables), master, function() return saved.enabled and DBR.StoneApplies() end, watch)
    local onlyLow = (list.ammo or #known > 0) and Flag("DBR_CONSUMABLES_ONLY_LOW", "Only when low", "consumables", "onlyLow", false,
            "Show an icon only when you are down to its Warn at or fewer.", DBR.RefreshConsumables)
    if onlyLow then
        Nest(onlyLow, master, On, watch)
    end
    local function WarnAt(variable, key, range, sanitize, tooltip, switch, predicate)
        local warn = Register(variable, Settings.VarType.Number, "Warn at", range.default,
            function() return saved[key] end,
            function(value)
                saved[key] = sanitize(value)
                DBR.RefreshConsumables()
            end)
        local slider = Settings.CreateSlider(category, warn, SliderOptions(range.min, range.max, range.step), tooltip)
        if type(DBR.toolkit.AddDefaultTick) == "function" then
            DBR.toolkit.AddDefaultTick(slider, range)
        end
        Nest(slider, switch, predicate)
    end
    if list.ammo then
        local ammoSwitch = Flag("DBR_CONSUMABLE_AMMO", "Ammo", "consumables", "ammo", true,
                    "Show your equipped arrows or bullets and how many are left.", DBR.RefreshConsumables)
        Nest(ammoSwitch, master, On, watch)
        WarnAt("DBR_AMMO_WARN", "ammoWarn", {min = DBR.AMMO_WARN_MIN, max = DBR.AMMO_WARN_MAX,
            step = DBR.AMMO_WARN_STEP, default = DBR.DEFAULT_AMMO_WARN}, DBR.SanitizeAmmoWarn,
            "The ammo count that turns red and pulses.", ammoSwitch, function() return saved.enabled and saved.ammo end)
    end
    for _, reagent in ipairs(known) do
        AddReagent(reagent, master)
    end
    -- Its own Size and Opacity here, where you look for them (author). On a host
    -- page only with sections version 2, which maps their variables.
    if Own() or (tonumber(DBR.toolkit.SETTINGS_SECTIONS_VERSION) or 0) >= 2 then
        WidgetSettings(DBR.ConsumablesWidget(), {scale = "Consumables: size", opacity = "Consumables: opacity"},
            On, watch)
    end
    return true
end

-- A buff's own "remind before it runs out" (Buffs.lua's lead), under its
-- switch, with the toolkit's gold default mark where the toolkit offers it.
local function AddBuffLead(reminder, buffSwitch)
    local key, range = reminder.key, reminder.lead
    local setting = Register("DBR_LEAD_" .. key:upper(), Settings.VarType.Number,
        "Remind before it runs out (sec)", range.default,
        function() return DBR.db.leads[key] end,
        function(value)
            DBR.db.leads[key] = DBR.SanitizeBuffLead(reminder, value)
            DBR.RefreshReminders()
        end)
    local slider = Settings.CreateSlider(category, setting, SliderOptions(range.min, range.max, range.step),
            "Show " .. reminder.label .. "'s icon this many seconds before it runs out.")
    if type(DBR.toolkit.AddDefaultTick) == "function" then
        DBR.toolkit.AddDefaultTick(slider, range)
    end
    Nest(slider, buffSwitch, function() return DBR.db.enabled and DBR.db.spells[key] end)
end

-- The shared "Remind before a buff runs out", in percent of each buff's own
-- length (author), for every buff without its own lead.
local function AddSharedLead(master, Enabled)
    local lead = Register("DBR_LEAD", Settings.VarType.Number,
        "Remind before a buff runs out", DBR.DEFAULT_LEAD,
        function() return DBR.db.leadPercent end,
        function(value)
            DBR.db.leadPercent = DBR.SanitizeLead(value)
            DBR.RefreshReminders()
            DBR.RefreshConsumables()
        end)
    local leadSlider = Settings.CreateSlider(category, lead, SliderOptions(DBR.LEAD_MIN, DBR.LEAD_MAX, 1, true),
            "Warn when this share of a buff's time is left (10% of a 30-minute buff is 3 minutes).")
    if type(DBR.toolkit.AddDefaultTick) == "function" then
        DBR.toolkit.AddDefaultTick(leadSlider, {min = DBR.LEAD_MIN, max = DBR.LEAD_MAX, default = DBR.DEFAULT_LEAD})
    end
    Nest(leadSlider, master, Enabled, {"DBR_ENABLED"})
end

-- "Visibility when not needed" (Dyre, 2026-11-18): one slider for every buff
-- whose "Show only when needed" is on; 0 hides it.
local function AddNotNeededAlpha(master, Enabled)
    local setting = Register("DBR_FAINT", Settings.VarType.Number,
        "Visibility when not needed", DBR.DEFAULT_FAINT, function() return DBR.db.faintPercent end,
        function(value)
            DBR.db.faintPercent = DBR.SanitizeFaint(value)
            DBR.RefreshReminders()
        end)
    local slider = Settings.CreateSlider(category, setting,
        SliderOptions(DBR.FAINT_MIN, DBR.FAINT_MAX, DBR.FAINT_STEP, true),
            "How visible a buff with \"Show only when needed\" is while it is up; 0% hides it.")
    if type(DBR.toolkit.AddDefaultTick) == "function" then
        DBR.toolkit.AddDefaultTick(slider, {min = DBR.FAINT_MIN, max = DBR.FAINT_MAX, default = DBR.DEFAULT_FAINT})
    end
    Nest(slider, master, Enabled, {"DBR_ENABLED"})
end

-- "Missing buff" (Dyre, 2026-11-20): the glow or the red border while a buff
-- is gone; running out stays yellow.
local function AddMissingStyle(master, Enabled)
    local setting = Register("DBR_MISSING_STYLE", Settings.VarType.String,
        "Missing buff", DBR.DEFAULT_MISSING_STYLE, function() return DBR.db.missingStyle end,
        function(value)
            if not DBR.MISSING_STYLE_LABELS[value] then
                return
            end
            DBR.db.missingStyle = value
            DBR.RefreshReminders()
            DBR.RefreshConsumables()
        end)
    local function Choices()
        local container = Settings.CreateControlTextContainer()
        for _, style in ipairs(DBR.MISSING_STYLE_ORDER) do
            container:Add(style, DBR.MISSING_STYLE_LABELS[style])
        end
        return container:GetData()
    end
    local dropdown = Settings.CreateDropdown(category, setting, Choices,
            "How a reminder shows that its buff is gone: Glow or Red border.")
    Nest(dropdown, master, Enabled, {"DBR_ENABLED"})
end

-- A buff switch's tooltip: what it shows, and for a tank buff whom it watches.
local function BuffTooltip(reminder)
    -- One plain sentence (Dyre, 2026-11-27); README has the rest. A
    -- reminder's own (Demonic Sacrifice: Dyre's words) wins.
    if reminder.tooltip then
        return reminder.tooltip
    end
    if reminder.tank then
        return "Show an icon while " .. reminder.label .. " is missing on you, or on your group's tank; click it to "
            .. "cast it."
    end
    return "Show an icon while " .. reminder.label .. " is missing or about to run out; click it to cast it."
end

local function GroupTooltip(reminder)
    local who = reminder.group.mana and "party or raid member who uses mana" or "party or raid member"
    return "Also remind you when a " .. who .. " lacks " .. reminder.label .. "."
end

-- The Soulstone warning's switch and its sound, on one row where the client
-- and Dyre's Sounds allow it; else the sound's switch alone under it.
local function AddSoulstoneWarning(warning, master, Enabled)
    local variable = "DBR_WARN_" .. warning.key:upper()
    local saved = DBR.db.soulstone
    local switch = Flag(variable, warning.label, "warnings", warning.key, true,
        "Warn on screen when your Soulstone on someone has 1 minute left.", DBR.RefreshReminders)
    Nest(switch, master, Enabled, {"DBR_ENABLED"})
    local function On() return Enabled() and DBR.db.warnings[warning.key] end
    local label, text = "Sound", "Play a sound with the Soulstone warning."
    local library = DBR.SoundLibrary()
    if not library or not HasCheckboxDropdown(library) then
        Nest(Flag(variable .. "_SOUND", label, "soulstone", "sound", true, text, function() end), switch, On,
            {"DBR_ENABLED"})
        return
    end
    local on = Register(variable .. "_SOUND", Settings.VarType.Boolean, label, true,
        function() return saved.sound end,
        function(value) saved.sound = value == true end)
    local sound = Register(variable .. "_SOUND_KEY", Settings.VarType.String, "Sound", DBR.DEFAULT_SOULSTONE_SOUND,
        function() return saved.soundKey end,
        function(value)
            local key = library.Resolve(value)
            if key then
                saved.soundKey = key
                DBR.PreviewSoulstone()
            end
        end)
    local row = CreateSettingsCheckboxDropdownInitializer(on, label, text, sound, library.Choices(), "Sound",
        "The sound to play; Text to Speech says \"Soulstone ending\".")
    layout:AddInitializer(row)
    library.SetupCheckboxMenu(row)
    Nest(row, switch, On, {"DBR_ENABLED"})
end

-- One class warning's switch, under `master` (nil without it on the page).
local function AddWarning(warning, master, Enabled)
    if warning.kind == "soulstone" then
        return AddSoulstoneWarning(warning, master, Enabled)
    end
    local text = warning.kind == "fury"
        and "Warn on screen while Righteous Fury is on in a group where you are not the tank."
        or "Warn on screen while your pet's taunt is on autocast in a group where you are not the tank."
    if warning.kind == "petTaunt" then
        local plain = text
        text = function()
            local owner = DBR.PetTauntOwner()
            if not owner then
                return plain
            end
            local title = DBR.PetTauntOwnerTitle(owner)
            local setting, live = DBR.PetTauntOwnerSetting()
            if not setting then
                return plain .. "\n\nGreyed out: " .. title .. " gives this warning now."
            elseif not live then
                return plain .. "\n\nIt won't warn you while Group Warnings is off in " .. title .. "."
            end
            return plain .. "\n\nThis is the same switch as in " .. title .. "."
        end
    end
    local switch
    if warning.kind == "petTaunt" then
        -- While another AddOn gives the warning, the row is that AddOn's
        -- switch. DBR's own value is set too, for when DBR warns again.
        local setting = Register("DBR_WARN_" .. warning.key:upper(), Settings.VarType.Boolean, warning.label, true,
            function()
                local shared = DBR.PetTauntOwnerSetting()
                if shared then
                    return shared:GetValue()
                end
                return DBR.db.warnings[warning.key]
            end,
            function(value)
                DBR.db.warnings[warning.key] = value == true
                local shared = DBR.PetTauntOwnerSetting()
                if shared then
                    shared:SetValue(value == true)
                end
                DBR.RefreshReminders()
            end)
        switch = Settings.CreateCheckbox(category, setting, text)
    else
        switch = Flag("DBR_WARN_" .. warning.key:upper(), warning.label, "warnings", warning.key, true, text,
            DBR.RefreshReminders)
    end
    -- Another AddOn's switch is never greyed by a switch here or there
    -- (Dyre, 2026-12-16: "The only time a setting like that should be
    -- grayed out is if the addon that implements the behavior being
    -- controlled is disabled/removed"); only DBR's own warning follows
    -- DBR's Enable. Checked each time the page draws: an owner can claim it
    -- later.
    local petTaunt = warning.kind == "petTaunt"
    Nest(switch, master, petTaunt and function() return DBR.ToolkitOwnsPetTaunt() or Enabled() end or Enabled,
        {"DBR_ENABLED"})
    if petTaunt and type(switch.AddModifyPredicate) == "function" then
        switch:AddModifyPredicate(function()
            return not DBR.ToolkitOwnsPetTaunt() or DBR.PetTauntOwnerSetting() ~= nil
        end)
    end
end

-- The pet taunt warning's switch alone, for a page without DBR's Reminders. A
-- host also reads from this key that the row in "reminders" works while another
-- AddOn gives the warning, so it does not show that AddOn's switch as well
-- (Dyre, 2026-12-16: one switch per page).
local function AddPetTauntSection()
    -- DBR's own page has it under Reminders; no top switch.
    if Own() or Part() == "master" then
        return false
    end
    for _, warning in ipairs(DBR.ClassWarnings()) do
        if warning.kind == "petTaunt" then
            AddWarning(warning, nil, function() return DBR.db.enabled end)
            return true
        end
    end
    return false
end

-- The buff reminders (section "reminders"): Enable, then each of your
-- class's buffs (a filter lists reminder keys; "seal" and the warnings' keys
-- too), then the shared rows those buffs use. On a host's page with nothing
-- to show, no rows at all.
local function AddRemindersSection(filter)
    local reminders = Picked(DBR.ClassReminders(), filter)
    local seal = DBR.HasSealTimer() and Wanted(filter, "seal")
    local warnings = Picked(DBR.ClassWarnings(), filter)
    if not Own() and #reminders == 0 and not seal and #warnings == 0 then
        return false
    end
    if Own() and Part() == "all" then
        Heading("Reminders")
    end
    local master
    if Part() ~= "rest" then
        local label, text = MasterLabel("Reminders", "Show an icon for each of your buffs while it is missing "
            .. "or about to run out.")
        master = Flag("DBR_ENABLED", label, nil, "enabled", true, text,
            function()
                DBR.RefreshReminders()
                DBR.RefreshSeal()
            end)
        if Part() == "master" then
            return true
        end
    end
    local function Enabled() return DBR.db.enabled end
    for _, reminder in ipairs(reminders) do
        local key = reminder.key
        local buff
        if reminder.combatAspect then
            buff = AddAspectMode(reminder)
        else
            buff = Flag("DBR_BUFF_" .. key:upper(), reminder.label, "spells", key, reminder.on,
                BuffTooltip(reminder), DBR.RefreshReminders)
            -- A talent's reminder (Demonic Sacrifice, Soul Link) is listed
            -- greyed until you learn it; its saved choice stays.
            if (reminder.sacrificeCast or reminder.linkCast or reminder.item) and type(buff) == "table" and type(buff.AddModifyPredicate) == "function" then
                buff:AddModifyPredicate(function() return DBR.ReminderKnown(reminder) end)
            end
        end
        Nest(buff, master, Enabled, {"DBR_ENABLED"})
        if reminder.group then
            local group = Flag("DBR_GROUP_" .. key:upper(), reminder.label .. ": also your group", "groups", key,
                true, GroupTooltip(reminder), DBR.RefreshReminders)
            Nest(group, buff, function() return DBR.db.enabled and DBR.db.spells[key] end)
            local groupName = C_Spell.GetSpellName(reminder.group.spells[1].spell) or "the group version"
            local function GroupOn()
                return DBR.db.enabled and DBR.db.spells[key] and DBR.db.groups[key]
            end
            -- Smart group buff (meitran on CurseForge; Dyre, 2026-12-22: on by
            -- default, greyed until you know the group version).
            local smart = Flag("DBR_GROUP_SMART_" .. key:upper(), "Smart group buff", "smartGroup", key, true,
                "Left-click picks " .. reminder.label .. " or " .. groupName .. " by how many people lack it.",
                DBR.RefreshReminders)
            Nest(smart, group, function() return GroupOn() and DBR.KnowsGroupSpell(reminder) end)
            -- How many must lack it before a click casts the group version (Dyre, 2026-12-18).
            local at = Register("DBR_GROUP_AT_" .. key:upper(), Settings.VarType.Number,
                groupName .. " at", DBR.DEFAULT_GROUP_AT,
                function() return DBR.db.groupAt[key] end,
                function(value)
                    DBR.db.groupAt[key] = DBR.SanitizeGroupAt(value)
                    DBR.RefreshReminders()
                end)
            local atSlider = Settings.CreateSlider(category, at,
                SliderOptions(DBR.GROUP_AT_MIN, DBR.GROUP_AT_MAX, 1),
                "A left-click casts " .. groupName .. " once this many people, you included, lack "
                    .. reminder.label .. ".")
            if type(DBR.toolkit.AddDefaultTick) == "function" then
                DBR.toolkit.AddDefaultTick(atSlider, {min = DBR.GROUP_AT_MIN, max = DBR.GROUP_AT_MAX,
                    default = DBR.DEFAULT_GROUP_AT})
            end
            Nest(atSlider, smart, function()
                return GroupOn() and DBR.KnowsGroupSpell(reminder) and DBR.db.smartGroup[key]
            end, {"DBR_GROUP_" .. key:upper()})
        end
        if reminder.lead then
            AddBuffLead(reminder, buff)
        end
        if DBR.CanShowOnlyWhenNeeded(reminder) then
            local needed = Flag("DBR_NEEDED_" .. key:upper(), "Show only when needed", "needed", key,
                DBR.NeededDefault(reminder),
                "Show " .. reminder.label .. "'s icon in full only while it is missing or about to run out.",
                DBR.RefreshReminders)
            Nest(needed, buff, function() return DBR.db.enabled and DBR.db.spells[key] end)
        end
        if DBR.CanShowOnlyInCombat(reminder) then
            local combatOnly = Flag("DBR_COMBATONLY_" .. key:upper(), "Show only in combat", "combatOnly", key,
                false,
                "Show " .. reminder.label .. " only in combat.",
                DBR.RefreshReminders)
            Nest(combatOnly, buff, function() return DBR.db.enabled and DBR.db.spells[key] end)
        end
        if reminder.tankOnly then
            local always = Flag("DBR_ALWAYS_" .. key:upper(), "Always show " .. reminder.label, "alwaysShow", key,
                false, "Show " .. reminder.label .. " even when you are not tanking.", DBR.RefreshReminders)
            Nest(always, buff, function() return DBR.db.enabled and DBR.db.spells[key] end)
        end
        if reminder.tank then
            -- Only with a tank (odintge on CurseForge; Dyre, 2026-12-23: off by default).
            local withTank = Flag("DBR_WITH_TANK_" .. key:upper(), "Only with a tank", "withTank", key, false,
                "Shows " .. reminder.label .. " only while your group has a tank.", DBR.RefreshReminders)
            Nest(withTank, buff, function() return DBR.db.enabled and DBR.db.spells[key] end)
        end
        if reminder.combatAspect then
            AddCombatAspect(buff)
        end
    end
    if seal then
        local sealSwitch = Flag("DBR_SEAL", "Seal timer", "seal", "enabled", true,
            "Show your seal and its time left; in combat with none up, click it to cast your last seal.",
            DBR.RefreshSeal)
        Nest(sealSwitch, master, Enabled, {"DBR_ENABLED"})
    end
    -- The warnings (on-screen messages), each its own switch.
    for _, warning in ipairs(warnings) do
        AddWarning(warning, master, Enabled)
    end
    -- The shared lead only where a buff uses it (author: a Warrior's Battle
    -- Shout has its own, so a second slider would do nothing); db.leadPercent stays.
    local shared, needed = false, false
    for _, reminder in ipairs(reminders) do
        shared = shared or not reminder.lead
        needed = needed or DBR.CanShowOnlyWhenNeeded(reminder)
    end
    if shared then
        AddSharedLead(master, Enabled)
    end
    if needed or Own() then
        AddNotNeededAlpha(master, Enabled)
    end
    AddMissingStyle(master, Enabled)
    return true
end

-- The stack counters (Dyre, 2026-12-17; StackCounters.lua): the Arcane Blast
-- counter for a Mage on Forever, the combo point counter for a Rogue or a
-- Druid. Enable, Stack target, Theme, Side (arcs only), Arcane Blast's sound,
-- then the size rows. Greyed, never hidden, until Dyre's Toolkit can draw
-- them, and the Arcane Blast rows until you know the spell.
-- The same names as StackCounters.lua's titles; here too, so a mixed install
-- without that file still loads this one.
local ARCANE_BLAST_COUNTER_TITLE = "Arcane Blast counter"
local COMBO_COUNTER_TITLE = "Combo point counter"
local NEEDS_TOOLKIT = "\n\nNeeds a newer Dyre's Toolkit."
local STACK_COUNTER_TOOLTIPS = {
    arcaneBlastCounter = "Show your Arcane Blast stacks as a row of cells: blue under your target, green at it, "
        .. "red above it.",
    comboCounter = "Show your combo points as a row of cells: blue under your target, green at it, red above it.",
}
local FALLBACK_THEMES = {{key = "bar", label = "Bar"}, {key = "arcUp", label = "Arc, fills bottom up"},
    {key = "arcDown", label = "Arc, fills top down"}}
local FALLBACK_SIDES = {{key = "left", label = "Left"}, {key = "right", label = "Right"}}

local function ListChoices(list)
    return function()
        local container = Settings.CreateControlTextContainer()
        for _, entry in ipairs(list) do
            container:Add(entry.key, entry.label)
        end
        return container:GetData()
    end
end

-- A counter's size rows (Toolkit 2.30.0's arc ring; Dyre, 2026-12-17, vmem
-- #39312): its own Size for the bar, greyed for an arc theme, whose size is
-- the arc ring's "Arc size" (shown here too, greyed for the bar); Opacity for
-- both. Own sliders, not AddWidgetSettings, which greys all its rows with one
-- rule; the same variable names it would give, and no Reset row (the default
-- tick is there). Each row watches Enable and Theme.
local function AddCounterSizes(widget, key, title, On, watch)
    local sizes = widget.dyre and widget.dyre.sizes or {}
    local function Bar() return On() and DBR.db[key].theme == "bar" end
    local function Arc() return On() and DBR.db[key].theme ~= "bar" end
    local tooltips = {scale = "Its size as a bar; an arc uses Arc size.", opacity = "How solid it is."}
    local labels = {scale = title .. ": size", opacity = title .. ": opacity"}
    local rules = {scale = Bar, opacity = On}
    for _, name in ipairs({"scale", "opacity"}) do
        local range = sizes[name]
        if range then
            local variable = ("DYRE_" .. addonName .. "_" .. key .. "_" .. name):upper()
            local setting = Register(variable, Settings.VarType.Number, labels[name], range.default,
                function() return widget:GetSetting(name) end,
                function(value) widget:SetSetting(name, value) end)
            local slider = Settings.CreateSlider(category, setting,
                SliderOptions(range.min, range.max, range.step, true), tooltips[name])
            if type(DBR.toolkit.AddDefaultTick) == "function" then
                DBR.toolkit.AddDefaultTick(slider, range)
            end
            Nest(slider, nil, rules[name], watch)
        end
    end
    if type(DBR.toolkit.AddArcRingSettings) == "function" then
        local variables = {}
        for _, name in ipairs(watch) do
            variables[#variables + 1] = Var(name)
        end
        DBR.toolkit.AddArcRingSettings(category, layout, {owner = "DBR_" .. key, variable = Var, modify = Arc,
            watch = variables})
    end
end

local function AddStackCounterSection(key)
    if not DBR.StackCounterApplies(key) then
        return false
    end
    if not Own() and (tonumber(DBR.toolkit.SETTINGS_SECTIONS_VERSION) or 0) < 2 then
        return false
    end
    local spec = DBR.STACK_COUNTERS[key]
    local saved = DBR.db[key]
    local prefix = "DBR_" .. key:upper()
    local function Usable() return DBR.StackCounterUsable(key) end
    local function On() return saved.enabled and Usable() end
    local watch = {prefix}
    if Own() and Part() == "all" then
        Heading(spec.title)
    end
    local master
    if Part() ~= "rest" then
        local tooltip = STACK_COUNTER_TOOLTIPS[key] .. (DBR.StackCountersSupported() and "" or NEEDS_TOOLKIT)
        local label, text = MasterLabel(spec.title, tooltip)
        master = Flag(prefix, label, key, "enabled", true, text, DBR.RefreshStackCounters)
        if type(master) == "table" and type(master.AddModifyPredicate) == "function" then
            master:AddModifyPredicate(Usable)
        end
        if Part() == "master" then
            return true
        end
    end
    local target = Register(prefix .. "_TARGET", Settings.VarType.Number, "Stack target", spec.target,
        function() return saved.target end,
        function(value)
            if type(value) == "number" then
                saved.target = math.max(1, math.min(spec.cells, math.floor(value + 0.5)))
                DBR.RefreshStackCounters()
            end
        end)
    local slider = Settings.CreateSlider(category, target, SliderOptions(1, spec.cells, 1),
        "The count that turns the cells green; past it they turn red.")
    if type(DBR.toolkit.AddDefaultTick) == "function" then
        DBR.toolkit.AddDefaultTick(slider, {min = 1, max = spec.cells, default = spec.target})
    end
    Nest(slider, master, On, watch)
    if type(Settings.CreateDropdown) == "function" and type(Settings.CreateControlTextContainer) == "function" then
        local theme = Register(prefix .. "_THEME", Settings.VarType.String, "Theme", "bar",
            function() return saved.theme end,
            function(value)
                saved.theme = value
                DBR.RefreshStackCounters()
                Settings.NotifyUpdate(Var(prefix .. "_SIDE"))
            end)
        Nest(Settings.CreateDropdown(category, theme, ListChoices(DBR.toolkit.STACK_COUNTER_THEMES or FALLBACK_THEMES),
            "A bar you can snap to other frames, or an arc beside your character."), master, On, watch)
        local side = Register(prefix .. "_SIDE", Settings.VarType.String, "Side", "left",
            function() return saved.side end,
            function(value)
                saved.side = value
                DBR.RefreshStackCounters()
            end)
        local function IsArc() return On() and saved.theme ~= "bar" end
        Nest(Settings.CreateDropdown(category, side, ListChoices(DBR.toolkit.STACK_COUNTER_SIDES or FALLBACK_SIDES),
            "Which side of your character the arc sits on."), master, IsArc, {prefix, prefix .. "_THEME"})
    end
    if spec.sound then
        -- A rising note per stack, from the combo chimes' note sets.
        local sound = Flag(prefix .. "_SOUND", "Sound for each stack", key, "sound", true,
            "Play a rising note each time you gain an Arcane Blast stack.", function() end)
        Nest(sound, master, On, watch)
        if type(Settings.CreateDropdown) == "function" and type(Settings.CreateControlTextContainer) == "function" then
            local notes = Register(prefix .. "_NOTESET", Settings.VarType.String, "Note set",
                DBR.DEFAULT_ARCANE_BLAST_NOTES, function() return saved.noteSet end,
                function(value)
                    if DBR.COMBO_SETS[value] and DBR.COMBO_SETS[value].full then
                        saved.noteSet = value
                        DBR.PreviewArcaneBlastNotes()
                    end
                end)
            local choices = {}
            for _, set in ipairs(DBR.ARCANE_BLAST_NOTE_SETS) do
                choices[#choices + 1] = {key = set, label = DBR.COMBO_SETS[set].label}
            end
            Nest(Settings.CreateDropdown(category, notes, ListChoices(choices), "The notes played for each stack."),
                sound, function() return On() and saved.sound end)
        end
    end
    if key == "comboCounter" and Own() then
        AddComboRows()
    end
    local widget = DBR.StackCounterWidget(key)
    if widget then
        AddCounterSizes(widget, key, spec.title, On, {prefix, prefix .. "_THEME"})
    end
    return true
end

local function AddArcaneBlastCounterSection()
    return AddStackCounterSection("arcaneBlastCounter")
end

local function AddComboCounterSection()
    return AddStackCounterSection("comboCounter")
end

-- The sections other Dyre's AddOns can show on their own page (Dyre's Toolkit
-- 2.17.0; Dyre, 2026-11-26: a class AddOn "should surface every setting in
-- the wrapped addon's settings, and just pass-through the setting"). Each
-- row reads and writes DBR's own settings, so a change on one page is the
-- change on the other. The reminder sizes and the cast and
-- combo chimes stay on DBR's page only; the Drain Life flash brings its own
-- size rows.
local SECTIONS = {
    -- One name per section (Dyre, 2026-11-27: "let's use the same name
    -- consistently everywhere"): DBR's headings, the host's sub-page title
    -- (SettingsSectionTitle), and its top-page switch.
    {key = "reminders", title = "Reminders", build = AddRemindersSection},
    {key = "chimes", title = "Chimes", build = AddChimesSection},
    {key = "procs", title = "Procs", build = AddProcsSection},
    -- For a Warlock (Dyre, 2026-12-06: Warlock Tools Forever shows it).
    {key = "drainLife", title = DRAIN_LIFE_TITLE, build = AddDrainLifeSection},
    -- For a Hunter (Dyre, 2026-12-16: Hunter Tools Forever shows it).
    {key = "consumables", title = CONSUMABLES_TITLE, build = AddConsumablesSection},
    {key = "aspectBar", title = ASPECT_BAR_TITLE, build = AddAspectBarSection},
    {key = "lowMana", title = LOW_MANA_TITLE, build = AddLowManaSection},
    {key = "lowHealth", title = LOW_HEALTH_TITLE, build = AddLowHealthSection},
    -- For a Mage (MTF shows it) and for a Rogue or a Druid (Dyre, 2026-12-17).
    {key = "arcaneBlastCounter", title = ARCANE_BLAST_COUNTER_TITLE, build = AddArcaneBlastCounterSection},
    {key = "comboCounter", title = COMBO_COUNTER_TITLE, build = AddComboCounterSection},
    -- Last: DBR's own page picks its sections by place, and has no use for this.
    {key = "petTaunt", title = "Pet Taunt Warning", build = AddPetTauntSection},
}

-- Builds one section on a page. Every DBR state a row reads exists only
-- after DBR's own login (a host lists DBR in OptionalDeps, so DBR's comes
-- first); before it, or for another class, nothing.
local started = false

local function BuildSection(section, pageCategory, pageLayout, ctx)
    if not started or not HasSettingsAPI() or type(ctx) ~= "table" or type(ctx.variable) ~= "function"
            or (ctx.class ~= nil and ctx.class ~= DBR.classFile) then
        return false
    end
    local before = {category, layout, page}
    category, layout, page = pageCategory, pageLayout, ctx
    local ok, added = pcall(section.build, ctx.filter)
    category, layout, page = before[1], before[2], before[3]
    if not ok then
        error(added, 0)
    end
    return added == true
end

local function OwnContext(key)
    local toolkit = DBR.toolkit
    if type(toolkit) == "table" and type(toolkit.OwnSettingsContext) == "function" then
        return toolkit.OwnSettingsContext(addonName, key)
    end
    return {host = addonName, owner = addonName, key = key, class = DBR.classFile, own = true,
        variable = function(name) return name end}
end

-- At ADDON_LOADED, after the saved settings are repaired: a host builds its
-- page at its own PLAYER_LOGIN. Without Dyre's Toolkit 2.17.0, nothing (the
-- hosts keep their links to this page).
function DBR.RegisterSettingsSections()
    local toolkit = rawget(_G, "DyresToolkit")
    if type(toolkit) ~= "table" or (tonumber(toolkit.SETTINGS_SECTIONS_VERSION) or 0) < 1
            or type(toolkit.RegisterSettingsSection) ~= "function" then
        return false
    end
    for _, section in ipairs(SECTIONS) do
        toolkit.RegisterSettingsSection({addon = addonName, key = section.key, title = section.title,
            build = function(pageCategory, pageLayout, ctx)
                return BuildSection(section, pageCategory, pageLayout, ctx)
            end})
    end
    return true
end

function DBR.InitializeOptions()
    started = true
    if not HasSettingsAPI() then
        return
    end
    category, layout = DBR.toolkit.RegisterSettingsCategory(TITLE)
    if not category then
        return
    end
    local pageCategory, pageLayout = category, layout
    local function Section(index)
        BuildSection(SECTIONS[index], pageCategory, pageLayout, OwnContext(SECTIONS[index].key))
    end
    Section(1)
    AddReminderSizes()
    AddAspectBarSection()
    AddDemonBarSection()
    Section(4)
    Section(7)
    Section(8)
    Section(9)
    Section(10)
    AddConsumablesSection()
    Section(2)
    Section(3)
    AddCastsSection()
end

function DBR.OpenSettings()
    if not category then
        DBR.Report(UNAVAILABLE)
        return
    end
    -- No panels in combat.
    if InCombatLockdown() then
        DBR.Report("The settings open out of combat. Type /dbr again when the fight is over.")
        return
    end
    DBR.toolkit.OpenSettings(category)
end
