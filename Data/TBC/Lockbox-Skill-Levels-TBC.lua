local _, ns = ...

-- { [itemId] = requiredLockpickingSkill }
ns.LOCKBOX_SKILL_LEVELS = {
	[16882] = 1, -- Battered Junkbox
	[5760] = 225, -- Eternium Lockbox
	[4633] = 25, -- Heavy Bronze Lockbox
	[16885] = 250, -- Heavy Junkbox
	[4634] = 70, -- Iron Lockbox
	[13875] = 175, -- Ironbound Locked Chest
	[31952] = 325, -- Khorium Lockbox
	[5758] = 225, -- Mithril Lockbox
	[4632] = 1, -- Ornate Bronze Lockbox
	[13918] = 250, -- Reinforced Locked Chest
	[4638] = 225, -- Reinforced Steel Lockbox
	[6354] = 1, -- Small Locked Chest
	[4637] = 175, -- Steel Lockbox
	[4636] = 125, -- Strong Iron Lockbox
	[29569] = 300, -- Strong Junkbox
	[16884] = 175, -- Sturdy Junkbox
	[6355] = 70, -- Sturdy Locked Chest
	[7209] = 1, -- Tazan's Satchel
	[12033] = 275, -- Thaurissan Family Jewels
	[5759] = 225, -- Thorium Lockbox
	[16883] = 70, -- Worn Junkbox
}

--[[
How We Got the Data

Last Validated
	2026-12-18, wago.tools, TBC Anniversary 2.5.6.71321

Notes
	- The Lockpicking skill each locked container needs, for the line Lockbox Tooltips adds to its tooltip (Features/Lockbox-Tooltips.lua).
	- One row for every ns.OPENABLE_ITEMS row whose lock a Rogue can pick. A container whose lock asks for something else, a key or another profession, has no row and so no tooltip line. Thieven' Kit is locked but has no pick-lock entry, so it has no row.
	- Each number is the item's lock's Pick Lock entry: ItemSparse's LockID, then that Lock row's entry with Type 2 and Index 1, whose Skill is the number stored here. Tazan's Satchel's lock also takes its key, Tazan's Key, and on this client its tooltip names only the key ("Requires Tazan's Key").
	- Pulled from this client's own tables at build 2.5.6.69795.
	- Values are numbers and the tooltip formats them with %d, so a box with no number is absent from the table, never present with a stand-in value.
	- Every row here must also be an ns.OPENING_UNLOCKED row in Openable-Items-TBC.lua; a test holds every folder to it.
	- Rechecked against this client's tables at build 2.5.6.71321: every number matches its lock's Pick Lock entry, and every pickable locked row has one.

SQL (CMaNGOS)
	TODO: Add SQL Query

Wowhead
	None.

wago.tools
	https://wago.tools/db2/Lock?build=2.5.6.69795
	https://wago.tools/db2/ItemSparse?build=2.5.6.70577
	https://wago.tools/db2/Lock?build=2.5.6.70577
	https://wago.tools/db2/ItemSparse?build=2.5.6.71321
	https://wago.tools/db2/Lock?build=2.5.6.71321

QuestieDB
	None.
]]
