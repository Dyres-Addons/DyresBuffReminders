local _, DBR = ...

local USAGE = "Use /dbr (settings: Reminders, Consumables, Chimes, Procs, Cast Chimes, Combo Point Chimes), /dbr unlock, "
    .. "/dbr lock, /dbr reset, /dbr show <proc>, /dbr debug, /dbr probe on|off, or /dbr sprobe [watch]."
local UNAVAILABLE = "Dyre's Buff Reminders is unavailable. Check the DBR login message."

-- Each command is one word, or "probe on", "probe off", and "sprobe watch"; "" opens the settings. Handlers live in Core and
-- Options. Diagnostics also run when DBR is unavailable, to help explain why.
local COMMANDS = {
    [""] = {handler = "OpenSettings"},
    options = {handler = "OpenSettings"},
    unlock = {handler = "Unlock"},
    lock = {handler = "Lock"},
    reset = {handler = "ResetPositions"},
    debug = {handler = "ReportDebug", always = true},
    ["probe on"] = {handler = "ProbeOn"},
    ["probe off"] = {handler = "ProbeOff"},
    -- The stack probe (Probe.lua): a report, and a watch that toggles.
    sprobe = {handler = "StackProbe", always = true},
    ["sprobe watch"] = {handler = "StackProbeWatch", always = true},
    -- "show <proc>" (Dyre, 2026-12-04, for screenshots): the rest is the proc's name.
    show = {handler = "ShowProc"},
}

function DBR.ParseCommand(message)
    if type(message) ~= "string" then
        return nil, USAGE
    end
    local command = message:match("^%s*(.-)%s*$"):lower():gsub("%s+", " ")
    local name = command == "show" and "" or command:match("^show (.+)$")
    if name then
        return "show", name
    end
    if not COMMANDS[command] then
        return nil, USAGE
    end
    return command
end

function DBR.HandleCommand(message)
    local command, usage = DBR.ParseCommand(message)
    if not command then
        DBR.Report(usage)
        return
    end
    -- For "show", the second value is the proc's name, not the usage line.
    local argument = command == "show" and usage or nil
    local entry = COMMANDS[command]
    if (not DBR.available and not entry.always) or type(DBR[entry.handler]) ~= "function" then
        DBR.Report(UNAVAILABLE)
        return
    end
    DBR[entry.handler](argument)
end
