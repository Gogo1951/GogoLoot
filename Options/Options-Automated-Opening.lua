--------------------------------------------------------------------------------
-- GogoLoot Options — Automated Opening
--------------------------------------------------------------------------------

--[[
    The two hold-offs are toggles over saved strings: autoOpenWhere "ALWAYS" or
    "OUTSIDE_INSTANCES", autoOpenGroup "ALWAYS" or "SOLO_ONLY".

    Enable Ignore Notifications lives on the Openables List
    (Options-Openable-Items.lua), beside the Ignore settings it reports on.
    Lockboxes, whose tooltips work with nothing opening, is a child panel of
    its own (Options-Lockboxes.lua).
]]
local _, ns = ...
local L = ns.L
local Kit = ns.OptionsKit

local freeSlotValues, freeSlotSorting = {}, {}
for count = 1, 9 do
	freeSlotValues[count] = tostring(count)
	freeSlotSorting[count] = count
end

local function AutomatedOpeningOff()
	return not ns.db.profile.autoOpen
end

local function PausedExample()
	return ns.OptionsPrintedLine(L["MESSAGE_OPENING_PAUSED"]:format(ns.GetOpeningMinFreeSlots()))
end

--------------------------------------------------------------------------------
-- Options Table Builder
--------------------------------------------------------------------------------

---@return table
function ns.BuildAutomatedOpeningOptions()
	return {
		type = "group",
		name = L["TAB_AUTOMATED_OPENING"],
		args = {
			description = Kit.Desc(function()
				return L["AUTOMATED_OPENING_DESCRIPTION"]:format(ns.GetOpeningMinFreeSlots())
			end, 1),
			spacerAfterDesc = Kit.Spacer(2),
			autoOpen = ns.FeatureSwitch("autoOpen", 3),
			freeSlotsRow = Kit.SubLabelRow(3.5, AutomatedOpeningOff, L["AUTOMATED_OPENING_MIN_FREE_SLOTS"], {
				type = "select",
				desc = L["AUTOMATED_OPENING_MIN_FREE_SLOTS_DESCRIPTION"],
				values = freeSlotValues,
				sorting = freeSlotSorting,
				get = ns.GetOpeningMinFreeSlots,
				set = Kit.Set("profile", "autoOpenMinFreeSlots", function()
					ns.ScheduleOpeningScan(true)
				end),
			}),
			outsideInstancesRow = Kit.SubToggleRow(4, AutomatedOpeningOff, {
				type = "toggle",
				name = L["AUTOMATED_OPENING_ONLY_OUTSIDE_INSTANCES"],
				desc = L["AUTOMATED_OPENING_ONLY_OUTSIDE_INSTANCES_DESCRIPTION"],
				get = function()
					return ns.db.profile.autoOpenWhere == "OUTSIDE_INSTANCES"
				end,
				set = function(_, value)
					ns.db.profile.autoOpenWhere = value and "OUTSIDE_INSTANCES" or "ALWAYS"
					ns.ScheduleOpeningScan(true)
					ns.RefreshSettings()
				end,
			}),
			soloOnlyRow = Kit.SubToggleRow(5, AutomatedOpeningOff, {
				type = "toggle",
				name = L["AUTOMATED_OPENING_ONLY_SOLO"],
				desc = L["AUTOMATED_OPENING_ONLY_SOLO_DESCRIPTION"],
				get = function()
					return ns.db.profile.autoOpenGroup == "SOLO_ONLY"
				end,
				set = function(_, value)
					ns.db.profile.autoOpenGroup = value and "SOLO_ONLY" or "ALWAYS"
					ns.ScheduleOpeningScan(true)
					ns.RefreshSettings()
				end,
			}),
			fishingPoleRow = Kit.SubToggleRow(6, AutomatedOpeningOff, {
				type = "toggle",
				name = L["AUTOMATED_OPENING_WITH_FISHING_POLE"],
				desc = L["AUTOMATED_OPENING_WITH_FISHING_POLE_DESCRIPTION"],
				get = function()
					return ns.db.profile.autoOpenWithFishingPole
				end,
				set = function(_, value)
					ns.db.profile.autoOpenWithFishingPole = value and true or false
					ns.ScheduleOpeningScan(true)
					ns.RefreshSettings()
				end,
			}),
			pausedExampleRow = Kit.Example(7, AutomatedOpeningOff, PausedExample),
		},
	}
end
