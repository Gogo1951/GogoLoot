local ADDON_NAME, ns = ...

-- luacheck: read globals C_AddOns C_EventUtils C_Item C_Map C_QuestLog C_Spell C_Timer C_TooltipInfo
-- luacheck: read globals CreateFrame GetBuildInfo GetCVar GetLocale GetTime LibStub SetCVar WorldFrame

--[[
    Diagnostics-Kit: the Diagnostic Tools panel every Gogo add-on ships, whole:
    the runner, the panel, the Event Log, the Taint Log and every shared report
    (Saved Variables, Other Add-ons, Event Registration, API Endpoints, Options
    Tables, Library Versions, Validate Data, Locale Context, Game Names).

    Copied unchanged from Common-Core's addon-kits/Diagnostics-Kit/ into
    Diagnostics/Diagnostics-Kit.lua, first in the TOC's Diagnostics group, and
    checked byte for byte by CI. Never edit a copy: change Common-Core's and
    sync it.

    The kit knows nothing about the add-on. It reads what every add-on already
    defines under one name (ns.L["ADDON_TITLE"], ns.Version, ns.FLAVOR,
    ns.IS_DISCOVERY, ns.DATA_FOLDER, ns.SAVED_VARIABLES_NAME, ns.EVENT_NAMES,
    ns.L, ns.GetColor, ns.OPTIONS_REGISTRY and, where it exists,
    ns.OPTIONS_ROW_WIDTH), and the add-on's own Diagnostics/Manifests.lua,
    which loads after it and fills these in. Each is read when a report runs or
    the panel draws, never at load, so the manifests can sit anywhere after the
    kit.

      ns.DIAGNOSTIC_REPORTS_OWN     The add-on's own reports, by tab:
                                    { settings = { ... }, code = { ... },
                                    localization = { ... } }. Each report is
                                    { id, title, description, build = fn }
                                    (or start = fn(onFinish) with stop = fn,
                                    for a report that runs over several
                                    frames), plus either note = fn(text) or
                                    count = { tag, none, some } for its status
                                    note, and input = { field, description }
                                    for a report that takes a typed value,
                                    handed to build(value). Settings: the context probes and
                                    Display Context, ahead of Saved Variables
                                    and Other Add-ons. Code: code-health
                                    reports, after Options Tables. Localization:
                                    the Message Length reports, after Game
                                    Names.
      ns.DIAGNOSTIC_API_CHECKS      { { label, fn }, ... }: API Endpoints rows.
                                    fn returns pass, then optionally what it
                                    found, printed after the row.
      ns.DIAGNOSTIC_DATA_SOURCES    Validate Data's manifest; no data, no Data tab.
      ns.DIAGNOSTIC_NAME_LOOKUPS    Game Names' rows.
      ns.DIAGNOSTIC_EVENT_EXCLUDE   { [event] = true }: firehoses never logged.
      ns.DIAGNOSTIC_MESSAGE_EVENTS  { [event] = { id = position,
                                    correlates = fn(id, text, ...) } }: events
                                    classified per firing by an id.
      ns.DIAGNOSTIC_GATED_EVENTS    { [event] = { reason, acts = fn(...) } or
                                    { reason, decode = fn(...) } }: firehoses
                                    whose handler acts on some firings only.
      ns.DIAGNOSTIC_EVENT_EXAMPLES  One sentence after the Event Log's intro.
      ns.DIAGNOSTIC_EVENT_PRIVACY   One sentence: what the log holds that a
                                    player should check before pasting it, in
                                    place of the kit's chat-message warning.
      ns.DIAGNOSTIC_LIVE_TOOLS      { { build = fn(order, ui), reset = fn }, ... }:
                                    the add-on's own boxes on Run Tests.
      ns.DIAGNOSTIC_SAVED_SUMMARIES { [key] = "noun" }: data the add-on fills
                                    in itself. Saved Variables prints a table
                                    under that key, at any depth, as
                                    key = <N noun>.

    Every one is optional but ns.DIAGNOSTIC_REPORTS_OWN.settings, which holds
    at least the add-on's context probe. The kit hands the manifests what a
    report needs through ns: ns.GetDiagnosticClientHeader, ns.DiagnosticsStrings,
    ns.DiagnosticShownText, ns.DiagnosticTooltipLines, ns.IsDiagnosticPlain,
    ns.CountDiagnosticKeys, ns.FormatDiagnosticNumber and ns.DiagnosticsUI.

    Spec: Common-Core/Add-on Guide/References/Diagnostics-Kit.md. Rules:
    Style Guide → DIAGNOSTIC TOOLS.
]]

local AceConfigRegistry = LibStub("AceConfigRegistry-3.0")

--------------------------------------------------------------------------------
-- Runtime State
--------------------------------------------------------------------------------

--[[
    Runtime-only state. NOT a SavedVariable. File-scope init is correct here --
    the "initialize on PLAYER_LOGIN" rule applies only to SavedVariables, which
    don't exist until the client loads them. This is a plain namespace table, so
    it starts false at every login and is never persisted.

    outputs holds each report tab's one output box, status each report's last
    run state, and running the tab whose run is in flight, or nil.
]]
ns.diagnostics = ns.diagnostics
	or {
		enabled = false,
		logging = false,
		log = nil,
		outputs = {},
		status = {},
		running = nil,
	}

--------------------------------------------------------------------------------
-- Strings
--------------------------------------------------------------------------------

--[[
    Diagnostics strings are intentionally NOT localized. They are
    developer-facing troubleshooting text; translating them is wasted effort for
    zero player value. Every string the panel and its shared reports show lives
    here as plain English, never in Locales/. The add-on's own reports carry
    their title and description in their manifest rows. The one exception is
    the add-on's own display name (ns.L["ADDON_TITLE"]), which is the add-on's
    identity, not a diagnostics string. Locales load before Diagnostics, so it
    is there when this runs; rawget skips AceLocale's missing-key handling, and
    the folder name stands in if the key is missing.
]]
local TITLE = type(ns.L) == "table" and rawget(ns.L, "ADDON_TITLE")
if type(TITLE) ~= "string" or TITLE == "" then
	TITLE = ADDON_NAME
end

ns.DiagnosticsStrings = {
	TAB = "Diagnostic Tools",
	WARNING = "These tools help diagnose problems and are meant for developers. They won't change how the add-on works, but their output includes technical details about your client and installed add-ons. Leave this off unless you're troubleshooting with someone.",
	ENABLE = "Enable Diagnostic Tools",
	ENABLE_DESCRIPTION = "Shows the tools below for this session only. Turning it off stops the event log and clears every report.",

	TAB_RUN_TESTS = "Run Tests",
	TAB_SETTINGS = "Settings",
	TAB_CODE = "Code",
	TAB_DATA = "Data",
	TAB_LOCALIZATION = "Localization",
	SECTION_SETTINGS = "Settings & Configuration",
	SECTION_CODE = "Code",
	SECTION_DATA = "Data",
	SECTION_LOCALIZATION = "Localization",

	RUN_TESTS_INTRO = "Live tools for catching a problem as it happens. Turn on what you need, reproduce the problem, then copy what they caught.",
	EVENT_LOG_TITLE = "Event Log",
	EVENT_LOG_INTRO = "Records the events "
		.. TITLE
		.. " listens to, in the order they fired, showing whether an event never fired, or fired and nothing happened.",
	EVENT_LOG_IDLE = "Not capturing.",
	EVENT_LOG_CAPTURING = "Capturing. Reproduce the problem, then press Stop.",
	EVENT_LOG_STOPPED = "Stopped: %s events captured.",
	EVENT_LOG_START = "Start",
	EVENT_LOG_START_DESCRIPTION = "Starts capturing " .. TITLE .. "'s events, replacing anything captured before.",
	EVENT_LOG_STOP = "Stop",
	EVENT_LOG_STOP_DESCRIPTION = "Stops capturing and keeps what was captured, ready to show.",
	EVENT_LOG_SHOW = "Show",
	EVENT_LOG_SHOW_DESCRIPTION = "Prints the captured events in the box below, ready to copy.",
	EVENT_LOG_PRIVACY = "The log includes the text of chat messages it catches, whispers too. Read it through before you paste it anywhere.",
	TAINT_TITLE = "Taint Log",
	TAINT_INTRO = 'Seeing "action blocked" or "interface action failed" errors? Turn this on and the game records the cause to a file. Send the file along with your bug report.',
	TAINT_STATE = "Taint logging is currently set to level %d (0 = off, 2 = verbose).",
	TAINT_ON = "Turn On",
	TAINT_ON_DESCRIPTION = "Sets taint logging to verbose, so the game writes taint to Logs\\taint.log. It stays on until you turn it off; reload your UI to capture taint from login onward.",
	TAINT_OFF = "Turn Off",
	TAINT_OFF_DESCRIPTION = "Turns taint logging off.",
	TAINT_HINT = "Find the file in your World of Warcraft folder under Logs\\taint.log.",
	GAME_TOOLS_TITLE = "In-Game Tools",
	GAME_TOOLS_INTRO = "WoW has some powerful tools built in! Type these into chat.",
	ETRACE_NAME = "Event Trace",
	ETRACE_DESCRIPTION = "Opens a live window listing every event the game fires, as it fires.",
	ETRACE_COMMAND = "/etrace",
	SCRIPT_ERRORS_NAME = "Console Errors",
	SCRIPT_ERRORS_DESCRIPTION = "Has the game pop up Lua errors as they happen. Type it again with 0 to turn it off.",
	SCRIPT_ERRORS_COMMAND = "/console scriptErrors 1",
	TOOLS_TITLE = "External Tools",
	TOOLS_INTRO = "Funkeh made a pair of add-ons that add-on developers rely on. Bug Grabber catches every Lua error with its full stack, and Bug Sack lets you read them and copy them into a bug report. Install both.",
	BUG_GRABBER_NAME = "Bug Grabber",
	BUG_GRABBER_DESCRIPTION = "Catches every Lua error the game throws.",
	BUG_GRABBER_URL = "https://www.curseforge.com/wow/addons/bug-grabber",
	BUG_SACK_NAME = "Bug Sack",
	BUG_SACK_DESCRIPTION = "Lets you browse caught errors and copy them out.",
	BUG_SACK_URL = "https://www.curseforge.com/wow/addons/bugsack",
	LINK_HINT = "Click in a box, press Ctrl+A, then Ctrl+C to copy it.",

	STOP = "Stop",
	STOP_DESCRIPTION = "Stops the run. Reports that finished stay in the box.",
	COPY_HINT = "Click in the box, press Ctrl+A to select it all, then Ctrl+C to copy.",
	OUTPUT_TITLE = "Output",

	SETTINGS_INTRO = "How " .. TITLE .. " is set up on this character, and what else is installed around it.",
	SETTINGS_RUN_ALL = "Run All Settings Reports",
	CODE_INTRO = "Whether every game event, game function and library "
		.. TITLE
		.. " relies on is present on this client.",
	CODE_RUN_ALL = "Run All Code Reports",
	DATA_INTRO = "Checks every id the add-on ships against this client. Paste a result into a spreadsheet and sort by STATUS to find what needs pruning.",
	DATA_RUN_ALL = "Validate All Data Files",
	LOCALIZATION_INTRO = "Playing in a language other than English and a name or prompt reads wrong? These show what your client calls everything "
		.. TITLE
		.. " names.",
	LOCALIZATION_RUN_ALL = "Run All Localization Reports",
	RUN_ALL_DESCRIPTION = "Runs %s, one after another.",

	EVENTS_TITLE = "Event Registration",
	EVENTS_DESCRIPTION = "Checks that every event " .. TITLE .. " listens to exists on this client.",
	EVENTS_ALL_PASS = "all register",
	EVENTS_SOME_FAIL = "%d failed to register",
	API_TITLE = "API Endpoints",
	API_DESCRIPTION = "Checks that every game function " .. TITLE .. " calls exists on this client.",
	OPTIONS_TABLES_TITLE = "Options Tables",
	OPTIONS_TABLES_DESCRIPTION = "Builds every "
		.. TITLE
		.. " options panel and checks it with AceConfig's validator, so a missing or wrongly typed setting shows here instead of stopping the panel from opening.",
	OPTIONS_TABLES_ALL_PASS = "all validate",
	OPTIONS_TABLES_SOME_FAIL = "%d failed to validate",
	VALIDATE_TITLE = "Validate Data: %s",
	VALIDATE_DESCRIPTION = "Checks every id in this data file against this client and exports the results as tab-separated text.",
	VALIDATE_PROGRESS = "%s / %s IDs",
	ADDONS_TITLE = "Other Add-ons",
	ADDONS_DESCRIPTION = "Lists every installed add-on with its version, and whether it is loadable or disabled.",
	SAVED_TITLE = "Saved Variables",
	SAVED_DESCRIPTION = "Prints " .. TITLE .. "'s saved settings and lists as readable text.",
	LIBS_TITLE = "Library Versions",
	LIBS_DESCRIPTION = "Lists the version of every library " .. TITLE .. " loaded.",
	LOCALE_TITLE = "Locale Context",
	LOCALE_DESCRIPTION = "Shows your client's language, its text and audio language settings, and how many of "
		.. TITLE
		.. "'s own strings loaded.",
	NAMES_TITLE = "Game Names",
	NAMES_DESCRIPTION = "Shows the name your client gives every game string " .. TITLE .. " shows or matches.",
	NAMES_ALL_FOUND = "all found",
	NAMES_SOME_NIL = "%d NIL",
	MESSAGES_ALL_FIT = "all fit",
	MESSAGES_SOME_OVER = "%d over",

	STATUS_WAITING = "Waiting",
	STATUS_RUNNING = "Running",
	STATUS_DONE = "Done",
	STATUS_STOPPED = "Stopped",
	PROGRESS_RUNNING = "Running %d of %d: %s",
	PROGRESS_DONE = "Finished %d reports.",
	PROGRESS_DONE_ONE = "Finished 1 report.",
	PROGRESS_STOPPED = "Stopped.",
	REPORT_RUN = "Run",
	REPORT_VALIDATE = "Validate",
	REPORT_ERROR = "ERROR: %s",
	REPORT_ERROR_NOTE = "threw an error, see below",
	REPORT_STOPPED = "(stopped before finishing)",
}

local D = ns.DiagnosticsStrings

--------------------------------------------------------------------------------
-- Shared Helpers
--------------------------------------------------------------------------------

local function GetClientHeader()
	local version, build, _, tocVersion = GetBuildInfo()
	local flavor = (ns.FLAVOR or "?") .. (ns.IS_DISCOVERY and " (Season of Discovery)" or "")
	return string.format(
		"%s %s // Client %s // Build %s // TOC %s // Locale %s // Flavor %s // Data %s",
		TITLE,
		tostring(ns.Version),
		version,
		build,
		tocVersion,
		GetLocale(),
		flavor,
		tostring(ns.DATA_FOLDER)
	)
end

local function CountKeys(value)
	local count = 0
	if type(value) == "table" then
		for _ in pairs(value) do
			count = count + 1
		end
	end
	return count
end

local function FormatNumber(number)
	return (tostring(number):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

--[[
    A secret value (WoW Forever) errors when compared, concatenated or used as
    a table key, so nothing here turns one into text. Clients without secret
    values have no issecretvalue, and every value there is plain.
]]
local IsSecretValue = rawget(_G, "issecretvalue")

local function IsPlain(value)
	return not (IsSecretValue and IsSecretValue(value))
end

-- Line breaks shown as a literal \n, and pipes escaped so links paste as text.
local function ShownText(text)
	local shown = tostring(text):gsub("\r?\n", "\\n")
	shown = shown:gsub("|", "||")
	return shown
end

-- The add-on's options registry name for this panel, read when it repaints.
local function NotifyPanel()
	local registry = ns.OPTIONS_REGISTRY
	if registry and registry.Diagnostics then
		AceConfigRegistry:NotifyChange(registry.Diagnostics)
	end
end

ns.GetDiagnosticClientHeader = GetClientHeader
ns.CountDiagnosticKeys = CountKeys
ns.FormatDiagnosticNumber = FormatNumber
ns.IsDiagnosticPlain = IsPlain
ns.DiagnosticShownText = ShownText

--------------------------------------------------------------------------------
-- Tooltip Lines
--------------------------------------------------------------------------------

--[[
    An item's or spell's tooltip lines, left and right joined by " >> ", color
    codes stripped: through C_TooltipInfo where the client ships its getters,
    else a hidden scan tooltip of the kit's own. Protected, because one id the
    client chokes on must not end a run of a thousand; a throw comes back as
    its message, so the caller can report it.
]]
local TooltipLines
do
	local SCAN_TOOLTIP_NAME = ADDON_NAME .. "DiagnosticsScanTooltip"
	local DATA_GETTERS = type(C_TooltipInfo) == "table"
		and C_TooltipInfo.GetItemByID
		and C_TooltipInfo.GetSpellByID
		and { item = C_TooltipInfo.GetItemByID, spell = C_TooltipInfo.GetSpellByID }
	local scanTooltip

	local function PlainText(text)
		if type(text) ~= "string" or not IsPlain(text) then
			return nil
		end
		return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]*:", ""):gsub("|r", ""))
	end

	local function JoinLine(left, right)
		left = PlainText(left) or ""
		right = PlainText(right)
		if right and right ~= "" then
			return left .. " >> " .. right
		end
		return left
	end

	local function ReadData(kind, id)
		local lines = {}
		local data = DATA_GETTERS[kind](id)
		for _, line in ipairs(data and data.lines or {}) do
			lines[#lines + 1] = JoinLine(line.leftText, line.rightText)
		end
		return lines
	end

	local function ReadScan(kind, id)
		if not scanTooltip then
			scanTooltip = CreateFrame("GameTooltip", SCAN_TOOLTIP_NAME, nil, "GameTooltipTemplate")
		end
		scanTooltip:SetOwner(WorldFrame, "ANCHOR_NONE")
		scanTooltip:ClearLines()
		scanTooltip:SetHyperlink(kind .. ":" .. id)
		local lines = {}
		for index = 1, scanTooltip:NumLines() do
			local left = _G[SCAN_TOOLTIP_NAME .. "TextLeft" .. index]
			local right = _G[SCAN_TOOLTIP_NAME .. "TextRight" .. index]
			lines[#lines + 1] = JoinLine(left and left:GetText(), right and right:IsShown() and right:GetText())
		end
		scanTooltip:Hide()
		return lines
	end

	local Read = DATA_GETTERS and ReadData or ReadScan

	function TooltipLines(kind, id)
		local ok, lines = pcall(Read, kind, id)
		if ok then
			return lines or {}, nil
		end
		return {}, tostring(lines)
	end
end

ns.DiagnosticTooltipLines = TooltipLines

--------------------------------------------------------------------------------
-- Enable Gate
--------------------------------------------------------------------------------

-- Off releases the log, stops any run and any live tool, and clears every report already shown.
function ns:SetDiagnosticsEnabled(value)
	ns.diagnostics.enabled = value and true or false
	if not ns.diagnostics.enabled then
		ns:StopEventLog()
		ns.diagnostics.log = nil
		ns.diagnostics.suppressed = nil
		ns.diagnostics.eventLogReport = nil
		ns:StopDiagnosticRun()
		ns.diagnostics.outputs = {}
		ns.diagnostics.status = {}
		ns.diagnostics.progress = nil
		for _, report in pairs(ns.DIAGNOSTIC_REPORTS or {}) do
			if report.input then
				ns.diagnostics[report.input.field] = nil
			end
		end
		for _, tool in ipairs(ns.DIAGNOSTIC_LIVE_TOOLS or {}) do
			if tool.reset then
				pcall(tool.reset)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Event Log
--------------------------------------------------------------------------------

do
	local EVENT_LOG_SIZE = 500
	local EVENT_LOG_MAX_ARGS = 8
	local EVENT_LOG_MAX_ARG_LENGTH = 255

	-- The counter id a secret message id folds into, since a secret can't key a table.
	local SECRET_ID = 0
	-- The counter id a gated firehose's ignored firings fold into, with the reason as their text.
	local GATED_ID = -1

	--[[
	    Folds one uncorrelated firing into its counter: the first-seen text plus
	    a count. Counters are keyed by event, then id, so one id arriving on two
	    events stays two rows. A secret id counts under SECRET_ID with the text
	    <secret>.
	]]
	local function CountUncorrelated(event, id, text)
		local suppressed = ns.diagnostics.suppressed
		if not suppressed then
			return
		end
		if not IsPlain(id) then
			id, text = SECRET_ID, "<secret>"
		elseif not IsPlain(text) then
			text = "<secret>"
		end
		local counters = suppressed[event]
		if not counters then
			counters = {}
			suppressed[event] = counters
		end
		local entry = counters[id]
		if entry then
			entry.count = entry.count + 1
			return
		end
		local raw = string.sub(tostring(text or ""), 1, EVENT_LOG_MAX_ARG_LENGTH)
		counters[id] = { text = (raw:gsub("|", "||")), count = 1 }
	end

	--[[
	    Per-firing filter, from the add-on's manifests:

	    - ns.DIAGNOSTIC_GATED_EVENTS: a firehose whose handler acts on some
	      firings only. acts(...) true logs the firing as it came; decode(...)
	      returns the decoded arguments to log ({ n = count, ... }) or nil. Every
	      other firing counts under its reason.
	    - ns.DIAGNOSTIC_MESSAGE_EVENTS: an event carrying an id at position id.
	      A firing correlates(id, text, ...) accepts logs in full; any other
	      folds into its id's counter, so firehose traffic can't evict the
	      entries the log exists to carry. A secret id counts too. A plain firing
	      carrying no numeric id there is unclassifiable, and unclassifiable is
	      signal: it logs verbatim. The counter's text is the argument after the
	      id, or blank when none follows.

	    Each test is the exact one the live handler makes, so the log never lies
	    about what fired. Returns true when the firing must not reach the buffer
	    as it came.
	]]
	function ns:SuppressUncorrelatedMessage(event, ...)
		local gated = ns.DIAGNOSTIC_GATED_EVENTS and ns.DIAGNOSTIC_GATED_EVENTS[event]
		if gated and gated.decode then
			local ok, decoded = pcall(gated.decode, ...)
			if ok and decoded then
				ns:LogEventNow(event, unpack(decoded, 1, decoded.n or #decoded))
			else
				CountUncorrelated(event, GATED_ID, ok and gated.reason or tostring(decoded))
			end
			return true
		end
		if gated then
			local ok, acts = pcall(gated.acts, ...)
			if ok and acts then
				return false
			end
			CountUncorrelated(event, GATED_ID, ok and gated.reason or tostring(acts))
			return true
		end
		local filter = ns.DIAGNOSTIC_MESSAGE_EVENTS and ns.DIAGNOSTIC_MESSAGE_EVENTS[event]
		if not filter then
			return false
		end
		local position = filter.id or 1
		local messageID = select(position, ...)
		local text
		if select("#", ...) > position then
			text = select(position + 1, ...)
		end
		if IsPlain(messageID) then
			if type(messageID) ~= "number" then
				return false
			end
			if filter.correlates then
				local ok, correlated = pcall(filter.correlates, messageID, text, ...)
				if ok and correlated then
					return false
				end
			end
		end
		CountUncorrelated(event, messageID, text)
		return true
	end

	function ns:StartEventLog()
		ns.diagnostics.log = {}
		ns.diagnostics.suppressed = {}
		ns.diagnostics.logging = true
	end

	function ns:StopEventLog()
		ns.diagnostics.logging = false
	end

	--[[
	    One entry in the buffer, for ns:LogEvent and ns:LogEventNow below.
	    Snapshots arguments to strings immediately -- never retain references,
	    since some events carry frames or tables that would leak memory or go
	    stale. Caps the arg count and per-argument byte length so a single entry
	    can't run away. A secret argument (WoW Forever) can't be turned into
	    text, so it records as <secret>.

	    Pipes are escaped (| -> ||) AFTER the length cut so each argument shows
	    verbatim in the report editbox instead of rendering as a clickable item
	    swatch. Escaping last also means the cut can never leave a dangling pipe
	    that would eat the following ", " separator.
	]]
	local function AppendEntry(event, ...)
		local log = ns.diagnostics.log
		if not log then
			return
		end
		local parts = {}
		for index = 1, select("#", ...) do
			if index > EVENT_LOG_MAX_ARGS then
				break
			end
			local value = select(index, ...)
			if IsPlain(value) then
				local raw = string.sub(tostring(value), 1, EVENT_LOG_MAX_ARG_LENGTH)
				parts[index] = (raw:gsub("|", "||"))
			else
				parts[index] = "<secret>"
			end
		end
		log[#log + 1] = string.format("%.3f %s(%s)", GetTime(), event, table.concat(parts, ", "))
		if #log > EVENT_LOG_SIZE then
			table.remove(log, 1)
		end
	end

	--[[
	    Called by Core's central dispatcher for every event while logging is
	    active. ns.DIAGNOSTIC_EVENT_EXCLUDE holds only firehoses the add-on
	    registers, and is normally empty: the log never sees an event the add-on
	    didn't register.
	]]
	function ns:LogEvent(event, ...)
		if ns.DIAGNOSTIC_EVENT_EXCLUDE and ns.DIAGNOSTIC_EVENT_EXCLUDE[event] then
			return
		end
		if ns:SuppressUncorrelatedMessage(event, ...) then
			return
		end
		AppendEntry(event, ...)
	end

	--[[
	    The way back in for an excluded firehose that is sometimes signal: the
	    handler that decides a firing mattered calls this with the event and its
	    arguments, and it is recorded as the dispatcher would have, past the
	    exclude list. Feature code calls it, so it carries the dispatcher's own
	    single boolean check before any work.
	]]
	function ns:LogEventNow(event, ...)
		if not ns.diagnostics.logging then
			return
		end
		AppendEntry(event, ...)
	end

	--[[
	    Renders the suppressed-traffic counters as one compact block, biggest
	    offender first. This is also how a tester discovers a message id the
	    add-on should be correlating but isn't.
	]]
	local function AppendSuppressedSummary(lines)
		local suppressed = ns.diagnostics.suppressed
		if not suppressed then
			return
		end
		local rows = {}
		for event, counters in pairs(suppressed) do
			for id, entry in pairs(counters) do
				rows[#rows + 1] = { event = event, id = id, entry = entry }
			end
		end
		if #rows == 0 then
			return
		end
		table.sort(rows, function(a, b)
			if a.entry.count ~= b.entry.count then
				return a.entry.count > b.entry.count
			end
			if a.event ~= b.event then
				return a.event < b.event
			end
			return a.id < b.id
		end)
		lines[#lines + 1] = ""
		lines[#lines + 1] = "Suppressed uncorrelated traffic:"
		for _, row in ipairs(rows) do
			if row.id == SECRET_ID then
				lines[#lines + 1] = string.format("%s(<secret>) x%d", row.event, row.entry.count)
			elseif row.id == GATED_ID then
				lines[#lines + 1] = string.format("%s(%s) x%d", row.event, row.entry.text, row.entry.count)
			else
				lines[#lines + 1] = string.format("%s(%d, %s) x%d", row.event, row.id, row.entry.text, row.entry.count)
			end
		end
	end

	function ns:BuildEventLogReport()
		local lines = { GetClientHeader(), "" }
		local log = ns.diagnostics.log
		if not log or #log == 0 then
			lines[#lines + 1] = "(no events captured)"
		else
			for _, entry in ipairs(log) do
				lines[#lines + 1] = entry
			end
		end
		AppendSuppressedSummary(lines)
		return table.concat(lines, "\n")
	end
end

--------------------------------------------------------------------------------
-- Taint Log
--------------------------------------------------------------------------------

--[[
    The taintLog CVar controls UI taint logging to Logs\taint.log. Level 2 logs
    both blocked actions and accesses to tainted globals; 0 is off. This is the
    only state the diagnostics panel ever writes.
]]
function ns:GetTaintLogState()
	return tonumber(GetCVar("taintLog")) or 0
end

function ns:SetTaintLog(enabled)
	SetCVar("taintLog", enabled and 2 or 0)
end

--------------------------------------------------------------------------------
-- Event Registration
--------------------------------------------------------------------------------

do
	--[[
	    For every event the add-on registers (ns.EVENT_NAMES, exported by
	    Core.lua), report whether it is valid on this client
	    (C_EventUtils.IsEventValid) and whether RegisterEvent succeeds. The probe
	    frame registers then immediately unregisters each event with no handler
	    attached, so nothing is ever processed. The list is sourced from Core so
	    it can never drift from the events the add-on actually uses.
	]]
	local probeFrame

	function ns:RunEventChecks()
		local lines = { GetClientHeader(), "" }
		local hasIsEventValid = type(C_EventUtils) == "table" and type(C_EventUtils.IsEventValid) == "function"
		probeFrame = probeFrame or CreateFrame("Frame")
		local failures = 0
		for _, event in ipairs(ns.EVENT_NAMES or {}) do
			local valid = "n/a"
			if hasIsEventValid then
				valid = C_EventUtils.IsEventValid(event) and "valid" or "INVALID"
			end
			local ok = pcall(probeFrame.RegisterEvent, probeFrame, event)
			if ok then
				probeFrame:UnregisterEvent(event)
			else
				failures = failures + 1
			end
			lines[#lines + 1] = string.format("[%s] %s (IsEventValid: %s)", ok and "PASS" or "FAIL", event, valid)
		end
		lines[#lines + 1] = ""
		if failures == 0 then
			lines[#lines + 1] = "All events register on this client."
		else
			lines[#lines + 1] = string.format("%d event(s) failed to register.", failures)
		end
		return table.concat(lines, "\n")
	end
end

--------------------------------------------------------------------------------
-- API Endpoints
--------------------------------------------------------------------------------

--[[
    One API Endpoints row: whether namespace.name (or the global name) is a
    function, labelled with who calls it.
]]
local function ApiCheck(namespace, name, caller)
	local label = (namespace and (namespace .. "." .. name) or name) .. " (" .. caller .. ")"
	return {
		label,
		function()
			if not namespace then
				return type(_G[name]) == "function"
			end
			local current = _G[namespace]
			return type(current) == "table" and type(current[name]) == "function"
		end,
	}
end

-- The reads the kit itself makes in every add-on: Other Add-ons, Event Registration and the taint log toggle.
local KIT_API_CHECKS = {
	ApiCheck("C_AddOns", "GetNumAddOns", "Diagnostics"),
	ApiCheck("C_AddOns", "GetAddOnInfo", "Diagnostics"),
	ApiCheck("C_AddOns", "GetAddOnMetadata", "Diagnostics"),
	ApiCheck("C_EventUtils", "IsEventValid", "Diagnostics"),
	ApiCheck(nil, "SetCVar", "Diagnostics"),
}

--[[
    The add-on's own rows (ns.DIAGNOSTIC_API_CHECKS), then the kit's own, then
    the readers Validate Data calls, which it adds only when the add-on ships
    data files. A check
    returns pass, then optionally what it found, which follows the row after
    " -- "; a check that throws shows its error there. A [FAIL] on one half of
    a modern/legacy pair is the report working, so the row carries no count.
]]
function ns:RunApiChecks()
	local lines = { GetClientHeader(), "" }
	local checks = {}
	for _, check in ipairs(ns.DIAGNOSTIC_API_CHECKS or {}) do
		checks[#checks + 1] = check
	end
	for _, check in ipairs(KIT_API_CHECKS) do
		checks[#checks + 1] = check
	end
	for _, check in ipairs(ns:GetDataValidationApiChecks()) do
		checks[#checks + 1] = check
	end
	for _, check in ipairs(checks) do
		local ok, result, detail = pcall(check[2])
		local line = ((ok and result) and "[PASS] " or "[FAIL] ") .. check[1]
		if not ok then
			line = line .. " -- " .. tostring(result)
		elseif detail ~= nil then
			line = line .. " -- " .. tostring(detail)
		end
		lines[#lines + 1] = line
	end
	return table.concat(lines, "\n")
end

--------------------------------------------------------------------------------
-- Options Tables
--------------------------------------------------------------------------------

do
	-- The uiName AceConfig wants when asked for a table: any "Name-1.0" shape.
	local VALIDATION_UI_NAME = "DiagnosticsKit-1.0"

	--[[
	    Builds every options panel in ns.OPTIONS_REGISTRY as the Settings window
	    would and runs AceConfigRegistry:ValidateOptionsTable over it, so a
	    missing or wrongly typed member shows here instead of stopping the panel
	    from opening. The validator checks types only: it never calls a values
	    function, and an empty values table passes. Validation runs directly,
	    not through the getter's once-per-session cache, so a rerun checks the
	    table as it is now. A panel this flavor never registers is skipped.
	    ns.validatingOptions is true while a builder runs here, so it starts
	    none of a panel's live behavior (Options-Kit's item warming, or a
	    builder's own watchers) for a panel the player never opened.
	]]
	function ns:RunOptionsValidation()
		local lines = { GetClientHeader(), "" }
		local appNames = {}
		for _, appName in pairs(ns.OPTIONS_REGISTRY or {}) do
			appNames[#appNames + 1] = appName
		end
		table.sort(appNames)

		local failures = 0
		for _, appName in ipairs(appNames) do
			local getter = AceConfigRegistry:GetOptionsTable(appName)
			if not getter then
				lines[#lines + 1] = string.format("[SKIP] %s (not registered on this client)", appName)
			else
				ns.validatingOptions = true
				local ok, problem = pcall(function()
					local options = getter("dialog", VALIDATION_UI_NAME)
					AceConfigRegistry:ValidateOptionsTable(options, appName)
				end)
				ns.validatingOptions = nil
				if ok then
					lines[#lines + 1] = "[PASS] " .. appName
				else
					failures = failures + 1
					problem = string.gsub(tostring(problem), "^.-ValidateOptionsTable%(%): ", "")
					lines[#lines + 1] = string.format("[FAIL] %s: %s", appName, problem)
				end
			end
		end

		lines[#lines + 1] = ""
		if failures == 0 then
			lines[#lines + 1] = "Every registered options panel validates on this client."
		else
			lines[#lines + 1] = string.format("%d options panel(s) failed to validate.", failures)
		end
		return table.concat(lines, "\n")
	end
end

--------------------------------------------------------------------------------
-- Library Versions
--------------------------------------------------------------------------------

function ns:BuildLibraryReport()
	local lines = { GetClientHeader(), "" }
	local names = {}
	for name in LibStub:IterateLibraries() do
		names[#names + 1] = name
	end
	table.sort(names)
	for _, name in ipairs(names) do
		lines[#lines + 1] = string.format("%s (minor %s)", name, tostring(LibStub.minors[name]))
	end
	return table.concat(lines, "\n")
end

--------------------------------------------------------------------------------
-- Other Add-ons
--------------------------------------------------------------------------------

function ns:BuildAddOnReport()
	local lines = { GetClientHeader(), "" }
	local count = C_AddOns.GetNumAddOns()
	for index = 1, count do
		local name, _, _, loadable = C_AddOns.GetAddOnInfo(index)
		local version = C_AddOns.GetAddOnMetadata(index, "Version") or "?"
		lines[#lines + 1] = string.format("%s v%s [%s]", name, version, loadable and "loadable" or "disabled")
	end
	return table.concat(lines, "\n")
end

--------------------------------------------------------------------------------
-- Saved Variables
--------------------------------------------------------------------------------

do
	local MAX_DEPTH = 8

	-- Pipes doubled, so a stored link or color code pastes as text.
	local function Escaped(value)
		return (tostring(value):gsub("|", "||"))
	end

	local function DumpTable(value, indent, depth, lines)
		if depth > MAX_DEPTH then
			lines[#lines + 1] = indent .. "<max depth>"
			return
		end
		local keys = {}
		for key in pairs(value) do
			keys[#keys + 1] = key
		end
		table.sort(keys, function(a, b)
			return tostring(a) < tostring(b)
		end)
		local summaries = ns.DIAGNOSTIC_SAVED_SUMMARIES or {}
		for _, key in ipairs(keys) do
			local entry = value[key]
			if type(entry) == "table" and summaries[key] then
				lines[#lines + 1] =
					string.format("%s%s = <%d %s>", indent, Escaped(key), CountKeys(entry), summaries[key])
			elseif type(entry) == "table" then
				lines[#lines + 1] = indent .. Escaped(key) .. " = {"
				DumpTable(entry, indent .. "    ", depth + 1, lines)
				lines[#lines + 1] = indent .. "}"
			else
				lines[#lines + 1] = indent .. Escaped(key) .. " = " .. Escaped(entry)
			end
		end
	end

	--[[
	    Dumps the add-on's AceDB-managed table (profiles, profileKeys, char,
	    global), named by ns.SAVED_VARIABLES_NAME, so a player can paste their
	    exact configuration: every setting in each profile and every list row.
	    A table under a key in ns.DIAGNOSTIC_SAVED_SUMMARIES is data the add-on
	    fills in itself, printed as its key count.
	]]
	function ns:BuildSavedVariablesReport()
		local name = tostring(ns.SAVED_VARIABLES_NAME)
		local lines = { GetClientHeader(), "", name .. " = {" }
		DumpTable(_G[name] or {}, "    ", 1, lines)
		lines[#lines + 1] = "}"
		return table.concat(lines, "\n")
	end
end

--------------------------------------------------------------------------------
-- Validate Data
--------------------------------------------------------------------------------

do
	-- The file a manifest entry names in the data folder this client loaded.
	function ns.DataSourceFileName(entry)
		local folder = tostring(ns.DATA_FOLDER)
		return string.format("%s/%s-%s.lua", folder, entry.label, folder)
	end

	local GetItemInfo = C_Item.GetItemInfo
	local GetItemInfoInstant = C_Item.GetItemInfoInstant

	--[[
	    The reads beyond the item-info pair, each read once at load and nil where
	    the client lacks it. One the client lacks leaves its cells blank, and its
	    API Endpoints row says why.
	]]
	local GetItemSpell = C_Item.GetItemSpell
	local GetDetailedItemLevelInfo = C_Item.GetDetailedItemLevelInfo
	-- WoW Forever ships C_Item.GetItemStats; the Classic clients have only the legacy global, which returns the same table
	local GetItemStats = C_Item.GetItemStats or _G.GetItemStats
	local GetItemClassName = C_Item.GetItemClassInfo
	local GetItemSubClassName = C_Item.GetItemSubClassInfo
	local GetSpellDescription = C_Spell.GetSpellDescription
	local RequestLoadSpellData = C_Spell.RequestLoadSpellData
	local IsSpellDataCached = C_Spell.IsSpellDataCached
	local GetQuestTitle = C_QuestLog.GetTitleForQuestID or C_QuestLog.GetQuestInfo
	local RequestLoadQuest = C_QuestLog.RequestLoadQuestByID

	--[[
	    The spell, area, map and map art kinds' own reads, through _G because an
	    add-on whose data holds none of them never names them anywhere else.
	]]
	local GetSpellName = C_Spell.GetSpellName
	local DoesSpellExist = C_Spell.DoesSpellExist
	local IsPlayerSpell = _G.IsPlayerSpell
	-- Retail drops the legacy global for C_SpellBook's; read whichever the client ships
	local IsSpellKnown = type(_G.C_SpellBook) == "table" and _G.C_SpellBook.IsSpellKnown or _G.IsSpellKnown
	local GetAreaInfo = type(_G.C_Map) == "table" and _G.C_Map.GetAreaInfo or nil
	local GetMapArtID = type(_G.C_Map) == "table" and _G.C_Map.GetMapArtID or nil
	local GetMapChildrenInfo = type(_G.C_Map) == "table" and _G.C_Map.GetMapChildrenInfo or nil
	local GetMapInfo = type(_G.C_Map) == "table" and _G.C_Map.GetMapInfo or nil
	local GetMapGroupID = type(_G.C_Map) == "table" and _G.C_Map.GetMapGroupID or nil

	--[[
	    Every other reader the clients ship that answers from the id alone, one
	    column per return: { namespace, function, header or headers }. Taken from
	    the generated API documentation of the classic_era, classic_anniversary and
	    forever branches; player and session state (counts, cooldowns, range,
	    usability, whether it's equipped or on the cursor) and reads about one
	    copy of an item rather than the record are left out. Each is resolved once
	    at load, so a reader this client lacks leaves blank cells, and each gets an
	    API Endpoints row of its own when a source uses its kind (below). A table
	    return prints as sorted key=value pairs.
	]]
	local ITEM_READERS = {
		{ "C_Item", "GetItemNameByID", "BYID_NAME" },
		{ "C_Item", "GetItemQualityByID", "BYID_QUALITY" },
		{ "C_Item", "GetItemIconByID", "BYID_ICON" },
		{ "C_Item", "GetItemMaxStackSizeByID", "BYID_MAX_STACK" },
		{ "C_Item", "GetItemInventoryTypeByID", "BYID_INVENTORY_TYPE" },
		{
			"C_Item",
			"GetItemUniquenessByID",
			{
				"UNIQUE_IS_UNIQUE",
				"UNIQUE_LIMIT_CATEGORY_NAME",
				"UNIQUE_LIMIT_CATEGORY_COUNT",
				"UNIQUE_LIMIT_CATEGORY_ID",
			},
		},
		{ "C_Item", "GetItemUniqueness", { "UNIQUENESS_LIMIT_CATEGORY", "UNIQUENESS_LIMIT_MAX" } },
		{ "C_Item", "GetItemFamily", "ITEM_FAMILY" },
		{ "C_Item", "GetItemNumSockets", "NUM_SOCKETS" },
		{ "C_Item", "GetItemSpecInfo", "SPEC_INFO" },
		{ "C_Item", "GetItemLearnTransmogSet", "TRANSMOG_SET_ID" },
		{ "C_Item", "IsConsumableItem", "IS_CONSUMABLE" },
		{ "C_Item", "IsEquippableItem", "IS_EQUIPPABLE" },
		{ "C_Item", "IsHelpfulItem", "IS_HELPFUL" },
		{ "C_Item", "IsHarmfulItem", "IS_HARMFUL" },
		{ "C_Item", "ItemHasRange", "HAS_RANGE" },
		{ "C_Item", "IsDressableItem", "IS_DRESSABLE" },
		{ "C_Item", "IsDressableItemByID", "IS_DRESSABLE_BYID" },
		{ "C_Item", "IsCosmeticItem", "IS_COSMETIC" },
		{ "C_Item", "IsArtifactPowerItem", "IS_ARTIFACT_POWER" },
		{ "C_Item", "IsCurioItem", "IS_CURIO" },
		{ "C_Item", "IsCorruptedItem", "IS_CORRUPTED" },
		{ "C_Item", "IsRelicItem", "IS_RELIC" },
		{ "C_Item", "IsDecorItem", "IS_DECOR" },
		{ "C_Item", "IsAnimaItemByID", "IS_ANIMA" },
		{ "C_Item", "IsItemKeystoneByID", "IS_KEYSTONE" },
		{ "C_Item", "IsItemBindToAccount", "IS_BIND_TO_ACCOUNT" },
		{ "C_Item", "IsItemBindToAccountUntilEquip", "IS_BIND_TO_ACCOUNT_UNTIL_EQUIP" },
	}

	-- Read for the item's own spell, beside its description.
	local SPELL_READERS = {
		{ "C_Spell", "GetSpellInfo", "SPELL_INFO" },
		{ "C_Spell", "GetSpellSubtext", "SPELL_SUBTEXT" },
		{ "C_Spell", "GetSpellLink", "SPELL_LINK" },
		{ "C_Spell", "GetSpellLevelLearned", "SPELL_LEVEL_LEARNED" },
		{ "C_Spell", "GetSpellSkillLineAbilityRank", "SPELL_SKILL_RANK" },
		{ "C_Spell", "GetSpellPowerCost", "SPELL_POWER_COST" },
		{ "C_Spell", "GetSpellMaxCumulativeAuraApplications", "SPELL_MAX_STACKS" },
		{ "C_Spell", "GetAuraStatChanges", { "SPELL_AURA_HEALTH_CHANGE", "SPELL_AURA_POWER_CHANGES" } },
		{ "C_Spell", "IsConsumableSpell", "SPELL_IS_CONSUMABLE" },
		{ "C_Spell", "IsSpellHelpful", "SPELL_IS_HELPFUL" },
		{ "C_Spell", "IsSpellHarmful", "SPELL_IS_HARMFUL" },
		{ "C_Spell", "IsSpellPassive", "SPELL_IS_PASSIVE" },
		{ "C_Spell", "IsSelfBuff", "SPELL_IS_SELF_BUFF" },
		{ "C_Spell", "IsSpellCrowdControl", "SPELL_IS_CROWD_CONTROL" },
		{ "C_Spell", "IsExternalDefensive", "SPELL_IS_EXTERNAL_DEFENSIVE" },
		{ "C_Spell", "IsSpellImportant", "SPELL_IS_IMPORTANT" },
		{ "C_Spell", "IsPriorityAura", "SPELL_IS_PRIORITY_AURA" },
		{ "C_Spell", "SpellHasRange", "SPELL_HAS_RANGE" },
	}

	local QUEST_READERS = {
		{ "C_QuestLog", "GetQuestDifficultyLevel", "DIFFICULTY_LEVEL" },
		{ "C_QuestLog", "GetQuestType", "QUEST_TYPE" },
		{ "C_QuestLog", "GetQuestTagInfo", "TAG_INFO" },
		{ "C_QuestLog", "GetSuggestedGroupSize", "SUGGESTED_GROUP_SIZE" },
		{ "C_QuestLog", "GetQuestDetailsTheme", "DETAILS_THEME" },
		{ "C_QuestLog", "GetQuestObjectives", "OBJECTIVES" },
		{ "C_QuestLog", "IsQuestFlaggedCompletedOnAccount", "IS_COMPLETED_ON_ACCOUNT" },
		{ "C_QuestLog", "IsAccountQuest", "IS_ACCOUNT_QUEST" },
		{ "C_QuestLog", "IsEliteQuest", "IS_ELITE" },
		{ "C_QuestLog", "IsRepeatableQuest", "IS_REPEATABLE" },
		{ "C_QuestLog", "IsQuestReplayable", "IS_REPLAYABLE" },
		{ "C_QuestLog", "IsQuestTask", "IS_TASK" },
		{ "C_QuestLog", "IsWorldQuest", "IS_WORLD_QUEST" },
		{ "C_QuestLog", "IsImportantQuest", "IS_IMPORTANT" },
		{ "C_QuestLog", "IsMetaQuest", "IS_META" },
		{ "C_QuestLog", "IsQuestCalling", "IS_CALLING" },
		{ "C_QuestLog", "IsQuestInvasion", "IS_INVASION" },
		{ "C_QuestLog", "IsThreatQuest", "IS_THREAT" },
		{ "C_QuestLog", "IsQuestBounty", "IS_BOUNTY" },
		{ "C_QuestLog", "IsQuestFromContentPush", "IS_FROM_CONTENT_PUSH" },
		{ "C_QuestLog", "ShouldShowQuestRewards", "SHOULD_SHOW_REWARDS" },
	}

	local function ReaderHeaders(readers)
		local headers = {}
		for _, reader in ipairs(readers) do
			local names = type(reader[3]) == "table" and reader[3] or { reader[3] }
			for _, name in ipairs(names) do
				headers[#headers + 1] = name
			end
		end
		return headers
	end

	--[[
	    Validate Data's own API Endpoints rows, which ns:RunApiChecks lists after
	    the add-on's and the kit's, and only when the add-on ships data files. Each
	    reader's row is { kind, check } and shows only when a source uses its kind.
	]]
	local readerApiChecks = {}

	for _, group in ipairs({ { "item", ITEM_READERS }, { "spell", SPELL_READERS }, { "quest", QUEST_READERS } }) do
		local kind, readers = group[1], group[2]
		for _, reader in ipairs(readers) do
			local namespace, name = reader[1], reader[2]
			local library = _G[namespace]
			reader.fn = type(library) == "table" and library[name] or nil
			reader.count = type(reader[3]) == "table" and #reader[3] or 1
			readerApiChecks[#readerApiChecks + 1] = { kind, ApiCheck(namespace, name, "Validate Data") }
		end
	end

	--[[
	    Each kind's own reads get API Endpoints rows only when a manifest source
	    uses that kind, so an add-on never probes an API it doesn't use. A read two
	    kinds share gets one row. Both halves of a modern/legacy pair get a row.
	]]
	local KIND_API_CHECKS = {
		-- { kind, namespace or nil for a global, function }
		{ "item", "C_Item", "GetItemInfo" },
		{ "item", "C_Item", "GetItemInfoInstant" },
		{ "item", "C_Item", "DoesItemExistByID" },
		{ "item", "C_Item", "RequestLoadItemDataByID" },
		{ "item", "C_Item", "GetItemSpell" },
		{ "item", "C_Item", "GetDetailedItemLevelInfo" },
		{ "item", "C_Item", "GetItemClassInfo" },
		{ "item", "C_Item", "GetItemSubClassInfo" },
		{ "item", "C_Item", "GetItemStats" },
		{ "item", nil, "GetItemStats" },
		{ "item", "C_Spell", "GetSpellDescription" },
		{ "item", "C_Spell", "RequestLoadSpellData" },
		{ "item", "C_Spell", "IsSpellDataCached" },
		{ "quest", "C_QuestLog", "GetTitleForQuestID" },
		{ "quest", "C_QuestLog", "GetQuestInfo" },
		{ "quest", "C_QuestLog", "RequestLoadQuestByID" },
		{ "spell", "C_Spell", "GetSpellDescription" },
		{ "spell", "C_Spell", "RequestLoadSpellData" },
		{ "spell", "C_Spell", "IsSpellDataCached" },
		{ "spell", "C_Spell", "DoesSpellExist" },
		{ "spell", "C_Spell", "GetSpellName" },
		{ "spell", nil, "IsPlayerSpell" },
		{ "spell", "C_SpellBook", "IsSpellKnown" },
		{ "spell", nil, "IsSpellKnown" },
		{ "area", "C_Map", "GetAreaInfo" },
		{ "map", "C_Map", "GetMapInfo" },
		{ "map", "C_Map", "GetMapArtID" },
		{ "map", "C_Map", "GetMapGroupID" },
		{ "mapArt", "C_Map", "GetMapArtID" },
		{ "mapArt", "C_Map", "GetMapChildrenInfo" },
		{ "mapArt", "C_Map", "GetMapInfo" },
	}

	function ns:GetDataValidationApiChecks()
		local sources = ns.DIAGNOSTIC_DATA_SOURCES or {}
		if #sources == 0 then
			return {}
		end
		local checks = {}
		local kindsUsed = {}
		for _, entry in ipairs(sources) do
			for _, source in ipairs(entry.sources) do
				kindsUsed[source.kind] = true
			end
		end
		-- An item row reads the spell it casts, so item sources use the spell readers too.
		local readersUsed =
			{ item = kindsUsed.item, spell = kindsUsed.item or kindsUsed.spell, quest = kindsUsed.quest }
		for _, entry in ipairs(readerApiChecks) do
			if readersUsed[entry[1]] then
				checks[#checks + 1] = entry[2]
			end
		end
		-- The tooltip reader's getters; where either is missing, the scan tooltip reads instead.
		checks[#checks + 1] = ApiCheck("C_TooltipInfo", "GetItemByID", "Validate Data")
		checks[#checks + 1] = ApiCheck("C_TooltipInfo", "GetSpellByID", "Validate Data")
		checks[#checks + 1] = ApiCheck("GameTooltip", "SetHyperlink", "Validate Data")
		local added = {}
		for _, check in ipairs(KIND_API_CHECKS) do
			local key = tostring(check[2]) .. "." .. check[3]
			if kindsUsed[check[1]] and not added[key] then
				added[key] = true
				checks[#checks + 1] = ApiCheck(check[2], check[3], "Validate Data")
			end
		end
		return checks
	end

	--[[
	    A run works one batch at a time: it requests a batch, polls until every row
	    in it has settled, asks again for stragglers every few idle polls, and only
	    then starts the next batch, so a thousand lookups never stall one frame. A
	    straggler still unanswered after a bounded run of idle polls settles as a
	    flagged row rather than holding the run open.
	]]
	local VALIDATE_BATCH_SIZE = 100
	local VALIDATE_POLL_SECONDS = 0.5
	local VALIDATE_REASK_POLLS = 3
	local VALIDATE_MAX_IDLE_POLLS = 12

	local ITEM_INFO_RETURNS = 18
	local ITEM_INFO_INSTANT_RETURNS = 7

	local ITEM_COLUMNS = {
		"STATUS",
		"SOURCE",
		"ITEM_ID",
		"NAME",
		"LINK",
		"QUALITY",
		"ITEM_LEVEL",
		"MIN_LEVEL",
		"TYPE",
		"SUBTYPE",
		"STACK_COUNT",
		"EQUIP_LOC",
		"TEXTURE",
		"SELL_PRICE",
		"CLASS_ID",
		"SUBCLASS_ID",
		"BIND_TYPE",
		"EXPANSION_ID",
		"SET_ID",
		"CRAFTING_REAGENT",
		"DESCRIPTION",
		"INSTANT_ITEM_ID",
		"INSTANT_TYPE",
		"INSTANT_SUBTYPE",
		"INSTANT_EQUIP_LOC",
		"INSTANT_ICON",
		"INSTANT_CLASS_ID",
		"INSTANT_SUBCLASS_ID",
	}

	--[[
	    Follow the DATA_* columns on every item row: the item's spell, its
	    description, the spell's own readers and tooltip; the level, class and stat
	    reads; the other item readers; then the whole item tooltip last.
	]]
	local EXTRA_ITEM_COLUMNS = {}
	for _, group in ipairs({
		{ "SPELL_NAME", "SPELL_ID", "SPELL_DESCRIPTION" },
		ReaderHeaders(SPELL_READERS),
		{ "SPELL_TOOLTIP", "ILVL_EFFECTIVE", "ILVL_PREVIEW", "ILVL_BASE", "CLASS_NAME", "SUBCLASS_NAME", "STATS" },
		ReaderHeaders(ITEM_READERS),
		{ "TOOLTIP" },
	}) do
		for _, column in ipairs(group) do
			EXTRA_ITEM_COLUMNS[#EXTRA_ITEM_COLUMNS + 1] = column
		end
	end

	local QUEST_COLUMNS = {
		"STATUS",
		"SOURCE",
		"QUEST_ID",
		"TITLE",
		"IS_FLAGGED_COMPLETED",
	}

	-- The spell's description, its readers and its tooltip, blank for an item with no spell.
	local SPELL_CELL_COUNT = 2 + #ReaderHeaders(SPELL_READERS)

	-- Follow the DATA_* columns on every quest row.
	local QUEST_READER_COLUMNS = ReaderHeaders(QUEST_READERS)

	--[[
	    A spell row carries the same spell columns an item's spell does, plus
	    whether this character has the spell, which no other kind can say.
	]]
	local SPELL_COLUMNS = {
		"STATUS",
		"SOURCE",
		"SPELL_ID",
		"NAME",
		"IS_PLAYER_SPELL",
		"IS_SPELL_KNOWN",
	}

	-- Follow the DATA_* columns on every spell row.
	local EXTRA_SPELL_COLUMNS = { "SPELL_DESCRIPTION" }
	for _, column in ipairs(ReaderHeaders(SPELL_READERS)) do
		EXTRA_SPELL_COLUMNS[#EXTRA_SPELL_COLUMNS + 1] = column
	end
	EXTRA_SPELL_COLUMNS[#EXTRA_SPELL_COLUMNS + 1] = "SPELL_TOOLTIP"

	local AREA_COLUMNS = {
		"STATUS",
		"SOURCE",
		"AREA_ID",
		"NAME",
	}

	-- A map row is a uiMapID: what C_Map.GetMapInfo says of it, then the art and the floor group it's drawn in.
	local MAP_COLUMNS = {
		"STATUS",
		"SOURCE",
		"UI_MAP_ID",
		"NAME",
		"MAP_TYPE",
		"PARENT_MAP_ID",
		"FLAGS",
		"ART_ID",
		"GROUP_ID",
	}

	-- A map art row names one of the client's maps drawn on that art (MapArtIndex).
	local MAP_ART_COLUMNS = {
		"STATUS",
		"SOURCE",
		"ART_ID",
		"NAME",
		"UI_MAP_ID",
	}

	-- An "other" table answers to no lookup, so it prints its row count alone.
	local OTHER_COLUMNS = {
		"STATUS",
		"SOURCE",
		"ROWS",
	}

	-- A "value" source is a single setting rather than a table, so it prints the value itself.
	local VALUE_COLUMNS = {
		"STATUS",
		"SOURCE",
		"VALUE",
	}

	-- STATUS, SOURCE and the id come first, so the name or title is the fourth cell.
	local NAME_CELL = 4

	local STATUS_OK = "OK"
	ns.DIAGNOSTIC_STATUS_OK = STATUS_OK
	local STATUS_NOT_ON_CLIENT = "NOT ON CLIENT"
	local STATUS_INCOMPLETE = "INCOMPLETE"
	local STATUS_ERROR = "ERROR"
	local STATUS_TABLE_MISSING = "TABLE MISSING"
	local STATUS_NO_TITLE = "NO TITLE"
	local STATUS_NO_NAME = "NO NAME"
	local STATUS_NO_MAP = "NO MAP"

	local validations = {}

	local VALIDATE_REPAINT_SECONDS = 1

	--[[
	    Repaints the panel, whose status rows read each run's progress as they draw.
	    A repaint rebuilds the whole panel, output box included, so mid-run it waits
	    until a row has settled since the last one and a second has passed; force
	    repaints at once, for a file's start and finish.
	]]
	local function NotifyValidation(run, force)
		local now = GetTime()
		if not force and (run.resolved == run.notifiedResolved or now - run.notifiedAt < VALIDATE_REPAINT_SECONDS) then
			return
		end
		run.notifiedResolved = run.resolved
		run.notifiedAt = now
		NotifyPanel()
	end

	--[[
	    One TSV cell. A tab or newline inside a value would break the row, and a
	    raw pipe would render an item link as a clickable swatch instead of the
	    copyable text a spreadsheet needs.
	]]
	local function CellText(value)
		if value == nil then
			return ""
		end
		local text = tostring(value):gsub("[\t\r\n]", " ")
		return (text:gsub("|", "||"))
	end

	local function AppendBlanks(cells, count)
		for _ = 1, count do
			cells[#cells + 1] = ""
		end
	end

	-- A table as sorted key=value pairs, nested tables in braces, a few levels deep.
	local function FormatTable(value, depth)
		if type(value) ~= "table" then
			return value
		end
		depth = depth or 0
		if depth > 3 then
			return "{...}"
		end
		local keys = {}
		for key in pairs(value) do
			keys[#keys + 1] = key
		end
		table.sort(keys, function(a, b)
			return tostring(a) < tostring(b)
		end)
		local parts = {}
		for _, key in ipairs(keys) do
			local item = value[key]
			local text = type(item) == "table" and ("{" .. FormatTable(item, depth + 1) .. "}") or tostring(item)
			parts[#parts + 1] = tostring(key) .. "=" .. text
		end
		return table.concat(parts, "; ")
	end

	local function AppendResults(cells, count, ok, ...)
		if not ok then
			AppendBlanks(cells, count)
			return tostring((...))
		end
		for index = 1, count do
			cells[#cells + 1] = CellText(FormatTable((select(index, ...))))
		end
		return nil
	end

	--[[
	    Calls a read the client may lack or may refuse for one odd id, filling
	    exactly count cells either way so every row keeps its column alignment. A
	    throw comes back as its message, for the row's ERROR status.
	]]
	local function AppendCall(cells, count, fn, ...)
		if type(fn) ~= "function" then
			AppendBlanks(cells, count)
			return nil
		end
		return AppendResults(cells, count, pcall(fn, ...))
	end

	-- Keeps the first problem a row met; both arguments are always evaluated.
	local function FirstProblem(current, found)
		return current or found
	end

	-- A read's first return, or nil and the message when it throws.
	local function TryRead(fn, ...)
		local ok, result = pcall(fn, ...)
		if ok then
			return result, nil
		end
		return nil, tostring(result)
	end

	-- One cell per return of every reader in the list, all called with the same id.
	local function AppendReaderCells(cells, readers, id)
		local problem
		for _, reader in ipairs(readers) do
			problem = FirstProblem(problem, AppendCall(cells, reader.count, reader.fn, id))
		end
		return problem
	end

	local function ItemSpellId(itemId)
		if type(GetItemSpell) ~= "function" then
			return nil
		end
		local ok, _, spellId = pcall(GetItemSpell, itemId)
		return ok and spellId or nil
	end

	--[[
	    A spell's description, its readers and its tooltip in one cell, lines
	    joined by " // ": the tail of every spell row and the spell columns of an
	    item that casts one. Returns the first read that threw.
	]]
	local function AppendSpellCells(cells, spellId)
		local problem = AppendCall(cells, 1, GetSpellDescription, spellId)
		problem = FirstProblem(problem, AppendReaderCells(cells, SPELL_READERS, spellId))
		local spellLines, spellProblem = TooltipLines("spell", spellId)
		cells[#cells + 1] = CellText(table.concat(spellLines, " // "))
		return FirstProblem(problem, spellProblem)
	end

	--[[
	    Everything after the DATA_* columns, in EXTRA_ITEM_COLUMNS order. Both
	    tooltips go in one cell each, lines joined by " // ". Returns the first read
	    that threw.
	]]
	local function AppendExtraItemCells(cells, itemId)
		local infoOk, infoResult, link, _, _, _, _, _, _, _, _, _, classId, subclassId = pcall(GetItemInfo, itemId)
		local problem =
			FirstProblem(not infoOk and tostring(infoResult) or nil, AppendCall(cells, 2, GetItemSpell, itemId))
		local spellId = ItemSpellId(itemId)
		if spellId then
			problem = FirstProblem(problem, AppendSpellCells(cells, spellId))
		else
			AppendBlanks(cells, SPELL_CELL_COUNT)
		end
		problem = FirstProblem(problem, AppendCall(cells, 3, GetDetailedItemLevelInfo, link or itemId))
		if classId then
			problem = FirstProblem(problem, AppendCall(cells, 1, GetItemClassName, classId))
		else
			AppendBlanks(cells, 1)
		end
		if classId and subclassId then
			problem = FirstProblem(problem, AppendCall(cells, 1, GetItemSubClassName, classId, subclassId))
		else
			AppendBlanks(cells, 1)
		end
		local stats
		if type(GetItemStats) == "function" and link then
			local ok, result = pcall(GetItemStats, link)
			if ok then
				stats = FormatTable(result)
			else
				problem = FirstProblem(problem, tostring(result))
			end
		end
		cells[#cells + 1] = CellText(stats)
		problem = FirstProblem(problem, AppendReaderCells(cells, ITEM_READERS, itemId))
		local tooltipLines, tooltipProblem = TooltipLines("item", itemId)
		cells[#cells + 1] = CellText(table.concat(tooltipLines, " // "))
		return FirstProblem(problem, tooltipProblem)
	end

	local function AppendDataCells(cells, entry, dataHeaders)
		for _, header in ipairs(dataHeaders) do
			cells[#cells + 1] = CellText(entry.data[header])
		end
	end

	--[[
	    A flagged row still carries its id, source table and DATA_* values, so the
	    bad entry is copyable straight out of the sheet; only an id the client has
	    reads the extras and the tooltip. A read that throws turns the row's status
	    to ERROR, with the message in the name cell.
	]]
	local function BuildItemRow(status, entry, dataHeaders)
		local itemId = entry.id
		local cells = { status, entry.source, tostring(itemId) }
		local problem = FirstProblem(entry.problem, AppendCall(cells, ITEM_INFO_RETURNS, GetItemInfo, itemId))
		problem = FirstProblem(problem, AppendCall(cells, ITEM_INFO_INSTANT_RETURNS, GetItemInfoInstant, itemId))
		AppendDataCells(cells, entry, dataHeaders)
		if status == STATUS_NOT_ON_CLIENT then
			AppendBlanks(cells, #EXTRA_ITEM_COLUMNS)
		else
			problem = FirstProblem(problem, AppendExtraItemCells(cells, itemId))
		end
		if problem then
			cells[1] = STATUS_ERROR
			cells[NAME_CELL] = CellText(problem)
		end
		return cells
	end

	--[[
	    A quest has no existence check to ask, so an unknown quest and an uncached
	    one look the same until the polls run out: the title is the only answer,
	    and a quest that never gives one is NO TITLE rather than NOT ON CLIENT.
	]]
	local function QuestTitle(questId)
		if type(GetQuestTitle) ~= "function" then
			return nil
		end
		local ok, title = pcall(GetQuestTitle, questId)
		if ok and type(title) == "string" and title ~= "" then
			return title
		end
		return nil
	end

	local function BuildQuestRow(status, entry, dataHeaders)
		local questId = entry.id
		local cells = { status, entry.source, tostring(questId), CellText(QuestTitle(questId)) }
		local problem = FirstProblem(entry.problem, AppendCall(cells, 1, C_QuestLog.IsQuestFlaggedCompleted, questId))
		AppendDataCells(cells, entry, dataHeaders)
		problem = FirstProblem(problem, AppendReaderCells(cells, QUEST_READERS, questId))
		if problem then
			cells[1] = STATUS_ERROR
			cells[NAME_CELL] = CellText(problem)
		end
		return cells
	end

	-- A name read that answers with a non-empty string, or nil and any message it threw.
	local function ReadName(fn, id)
		if type(fn) ~= "function" then
			return nil, nil
		end
		local name, problem = TryRead(fn, id)
		if type(name) == "string" and name ~= "" then
			return name, nil
		end
		return nil, problem
	end

	local function AreaName(areaId)
		return ReadName(GetAreaInfo, areaId)
	end

	local function BuildSpellRow(status, entry, dataHeaders)
		local spellId = entry.id
		local name, problem = ReadName(GetSpellName, spellId)
		local cells = { status, entry.source, tostring(spellId), CellText(name) }
		problem = FirstProblem(entry.problem, problem)
		problem = FirstProblem(problem, AppendCall(cells, 1, IsPlayerSpell, spellId))
		problem = FirstProblem(problem, AppendCall(cells, 1, IsSpellKnown, spellId))
		AppendDataCells(cells, entry, dataHeaders)
		if status == STATUS_NOT_ON_CLIENT then
			AppendBlanks(cells, #EXTRA_SPELL_COLUMNS)
		else
			problem = FirstProblem(problem, AppendSpellCells(cells, spellId))
		end
		if problem then
			cells[1] = STATUS_ERROR
			cells[NAME_CELL] = CellText(problem)
		end
		return cells
	end

	local function BuildAreaRow(status, entry, dataHeaders)
		local areaId = entry.id
		local name, problem = AreaName(areaId)
		local cells = { status, entry.source, tostring(areaId), CellText(name) }
		AppendDataCells(cells, entry, dataHeaders)
		problem = FirstProblem(entry.problem, problem)
		if problem then
			cells[1] = STATUS_ERROR
			cells[NAME_CELL] = CellText(problem)
		end
		return cells
	end

	--[[
	    A map settles at once, as there is nothing to ask the server for: OK when
	    C_Map.GetMapInfo answers with a name, NO NAME when it answers without one,
	    and NOT ON CLIENT when this client has no such map.
	]]
	local function MapStatus(entry)
		if type(GetMapInfo) ~= "function" then
			entry.problem = "C_Map has no GetMapInfo"
			return STATUS_ERROR
		end
		local info, problem = TryRead(GetMapInfo, entry.id)
		if problem then
			entry.problem = problem
			return STATUS_ERROR
		end
		if type(info) ~= "table" then
			return STATUS_NOT_ON_CLIENT
		end
		entry.mapInfo = info
		return (type(info.name) == "string" and info.name ~= "") and STATUS_OK or STATUS_NO_NAME
	end

	local function BuildMapRow(status, entry, dataHeaders)
		local info = entry.mapInfo or {}
		local cells = {
			status,
			entry.source,
			tostring(entry.id),
			CellText(info.name),
			CellText(info.mapType),
			CellText(info.parentMapID),
			CellText(info.flags),
		}
		local problem = entry.problem
		if entry.mapInfo then
			problem = FirstProblem(problem, AppendCall(cells, 1, GetMapArtID, entry.id))
			problem = FirstProblem(problem, AppendCall(cells, 1, GetMapGroupID, entry.id))
		else
			AppendBlanks(cells, 2)
		end
		AppendDataCells(cells, entry, dataHeaders)
		if problem then
			cells[1] = STATUS_ERROR
			cells[NAME_CELL] = CellText(problem)
		end
		return cells
	end

	--[[
	    No client API looks up a map art ID, so the client's own maps answer
	    instead: every art one of them is drawn on, keyed by art ID, with the
	    lowest uiMapID drawn on it. The walk climbs from Azeroth to the top map and
	    takes all its descendants, then scans every uiMapID up to the highest it
	    found, which catches maps with no parent; one of those names an art only
	    when no map in the walk is drawn on it. Built once per run, on the first
	    map art row it reaches; nil and the reason when the client can't answer,
	    so no row is ever flagged for want of a read.
	]]
	local AZEROTH_MAP_ID = 947
	local MAX_PARENT_STEPS = 10
	local mapArtIndex

	local function AddMapArt(arts, mapID, onlyNew)
		local artID = TryRead(GetMapArtID, mapID)
		if type(artID) ~= "number" or artID <= 0 then
			return
		end
		if not arts[artID] or (not onlyNew and mapID < arts[artID]) then
			arts[artID] = mapID
		end
	end

	local function MapArtIndex()
		if mapArtIndex then
			return mapArtIndex, nil
		end
		if
			type(GetMapArtID) ~= "function"
			or type(GetMapChildrenInfo) ~= "function"
			or type(GetMapInfo) ~= "function"
		then
			return nil, "C_Map has no GetMapArtID, GetMapChildrenInfo or GetMapInfo"
		end
		local root = AZEROTH_MAP_ID
		for _ = 1, MAX_PARENT_STEPS do
			local info = TryRead(GetMapInfo, root)
			if type(info) ~= "table" or not info.parentMapID or info.parentMapID <= 0 then
				break
			end
			root = info.parentMapID
		end
		local children, problem = TryRead(GetMapChildrenInfo, root, nil, true)
		if type(children) ~= "table" or #children == 0 then
			return nil, problem or ("no maps under uiMapID " .. root)
		end
		local arts, highest = {}, root
		AddMapArt(arts, root)
		for _, child in ipairs(children) do
			AddMapArt(arts, child.mapID)
			highest = math.max(highest, child.mapID)
		end
		for mapID = 1, highest do
			AddMapArt(arts, mapID, true)
		end
		mapArtIndex = arts
		return arts, nil
	end

	--[[
	    A map art settles at once: OK when one of the client's maps is drawn on it,
	    NO MAP when none is. A map answers with the art of the character's current
	    phase only (Mount Hyjal, Gilneas, Uldum), so NO MAP is not grounds to prune:
	    the client's UiMapXMapArt table settles it.
	]]
	local function MapArtStatus(entry)
		local arts, problem = MapArtIndex()
		if not arts then
			entry.problem = problem
			return STATUS_ERROR
		end
		entry.mapID = arts[entry.id]
		return entry.mapID and STATUS_OK or STATUS_NO_MAP
	end

	local function BuildMapArtRow(status, entry, dataHeaders)
		local info = entry.mapID and TryRead(GetMapInfo, entry.mapID)
		local name = type(info) == "table" and info.name or nil
		local cells = { status, entry.source, tostring(entry.id), CellText(name), CellText(entry.mapID) }
		AppendDataCells(cells, entry, dataHeaders)
		if entry.problem then
			cells[1] = STATUS_ERROR
			cells[NAME_CELL] = CellText(entry.problem)
		end
		return cells
	end

	local ROW_BUILDERS = {
		item = BuildItemRow,
		quest = BuildQuestRow,
		spell = BuildSpellRow,
		area = BuildAreaRow,
		map = BuildMapRow,
		mapArt = BuildMapArtRow,
	}

	--[[
	    Whether this client's item database knows the id at all, which is a
	    different question from whether the item's data is cached. A throw comes
	    back as its message, for an ERROR row.
	]]
	local function ItemExistsOnClient(itemId)
		local exists, problem = TryRead(C_Item.DoesItemExistByID, itemId)
		return exists and true or false, problem
	end

	local function CollectEntries(source, rows)
		if source.collect then
			return source.collect(rows)
		end
		local entries = {}
		for key, row in pairs(rows) do
			entries[#entries + 1] = { id = source.rowId(key, row), key = key, row = row }
		end
		return entries
	end

	local function CountRows(rows)
		local count = 0
		for _ in pairs(rows) do
			count = count + 1
		end
		return count
	end

	--[[
	    Every id the entry's sources reach, grouped by kind and each in id order,
	    with its DATA_* values already read; each kind's DATA_* headers in
	    first-seen order, so a file with several sources still gets one header row
	    per block; every source whose table or value this client's folder never
	    set; each "other" table's row count; and each "value" source's value.
	]]
	local function CollectIds(entry)
		local ids, missing, others, values = {}, {}, {}, {}
		local headers, seenHeaders = {}, {}

		for _, source in ipairs(entry.sources) do
			local kindHeaders = headers[source.kind] or {}
			local kindSeen = seenHeaders[source.kind] or {}
			headers[source.kind], seenHeaders[source.kind] = kindHeaders, kindSeen
			local columns = source.dataColumns or {}
			for _, column in ipairs(columns) do
				if not kindSeen[column[1]] then
					kindSeen[column[1]] = true
					kindHeaders[#kindHeaders + 1] = column[1]
				end
			end

			local rows = ns[source.table]
			-- A file can hold one ID as a named constant (Game-IDs): it reads as a one-row table keyed by that name.
			if type(rows) == "number" and source.kind ~= "value" then
				rows = { [source.table] = rows }
			end
			if source.kind == "value" then
				if rows == nil then
					missing[#missing + 1] = source
				else
					local value = type(rows) == "table" and FormatTable(rows) or rows
					values[#values + 1] = { STATUS_OK, source.table, CellText(value) }
				end
			-- A table packed into one string (Quest-Item-Counts-{Game}.lua) is read through its source's collect
			elseif type(rows) ~= "table" and not (source.collect and type(rows) == "string") then
				missing[#missing + 1] = source
			elseif source.kind == "other" then
				others[#others + 1] = { STATUS_OK, source.table, tostring(CountRows(rows)) }
			else
				for _, found in ipairs(CollectEntries(source, rows)) do
					if type(found.id) == "number" then
						local data = {}
						for _, column in ipairs(columns) do
							data[column[1]] = column[2](found.key, found.row)
						end
						ids[#ids + 1] = { id = found.id, source = source.table, kind = source.kind, data = data }
					end
				end
			end
		end

		table.sort(ids, function(a, b)
			if a.kind ~= b.kind then
				return a.kind < b.kind
			end
			if a.id == b.id then
				return a.source < b.source
			end
			return a.id < b.id
		end)
		return ids, headers, missing, others, values
	end

	--[[
	    Asks the client for one id's data: the item and its spell, the quest, or
	    the spell. An area has nothing to ask for.
	]]
	local function RequestEntry(entry)
		if entry.kind == "quest" then
			if type(RequestLoadQuest) == "function" then
				pcall(RequestLoadQuest, entry.id)
			end
			return
		end
		if entry.kind == "spell" then
			if type(RequestLoadSpellData) == "function" then
				pcall(RequestLoadSpellData, entry.id)
				entry.spellRequested = true
			end
			return
		end
		if entry.kind == "area" then
			return
		end
		local _, problem = TryRead(C_Item.RequestLoadItemDataByID, entry.id)
		entry.problem = entry.problem or problem
		local spellId = ItemSpellId(entry.id)
		if spellId and type(RequestLoadSpellData) == "function" then
			pcall(RequestLoadSpellData, spellId)
			entry.spellRequested = true
		end
	end

	-- The spell's description, or nil until it has loaded as non-empty text.
	local function SpellDescription(spellId)
		if type(GetSpellDescription) ~= "function" then
			return nil
		end
		local ok, description = pcall(GetSpellDescription, spellId)
		if ok and type(description) == "string" and description ~= "" then
			return description
		end
		return nil
	end

	--[[
	    Whether a spell's data has landed, for a spell row or an item's spell. A
	    spell not yet requested is requested now. Plenty of quest-object spells
	    (keys that cast Opening) have no description at all, so an empty one
	    settles once the client says the spell's data is cached, or where it can't
	    say, one poll after the request. A client without GetSpellDescription can't
	    be waited on for one.
	]]
	local function IsSpellSettled(entry, spellId)
		if type(GetSpellDescription) ~= "function" then
			return true
		end
		if not entry.spellRequested then
			entry.spellRequested = true
			if type(RequestLoadSpellData) == "function" then
				pcall(RequestLoadSpellData, spellId)
			end
			return false
		end
		if SpellDescription(spellId) ~= nil then
			return true
		end
		if type(IsSpellDataCached) == "function" then
			local ok, cached = pcall(IsSpellDataCached, spellId)
			if ok then
				return cached == true
			end
		end
		if entry.spellPolled then
			return true
		end
		entry.spellPolled = true
		return false
	end

	--[[
	    Whether an id's row can be written: an item once its data, its tooltip and
	    its spell have loaded, a spell once its name, its tooltip and its data
	    have, a quest once it has a title, and any entry at once when a read has
	    thrown, so the run carries on past it. An item whose spell only shows up
	    once its data arrives gets that spell requested then.
	]]
	local function IsSettled(entry)
		if entry.problem then
			return true
		end
		if entry.kind == "quest" then
			return QuestTitle(entry.id) ~= nil
		end
		if entry.kind == "spell" then
			local name, problem = ReadName(GetSpellName, entry.id)
			if problem then
				entry.problem = problem
				return true
			end
			if not name or #TooltipLines("spell", entry.id) == 0 then
				return false
			end
			return IsSpellSettled(entry, entry.id)
		end
		local name, problem = TryRead(GetItemInfo, entry.id)
		if problem then
			entry.problem = problem
			return true
		end
		if not name or #TooltipLines("item", entry.id) == 0 then
			return false
		end
		local spellId = ItemSpellId(entry.id)
		if not spellId then
			return true
		end
		return IsSpellSettled(entry, spellId)
	end

	--[[
	    A straggler the polls gave up on: an item or spell whose data loaded
	    without its tooltip or its spell's data is INCOMPLETE, and a quest without
	    a title is NO TITLE.
	]]
	local function UnsettledStatus(entry)
		if entry.problem then
			return STATUS_ERROR
		end
		if entry.kind == "quest" then
			return STATUS_NO_TITLE
		end
		if entry.kind == "spell" then
			return ReadName(GetSpellName, entry.id) and STATUS_INCOMPLETE or STATUS_NOT_ON_CLIENT
		end
		if TryRead(GetItemInfo, entry.id) then
			return STATUS_INCOMPLETE
		end
		return STATUS_NOT_ON_CLIENT
	end

	local function ResolveRow(run, index, status)
		local entry = run.ids[index]
		run.rows[index] = ROW_BUILDERS[entry.kind](status, entry, run.headers[entry.kind])
		run.resolved = run.resolved + 1
	end

	--[[
	    How far a run has got, for the status row beside its button: ids resolved
	    and ids in all, or nil for a file with no run in flight.
	]]
	function ns:GetDataValidationProgress(fileIndex)
		local run = validations[fileIndex]
		if not run or run.finished or not run.ids then
			return nil
		end
		return run.resolved, #run.ids
	end

	local function ReleaseRun(run)
		run.ids = {}
		run.rows = {}
		run.pending = {}
		run.missing = {}
		run.others = {}
		run.values = {}
	end

	--[[
	    A step that throws ends this file's validation and hands the error to the
	    run's callback, so the report runner writes it into the box and moves on
	    rather than waiting on a chain that will never finish.
	]]
	local function FailValidation(run, problem)
		local onFinish = run.onFinish
		run.generation = run.generation + 1
		run.finished = true
		run.onFinish = nil
		ReleaseRun(run)
		if onFinish then
			onFinish(nil, nil, tostring(problem))
		end
		NotifyValidation(run, true)
	end

	--[[
	    Every timer a run schedules carries the generation it was created under and
	    drops out once a newer one exists, so a second click on the button, or the
	    panel being switched off, retires the old chain rather than leaving two runs
	    writing the same box.
	]]
	local function ScheduleValidation(fileIndex, run, delay, step)
		local generation = run.generation
		C_Timer.After(delay, function()
			if run.generation ~= generation then
				return
			end
			local ok, problem = pcall(step, fileIndex, run)
			if not ok then
				FailValidation(run, problem)
			end
		end)
	end

	local function JoinColumns(...)
		local header = {}
		for index = 1, select("#", ...) do
			for _, column in ipairs((select(index, ...))) do
				header[#header + 1] = column
			end
		end
		return header
	end

	--[[
	    One kind's TSV block: its header row, a TABLE MISSING row for each of its
	    tables this client never built, then one row per id in id order, or for
	    "other" one row count per table, or for "value" one value per source. A
	    kind with nothing to show prints no block.
	]]
	local function AppendKindBlock(lines, run, kind, header)
		local rows = {}
		for _, source in ipairs(run.missing) do
			if source.kind == kind then
				local cells = { STATUS_TABLE_MISSING, source.table }
				AppendBlanks(cells, #header - #cells)
				rows[#rows + 1] = cells
			end
		end
		if kind == "other" then
			for _, cells in ipairs(run.others) do
				rows[#rows + 1] = cells
			end
		elseif kind == "value" then
			for _, cells in ipairs(run.values) do
				rows[#rows + 1] = cells
			end
		end
		for index, entry in ipairs(run.ids) do
			if entry.kind == kind then
				rows[#rows + 1] = run.rows[index]
			end
		end
		if #rows == 0 then
			return
		end
		if lines[#lines] ~= "" then
			lines[#lines + 1] = ""
		end
		lines[#lines + 1] = table.concat(header, "\t")
		for _, cells in ipairs(rows) do
			lines[#lines + 1] = table.concat(cells, "\t")
		end
	end

	-- Every row's STATUS cell tallied, TABLE MISSING rows included, for the run's summary line.
	local function CountStatuses(run)
		local counts = {}
		for _, cells in pairs(run.rows) do
			counts[cells[1]] = (counts[cells[1]] or 0) + 1
		end
		for _, cells in ipairs(run.others) do
			counts[cells[1]] = (counts[cells[1]] or 0) + 1
		end
		for _, cells in ipairs(run.values) do
			counts[cells[1]] = (counts[cells[1]] or 0) + 1
		end
		if #run.missing > 0 then
			counts[STATUS_TABLE_MISSING] = #run.missing
		end
		return counts
	end

	--[[
	    The report is the client header, a blank line, then one TSV block per kind.
	    It goes to the callback the run was started with, with the status tallies.
	]]
	local function FinishValidation(_, run)
		local lines = { GetClientHeader(), "" }
		local headers = run.headers
		AppendKindBlock(lines, run, "item", JoinColumns(ITEM_COLUMNS, headers.item or {}, EXTRA_ITEM_COLUMNS))
		AppendKindBlock(lines, run, "quest", JoinColumns(QUEST_COLUMNS, headers.quest or {}, QUEST_READER_COLUMNS))
		AppendKindBlock(lines, run, "spell", JoinColumns(SPELL_COLUMNS, headers.spell or {}, EXTRA_SPELL_COLUMNS))
		AppendKindBlock(lines, run, "area", JoinColumns(AREA_COLUMNS, headers.area or {}))
		AppendKindBlock(lines, run, "map", JoinColumns(MAP_COLUMNS, headers.map or {}))
		AppendKindBlock(lines, run, "mapArt", JoinColumns(MAP_ART_COLUMNS, headers.mapArt or {}))
		AppendKindBlock(lines, run, "other", OTHER_COLUMNS)
		AppendKindBlock(lines, run, "value", VALUE_COLUMNS)
		local counts = CountStatuses(run)
		local onFinish = run.onFinish
		run.finished = true
		run.onFinish = nil
		ReleaseRun(run)
		if onFinish then
			onFinish(table.concat(lines, "\n"), counts)
		end
		NotifyValidation(run, true)
	end

	local PollValidation

	--[[
	    Opens the next batch: an item or spell id the client does not know is
	    flagged on the spot, an area, map or map art settles at once since there is
	    nothing to ask the server for, and everything else is requested and left
	    for the polls.
	]]
	local function StartBatch(fileIndex, run)
		run.idlePolls = 0
		run.pending = {}
		local last = math.min(run.cursor + VALIDATE_BATCH_SIZE, #run.ids)
		for index = run.cursor + 1, last do
			local entry = run.ids[index]
			local exists, problem = true, nil
			if entry.kind == "item" then
				exists, problem = ItemExistsOnClient(entry.id)
			elseif entry.kind == "spell" and type(DoesSpellExist) == "function" then
				exists, problem = TryRead(DoesSpellExist, entry.id)
			end
			if problem then
				entry.problem = problem
				ResolveRow(run, index, STATUS_ERROR)
			elseif not exists then
				ResolveRow(run, index, STATUS_NOT_ON_CLIENT)
			elseif entry.kind == "area" then
				ResolveRow(run, index, AreaName(entry.id) and STATUS_OK or STATUS_NO_NAME)
			elseif entry.kind == "map" then
				ResolveRow(run, index, MapStatus(entry))
			elseif entry.kind == "mapArt" then
				ResolveRow(run, index, MapArtStatus(entry))
			else
				RequestEntry(entry)
				run.pending[#run.pending + 1] = index
			end
		end
		run.cursor = last
		NotifyValidation(run)
		ScheduleValidation(fileIndex, run, VALIDATE_POLL_SECONDS, PollValidation)
	end

	function PollValidation(fileIndex, run)
		local stillPending = {}
		local settled = 0
		for _, index in ipairs(run.pending) do
			local entry = run.ids[index]
			if IsSettled(entry) then
				ResolveRow(run, index, entry.problem and STATUS_ERROR or STATUS_OK)
				settled = settled + 1
			else
				stillPending[#stillPending + 1] = index
			end
		end
		run.pending = stillPending
		run.idlePolls = settled > 0 and 0 or run.idlePolls + 1

		if #run.pending > 0 and run.idlePolls >= VALIDATE_MAX_IDLE_POLLS then
			for _, index in ipairs(run.pending) do
				ResolveRow(run, index, UnsettledStatus(run.ids[index]))
			end
			run.pending = {}
		elseif #run.pending > 0 and run.idlePolls > 0 and run.idlePolls % VALIDATE_REASK_POLLS == 0 then
			for _, index in ipairs(run.pending) do
				RequestEntry(run.ids[index])
			end
		end

		if #run.pending > 0 then
			NotifyValidation(run)
			ScheduleValidation(fileIndex, run, VALIDATE_POLL_SECONDS, PollValidation)
		elseif run.cursor < #run.ids then
			StartBatch(fileIndex, run)
		else
			FinishValidation(fileIndex, run)
		end
	end

	--[[
	    onFinish(text, counts) receives the finished export and its STATUS tallies,
	    or onFinish(nil, nil, problem) when a step threw. A run that is stopped or
	    replaced never calls it.
	]]
	function ns:StartDataValidation(fileIndex, onFinish)
		local entry = (ns.DIAGNOSTIC_DATA_SOURCES or {})[fileIndex]
		if not entry then
			return
		end

		local run = validations[fileIndex] or { generation = 0 }
		validations[fileIndex] = run

		run.generation = run.generation + 1
		run.ids, run.headers, run.missing, run.others, run.values = CollectIds(entry)
		mapArtIndex = nil -- The character may have changed phase since the last run
		run.rows = {}
		run.pending = {}
		run.cursor = 0
		run.resolved = 0
		run.idlePolls = 0
		run.finished = false
		run.onFinish = onFinish
		run.notifiedResolved = nil
		run.notifiedAt = 0
		NotifyValidation(run, true)

		if #run.ids == 0 then
			FinishValidation(fileIndex, run)
			return
		end
		StartBatch(fileIndex, run)
	end

	--[[
	    Called when a run is stopped or the panel is switched off, so nothing is
	    left ticking. The bumped generation retires every pending timer, and a run
	    cut off mid-way is marked finished without ever calling its onFinish.
	]]
	function ns:StopDataValidation()
		for _, run in pairs(validations) do
			run.generation = run.generation + 1
			if not run.finished then
				run.finished = true
				run.onFinish = nil
				ReleaseRun(run)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Locale Context
--------------------------------------------------------------------------------

function ns:BuildLocaleContextReport()
	local lines = { GetClientHeader(), "" }
	lines[#lines + 1] = string.format("GetLocale: %s", tostring(GetLocale()))
	lines[#lines + 1] = string.format("textLocale CVar: %s", tostring(GetCVar("textLocale")))
	lines[#lines + 1] = string.format("audioLocale CVar: %s", tostring(GetCVar("audioLocale")))
	lines[#lines + 1] = string.format("Locale keys (ns.L): %d", CountKeys(ns.L))
	return table.concat(lines, "\n")
end

--------------------------------------------------------------------------------
-- Game Names
--------------------------------------------------------------------------------

do
	--[[
	    One line per ns.DIAGNOSTIC_NAME_LOOKUPS row: the name this client returns
	    through the row's own lookup, or NIL. A row with a request function names
	    something that loads late, so the report asks for it and polls with
	    Validate Data's cadence before settling it as NIL. Every timer carries the
	    run's generation, so Stop retires the chain.
	]]
	local NAME_POLL_SECONDS = 0.5
	local NAME_REASK_POLLS = 3
	local NAME_MAX_IDLE_POLLS = 12

	local nameRun = { generation = 0 }

	-- The row's name, or nil and the message when its lookup throws.
	local function ReadName(row)
		local ok, name = pcall(row.lookup)
		if not ok then
			return nil, tostring(name)
		end
		if name == nil or tostring(name) == "" then
			return nil, nil
		end
		return tostring(name), nil
	end

	local function PendingRows()
		local pending = {}
		for _, row in ipairs((ns.DIAGNOSTIC_NAME_LOOKUPS or {})) do
			if row.request and not ReadName(row) then
				pending[#pending + 1] = row
			end
		end
		return pending
	end

	local function RequestRows(rows)
		for _, row in ipairs(rows) do
			pcall(row.request)
		end
	end

	local function FinishNames(run)
		local lines = { GetClientHeader(), "" }
		local missing = 0
		for _, row in ipairs((ns.DIAGNOSTIC_NAME_LOOKUPS or {})) do
			local name, problem = ReadName(row)
			if not name then
				missing = missing + 1
			end
			lines[#lines + 1] = string.format(
				"[%s] %s (%s %s): %s",
				name and "OK" or "NIL",
				row.constant,
				row.kind,
				tostring(row.id),
				ShownText(name or problem or "")
			)
		end
		local onFinish = run.onFinish
		run.onFinish = nil
		if onFinish then
			onFinish(
				table.concat(lines, "\n"),
				missing == 0 and D.NAMES_ALL_FOUND or string.format(D.NAMES_SOME_NIL, missing)
			)
		end
	end

	local function ScheduleNames(run, delay, step)
		local generation = run.generation
		C_Timer.After(delay, function()
			if run.generation ~= generation then
				return
			end
			local ok, problem = pcall(step, run)
			if not ok then
				local onFinish = run.onFinish
				run.onFinish = nil
				run.generation = run.generation + 1
				if onFinish then
					onFinish(nil, nil, tostring(problem))
				end
			end
		end)
	end

	local function PollNames(run)
		local pending = PendingRows()
		if #pending == 0 then
			FinishNames(run)
			return
		end
		if #pending < run.pendingCount then
			run.pendingCount = #pending
			run.idlePolls = 0
		else
			run.idlePolls = run.idlePolls + 1
		end
		if run.idlePolls >= NAME_MAX_IDLE_POLLS then
			FinishNames(run)
			return
		end
		if run.idlePolls > 0 and run.idlePolls % NAME_REASK_POLLS == 0 then
			RequestRows(pending)
		end
		ScheduleNames(run, NAME_POLL_SECONDS, PollNames)
	end

	--[[
	    onFinish(text, note) receives the finished report and its status note, or
	    onFinish(nil, nil, problem) when a step threw. A stopped run never calls it.
	]]
	function ns:StartNameLookupReport(onFinish)
		nameRun.generation = nameRun.generation + 1
		nameRun.onFinish = onFinish
		nameRun.idlePolls = 0
		local pending = PendingRows()
		nameRun.pendingCount = #pending
		if #pending == 0 then
			ScheduleNames(nameRun, 0, FinishNames)
			return
		end
		RequestRows(pending)
		ScheduleNames(nameRun, NAME_POLL_SECONDS, PollNames)
	end

	function ns:StopNameLookupReport()
		nameRun.generation = nameRun.generation + 1
		nameRun.onFinish = nil
	end
end

--------------------------------------------------------------------------------
-- Report Runner
--------------------------------------------------------------------------------

do
	--[[
	    Every report the panel runs, by id, and the four tabs that group them.
	    The kit's own reports sit at fixed places and the add-on's
	    (ns.DIAGNOSTIC_REPORTS_OWN) slot in around them:

	      Settings      the add-on's probes, then Saved Variables, Other Add-ons
	      Code          Event Registration, API Endpoints, Options Tables, the
	                    add-on's own, then Library Versions
	      Data          one Validate Data per ns.DIAGNOSTIC_DATA_SOURCES entry;
	                    no entries, no tab
	      Localization  Locale Context, Game Names, then the add-on's own

	    The lists are built once, the first time anything asks, so the
	    manifests can load after the kit. Each tab's Run All runs its reports
	    in this order, and each report's own button runs just that one. The
	    Event Log, the Taint Log and the add-on's live tools are not reports,
	    so none is here.

	    A report either builds its text at once (build) or runs over several
	    frames (start, handed a callback taking the text, its note and any
	    problem, with stop to cancel it). note turns a built report's text into
	    the few words its status row shows; count = { tag, none, some } is the
	    common case, counting [tag] lines. A report with input = { field,
	    description } gets a box on its row; build is handed what the player
	    typed there (ns.diagnostics[field]), or nil.
	]]
	local function CountNote(spec)
		local pattern = "%[" .. spec[1] .. "%]"
		return function(text)
			local _, found = string.gsub(text, pattern, "")
			if found == 0 then
				return spec[2]
			end
			return string.format(spec[3], found)
		end
	end

	-- A data report's status note: OK first, then every other STATUS alphabetically, each with its count.
	local function DataNote(counts)
		local statusOK = ns.DIAGNOSTIC_STATUS_OK
		local parts = {}
		if counts[statusOK] then
			parts[1] = FormatNumber(counts[statusOK]) .. " " .. statusOK
		end
		local others = {}
		for status in pairs(counts) do
			if status ~= statusOK then
				others[#others + 1] = status
			end
		end
		table.sort(others)
		for _, status in ipairs(others) do
			parts[#parts + 1] = FormatNumber(counts[status]) .. " " .. tostring(status)
		end
		return parts[1] and table.concat(parts, ", ") or nil
	end

	local function Built(method)
		return function()
			return ns[method](ns)
		end
	end

	local KIT_REPORTS = {
		saved = { title = D.SAVED_TITLE, description = D.SAVED_DESCRIPTION, build = Built("BuildSavedVariablesReport") },
		addons = { title = D.ADDONS_TITLE, description = D.ADDONS_DESCRIPTION, build = Built("BuildAddOnReport") },
		events = {
			title = D.EVENTS_TITLE,
			description = D.EVENTS_DESCRIPTION,
			build = Built("RunEventChecks"),
			count = { "FAIL", D.EVENTS_ALL_PASS, D.EVENTS_SOME_FAIL },
		},
		-- No note on purpose: a [FAIL] on one half of a modern/legacy pair is the report working.
		api = { title = D.API_TITLE, description = D.API_DESCRIPTION, build = Built("RunApiChecks") },
		optionsTables = {
			title = D.OPTIONS_TABLES_TITLE,
			description = D.OPTIONS_TABLES_DESCRIPTION,
			build = Built("RunOptionsValidation"),
			count = { "FAIL", D.OPTIONS_TABLES_ALL_PASS, D.OPTIONS_TABLES_SOME_FAIL },
		},
		libs = { title = D.LIBS_TITLE, description = D.LIBS_DESCRIPTION, build = Built("BuildLibraryReport") },
		locale = {
			title = D.LOCALE_TITLE,
			description = D.LOCALE_DESCRIPTION,
			build = Built("BuildLocaleContextReport"),
		},
		names = {
			title = D.NAMES_TITLE,
			description = D.NAMES_DESCRIPTION,
			start = function(onFinish)
				ns:StartNameLookupReport(onFinish)
			end,
			stop = function()
				ns:StopNameLookupReport()
			end,
		},
	}

	local function AddReport(id, report)
		if ns.DIAGNOSTIC_REPORTS[id] then
			error("Diagnostics-Kit: two reports share the id " .. tostring(id), 0)
		end
		if report.count and not report.note then
			report.note = CountNote(report.count)
		end
		ns.DIAGNOSTIC_REPORTS[id] = report
	end

	-- The add-on's reports for one tab, added and listed in its order.
	local function AppendOwn(list, key)
		local own = ns.DIAGNOSTIC_REPORTS_OWN or {}
		for _, report in ipairs(own[key] or {}) do
			AddReport(report.id, report)
			list[#list + 1] = report.id
		end
	end

	local function StopDataValidation()
		ns:StopDataValidation()
	end

	local function BuildManifests()
		ns.DIAGNOSTIC_REPORTS = {}
		for id, report in pairs(KIT_REPORTS) do
			AddReport(id, report)
		end

		local settings = {}
		AppendOwn(settings, "settings")
		settings[#settings + 1] = "saved"
		settings[#settings + 1] = "addons"

		local code = { "events", "api", "optionsTables" }
		AppendOwn(code, "code")
		code[#code + 1] = "libs"

		local localization = { "locale", "names" }
		AppendOwn(localization, "localization")

		ns.DIAGNOSTIC_SECTIONS = {
			{ key = "settings", label = D.SECTION_SETTINGS, reports = settings },
			{ key = "code", label = D.SECTION_CODE, reports = code },
		}

		local sources = ns.DIAGNOSTIC_DATA_SOURCES or {}
		if #sources > 0 then
			local data = {}
			for index in ipairs(sources) do
				local id = "data" .. index
				AddReport(id, {
					dataIndex = index,
					description = D.VALIDATE_DESCRIPTION,
					start = function(onFinish)
						ns:StartDataValidation(index, function(text, counts, problem)
							onFinish(text, counts and DataNote(counts) or nil, problem)
						end)
					end,
					stop = StopDataValidation,
				})
				data[#data + 1] = id
			end
			table.insert(ns.DIAGNOSTIC_SECTIONS, { key = "data", label = D.SECTION_DATA, reports = data })
		end

		table.insert(
			ns.DIAGNOSTIC_SECTIONS,
			{ key = "localization", label = D.SECTION_LOCALIZATION, reports = localization }
		)
	end

	function ns:GetDiagnosticSections()
		if not ns.DIAGNOSTIC_SECTIONS then
			BuildManifests()
		end
		return ns.DIAGNOSTIC_SECTIONS
	end

	function ns:GetDiagnosticSection(key)
		for _, section in ipairs(ns:GetDiagnosticSections()) do
			if section.key == key then
				return section
			end
		end
		return nil
	end

	function ns:GetDiagnosticReport(id)
		ns:GetDiagnosticSections()
		return ns.DIAGNOSTIC_REPORTS[id]
	end

	-- A data report is titled by the file it checks, which depends on the folder this client loaded.
	function ns:GetDiagnosticReportTitle(id)
		local report = ns:GetDiagnosticReport(id)
		if report.dataIndex then
			local entry = ns.DIAGNOSTIC_DATA_SOURCES[report.dataIndex]
			return string.format(D.VALIDATE_TITLE, ns.DataSourceFileName(entry))
		end
		return report.title
	end

	--[[
	    A report's last state (waiting, running, done or stopped) and its note,
	    or nil before it has ever run. A data report that is running reports its
	    live id count instead, which is why the panel repaints on every
	    validation poll.
	]]
	function ns:GetDiagnosticReportStatus(id)
		local status = ns.diagnostics.status[id]
		if not status then
			return nil
		end
		local report = ns:GetDiagnosticReport(id)
		if status.state == "running" and report.dataIndex then
			local resolved, total = ns:GetDataValidationProgress(report.dataIndex)
			if resolved then
				return status.state, string.format(D.VALIDATE_PROGRESS, FormatNumber(resolved), FormatNumber(total))
			end
		end
		return status.state, status.note
	end

	local function SetStatus(id, state, note)
		ns.diagnostics.status[id] = { state = state, note = note }
	end

	local STATUS_LABELS = {
		waiting = D.STATUS_WAITING,
		running = D.STATUS_RUNNING,
		done = D.STATUS_DONE,
		stopped = D.STATUS_STOPPED,
	}

	function ns:GetDiagnosticStatusLabel(state)
		return STATUS_LABELS[state]
	end

	--[[
	    Every report opens with the client header; a tab's box prints it once at
	    the top and drops each report's own copy.
	]]
	local function StripHeader(text)
		text = tostring(text)
		local header = GetClientHeader()
		if string.sub(text, 1, #header) == header then
			return (string.gsub(string.sub(text, #header + 1), "^\n+", ""))
		end
		return text
	end

	-- A tab's box: the client header once, then one block per report that has finished.
	local function Compose(run)
		local lines = { GetClientHeader(), "" }
		for _, id in ipairs(run.ids) do
			local part = run.parts[id]
			if part then
				lines[#lines + 1] = "---- " .. ns:GetDiagnosticReportTitle(id) .. " ----"
				lines[#lines + 1] = part.text
				lines[#lines + 1] = ""
			end
		end
		return lines
	end

	local function Publish(run)
		local lines = Compose(run)
		if run.stopped then
			lines[#lines + 1] = D.REPORT_STOPPED
		end
		ns.diagnostics.outputs[run.target] = table.concat(lines, "\n")
		NotifyPanel()
	end

	local function SetProgress(run, text)
		ns.diagnostics.progress = { target = run.target, text = text }
	end

	--[[
	    One report at a time, a frame apart, so the panel repaints between them
	    and a long run never stalls one frame. A report with start (a data
	    file's batched validation, or Game Names) hands over and resumes the
	    chain from its callback. Every step checks the run's generation, so
	    Stop, or the panel being switched off, ends the chain. A report that
	    throws is written into the box as an error and the run goes on, so one
	    broken report never costs the rest.
	]]
	local currentRun
	local runGeneration = 0
	local RunNext

	local function Complete(run, id, text, note)
		run.parts[id] = { text = StripHeader(text) }
		SetStatus(id, "done", note)
		run.index = run.index + 1
		Publish(run)
		C_Timer.After(0, function()
			if run.generation == runGeneration then
				RunNext(run)
			end
		end)
	end

	function RunNext(run)
		local id = run.ids[run.index]
		if not id then
			currentRun = nil
			ns.diagnostics.running = nil
			SetProgress(run, #run.ids == 1 and D.PROGRESS_DONE_ONE or string.format(D.PROGRESS_DONE, #run.ids))
			Publish(run)
			return
		end

		SetStatus(id, "running")
		SetProgress(run, string.format(D.PROGRESS_RUNNING, run.index, #run.ids, ns:GetDiagnosticReportTitle(id)))
		NotifyPanel()

		local report = ns:GetDiagnosticReport(id)
		if report.start then
			local answered = false
			local function OnFinish(text, note, problem)
				if answered or run.generation ~= runGeneration then
					return
				end
				answered = true
				if problem then
					Complete(run, id, string.format(D.REPORT_ERROR, problem), D.REPORT_ERROR_NOTE)
				else
					Complete(run, id, text, note)
				end
			end
			local ok, problem = pcall(report.start, OnFinish)
			if not ok then
				if report.stop then
					report.stop()
				end
				OnFinish(nil, nil, tostring(problem))
			end
			return
		end

		C_Timer.After(0, function()
			if run.generation ~= runGeneration then
				return
			end
			local value = report.input and ns.diagnostics[report.input.field] or nil
			local ok, text = pcall(report.build, value)
			if not ok then
				Complete(run, id, string.format(D.REPORT_ERROR, tostring(text)), D.REPORT_ERROR_NOTE)
				return
			end
			local note
			if report.note then
				local noted, result = pcall(report.note, text)
				note = noted and result or nil
			end
			Complete(run, id, text, note)
		end)
	end

	--[[
	    target names the tab whose box the run writes to. One run at a time;
	    the panel disables every run button while one is going.
	]]
	local function StartRun(target, ids)
		if currentRun or #ids == 0 then
			return
		end
		runGeneration = runGeneration + 1
		local run = { target = target, ids = ids, index = 1, parts = {}, generation = runGeneration }
		for _, id in ipairs(ids) do
			SetStatus(id, "waiting")
		end
		currentRun = run
		ns.diagnostics.running = target
		Publish(run)
		RunNext(run)
	end

	function ns:RunDiagnosticSection(key)
		local section = ns:GetDiagnosticSection(key)
		if section then
			StartRun(key, section.reports)
		end
	end

	function ns:RunDiagnosticReport(key, id)
		StartRun(key, { id })
	end

	--[[
	    Keeps every report that finished, marks the rest stopped, and says so at
	    the foot of the box. The report at the run's index is the one in flight,
	    or the next one if the chain is between reports, so stopping it is safe
	    either way.
	]]
	function ns:StopDiagnosticRun()
		local run = currentRun
		if not run then
			return
		end
		runGeneration = runGeneration + 1
		local active = ns:GetDiagnosticReport(run.ids[run.index] or "")
		if active and active.stop then
			active.stop()
		end
		currentRun = nil
		ns.diagnostics.running = nil
		for _, id in ipairs(run.ids) do
			local status = ns.diagnostics.status[id]
			if status and (status.state == "waiting" or status.state == "running") then
				SetStatus(id, "stopped")
			end
		end
		run.stopped = true
		SetProgress(run, D.PROGRESS_STOPPED)
		Publish(run)
	end
end

--------------------------------------------------------------------------------
-- Diagnostic Tools Panel
--------------------------------------------------------------------------------

do
	--[[
	    A single runtime toggle gates the whole panel. When off, only the
	    warning text and the enable toggle are there; the tabs below are left
	    out of the table rather than grayed out. Left out, not hidden:
	    AceConfigDialog decides whether to draw a tab frame by reading hidden as
	    inherited from the parent rather than from each tab, so hidden tabs
	    still get an empty bordered frame. The add-on registers this builder
	    itself (ns.BuildDiagnosticsOptions, not its result), so every repaint
	    rebuilds the panel and the toggle takes effect on the next one.

	    Run Tests holds the live tools: the Event Log, the add-on's own
	    (ns.DIAGNOSTIC_LIVE_TOOLS), the Taint Log, and pointers to the game's
	    own tools and Funkeh's. Settings, Code, Data and Localization each have
	    a Run All, a row per report, and one box that shows whatever ran last on
	    that tab. Everything here reads ns.diagnostics as it draws, and the
	    runner repaints the panel as it goes.
	]]
	local UI = {}
	ns.DiagnosticsUI = UI

	local function Color(key)
		return ns.GetColor and ns.GetColor(key) or ""
	end

	local function DiagnosticsOn()
		return ns.diagnostics and ns.diagnostics.enabled == true
	end

	local function Running()
		return ns.diagnostics.running ~= nil
	end

	--[[
	    Row budgets, set on every build from the add-on's grid (Options-Kit's
	    ns.OPTIONS_ROW_WIDTH, which loads after the kit). AceGUI's TabGroup
	    insets its pane 60px narrower than a plain panel's, and a titled box (an
	    inline group with a name) insets another 20px, so rows here spend less
	    than ns.OPTIONS_ROW_WIDTH. Each budget keeps a little slack under what
	    fits: a row summing exactly to the pane sits on the wrap boundary and
	    can drop its last control onto a line of its own.
	]]
	local DEFAULT_ROW_WIDTH = 3.4
	UI.ROW_SLACK = 0.05
	UI.REPORT_BUTTON_WIDTH = 0.7
	UI.REPORT_INPUT_WIDTH = 0.9
	UI.LOG_BUTTON_WIDTH = 0.5
	UI.TAINT_BUTTON_WIDTH = 0.6
	UI.COPY_LABEL_WIDTH = 0.75

	local function SetWidths()
		UI.TAB_ROW_WIDTH = (ns.OPTIONS_ROW_WIDTH or DEFAULT_ROW_WIDTH) - 0.4
		UI.BOX_ROW_WIDTH = UI.TAB_ROW_WIDTH - 0.15
	end

	UI.Color = Color
	UI.Refresh = NotifyPanel

	function UI.Desc(text, order, hidden, width)
		return {
			type = "description",
			name = text,
			fontSize = "medium",
			width = width,
			order = order,
			hidden = hidden,
		}
	end

	function UI.HelpDesc(text, order, hidden)
		if type(text) == "function" then
			return UI.Desc(function()
				return Color("HELP") .. text() .. "|r"
			end, order, hidden)
		end
		return UI.Desc(Color("HELP") .. text .. "|r", order, hidden)
	end

	local function Spacer(order)
		return { type = "description", name = " ", order = order }
	end

	local function SectionHeader(text, order)
		return { type = "header", name = Color("TITLE") .. text .. "|r", order = order }
	end

	function UI.Box(name, order, args)
		return { type = "group", name = name, inline = true, order = order, args = args }
	end

	--[[
	    One line of cells in an unnamed inline group, which AceGUI always gives
	    a line to itself, so it pins its own row: a label on the left, its
	    controls on the right. Each cell's order is set here.
	]]
	function UI.Row(order, cells)
		local args = {}
		for index, cell in ipairs(cells) do
			cell.order = index
			args["cell" .. index] = cell
		end
		return { type = "group", name = "", inline = true, order = order, args = args }
	end

	function UI.Button(name, desc, width, func, disabled)
		return { type = "execute", name = name, desc = desc, width = width, func = func, disabled = disabled }
	end

	-- A read-only box beside its label: typing into it changes nothing, so it is there to copy from.
	function UI.CopyRow(label, desc, value, order)
		return UI.Row(order, {
			UI.Desc(Color("TEXT") .. label .. "|r", nil, nil, UI.COPY_LABEL_WIDTH),
			{
				type = "input",
				name = "",
				desc = desc,
				width = UI.BOX_ROW_WIDTH - UI.COPY_LABEL_WIDTH - UI.ROW_SLACK,
				get = function()
					return value
				end,
				set = function() end,
			},
		})
	end

	function UI.ReportOutput(getText, order, lines, hidden)
		return {
			type = "input",
			name = "",
			multiline = lines,
			width = "full",
			order = order,
			hidden = hidden,
			get = function()
				return getText() or ""
			end,
			set = function() end,
		}
	end

	----------------------------------------------------------------------------
	-- Run Tests Tab
	----------------------------------------------------------------------------

	local function EventLogState()
		if ns.diagnostics.logging then
			return Color("TITLE") .. D.EVENT_LOG_CAPTURING .. "|r"
		end
		if ns.diagnostics.log then
			return Color("HELP") .. string.format(D.EVENT_LOG_STOPPED, FormatNumber(#ns.diagnostics.log)) .. "|r"
		end
		return Color("HELP") .. D.EVENT_LOG_IDLE .. "|r"
	end

	local function NoEventLogReport()
		return ns.diagnostics.eventLogReport == nil
	end

	-- A CHAT_MSG_* event puts message bodies, whispers included, into the log.
	local function LogsChat()
		for _, event in ipairs(ns.EVENT_NAMES or {}) do
			if string.sub(event, 1, 9) == "CHAT_MSG_" then
				return true
			end
		end
		return false
	end

	local function BuildEventLogBox(order)
		local examples = ns.DIAGNOSTIC_EVENT_EXAMPLES
		local privacy = ns.DIAGNOSTIC_EVENT_PRIVACY or (LogsChat() and D.EVENT_LOG_PRIVACY)
		return UI.Box(D.EVENT_LOG_TITLE, order, {
			descIntro = UI.HelpDesc(examples and (D.EVENT_LOG_INTRO .. " " .. examples) or D.EVENT_LOG_INTRO, 1),
			rowControls = UI.Row(2, {
				UI.Desc(EventLogState, nil, nil, UI.BOX_ROW_WIDTH - 3 * UI.LOG_BUTTON_WIDTH - UI.ROW_SLACK),
				UI.Button(D.EVENT_LOG_START, D.EVENT_LOG_START_DESCRIPTION, UI.LOG_BUTTON_WIDTH, function()
					ns:StartEventLog()
					NotifyPanel()
				end, function()
					return ns.diagnostics.logging
				end),
				UI.Button(D.EVENT_LOG_STOP, D.EVENT_LOG_STOP_DESCRIPTION, UI.LOG_BUTTON_WIDTH, function()
					ns:StopEventLog()
					NotifyPanel()
				end, function()
					return not ns.diagnostics.logging
				end),
				UI.Button(D.EVENT_LOG_SHOW, D.EVENT_LOG_SHOW_DESCRIPTION, UI.LOG_BUTTON_WIDTH, function()
					ns.diagnostics.eventLogReport = ns:BuildEventLogReport()
					NotifyPanel()
				end),
			}),
			outputEventLog = UI.ReportOutput(function()
				return ns.diagnostics.eventLogReport
			end, 3, 8, NoEventLogReport),
			descCopy = UI.HelpDesc(D.COPY_HINT, 4, NoEventLogReport),
			descPrivacy = privacy and UI.HelpDesc(privacy, 5) or nil,
		})
	end

	local function TaintState()
		local level = ns:GetTaintLogState()
		return Color(level > 0 and "TITLE" or "HELP") .. string.format(D.TAINT_STATE, level) .. "|r"
	end

	local function BuildTaintBox(order)
		return UI.Box(D.TAINT_TITLE, order, {
			descIntro = UI.HelpDesc(D.TAINT_INTRO, 1),
			rowControls = UI.Row(2, {
				UI.Desc(TaintState, nil, nil, UI.BOX_ROW_WIDTH - 2 * UI.TAINT_BUTTON_WIDTH - UI.ROW_SLACK),
				UI.Button(D.TAINT_ON, D.TAINT_ON_DESCRIPTION, UI.TAINT_BUTTON_WIDTH, function()
					ns:SetTaintLog(true)
					NotifyPanel()
				end, function()
					return ns:GetTaintLogState() >= 2
				end),
				UI.Button(D.TAINT_OFF, D.TAINT_OFF_DESCRIPTION, UI.TAINT_BUTTON_WIDTH, function()
					ns:SetTaintLog(false)
					NotifyPanel()
				end, function()
					return ns:GetTaintLogState() == 0
				end),
			}),
			descHint = UI.HelpDesc(D.TAINT_HINT, 3),
		})
	end

	local function BuildGameToolsBox(order)
		return UI.Box(D.GAME_TOOLS_TITLE, order, {
			descIntro = UI.HelpDesc(D.GAME_TOOLS_INTRO, 1),
			rowEtrace = UI.CopyRow(D.ETRACE_NAME, D.ETRACE_DESCRIPTION, D.ETRACE_COMMAND, 2),
			rowScriptErrors = UI.CopyRow(D.SCRIPT_ERRORS_NAME, D.SCRIPT_ERRORS_DESCRIPTION, D.SCRIPT_ERRORS_COMMAND, 3),
		})
	end

	local function BuildExternalToolsBox(order)
		return UI.Box(D.TOOLS_TITLE, order, {
			descIntro = UI.HelpDesc(D.TOOLS_INTRO, 1),
			rowBugGrabber = UI.CopyRow(D.BUG_GRABBER_NAME, D.BUG_GRABBER_DESCRIPTION, D.BUG_GRABBER_URL, 2),
			rowBugSack = UI.CopyRow(D.BUG_SACK_NAME, D.BUG_SACK_DESCRIPTION, D.BUG_SACK_URL, 3),
			descHint = UI.HelpDesc(D.LINK_HINT, 4),
		})
	end

	--[[
	    The add-on's live tools sit between the Event Log and the Taint Log, in
	    manifest order. A tool's build returns its box, or nil where this client
	    has nothing for it to watch.
	]]
	local function BuildRunTestsGroup(order)
		local args = {
			descIntro = UI.Desc(D.RUN_TESTS_INTRO, 1),
			boxEventLog = BuildEventLogBox(2),
		}
		local nextOrder = 3
		for index, tool in ipairs(ns.DIAGNOSTIC_LIVE_TOOLS or {}) do
			args["boxLiveTool" .. index] = tool.build(nextOrder, UI)
			nextOrder = nextOrder + 1
		end
		args.boxTaint = BuildTaintBox(nextOrder)
		args.boxGameTools = BuildGameToolsBox(nextOrder + 1)
		args.boxExternalTools = BuildExternalToolsBox(nextOrder + 2)
		return { type = "group", name = D.TAB_RUN_TESTS, order = order, args = args }
	end

	----------------------------------------------------------------------------
	-- Report Tabs
	----------------------------------------------------------------------------

	local SECTION_TEXT = {
		settings = { tab = D.TAB_SETTINGS, intro = D.SETTINGS_INTRO, runAll = D.SETTINGS_RUN_ALL },
		code = { tab = D.TAB_CODE, intro = D.CODE_INTRO, runAll = D.CODE_RUN_ALL },
		data = { tab = D.TAB_DATA, intro = D.DATA_INTRO, runAll = D.DATA_RUN_ALL },
		localization = { tab = D.TAB_LOCALIZATION, intro = D.LOCALIZATION_INTRO, runAll = D.LOCALIZATION_RUN_ALL },
	}

	local STATE_COLORS = {
		waiting = "MUTED",
		running = "TITLE",
		done = "ON",
		stopped = "MUTED",
	}

	-- A report's last state in its color, then its note in silver, or nil before it has run.
	local function StatusText(id)
		local state, note = ns:GetDiagnosticReportStatus(id)
		if not state then
			return nil
		end
		local text = Color(STATE_COLORS[state]) .. ns:GetDiagnosticStatusLabel(state) .. "|r"
		if note then
			text = text .. Color("HELP") .. ": " .. note .. "|r"
		end
		return text
	end

	--[[
	    A report row's label: its name in white with its last state beside it,
	    then what it covers in silver. A data report goes by its manifest label
	    and names its file underneath, since the file differs by client.
	]]
	local function ReportLabel(id)
		local report = ns:GetDiagnosticReport(id)
		local title, about = report.title, report.description
		if report.dataIndex then
			local entry = ns.DIAGNOSTIC_DATA_SOURCES[report.dataIndex]
			title, about = entry.label, ns.DataSourceFileName(entry)
		end
		local status = StatusText(id)
		return Color("TEXT")
			.. tostring(title)
			.. "|r"
			.. (status and ("    " .. status) or "")
			.. "\n"
			.. Color("HELP")
			.. tostring(about)
			.. "|r"
	end

	--[[
	    A report with input gets a box between its label and its button. What
	    the player types is kept in ns.diagnostics[input.field], trimmed, with
	    an empty box stored as nil, and is cleared when the panel is switched
	    off.
	]]
	local function ReportInput(input)
		return {
			type = "input",
			name = "",
			desc = input.description,
			width = UI.REPORT_INPUT_WIDTH,
			disabled = Running,
			get = function()
				return ns.diagnostics[input.field] or ""
			end,
			set = function(_, value)
				value = value and value:match("^%s*(.-)%s*$") or ""
				ns.diagnostics[input.field] = value ~= "" and value or nil
			end,
		}
	end

	local function ReportRow(section, id, order)
		local report = ns:GetDiagnosticReport(id)
		local labelWidth = UI.TAB_ROW_WIDTH - UI.REPORT_BUTTON_WIDTH - UI.ROW_SLACK
		if report.input then
			labelWidth = labelWidth - UI.REPORT_INPUT_WIDTH
		end
		local cells = {
			UI.Desc(function()
				return ReportLabel(id)
			end, nil, nil, labelWidth),
		}
		if report.input then
			cells[#cells + 1] = ReportInput(report.input)
		end
		cells[#cells + 1] = UI.Button(
			report.dataIndex and D.REPORT_VALIDATE or D.REPORT_RUN,
			report.description,
			UI.REPORT_BUTTON_WIDTH,
			function()
				ns:RunDiagnosticReport(section.key, id)
			end,
			Running
		)
		return UI.Row(order, cells)
	end

	local function BuildSectionGroup(section, order)
		local text = SECTION_TEXT[section.key]
		local titles = {}
		for _, id in ipairs(section.reports) do
			titles[#titles + 1] = ns:GetDiagnosticReportTitle(id)
		end

		local args = {
			descIntro = UI.Desc(text.intro, 1),
			spaceRunAll = Spacer(2),
			buttonRunAll = UI.Button(
				text.runAll,
				string.format(D.RUN_ALL_DESCRIPTION, table.concat(titles, ", ")),
				"double",
				function()
					ns:RunDiagnosticSection(section.key)
				end,
				Running
			),
			buttonStop = {
				type = "execute",
				name = D.STOP,
				desc = D.STOP_DESCRIPTION,
				hidden = function()
					return ns.diagnostics.running ~= section.key
				end,
				func = function()
					ns:StopDiagnosticRun()
				end,
			},
			descProgress = UI.Desc(
				function()
					local progress = ns.diagnostics.progress
					return Color("HELP") .. (progress and progress.text or "") .. "|r"
				end,
				nil,
				function()
					local progress = ns.diagnostics.progress
					return not (progress and progress.target == section.key)
				end,
				"full"
			),
			spaceRows = Spacer(6),
			headerOutput = SectionHeader(D.OUTPUT_TITLE, 900),
			output = UI.ReportOutput(function()
				return ns.diagnostics.outputs[section.key]
			end, 901, 12),
			descCopy = UI.HelpDesc(D.COPY_HINT, 902),
		}
		args.buttonRunAll.order = 3
		args.buttonStop.order = 4
		args.descProgress.order = 5

		for index, id in ipairs(section.reports) do
			args["row" .. index] = ReportRow(section, id, 6 + index)
		end

		return { type = "group", name = text.tab, order = order, args = args }
	end

	----------------------------------------------------------------------------
	-- Panel
	----------------------------------------------------------------------------

	function ns.BuildDiagnosticsOptions()
		SetWidths()
		local args = {
			descWarning = UI.Desc(D.WARNING, 1),
			spaceEnable = Spacer(2),
			toggleEnable = {
				type = "toggle",
				name = D.ENABLE,
				desc = D.ENABLE_DESCRIPTION,
				width = "full",
				order = 3,
				get = function()
					return DiagnosticsOn()
				end,
				set = function(_, value)
					ns:SetDiagnosticsEnabled(value)
					NotifyPanel()
				end,
			},
		}

		if DiagnosticsOn() then
			args.runTests = BuildRunTestsGroup(10)
			for index, section in ipairs(ns:GetDiagnosticSections()) do
				args[section.key] = BuildSectionGroup(section, 10 + index)
			end
		end

		return {
			type = "group",
			name = D.TAB,
			childGroups = "tab",
			args = args,
		}
	end
end
