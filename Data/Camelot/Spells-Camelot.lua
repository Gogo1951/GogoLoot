local _, ns = ...

-- { [key] = spellId }
ns.SPELLS = {
	PICK_LOCK = 1804,
	PICK_POCKET = 921,
	SHADOWMELD = 20580,
}

--[[
How We Got the Data

Last Validated
	2026-12-18, wago.tools, WoW Forever 1.60.1.71542

Notes
	- The spells GogoLoot listens for or reads, hand-picked, each under the key the code uses.
	- PICK_LOCK is the Rogue's Pick Lock. A successful cast makes Automated Opening look through the bags again, so a box opens as soon as it is unlocked (Features/Automated-Opening.lua).
	- PICK_POCKET is the Rogue's Pick Pocket. A successful cast arms the pick-pocket sound for the loot window that follows (Features/Loot-Sounds.lua), and its name captions that sound's option (Options/Options-Loot-Sounds.lua).
	- SHADOWMELD is the Night Elf racial. Automated Opening waits while its aura is up, as it does in stealth (Features/Automated-Opening.lua).
	- The Lockpicking skill line Lockbox Tooltips reads is SKILL_LINE_IDS.LOCKPICKING in Game-IDs, not a spell.
	- Began as a copy of Data/Vanilla/.
	- Rechecked against this client's tables at build 1.60.1.71542: every spell is in SpellName under the name its key gives.

SQL (CMaNGOS)
	TODO: Add SQL Query

Wowhead
	None.

wago.tools
	https://wago.tools/db2/SpellName?build=1.60.1.70959
	https://wago.tools/db2/SpellName?build=1.60.1.71139
	https://wago.tools/db2/SpellName?build=1.60.1.71542

QuestieDB
	None.
]]
