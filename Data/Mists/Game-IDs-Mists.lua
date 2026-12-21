local _, ns = ...

-- { [key] = skillLineId }
ns.SKILL_LINE_IDS = {}

-- { [key] = itemId }
ns.ITEM_IDS = {
	BIND_PROBE = 6948, -- Hearthstone
}

-- { [quality] = itemId }, a real item at each quality for the options panels' Example lines
ns.SAMPLE_ITEM_IDS = {
	[0] = 3300, -- Rabbit's Foot
	[1] = 2589, -- Linen Cloth
	[2] = 1206, -- Moss Agate
	[3] = 12784, -- Arcanite Reaper
	[4] = 17073, -- Earthshaker
}

-- { [key] = soundKitId }, BAG_FULL_BY_RACE as { [raceFile] = { [sex] = soundKitId } }
ns.SOUND_KIT_IDS = {
	BAG_FULL_FALLBACK = 846, -- Inventory full, for a race with no voice line below
	PICK_POCKET = 1183, -- PickupBag
	BAG_FULL_BY_RACE = {
		["Human"] = { [2] = 1897, [3] = 2021 }, -- Human male, female
		["Orc"] = { [2] = 2308, [3] = 2363 }, -- Orc male, female
		["Dwarf"] = { [2] = 1609, [3] = 1673 }, -- Dwarf male, female
		["NightElf"] = { [2] = 2140, [3] = 2251 }, -- Night Elf male, female
		["Scourge"] = { [2] = 2076, [3] = 2196 }, -- Undead male, female
		["Tauren"] = { [2] = 2440, [3] = 2441 }, -- Tauren male, female
		["Gnome"] = { [2] = 1730, [3] = 1787 }, -- Gnome male, female
		["Troll"] = { [2] = 1842, [3] = 1952 }, -- Troll male, female
		["BloodElf"] = { [2] = 9589, [3] = 9590 }, -- Blood Elf male, female
		["Draenei"] = { [2] = 9504, [3] = 9505 }, -- Draenei male, female
	},
}

-- { [equipLocation] = { inventory slot, ... } }
ns.OPEN_SLOT_INVENTORY_SLOTS = {
	INVTYPE_HEAD = { 1 },
	INVTYPE_NECK = { 2 },
	INVTYPE_SHOULDER = { 3 },
	INVTYPE_CHEST = { 5 },
	INVTYPE_ROBE = { 5 },
	INVTYPE_WAIST = { 6 },
	INVTYPE_LEGS = { 7 },
	INVTYPE_FEET = { 8 },
	INVTYPE_WRIST = { 9 },
	INVTYPE_HAND = { 10 },
	INVTYPE_FINGER = { 11, 12 },
	INVTYPE_TRINKET = { 13, 14 },
	INVTYPE_CLOAK = { 15 },
	INVTYPE_WEAPON = { 16 },
	INVTYPE_2HWEAPON = { 16 },
	INVTYPE_WEAPONMAINHAND = { 16 },
	INVTYPE_WEAPONOFFHAND = { 17 },
	INVTYPE_SHIELD = { 17 },
	INVTYPE_HOLDABLE = { 17 },
	INVTYPE_RANGED = { 16 },
	INVTYPE_RANGEDRIGHT = { 16 },
}

--[[
How We Got the Data

Last Validated
	2026-12-18, wago.tools, MoP Classic 5.5.4.71317

Notes
	- The game IDs GogoLoot's code reads by key, hand-picked, each under the key the code uses.
	- SKILL_LINE_IDS is empty on this client. Elsewhere its LOCKPICKING key is the Lockpicking skill line, whose name is how Lockbox Tooltips finds the player's rank (Features/Lockbox-Tooltips.lua). Cataclysm retired the skill: SkillLine at build 5.5.4.70631 has no row 633, and the client names that ID "Unknown", so with no key here Lockbox Tooltips adds no line rather than "Requires Unknown".
	- ITEM_IDS.BIND_PROBE is the Hearthstone, a Bind on Pickup item every character carries. Diagnostics checks against it which C_Item.GetItemInfo return carries the bind type (Diagnostics/Manifests.lua).
	- SAMPLE_ITEM_IDS is one real item at each quality from Poor to Epic, so the options panels' Example lines show a real item link in the player's language (Options/Options-Automated-Rolls.lua, Options-Announcements.lua, Options-Automated-Opening.lua), and the sample toasts show the same five (Features/Loot-Toasts.lua). Options-Utilities-Item-Cache.lua asks the client for all five when the options open, so the links are ready.
	- SOUND_KIT_IDS.PICK_POCKET is the bag-pickup sound played for a pick-pocket loot window (Features/Loot-Sounds.lua) and previewed beside its option. BAG_FULL_BY_RACE is each race's "inventory is full" voice line, by sex as UnitSex returns it (2 male, 3 female), played when Automated Opening stops for a full bag (Features/Automated-Opening.lua); BAG_FULL_FALLBACK plays for a race with no row. This client adds the Blood Elf and Draenei rows.
	- OPEN_SLOT_INVENTORY_SLOTS is the inventory slot or slots each equip location fills, for Automated Rolls' Always Manual Roll When Item Slots Are Empty (ns.HasOpenGearSlot in Features/Automated-Rolls.lua). Rings and trinkets name both their slots, a one-hander names the main hand only, and ranged weapons name the main hand too (16), since this client has no ranged slot. Thrown weapons and relics have no row: both went in the ranged slot. Shirts, tabards, bags and ammo have no row either, so they never count.
	- Validate Data looks up ITEM_IDS and SAMPLE_ITEM_IDS as items. SKILL_LINE_IDS, SOUND_KIT_IDS and OPEN_SLOT_INVENTORY_SLOTS hold IDs and slots no client API looks up, so it only counts their rows.
	- Rechecked against this client's tables at build 5.5.4.71317: the bind probe and every sample item are in ItemSparse, each sample at the quality its key names, every sound kit is in SoundKit, SkillLine still has no row 633, and every equip location in OPEN_SLOT_INVENTORY_SLOTS is an InventoryType this client's Item table carries.

SQL (CMaNGOS)
	TODO: Add SQL Query

Wowhead
	None.

wago.tools
	https://wago.tools/db2/SoundKit?build=5.5.4.70631
	https://wago.tools/db2/SkillLine?build=5.5.4.70631
	https://wago.tools/db2/ItemSparse?build=5.5.4.70960
	https://wago.tools/db2/SoundKit?build=5.5.4.70960
	https://wago.tools/db2/SkillLine?build=5.5.4.71089
	https://wago.tools/db2/ItemSparse?build=5.5.4.71089
	https://wago.tools/db2/Item?build=5.5.4.71089
	https://wago.tools/db2/SoundKit?build=5.5.4.71089
	https://wago.tools/db2/SkillLine?build=5.5.4.71317
	https://wago.tools/db2/ItemSparse?build=5.5.4.71317
	https://wago.tools/db2/Item?build=5.5.4.71317
	https://wago.tools/db2/SoundKit?build=5.5.4.71317

QuestieDB
	None.
]]
