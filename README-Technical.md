# GogoLoot // Technical Reference

> Code map for working on GogoLoot: where things live, how they connect, and the traps. Where this and the code disagree, the code wins.

## File Map

```
GogoLoot/
├── .github/
│   ├── ISSUE_TEMPLATE/config.yml                   New issue page links; per add-on, not CI-checked
│   ├── ISSUE_TEMPLATE/defect.yml                   Copied from Common-Core; CI fails on drift
│   ├── ISSUE_TEMPLATE/request.yml                  Copied from Common-Core; CI fails on drift
│   ├── workflows/ci.yml                            Calls Common-Core: shared-file and kit drift, .pkgmeta library parity, luac, luacheck, StyLua, Tests
│   ├── workflows/issue-labels.yml                  Calls Common-Core: fills a new issue's missing Area, Priority or Type label
│   └── workflows/package.yml                       Calls Common-Core: refreshes Includes/Libraries from .pkgmeta, CurseForge and Wago release on a tag
├── .gitattributes
├── .gitignore
├── .luacheckrc                                     Lua 5.1 std, the explicit WoW read_globals list, the add-on's only writable globals
├── .pkgmeta                                        Library externals; ignore list strips dev files, Tests, Data/Wrath and Data/Mainline
├── GogoLoot_Vanilla.toc                            Classic Era and Season of Discovery
├── GogoLoot_TBC.toc                                TBC Anniversary
├── GogoLoot_Camelot.toc                            WoW Forever
├── GogoLoot_Mists.toc                              MoP Classic
├── Data/
│   ├── Flavor.lua                                  Common-Core canonical copy: ns.FLAVOR from X-Flavor, ns.EXPANSION, ns.IS_DISCOVERY, ns.DATA_FOLDER
│   ├── Data.lua                                    Binds ns.L; constants, enums, palette, Character Rules stat and gear rows, ns.OPTIONS_REGISTRY
│   ├── {Folder}/                                   Vanilla, Discovery, TBC, Camelot, Wrath, Mists, Mainline; same seven files in each
│   │   ├── Character-Rule-Stats-{Folder}.lua       Offered stat keys; Equip spell rows only in Vanilla, Discovery, TBC
│   │   ├── Character-Rule-Gear-Types-{Folder}.lua  Armor, Item Types and weapon rows, class starters, Sanity Check drops; empty in Wrath, Mainline
│   │   ├── Default-Item-Lists-{Folder}.lua         Seed rows for Item Overrides and the Ignore List
│   │   ├── Game-IDs-{Folder}.lua                   Lockpicking skill line, bind-probe and sample items, sound kit IDs, open-slot inventory slots
│   │   ├── Lockbox-Skill-Levels-{Folder}.lua       Lockpicking skill each lockbox needs
│   │   ├── Openable-Items-{Folder}.lua             Every openable with its default and reason, plus required levels
│   │   └── Spells-{Folder}.lua                     Pick Lock, Pick Pocket, Shadowmeld spell IDs
│   └── Default-Settings.lua                        AceDB defaults, ns.DATABASE_DEFAULTS: profile, global, char
├── Diagnostics/                                    Diagnostic Tools; Diagnostics-Kit.lua is the Common-Core kit, CI byte-checked; GogoLoot's own part is Manifests.lua: reports, API checks, event-log classes, name lookups, data manifest
├── Features/
│   ├── Core.lua                                    Version, AceDB init, prune, Open Sesame takeover, list seeding, ApplyProfile, dispatcher, ns.EVENT_NAMES
│   ├── Utilities.lua                               API shims (keyring, item family, chat filter, item-tooltip hook), colors, player names, item and link helpers, loot window lookup
│   ├── Utilities-Timers.lua                        Named timers: ns:After, ns:CancelTimer, ns:IsTimerPending
│   ├── Utilities-Bags.lua                          Free general-purpose slots, the free-slot minimum, slot item ID, icons, inventory-full warning
│   ├── Utilities-Scan-Tooltip.lua                  The one hidden scan tooltip: locks, quest starters, trade clock, Validate Data lines
│   ├── Utilities-Chat-Lines.lua                    Client format strings as patterns: loot, roll and trade-clock lines, link quality
│   ├── Handover-Kit.lua                            Common-Core kit, CI byte-checked: takes the retired Open Sesame over (TakeOver)
│   ├── Announcements.lua                           PrintMessage, Announce, AnnounceParts, status channel and its quiet window, welcome
│   ├── Announcements-Trade.lua                     Trade snapshot and summary
│   ├── Announcements-Trade-Checkbox.lua            Trade-window checkbox mirroring Enable Trade Announcements
│   ├── Auto-Loot.lua                               Enforces the autoLootDefault CVar for Speedy Loot and Automated Opening
│   ├── Openable-Items.lua                          Open or Ignore per item: data defaults plus the player's saved changes
│   ├── Loot-Sounds.lua                             Rare-loot chime, Pick Pocket sound, ns.CurrentLootSource (corpse or bag item)
│   ├── Speedy-Loot.lua                             The slot-emptying LOOT_READY handler, loot window held hidden
│   ├── Automated-Opening.lua                       Scan, queue, open; safety gates and hold-offs
│   ├── Opening-Notices.lua                         Chat notices about a container just looted
│   ├── Lockbox-Tooltips.lua                        Lockpicking line on lockbox tooltips; not in the Mists TOC
│   ├── Loot-Toasts-Winning-Rolls.lua               Winning roll per item from roll lines; feeds toasts and the winner summary
│   ├── Roll-Audit.lua                              Every group roll this instance, from roll lines; the menu's Roll Audit
│   ├── Loot-Toasts-Filters.lua                     Mine and Group filter verdict per item
│   ├── Loot-Toasts.lua                             Toast stack: rows, pool, samples
│   ├── Loot-Toasts-Handle.lua                      Toast anchor, drag handle, per-profile introduction
│   ├── Loot-Toasts-Money.lua                       Coin and currency toasts
│   ├── Standard-Loot-Messages.lua                  Takes Item and Money Loot off General while toasts stand in
│   ├── Blizzard-Roll-Won-Window.lua                WoW Forever's own loot pop-ups (roll won, loot received, boss loot), each held back while toasts stand in
│   ├── Master-Looter.lua                           Loot-method wrappers, WillAutoMasterLoot, destinations, pop-up trigger
│   ├── Master-Looter-Distribution.lua              Distribution engine, GiveMasterLoot hook, Pending Hand-out Registry
│   ├── Character-Rules.lua                         Per-character gear verdict for Automated Rolls
│   ├── Character-Rule-Stats.lua                    Offered stats, and an item's stats from GetItemStats plus tooltip
│   ├── Roll-Messages.lua                           Hide Roll Messages chat filter, winner summary
│   ├── Automated-Rolls.lua                         Roll decision, cold-item retry, Safety Warning, on-by-default notice
│   ├── Roll-Preview-Tooltip.lua                    Party and Raid roll answer on item tooltips
│   ├── Roll-Macro.lua                              Keeps the General Roll Macro; combat-deferred
│   ├── Raid-Roll-Winner.lua                        Names a raid roll's winner; add-on message claims pick one poster
│   ├── Tint-Tradable-Gear.lua                      Tints still-tradable BoP gear through per-bag-add-on adapters
│   ├── Menu-Kit.lua                                Common-Core kit, CI byte-checked: menu plates, rows, opening, placing, clicks
│   ├── Quick-Settings-Window.lua                   Quick Settings window on becoming master looter, a Menu-Kit window
│   ├── Minimap-Menu.lua                            Mini-map menu entries and flyouts, Roll Audit flyout
│   ├── Minimap-Button.lua                          LDB launcher, LibDBIcon on ns.db.profile.minimap, icon state
│   ├── Roll-Calls.lua                              Parked: roll engine for the loot windows
│   ├── Loot-Master.lua                             Parked: Roll List, Floor Loot, Roll All, trade fill
│   ├── Drops-By-Boss.lua                           Parked: drops per boss for the Loot Tracker
│   ├── Loot-Windows.lua                            Parked: shared loot-window kit
│   ├── Loot-Master-Window.lua                      Parked: Loot Master window
│   └── Loot-Tracker-Window.lua                     Parked: Loot Tracker window
├── Includes/
│   ├── Images/GogoLoot.tga                         Add-on list icon
│   ├── Images/Menu-Arrow.tga                       Menu-Kit sub-menu arrow
│   ├── Images/Menu-Plate.tga                       Menu-Kit plate
│   ├── Images/Toast-Icon-Art-Mask.tga              Rounds a toast icon's art
│   ├── Images/Toast-Icon-Border-Mask.tga           Rounds a toast icon's quality frame
│   ├── Sounds/Loot-Threshold-Warning.ogg           Automated Rolls Safety Warning
│   ├── Sounds/item-pick-up.ogg                     Rare-loot chime
│   └── Libraries/                                  Vendored; release rebuilds from .pkgmeta externals; never hand-edited
├── Locales/                                        AceLocale, eleven locales; enUS.lua is the source
├── Options/
│   ├── Options-Kit.lua                             Common-Core kit, CI byte-checked: grid, rows, RegisterPanel, OpenOptionsPanel, RefreshSettings
│   ├── Options-Utilities.lua                       Feature records (ns.FEATURES), Kit.SetText strings, feature-off line, samples
│   ├── Options-Utilities-Dropdown-Watch.lua        Closes a dropdown list scrolled out of view
│   ├── Options-Utilities-Item-Cache.lua            Item cache warming, on-demand GET_ITEM_INFO_RECEIVED watcher
│   ├── Options-Utilities-Item-List-Filter.lua      Item kind sections, New section, text and kind filters
│   ├── Options-Utilities-Item-Lists.lua            Shared item-list builder: Add from Bags, rows
│   ├── Options-Utilities-Item-List-Widgets.lua     Custom AceGUI filter and add widgets
│   ├── Options-General.lua                         Root panel: welcome, Features section, commands
│   ├── Options-Speedy-Loot.lua
│   ├── Options-Automated-Rolls.lua
│   ├── Options-Item-Overrides.lua                  Child of Automated Rolls: per-item roll actions
│   ├── Options-Character-Rules.lua                 Child of Automated Rolls: per-character tree of type and stat boxes
│   ├── Options-Master-Looter.lua                   Automated Master Looting; exports the loot method and threshold picks to Quick Settings
│   ├── Options-Master-Looter-Ignore-List.lua       Child of Master Looter: items left to the player
│   ├── Options-Roll-Macro.lua                      Roll Macro and Raid Roll Winner
│   ├── Options-Sanity-Check.lua                    Child of Automated Rolls: sample drops and their verdicts
│   ├── Options-Tooltip-Roll-Preview.lua            Child of Automated Rolls: the Automated Roll Preview Tooltips switch
│   ├── Options-Automated-Opening.lua
│   ├── Options-Openable-Items.lua                  Child of Automated Opening: the Openables List
│   ├── Options-Lockboxes.lua                       Child of Automated Opening: lockbox tooltips and notices
│   ├── Options-Loot-Toasts.lua
│   ├── Options-Loot-Toast-Filters.lua              Child of Loot Toasts: Mine and Group grid
│   ├── Options-Loot-Sounds.lua
│   ├── Options-Announcements.lua                   Loot Announcements
│   ├── Options-Profiles.lua                        Stock AceDBOptions table, returned unmodified
│   ├── Options-Feedback-Support.lua                Links and version
│   ├── Options.lua                                 FEATURE_PANELS tree order, registration at ADDON_LOADED, /gogo
│   └── Options-Loot-Master.lua                     Parked: Loot Master panel
├── Tests/                                          Offline suite, run on Lua 5.1; in no TOC, stripped from the zip
│   ├── Fakes/WoW.lua                               WoW and Ace surface the suite runs against
│   └── Run.lua                                     FILES load list, PARKED_FILES, assertions, every test
├── LICENSE
├── README.md                                       Player-facing
├── README-Notes.md                                 Recorded Style Guide exceptions
├── README-Technical.md                             This map
└── README-Testing.md                               Manual in-game test plan
```

- **Load order** (every TOC): Includes, Locales, Data, Features, Diagnostics, Options. Load-bearing: files capture namespace members at file scope (`local Kit = ns.OptionsKit`, `local GetColor = ns.GetColor`, `ns.BuildFormatPattern(...)` patterns, `ns.L` bound at the top of `Data/Data.lua`), so a file loads after whatever defines what it captures.
- **Data block**: `Data/Flavor.lua` first (folder files branch on `ns.IS_DISCOVERY`), `Data/Default-Settings.lua` last (its defaults read `ns.GREED` and friends from `Data/Data.lua`).
- **Diagnostics block**: `Diagnostics/Diagnostics-Kit.lua` first, then `Diagnostics/Manifests.lua`. The kit reads the manifests only when a report runs or the panel draws, and builds its own panel (`ns.BuildDiagnosticsOptions`), which `Options/Options.lua` registers if defined. Nothing in it captures `ns.OptionsKit`, so no Diagnostics file sits in the Options block.
- **Libraries**: `AceConfigCmd-3.0` loads before `AceConfig-3.0.lua`, which `LibStub`s it at file scope.
- **`## OptionalDeps: Open-Sesame`** (every TOC): loads Open Sesame's `OpenSesameDB` before `ADDON_LOADED` for GogoLoot, so Handover-Kit can copy it (Open Sesame Handover).
- **TOC differences**: the four TOCs match line for line except `## Interface`, `## X-Flavor` and the data-folder lines. The Vanilla TOC lists both `Data/Vanilla/` and `Data/Discovery/`; each file returns early on the wrong `ns.IS_DISCOVERY`. The Mists TOC leaves out `Features/Lockbox-Tooltips.lua` (no Lockpicking skill line). A test holds all of this, `leftOut` included.
- **Folders in no TOC**: `Data/Wrath/` and `Data/Mainline/` (also stripped by `.pkgmeta`). The seven parked files are in no TOC but ship in the zip (README-Notes exception).
- **Features read at call time across the load order**: `Features/Loot-Toasts-Handle.lua` loads before `Features/Menu-Kit.lua` and calls `ns.MenuKit.WindowTitle` only inside `ApplyUnlocked`; `Features/Quick-Settings-Window.lua` calls `ns.LootMethodValues` / `ns.LootThresholdValues`, which `Options/Options-Master-Looter.lua` defines later. Neither may capture them at file scope.
- **Globals**: `GogoLootDB`, `SLASH_GOGOLOOT1`, `SlashCmdList.GOGOLOOT`, plus six named frames: `GogoLootEventFrame`, `GogoLootTradeAnnounceCheckbox`, `GogoLootLootToastAnchor`, `GogoLootScanTooltip`, `GogoLootMenu` and `GogoLootQuickSettings` (the anchor and both menus sit in `UISpecialFrames` by name, so Escape closes them; the scan tooltip's reason is under Scan Tooltip). Parked files add `GogoLootLootMasterFrame`, `GogoLootLootTrackerFrame`, `GogoLootDropsCopyFrame`, `GogoLootDisqualifyDialog` and `StaticPopupDialogs.GOGOLOOT_VOID_ROLLS`. Everything else lives on `ns`. LibDBIcon names the mini-map button frame itself. The kits add their own: `GogoMenuKitOwner` (Menu-Kit; the one global every Gogo add-on's copy shares, holding whichever Gogo menu or window is open, so opening one closes another add-on's), `StaticPopupDialogs.GogoLootMenuKitConfirm` (`Kit.Confirm`), and Handover-Kit's `StaticPopupDialogs.GOGO_HANDOVER_*_GogoLoot` popups.

## Architecture

### Event Loop

- **Files**: `Features/Core.lua` (dispatcher, `ns.EVENT_NAMES`), `Diagnostics/Diagnostics-Kit.lua` (Event Registration probe, Event Log tap target).
- **One frame**: `GogoLootEventFrame`. `ns.eventHandlers[event]` lists handlers in registration order, which is TOC order. Modules never call `frame:RegisterEvent`. The copied kits are the exception, since they know nothing of the dispatcher: Menu-Kit's own frames take `PLAYER_REGEN_DISABLED` (closes every menu), `GLOBAL_MOUSE_DOWN` and `GET_ITEM_INFO_RECEIVED`; Handover-Kit's take one `PLAYER_ENTERING_WORLD` each. None is in `ns.EVENT_NAMES`.
- **`ns:RegisterModuleEvent(event, handler, unit?)`**: registers the event the first time it is asked for, appends the handler every time.
- **Drift guard**: an event missing from `ns.EVENT_NAMES` prints a developer warning once, before the validity check (so a client-missing event warns too). `ns.EVENT_NAMES` is alphabetical and is what the kit's Event Registration probe and Event Log read, so they see on-demand registrations absent from the live table. The Event Log's privacy line is GogoLoot's own (`ns.DIAGNOSTIC_EVENT_PRIVACY`, `Diagnostics/Manifests.lua`), so the kit never checks for chat events itself.
- **Invalid events**: `C_EventUtils.IsEventValid` false drops event and handler silently, because `RegisterEvent` would throw and stop the asking file mid-load. Only the Diagnostics probe reports it.
- **Unit filters**: `unit` registers through `RegisterUnitEvent`. One filter per event: the first registration's unit wins; a different unit later warns once (`eventUnits`, `warnedUnitConflicts`). Both `UNIT_SPELLCAST_SUCCEEDED` users ask for `"player"`.
- **Fan-out**: each handler runs through `securecallfunction`; an error reaches the error handler and later handlers still run.
- **Diagnostics tap**: `OnEvent` reads `ns.diagnostics.logging` unguarded; `Diagnostics/Diagnostics-Kit.lua` creates `ns.diagnostics` at file scope, so the kit loads on every flavor.
- **Early warnings**: `PrintDeveloperWarning` falls back to `print`; `ns:PrintMessage` doesn't exist until `Features/Announcements.lua` loads.
- **`ns:UnregisterModuleEvent`**: removes from the live list `OnEvent` walks with `ipairs`. Its two callers, `Options/Options-Utilities-Item-Cache.lua` and the sample toasts in `Features/Loot-Toasts.lua`, never unregister inside the handler: each does it from a named-timer callback, and the samples also straight from a rebuild (`ns.RefreshLootToastSamples`).
- **`LOOT_READY` order**: Speedy Loot's handler empties the slots; see Speedy Loot.
- **Probe isolation**: the Event Registration probe registers each `ns.EVENT_NAMES` entry on a separate, handler-less frame, never the dispatcher.
- **Parked events**: `ns.EVENT_NAMES` also lists events only parked files register: `ENCOUNTER_END`, `CHAT_MSG_RAID_WARNING`, `CHAT_MSG_PARTY*`, `CHAT_MSG_RAID*`, `CHAT_MSG_INSTANCE_CHAT*`. `CHAT_MSG_SYSTEM` and `CHAT_MSG_ADDON` are live (Raid Roll Winner).
- **Who listens** (live files, registration order within each):
  - `Features/Core.lua`: `ADDON_LOADED`, name-guarded (see Saved Variables → Load Sequence for what it runs); `PLAYER_LOGIN`, `PLAYER_LEVEL_UP` (saves `char.level`).
  - `Features/Announcements.lua`: `LOADING_SCREEN_ENABLED`/`_DISABLED` (status channel quiet window), `PLAYER_LOGIN` (welcome).
  - `Features/Announcements-Trade.lua`: `TRADE_ACCEPT_UPDATE`, `TRADE_REQUEST_CANCEL`, `UI_INFO_MESSAGE`, `TRADE_SHOW`.
  - `Features/Announcements-Trade-Checkbox.lua`: `TRADE_SHOW`, `TRADE_CLOSED`.
  - `Features/Auto-Loot.lua`: `PLAYER_ENTERING_WORLD`.
  - `Features/Loot-Sounds.lua`: `UNIT_SPELLCAST_SUCCEEDED` (player), `LOOT_OPENED`, `LOOT_CLOSED`, `CHAT_MSG_LOOT`.
  - `Features/Speedy-Loot.lua`: `LOOT_READY`, `LOOT_OPENED`, `LOOT_BIND_CONFIRM`, `LOOT_CLOSED`, `UI_ERROR_MESSAGE`, plus loot-window hooks (see Speedy Loot).
  - `Features/Automated-Opening.lua`: its scan triggers, `UNIT_SPELLCAST_SUCCEEDED` (player), `UI_ERROR_MESSAGE`, `LOOT_READY`/`LOOT_OPENED`; see Automated Opening.
  - `Features/Opening-Notices.lua`, `Features/Loot-Toasts-Winning-Rolls.lua`: `CHAT_MSG_LOOT`.
  - `Features/Roll-Audit.lua`: `CHAT_MSG_LOOT`, `PLAYER_ENTERING_WORLD`.
  - `Features/Lockbox-Tooltips.lua`, `Features/Loot-Toasts-Handle.lua`, `Features/Character-Rule-Stats.lua`: `PLAYER_LOGIN`.
  - `Features/Loot-Toasts.lua`: `CHAT_MSG_LOOT`, `BAG_UPDATE_DELAYED`; `GET_ITEM_INFO_RECEIVED` on demand, while a sample toast waits for its item's name.
  - `Features/Loot-Toasts-Money.lua`: `CHAT_MSG_MONEY`, `CHAT_MSG_CURRENCY`.
  - `Features/Standard-Loot-Messages.lua`: `PLAYER_ENTERING_WORLD`, `UPDATE_CHAT_WINDOWS`.
  - `Features/Blizzard-Roll-Won-Window.lua`: `PLAYER_ENTERING_WORLD`.
  - `Features/Master-Looter.lua`: `PARTY_LOOT_METHOD_CHANGED`, `GROUP_ROSTER_UPDATE`, `PLAYER_ENTERING_WORLD`, `ZONE_CHANGED_NEW_AREA`.
  - `Features/Master-Looter-Distribution.lua`: `LOOT_OPENED`, `LOOT_CLOSED`, `LOOT_SLOT_CLEARED`, `UI_ERROR_MESSAGE`, plus `hooksecurefunc("GiveMasterLoot")`.
  - `Features/Automated-Rolls.lua`: `START_LOOT_ROLL`, `CONFIRM_LOOT_ROLL`, `CANCEL_LOOT_ROLL`, `PLAYER_ENTERING_WORLD`, `PLAYER_LOGIN`.
  - `Features/Roll-Messages.lua`: no event; a `CHAT_MSG_LOOT` chat filter.
  - `Features/Roll-Macro.lua`: `PLAYER_ENTERING_WORLD`, `PLAYER_REGEN_ENABLED`.
  - `Features/Raid-Roll-Winner.lua`: `PLAYER_LOGIN`, `CHAT_MSG_SYSTEM`, `CHAT_MSG_ADDON`.
  - `Features/Tint-Tradable-Gear.lua`: `ADDON_LOADED` (every add-on's), `PLAYER_LOGIN`, `BAG_UPDATE_DELAYED`.
  - `Options/Options-Utilities-Item-Cache.lua`: `GET_ITEM_INFO_RECEIVED`, on demand, self-unregistering.

### Combat Lockdown

- **Files**: `Features/Automated-Opening.lua`, `Features/Roll-Macro.lua`, `Options/Options-Kit.lua`. Nothing else outside Diagnostics' read-only probes tests combat.
- **Refuses**: `ns:OpenOptionsPanel` in `Options/Options-Kit.lua`, the kit's standard guard (string from `Kit.SetText` in `Options/Options-Utilities.lua`). Every opener (slash, mini-map) goes through it.
- **Automated Opening defers**: `UnitAffectingCombat("player")` holds `IsSafeToOpen`, the scan's bag walk and `OpenTick`. `OpenTick` does not re-arm, so nothing polls through a fight or battleground. `OnPlayerRegenEnabled` forces a scan (`ns.ScheduleOpeningScan(true)`); `OnUpdateStealth` does the same on leaving stealth (ignored in combat). On WoW Forever, `C_Secrets.ShouldUnitSpellCastingBeSecret("player")` also holds the tick until the next scan, because a secret cast can't be compared.
- **Roll Macro defers**: `RunOutOfCombat` stores the add or delete in `pendingAction` with its announce flag (last request wins) and replays it on `PLAYER_REGEN_ENABLED`.
- **Menus close, never block**: Menu-Kit closes every open menu (the mini-map menu, the Quick Settings window) on `PLAYER_REGEN_DISABLED`, once; nothing stops one opening in combat.
- **No guard by design**: the Quick Settings window (Menu-Kit frames, nothing protected); the loot, roll and hand-out paths (raids use them in combat); `Features/Blizzard-Roll-Won-Window.lua` (neither `AlertFrame` nor `BossBanner` is protected).
- **Combat secrets (WoW Forever)**: a unit name can read secret in combat; `ns.IsSecretValue` (`Features/Utilities.lua`) is the test. See Loot Destinations for the roster sweep.

### Item Data Caching

- Item info comes from `C_Item.GetItemInfo` (via `ns:SafeGetItemInfo`), nil while uncached; callers treat nil as "retry later". Live retry paths: the distribution ticker (Master Loot Distribution) and the roll retry (Roll Execution and Cold-Item Retry). The Options side lives in `Options/Options-Utilities-Item-Cache.lua`:
  - `ns.IsItemOnClient`: `C_Item.DoesItemExistByID` and not in `unavailableItems` (IDs the server answered `success = false`; WoW Forever reports some later-expansion items as existing but never serves them). Session-only.
  - `ns.IsItemOutstanding`: on the client and still uncached. A refused or missing ID never holds the watcher open.
  - Watcher: `ns.EnsureItemRefreshWatcher` registers `GET_ITEM_INFO_RECEIVED` on demand. Each answer calls `RefreshOptionsAfterDelay`, which throttles one `ns.RefreshSettings()` through named timer `ITEM_CACHE_REFRESH_TIMER` and unregisters from inside that timer once nothing watched is outstanding.
  - Two watch tables. `watchedItemLists` lasts the session: `ns:WarmItemCache` at login adds Item Overrides (`profile.ignoredItemsSolo`), the Ignore List (`profile.ignoredItemsMaster`) and the Example items (`ns.SAMPLE_ITEM_IDS`, `ns.ExampleIgnoredContainer`, `ns.ExampleLockedContainer`; `exampleItems`). `panelItemLists` is filled by `ns.WatchItemList` while a list panel builds and wiped by `ns.ForgetPanelItemLists` on `SettingsPanel` OnHide, so the Openables List's IDs are requested only when someone looks. Sanity Check joins the same way.
  - `ns:GetItemDisplayName`: icon and link, or a loading line, for Add from Bags.
- Session caches, never invalidated within a session: `knownItemNames` (`Options-Utilities-Item-Lists.lua`), `knownKindHeadings` (`Options-Utilities-Item-List-Filter.lua`), `startsQuestByItem` (Scan Tooltip), `unavailableItems`.
- The kit's `Kit.WarmItems` is deliberately unused: it can't see `success = false`.

### Master Looter Detection

- Files: `Features/Utilities.lua` (accessors, `ns:AreWeMasterLooter`), `Features/Master-Looter.lua` (`Safe*` wrappers).
- Accessors resolve once at load, per function, `C_PartyInfo` first: `ns.GetLootMethod`, `ns.GetLootThreshold`, `ns.SetLootMethod`, `ns.SetLootThreshold`; nil if neither exists. `ns.SET_LOOT_METHOD_TAKES_ENUM` records whether the `C_PartyInfo` setter won (takes `Enum.LootMethod`; legacy takes a string).
- Client facts (Classic Era 1.15.9, from code comments):
  - Legacy `GetLootMethod`/`SetLootMethod` globals are absent while `GetLootThreshold`/`SetLootThreshold` exist. The split is per function; never infer one from the other. `ns:SafeSetLootMethod` needs the `C_PartyInfo` branch for the loot-method dropdown to work.
  - `C_PartyInfo.GetLootMethod()` returns `(method, masterLooterPartyIndex, masterLooterRaidIndex)`, like the legacy global; party index is `0` when the player is ML. `method` is an `Enum.LootMethod` number there, a string only from the legacy global.
  - `Enum.LootMethod` spellings are Blizzard's: `Freeforall`, `Roundrobin`, `Masterlooter`, `Group`, `Needbeforegreed` (`FreeForAll`/`MasterLoot` read nil). `Personal` exists on MoP Classic only.
- `ns:AreWeMasterLooter()`: nil method → false; master if `method == "master"` or `Enum.LootMethod.Masterlooter`, and party index `== 0`. Raid index is not consulted.
- `ns:SafeCallLootMethod()` returns the raw triple (nil when unreadable). `ns:SafeGetLootMethod()` maps through `LOOT_METHOD_BY_ENUM` and **maps nil to `"group"`**; `ns:SafeGetLootThreshold()` falls back to Uncommon. `LOOT_METHOD_TO_ENUM` is the setter's inverse.
- `ns:SafeSetLootMethod("master")` passes `ns:GetCleanUnitName("player")` as ML (the leader who made the change; reassign from the stock ML UI).
- `ns:IsGroupLeader` / `ns:GetGroupLeaderName` check `"player"` first, since party unit ids never include the player.
- Other consumers: Speedy Loot stands down on `ns:AreWeMasterLooter()`; the mini-map menu; the `autoMasterLoot` `ns.FEATURES` record prints `MESSAGE_NOT_CURRENT_MASTER_LOOTER` when turned on while not ML.

### Master Loot Distribution

- Files: `Features/Master-Looter-Distribution.lua` (engine, manual hook, registry, error correlation); `Features/Master-Looter.lua` (API wrappers, eligibility, destinations, pop-up trigger; loads immediately before the engine). Neither calls `SendChatMessage`; group output goes through `ns:Announce`.
- **Gate**: `LOOT_OPENED` → `OnLootOpened` flushes manual entries, `ClearDistributionState`, sets `lootIsOpen`, then runs only if `ns:WillAutoMasterLoot()` (`ns:AreWeMasterLooter()` + `autoMasterLoot` + inside a `raid`/`party` instance unless `autoMasterLootOutsideInstances`).
- **Scan**: `RunDistributionPass` builds `BuildCandidateMap` fresh each pass, walks slots last to first, calls `TryDistributeSlot` on each not in `distributedSlots`.
  - Candidate map: exact candidate name through `ns.LowerAtoZ`, plus a `ns:NormalizePlayerName` alias only when exactly one candidate normalizes to it and no exact key holds it. `Bob` + `Bob-OtherRealm`: no alias; destination `bob` reaches the same-realm key, the cross-realm one is unreachable by a saved destination (left for manual).
  - `ResolveDestinationCandidate`: `"self"` → `ns:GetLowercaseUnitName("player")`; looks up the normalized key, then raw lowercase (realm-suffixed saved values still match).
  - WoW Forever: candidates read `First Last`, and destinations are stored that way via `ns:GetCleanUnitName`.
- **Distribute**: `TryDistributeSlot` gate order: no link (gold/empty) → no item id → item info cold (*waiting*) → `ShouldSkipItemForMasterLoot` → `ignoredItemsMaster[itemId]` → `ns.BIND_ON_PICKUP` outside `IsInBindOnPickupTradeInstance` → quality has no `ns.RARITY_TO_CONFIGURATION_KEY` entry → `ns:IsQualityReachable` false → no candidate map (*waiting*) → no saved destination → destination not a candidate yet (*waiting*). Then marks `distributedSlots[slot]`, calls `GiveMasterLoot(slot, candidateIndex, true)`, registers a pending hand-out.
  - Third arg `true`: the client ignores it; the manual hook reads it and returns, or every automated give would also register as manual.
  - The slot is marked before the give resolves: a refused give is reported (registry) but never retried; the item stays in the window.
  - A destination that never becomes a candidate (range, left group, ambiguous cross-realm) is never re-routed.
- **Retry ticker** (`StartDistributionTicker`): `C_Timer.NewTicker` at `DISTRIBUTION_RETRY_INTERVAL`, capped at `DISTRIBUTION_MAX_RETRIES`, stops on window close or `DISTRIBUTION_QUIET_TICKS` consecutive quiet passes. Quiet = nothing handed out **and** no slot waiting; only the three *waiting* gates count, so ignored/skipped/unassigned slots never hold it open, while an absent destination keeps it running to the cap. Covers `GetMasterLootCandidate` returning nil for the first frames after `LOOT_OPENED` and cold item info.
- **Manual hook**: registered only if `GiveMasterLoot` is a function; requires `ns.db`, `ns:AreWeMasterLooter()`, `IsInGroup()`, a slot link and a candidate name. Registers with `isManual = true`, `silentSuccess = not announceMasterLootManual`. Announced whatever the quality.
- Diagnostics mirrors the gate order: `MasterLootSlotVerdict` and its own candidate builder in `Diagnostics/Manifests.lua`.

### Item-Type Skips

- Files: halves in `Features/Utilities.lua`; composite `ShouldSkipItemForMasterLoot` local to `Features/Master-Looter-Distribution.lua`. Constants (`ns.ITEM_CLASS_RECIPE`, `ns.ITEM_CLASS_QUEST`, `ns.ITEM_SUBCLASS_*`, `ns.BIND_QUEST_ITEM`) in `Data/Data.lua`.
- `ns:IsNeverAutomatedItem`: legendary quality (bare literal), `ns.ITEM_CLASS_RECIPE`, misc-class mounts and companion pets. Absolute; no list opts back in. Nil info → true.
- `ns:IsQuestClassItem`: `ns.ITEM_CLASS_QUEST` or `ns.BIND_QUEST_ITEM`. Nil info → true.
- **Why two halves**: the AQ/ZG war-effort tokens the default Item Overrides list exists for report the quest class. The roll path runs never-automated, then Item Overrides, then quest-class (Roll Decision); one combined skip ahead of the list would make those entries unreachable.
- **Why a composite**: distribution has no per-item instruction, so it asks one question: never-automated always, quest-class unless `autoMasterLootQuestItems` (reaches nothing else, not the roll path).
- `autoMasterLootQuestItems` is for boosting a character the same player controls; ships off. A quest item still has to clear the loot threshold (tooltip `MASTER_LOOTER_QUEST_ITEMS_DESCRIPTION` says so); where the threshold list floors at Uncommon (`ns.EXPANSION >= 2`, `BuildThresholdValues`), few reach it.

### Pending Hand-out Registry

- Files: `Features/Master-Looter-Distribution.lua`.
- `GiveMasterLoot` returns at once; success shows only as `LOOT_SLOT_CLEARED`, failure as a later `UI_ERROR_MESSAGE` that names no item. Each give registers its own entry (`RegisterPendingLootAnnouncement`: id, `order` from `handoutSequence`, slot, link, item id, display name, `isManual`, `silentSuccess`) and arms fallback timer `HANDOUT_TIMER_PREFIX..id` for `HANDOUT_FALLBACK_DELAY`.
- Errors go to the **oldest** pending entry (`ResolveOldestHandout`): the server answers in order.
- Outcomes:
  - Success: `OnLootSlotCleared` → `ResolveHandoutForSlot` → `EmitLootAnnouncement` (`MESSAGE_GAVE`) unless `silentSuccess` or not grouped. Slot clears with no entry (player looted it) are ignored.
  - Known failure: mapped error id → oldest entry → `ReportLootError`.
  - Silent failure: `ResolveSilentHandout` reports `ERROR_DISTRIBUTION_FAILED` only if the window is open and the slot still holds the same item id; anything else is ambiguous and stays quiet.
  - Aborted: `LOOT_CLOSED` / next `LOOT_OPENED` → `FlushPendingManualAnnouncements`, then `ClearDistributionState` drops the rest.
- **Confirm-only for automated success, flush for manual**: an unasked-for false "Gave X to Y" is worse than a missed line; a manual give is owed a record, and `LOOT_CLOSED` is local while confirmation is a round trip (last item, Escape, range). Entries are removed as they emit, so no double announce.
- **Failure reporting ignores the success toggles**: both paths always register; automated sets `silentSuccess` from `announceMasterLootAuto` and `announceMasterLootAutoThreshold`, manual from `announceMasterLootManual`.
- **Batching** (`ReportLootError` / `FlushLootError`): keyed by display name + locale key, debounced `ERROR_BATCH_DELAY` on `ERROR_TIMER_PREFIX..key`, one list via `ns:AnnounceParts`. Items reported once stay in `batch.reported` for the loot session, so a hand-out repeated by hand, or a second copy of the item, stays quiet; the ticker never repeats one (the slot is marked before the give). `ClearDistributionState` flushes pending batches first. When not grouped or `lootNotifications` is off, `FlushLootError` **prints the list to the ML** via `ns:PrintMessage` (the manual tooltip promises a failure is reported either way). `ERROR_*` templates take two args: player, item list.
- **Error ids**: `ERROR_CONSTANT_TO_LOCALE_KEY` maps `ERR_*` constant names to `ERROR_*` locale keys, resolved lazily through Game Message IDs; exported as `ns.LOOT_ERROR_CONSTANTS`.
  - Every mapped constant describes the **recipient**. Deliberately absent: `ERR_INV_FULL`, `ERR_LOOT_BAG_FULL`, `ERR_ITEM_MAX_COUNT` (ML's own bags) and `ERR_TOO_FAR_TO_INTERACT` (ML's own clicks). Range is `ERR_LOOT_TOO_FAR`. `ERR_LOOT_MASTER_OTHER` maps to the vague `ERROR_DISTRIBUTION_FAILED`.
  - Unmapped id, or a mapped id with an empty registry: ignored (some other red error).
  - `ExtractErrorId` takes the first numeric argument, not argument one.

### Loot Destinations

- Files: state and logic in `Features/Master-Looter.lua`; rows in `Options/Options-Master-Looter.lua`; `ns.DESTINATION_LOOT_WINDOW`, `ns.RARITY_TO_CONFIGURATION_KEY`, `ns.QUALITY_DISPLAY_NAMES` in `Data/Data.lua`.
- `ns.db.profile.destinations`: quality key → `"self"` or a normalized player name. **Empty by default**: unset = nobody picked = stays in the loot window. A seeded `"self"` would be re-applied by AceDB each login and read as a choice nobody made.
- **Loot Window** (`ns.DESTINATION_LOOT_WINDOW`) leads every dropdown and is never saved: `ns:GetDestinationChoice` reads unset as it; a quality row's `set` clears on it (no announce); `ns:SetAllDestinations` clears every quality and returns before announcing. Distribution reads only the saved table.
- Dropdown values/order: `ns:GetGroupMemberNames` / `ns:GetGroupMemberSorting` (Loot Window, Self, then members A-Z; the dropdown otherwise sorts by key).
- `ns:GetSharedDestination` (Send All Loot To readback): compares only reachable qualities, nil when they disagree; tracks *whether a quality was seen*, since unset is a value. `ns:GetSharedDestinationChoice` returns Loot Window while no reachable quality has anybody. `ns:SetAllDestinations` writes only reachable qualities.
- Announcements: `ns:AnnounceDestinationSet` (`MESSAGE_DESTINATION_SET`) on every per-quality pick, back to self included; `MESSAGE_DESTINATION_SET_ALL` from Send All; both need grouped + `announceDestinations`. `GetDestinationDisplayName` resolves `"self"` to the player's name, so the group never reads "Self".
- **Scope resets** (one master-loot setup):
  - Loot method changed: `ClearDestinationsOnLootMethodChange` compares against `lastObservedLootMethod`, refreshed from both `PARTY_LOOT_METHOD_CHANGED` and `GROUP_ROSTER_UPDATE` (the method event is the leader's action, may not reach every member, and may beat the API). Tracking the method, not the event, keeps an ML reassignment from wiping a setup. Starts nil so the first reading records instead of resetting.
  - Left group (`OnGroupRosterUpdate`): `ResetAllDestinations` (to unset, never Self), forget the observed method, `wasMasterLooter = false`, return early.
  - Left group while logged out (never seen leaving): an initial-login `PLAYER_ENTERING_WORLD` arms `LOGIN_SOLO_TIMER` for `ZONE_SETTLE_SECONDS`; `ClearDestinationsIfSoloAtLogin` resets if still not `IsInGroup()`. Its own timer, not the settle window, so the pop-up still answers at login. A `/reload` keeps the setup.
  - Named destination left (`CheckDestinationsForLeavers`, only while readable, grouped and ML): reachable qualities they held → `"self"`, one line per leaver (`MESSAGE_DESTINATION_LEFT`, or `_LEFT_ALL` when they held every reachable quality) if `announceDestinations`; unreachable qualities they held → unset silently (lowering the threshold later must not reveal a Self nobody chose).
  - `GetCurrentGroupMemberLookup` returns nil (sweep skipped) when any existing unit can't be named (secret on WoW Forever, or not loaded) or its name reads `UNKNOWNOBJECT` (normalized; what `UnitName` returns until a member loads, as at login), so an unnameable member never reads as a leaver. Diagnostics' Loot Method report counts both cases (`AppendLeaverCheckLine`).
- **Settle window / `IsLootStateUnreadable()`**: true while `isZoneChangeSettling` or `ns:SafeCallLootMethod()` is nil. Method reset, leaver sweep and pop-up skip such readings and **do not record them**. `BeginZoneChangeSettle` (armed by `PLAYER_ENTERING_WORLD` except initial login and reload, and by `ZONE_CHANGED_NEW_AREA`) holds `ZONE_SETTLE_SECONDS` on `ZONE_SETTLE_TIMER`, then calls `OnGroupRosterUpdate` so everything frozen is re-read against pre-zone state.
- **Panel repaint**: `GROUP_ROSTER_UPDATE` repaints (`ns.RefreshSettings`) only when `PanelSignature` (sorted names, leader, method, threshold) changes, and only while `IsRosterOnScreen` (an options panel or the Quick Settings window); off screen the signature is marked stale. `PARTY_LOOT_METHOD_CHANGED` always refreshes.
- **Panel layout** (`ns.BuildMasterLooterOptions`): description + `ns.FeatureSwitch("autoMasterLoot")`, its sub-toggles (Also Outside Instances, Include Quest Items), Loot Destinations (no-destination note, Send All Loot To, `DESTINATION_QUALITIES` rows Epic down via `Kit.SubLabelRow` captioned in quality color), Group Loot Settings (leader note, method, threshold, pop-up toggle), Tradable Gear Tint.
  - What tunes automation hides while the switch is off (`WillAutoMasterLoot` ignores it then). `HideWhenAutomationOff` composes with a row's own `hidden`; quality rows hide via `HiddenQualityRow` (off or below threshold); `MASTER_LOOTER_NO_DESTINATIONS_NOTE` shows only while no reachable quality has anybody (`NoDestinationNoteHidden`).
  - Group Loot Settings never hides with the switch: method/threshold are the group's, and the Quick Settings window opens regardless of automation. Dropdowns disabled unless `ns:IsGroupLeader()`; `ns.AddLeaderNoteRow` names the leader once (solo: `MASTER_LOOTER_SOLO_NOTE`).
  - Threshold row (and its spacer) hides under `THRESHOLDLESS_LOOT_METHODS` (`ns.IsLootThresholdIrrelevant`). `BuildThresholdValues` offers down to Poor only below `ns.EXPANSION` 2 (WoW Forever counts as 1). Loot method values add Personal only where the client names it.
- Ignore List: child panel `Options/Options-Master-Looter-Ignore-List.lua`, `ignoredItemsMaster`, seeded from the flavor's `ns.DEFAULT_IGNORE_LIST_MASTER` via `ns:BuildDefaultIgnoreListMaster` (refills when empty). Uses `ns.AddFeatureOffLine` rather than hiding.

### Quick Settings Window

- Files: trigger `CheckMasterLooterPopup` in `Features/Master-Looter.lua`; window `Features/Quick-Settings-Window.lua` (`ns:ShowMasterLooterPopup`, `ns.IsMasterLooterPopupShown`; the names predate the window). Not an options panel: nothing in `ns.OPTIONS_REGISTRY` or the tree.
- Opens on every false→true of `ns:AreWeMasterLooter()` while `masterLooterPopup` is on. `wasMasterLooter` starts false, so already-ML at login/reload counts. Fed by both `PARTY_LOOT_METHOD_CHANGED` (leader names you) and `GROUP_ROSTER_UPDATE` (role falls to you when the holder leaves; no method event accompanies that).
- Zoning reads as demote-then-promote; guarded by `IsLootStateUnreadable()`.
- A Menu-Kit menu (`Kit.CreateMenu`, `name = "GogoLootQuickSettings"`, `publish = false`, `stayOpen = true`, `build = ns.BuildQuickSettingsEntries`, `FLYOUTS`), created on first show. `publish = false` keeps the mini-map menu the kit's published one even though this file loads first.
  - Stays open through the kit's `stayOpen`: a click elsewhere, another Gogo menu opening, or the kit's close delay off the cursor closes only its flyouts. A flyout pick closes only flyouts (`CloseFlyouts`, `window:CloseFrom(2)`). Closes on its close button or Escape (`UISpecialFrames`). No `OnUpdate` of its own; the kit's settles hover.
  - Placement: `PlaceWindow` centers it on every show; the title's line is a drag handle that moves it until it closes, never saved (README-Notes "Quick Settings always opens in the center"). `FaceOpenSide` picks the flyout side after show and each drag.
- Entries: header (`Kit.WindowTitle`); Master Looting (automation toggle; Destination Announcements only while `lootNotifications`; Send All Loot To, there only while `IsHandingOut`: automation on and the method `"master"`); Group Loot (leader note, loot method, threshold unless `ns.IsLootThresholdIrrelevant`, both disabled for a non-leader); an Options row whose flyout holds the `masterLooterPopup` switch and the way to Options.
- Picks come from the panel's own lists, `ns.LootMethodValues` / `ns.LootThresholdValues` (`Options/Options-Master-Looter.lua`), and write through the same `ns:Safe*` / destination calls. `afterChange` is `ns.RefreshSettings()`, whose `ns.RefreshMenu` (`Kit.RefreshAll`) redraws every open menu, this window included, so panel and window repaint each other.

### Roll Decision

- `ns.DecideRoll(itemIdentifier, itemInformation, itemLink, quality, rules, classFile, level, inRaid, openSlot)` in `Features/Automated-Rolls.lua`. Pure: reads profile settings but no character state; the caller passes rules, class, level, and `openSlot` from `ns.HasOpenGearSlot(itemInformation.equipLocation)`. Returns the roll (`ns.NEED`/`ns.GREED`/`ns.PASS`, nil = leave the roll window up) and a reason string (`OFF`, `NEVER`, `OVERRIDE`, `QUEST`, `OPEN_SLOT`, `LOW_LEVEL`, `WANTED`, `EVERYTHING_ELSE`, `BIND_ON_PICKUP`, `MANUAL`, `QUALITY`, `ABOVE_QUALITY`).
- Callers, one decision: `EvaluateRoll` (live roll); `ns.DecidePlayerRoll(itemIdentifier, inRaid, exactLink?)` (same file), which fills in the played character's rules, class and level for the Sanity Check (`Decide` in `Options/Options-Sanity-Check.lua`) and the Roll Preview Tooltip; `RollVerdict` in `Diagnostics/Manifests.lua` (Open Rolls, Roll Verdicts).
  - `ns.DecidePlayerRoll` takes the exact link when the caller has one (a tooltip's), so Character Rules reads a random suffix's stats; without it, the base item's link from the ID. Nil while the item loads. `inRaid == nil` means the group the player is in (`IsInRaid()`).
- Gate order is the design:
  1. `autoGreed` master switch. Off means off, Item Overrides included.
  2. `ns:IsNeverAutomatedItem` (Item-Type Skips). No list entry gets past it.
  3. Item Overrides (`customRollList` on, entry in `profile.ignoredItemsSolo`). `ns.MANUAL` returns nil; anything else returns its roll. Bypasses quest skip, Character Rules, BoP guard and threshold.
  4. `ns:IsQuestClassItem`. Unlisted quest items never roll.
  4a. Open gear slot: `openSlot` returns nil, ahead of Character Rules, wanted or not (maintainer, 2026-12-18). `ns.HasOpenGearSlot` (same file) answers false unless `rollEmptySlotsManually` is on, and maps the equip location through the flavor's `ns.OPEN_SLOT_INVENTORY_SLOTS` (`Data/{Folder}/Game-IDs-{Folder}.lua`); a slot is open (`IsSlotOpen`) when empty, or, with the sub-option `rollLowSlotsManually`, when its `GetInventoryItemQuality` is below `rollLowSlotsQuality` (dropdown `ns.OPEN_SLOT_QUALITY_ORDER`, `Data/Data.lua`). Rings and trinkets: either slot. One-handers check the main hand only. An empty off hand (`ns.OPEN_SLOT_OFF_HAND`) behind a two-hander, bow, gun or crossbow counts as filled (`IsTwoHanderIn`; a wand doesn't). Mists has no ranged slot, so its ranged rows name the main hand. Shirts, tabards, bags and ammo are unlisted and never count. Callers: `EvaluateRoll`, `ns.DecidePlayerRoll`, Diagnostics' `RollVerdict`. The test loader turns it off (the fake character wears nothing); its own tests turn it on.
  5. Character Rules (`ns.CharacterRuleVerdict`; only gear it judges):
     - Low-Level Gear first: any judged verdict (wanted too) Greeds when `ns.IsLowLevelGear` and quality <= context threshold, BoP allowed by the context, context action not `ns.MANUAL`.
     - `WANTED` returns nil at any quality.
     - `UNWANTED` (context not Manual): Everything Else `ns.MANUAL` returns nil; else rolls the Everything Else action if BoP-ok and quality <= context threshold. Past the threshold falls through.
  6. BoP guard: `bindType == ns.BIND_ON_PICKUP` with the context's Include Bind on Pickup off returns nil.
  7. Context action `ns.MANUAL` returns nil.
  8. Threshold: `quality <= threshold` rolls the context action.
- Why 3 before 4 and why 2 and 4 are separate functions: Item-Type Skips.
- Context settings: local `GetContextRollSettings(inRaid)` returns action, threshold and `ns.RollsBindOnPickup(inRaid)`: `autoRollAction{Party,Raid}`, `autoRollThreshold{Party,Raid}`, `rollBindOnPickup{Party,Raid}`. The Party set also covers the ungrouped roll. Everything Else shares the context's Up to Quality; it has no cap of its own.
- No loot-method check: GogoLoot answers every `START_LOOT_ROLL`; master loot just raises fewer roll windows.

### Roll Execution and Cold-Item Retry

- `Features/Automated-Rolls.lua`. `START_LOOT_ROLL` → `EvaluateRoll(rollId)`, which re-reads everything each call so a retry tick behaves exactly like the event.
- `EvaluateRoll` returns true = decided (rolled or not), false = item unresolved: nil `GetLootRollItemLink` or nil `ns:SafeGetItemInfo`. A nil link is a cold item, not a dead roll (Blizzard's `GroupLootFrame_OnShow` bails the same way); it is the normal state of a token's first drop of the session.
- Quality passed to `DecideRoll` is `GetLootRollItemInfo`'s, but a roll is never decided without full item info (the class/subclass skips need it).
- `ScheduleRollRetry`: named timer `ROLL_RETRY_TIMER_PREFIX .. rollId`, re-armed each `ROLL_RETRY_INTERVAL`; `ns:IsTimerPending` is the duplicate guard. `CANCEL_LOOT_ROLL` cancelling that name is the teardown. `ROLL_RETRY_MAX_ATTEMPTS` only bounds a cancel that never arrives (sized past the roll window), never a give-up point. No liveness probe in the tick: the only read that could answer is the same nil link.
- `ExecuteRollOverride` maps roll to `RollOnLoot`: Need → Need if `canNeed`, else Greed if `canGreed`, else nothing; Greed only if `canGreed`; Pass always. Threshold rolls and overrides share it.
- `ExecuteTrackedRoll` records the id in `rollsInitiatedByAddon` first, so `CONFIRM_LOOT_ROLL` auto-confirms bind dialogs only for GogoLoot's rolls. Confirm and cancel clear the entry.
- Print Item in Chat (`printRolledItems`): `PrintRoll` prints `MESSAGE_ROLL_PRINT` / `MESSAGE_ROLL_PASS_PRINT` with the roll actually made (fallback Greed reads as Greed), because the roll window closes the moment GogoLoot rolls. A roll left alone prints nothing.
- Default-on notice: `autoGreed` defaults on, so every player who never set it has it on; `OnPlayerLogin` prints `MESSAGE_AUTOMATED_ROLLS_ON` once per account (`global.automatedRollsOnNoticeShown`).
- Panel `Options/Options-Automated-Rolls.lua`: everything under the switch hides while `autoGreed` is off (`HideWhenRollsOff`), headers included. The Safety section comes first under the switch: Safety Warning, its sound sub-row and Example, then `rollEmptySlotsManually` with its `rollLowSlotsManuallyRow` sub-row (hidden while the empty-slot box is off; the quality dropdown grays while its own box is off). Then Party and Raid. Per context: `rollRow*` label row, then indented `qualityRow*` (`ns.ROLL_THRESHOLD_LABELS`, also read by the mini-map menu) and `bindOnPickupRow*`, both hidden while the action is `ns.MANUAL`. Roll dropdowns pass `sorting = ns.ROLL_OVERRIDE_ORDER`.
  - Examples follow the saved contexts through `ROLL_CONTEXT_KEYS`, Party first: Print Item in Chat shows the first context that rolls (`ExampleRoll`, a sample item of its threshold's quality, the Pass form for Pass); the Safety Warning shows the first context on Need or Pass (`SafetyWarningRoll`). Each hides when no context qualifies (`PrintItemExampleHidden`, `SafetyWarningExampleHidden`).

### Item Overrides

- `Options/Options-Item-Overrides.lua`; decided in Roll Decision step 3. The saved table keeps the name `profile.ignoredItemsSolo`; the file, `ns.OPTIONS_REGISTRY.ItemOverrides` and `ITEM_OVERRIDES_*` keys follow the panel name.
- Own switch `customRollList`, nested under `autoGreed`. The panel shows `ns.AddFeatureOffLine(args, 3, "autoGreed")` instead of hiding; same on Character Rules and the Sanity Check.
- Built on `ns:BuildItemListOptions`; a hidden list builds no rows. Add saves `ns.MANUAL`; Restore Defaults rebuilds from `ns:BuildDefaultIgnoreListSolo()`; `refillsWhenEmpty`.

### Character Rules

- Files: `Features/Character-Rules.lua` (verdict, starters, saved-value reads), `Features/Character-Rule-Stats.lua` (stat reader), `Data/Data.lua` (shared tables), per-flavor `Character-Rule-Gear-Types-{Folder}.lua` (rows, `CLASS_*_STARTER`, Sanity Check pools) and `Character-Rule-Stats-{Folder}.lua` (`CHARACTER_RULE_STAT_KEYS`, `CHARACTER_RULE_EQUIP_SPELLS`). Read only from `ns.DecideRoll` (plus Sanity Check tag lines and Diagnostics); distribution never reads it.
- Verdict, `ns.CharacterRuleVerdict(itemInformation, itemLink, rules, classFile)` → `ns.CHARACTER_RULE_WANTED` / `_UNWANTED` / nil, plus group and row (for Diagnostics):
  - `ns.GetCharacterRuleGearRow` by class/subclass/equip slot, never localized text. Not armor/weapon, or a `ns.CHARACTER_RULE_SKIPPED_SLOTS` slot (shirt, tabard): nil. `ns.CHARACTER_RULE_GEAR_SLOT_ROWS` maps a slot to an armor row before the subclass is read: `INVTYPE_HOLDABLE` `"HELD"`, `INVTYPE_NECK` `"NECK"`, `INVTYPE_FINGER` `"FINGER"`, `INVTYPE_CLOAK` `"CLOAK"` (cloth by subclass), `INVTYPE_TRINKET` `"TRINKET"`; the rest share armor subclass 0. Anything unlisted lands on the `catchAll` Other group's `"GEAR"` row.
  - Type not ticked: UNWANTED, no stat read (the stat read scans a tooltip, so it runs only after the type passes).
  - Stats: any found stat ticked → WANTED; found stats, none ticked → UNWANTED; no stat found → WANTED.
- Low-level: `ns.IsLowLevelGear(rules, requiredLevel, level)`; levels-below from `unwanted.lowLevelGear` (0 = off). Required level 0 counts as low-level; an unreadable level never does.
- Starters, computed live (no migration when lists change): `ns.CharacterRuleGearStarter` (catchAll and `ns.CHARACTER_RULE_EVERY_CLASS_ROWS`, the amulet, ring, cloak and trinket rows, always ticked), `ns.CharacterRuleStatStarter` (`everyClass` stats, crit and hit, for all; else `ns.CLASS_STAT_STARTER`). No class saved or class unlisted: only Other, amulets, rings, cloaks, trinkets, crit, hit.
- Saved shape, `ns.db.char.characterRules`: `wanted[key] = true|false` only where it differs from the starter; keys from `ns.CharacterRuleGearKey` (`"ARMOR_<row>"`, `"WEAPON_<row>"`, `"OTHER_GEAR"`; a group's `savedKey` wins over its `key`, so Item Types rows save as `"ARMOR_FINGER"`, `"ARMOR_6"`, where they were before the split) and `ns.CharacterRuleStatKey` (`"STAT_<key>"`). `unwanted.action` / `unwanted.lowLevelGear` only where they differ from `ns.CHARACTER_RULE_UNWANTED_DEFAULTS` (read via `ns.CharacterRuleUnwanted`). Emptied tables are dropped. Reset to Class Defaults nils the whole `characterRules` (no confirm, README-Notes).
- Per character, not per profile (every character shares `"Default"`). The panel edits other characters through `ns.db.sv.char[key]` (the same tables AceDB serves as `ns.db.char`). `RecordCharacterClass` (`Features/Core.lua`) saves `char.classFile` and `char.sex` (`UnitSex`) at every load, for class colors/starters/class names on other characters and so a rule-less character keeps a char section (AceDB drops empty ones). `RecordCharacterLevel` (same file) saves `char.level` at `PLAYER_LOGIN` and from `PLAYER_LEVEL_UP`'s own argument (`UnitLevel` can still read the old level there), only to word the Low-Level Gear choices; the roll itself reads the live level. `PruneOtherClientCharacters` limits the list to this client's key style.

#### Offered stats and gear, per flavor

- `Data/Data.lua` declares every stat (`ns.CHARACTER_RULE_STATS`: `key`, `group`, `label`, `itemMods`, `everyClass`), sections (`ns.CHARACTER_RULE_GROUPS`), gear groups (`ns.CHARACTER_RULE_GEAR_GROUPS`: `types`/`starter` name tables on `ns` the flavor file fills; Armor (`CHARACTER_RULE_ARMOR_TYPES`, body armor only), Item Types (`CHARACTER_RULE_ITEM_TYPES`: amulets, cloaks, rings, trinkets, relics, held off-hands, shields; same armor class and `CLASS_ARMOR_STARTER`, `savedKey = "ARMOR"`), Weapons), and Other (`ns.CHARACTER_RULE_OTHER_TYPES`, so it exists on every flavor).
- Load-time pruning, in place: `KeepOfferedStats` (`Character-Rule-Stats.lua`) drops stats not in the flavor's `CHARACTER_RULE_STAT_KEYS` and empty stat sections; `KeepOfferedGearGroups` (`Character-Rules.lua`) drops gear groups whose row table is empty (parked Wrath and Mainline folders). Panel, verdict and Gear Stats report see one list; a saved box for an unoffered stat is never read.
- MoP Classic offers no `HEALING_POWER` or `MP5` (no Mana Per 5 label on that client).

#### Stat reading

- `ns.ReadCharacterRuleStats(itemLink)` → `{ [statKey] = { source, ... } }`; sources kept for the Gear Stats report. No one source sees every stat:
  - `ITEM`: `ns.GetItemStats` (positive values on any of a stat's `itemMods`). Base item only on the Classic clients; WoW Forever also reads the random suffix and secondaries.
  - `TOOLTIP`: lines from `ns.GetItemLinkTooltipLines` matched by `StatLinePatterns`, built once from the full `ITEM_MOD_*` formats (the `_SHORT` name with the suffix stripped), never the `_SHORT` labels (several locales word the line differently). `BuildStatLinePattern` strips deDE's `%1$` and turns `%c` into a literal `+`, so a penalty never counts. Catches random suffixes `GetItemStats` can't.
  - `EQUIP`: "Equip:" lines (Classic Era, SoD, TBC carry secondaries as item spells). `EquipLinePatterns` builds one whole-line pattern per `ns.CHARACTER_RULE_EQUIP_SPELLS` spell from `C_Spell.GetSpellDescription` (player's language, numbers wildcarded) behind `ITEM_SPELL_TRIGGER_ONEQUIP`, so no per-locale patterns. Unloaded descriptions are requested (`C_Spell.RequestLoadSpellData`) and built on a later read; `PLAYER_LOGIN` requests all. Spell IDs word differently per client, so each folder keeps its own list; folders with nothing to match declare `{}`.
- The verdict reads the live roll link (suffix included); Sanity Check reads the base link from `C_Item.GetItemInfo(id)`.

#### Panel

- `Options/Options-Character-Rules.lua`, a builder (rebuilt each open, so new characters appear). `childGroups = "tree"`, one node per character keyed by its AceDB char key. `Options/Options.lua` calls `Kit.PrepareTree("CharacterRules", ...)` so the tree opens on the current character, reset on every hide.
- Class line names the class as the client does for the character's sex: `GetClassName` takes `LOCALIZED_CLASS_NAMES_FEMALE` for sex 3, else the male table (several locales differ, Krieger/Kriegerin). The played character's sex is read live; another's from its saved `sex`, male when none was saved yet.
- Page order: class line (`CHARACTER_RULES_CLASS`), Low-Level Gear row and its silver note (below), gear groups (armor and Item Types each in listed order, weapons by client name via `sortByLabel`; Other as one full-width toggle with `CHARACTER_RULES_OTHER_GEAR_NOTE`, since a multiselect truncates names), stat groups (secondary sorted by label), Everything Else (`ns.CHARACTER_RULE_UNWANTED_ORDER`), Reset.
- Low-Level Gear saves a gap (levels below; `ns.CHARACTER_RULE_LOW_LEVEL_ORDER`) but its dropdown shows the level that gap works out to for the character on the page: `LowLevelLabel` words each choice from the saved `char.level`, or as the gap while that level is unknown (not logged in since levels were recorded) or not above the gap. `LowLevelNote` is the silver line under it (the gap, or the level it starts at), hidden on Off or with no saved level. The labels are built per page, so `Data/Data.lua` holds only the order.
- Each list is a `multiselect` keyed `"01"`, `"02"`, ...; `CHECKBOX_WIDTH` fits two per tree row.
- Captions: `labelGlobal` (game's own) when the client has it, else the locale `caption` (`GroupCaption`).

### Loot Roll Sanity Check

- `Options/Options-Sanity-Check.lua`, child panel of Automated Rolls; the mini-map menu links it.
- `SECTIONS` (Trash and Dungeon Bosses with `inRaid = false`; Raid Bosses `inRaid = true`), each drawing `DROPS_PER_SECTION` from `ns.SANITY_CHECK_TRASH` / `_DUNGEON_BOSSES` / `_RAID_BOSSES` (flavor Gear-Types file). Rows are `{ itemId, kind }`, kind `UNCOMMON`/`RARE`/`EPIC_BOE`/`EPIC`/`OTHER`.
- `DrawFrom`: skips items not on the client (`ns.IsItemOnClient`), takes each section's `minimum` per kind first (`KIND_ORDER`), fills from the rest, shuffles. Sorts leftovers first so a seeded `math.random` draws reproducibly. `ns.DrawSanityCheckDrops` (Pick New Drops, or first build) replaces the draw until then or a reload. Drawn items are watched (`ns.WatchItemList`); a row the server refuses hides.
- Outcome via the real `ns.DecideRoll` with the current character's rules/class/level and the item's own quality. Reason text from `REASONS` (reason → locale key); `QUEST` shows the client's `ITEM_BIND_QUEST`. Tag line: binding label plus stats `ns.ReadCharacterRuleStats` finds.

### Safety Warnings

- `Features/Automated-Rolls.lua`, `CheckRollSafety`. `PLAYER_ENTERING_WORLD` (skipped on `isReloadingUi`) arms `SAFETY_WARNING_TIMER` after `SAFETY_WARNING_DELAY`, so a burst of loading screens checks once and the line lands below zone-in chatter.
- Warns when `autoGreed` and `rollSafetyWarning` are on, instance type is in `SAFETY_WARNING_INSTANCE_TYPES`, and the context action (`GetContextRollSettings()`) is in `SAFETY_WARNING_ACTIONS` (Need or Pass: both give loot away unasked).
- Repeat suppression: same instance key (`GetInstanceInfo` instance ID, else name) and action within `SAFETY_WARNING_REPEAT_SECONDS` stays quiet (corpse runs). Session memory only.
- `ns.BuildRollSafetyWarning(action, threshold)` → `MESSAGE_ROLL_SAFETY_WARNING`; `ns.PlayRollSafetyWarning` plays `ns.ROLL_SAFETY_WARNING_SOUND_FILE` on Master (heard with effects off) when `rollSafetyWarningSound`; the panel's speaker and example reuse both.

### Roll Messages

- `Features/Roll-Messages.lua`. One `CHAT_MSG_LOOT` filter at file scope through `ns.AddMessageEventFilter` (`Features/Utilities.lua`: `ChatFrameUtil.AddMessageEventFilter`, else legacy `ChatFrame_AddMessageEventFilter`; nil on neither, and then no filter). A filter changes only drawing; every `CHAT_MSG_LOOT` handler still hears hidden lines.
- `HidingRollMessages()` = `autoGreed` and `hideRollMessages`: hides nothing while the master switch is off.
- Hides `ns.IsRollChatterMessage` lines. Won lines (`ns.ParseRollWonMessage`) hide only while the winner summary prints (`ns.PrintingWinnerSummary`, also the panel example's visibility). Loot lines never.
- Winner summary: `winnerSummary` (`ns.WINNER_SUMMARY_PRINT` / `_NONE`). `ns.OnRollWon(winnerName|nil, itemLink, rollText|nil)` prints `MESSAGE_ROLL_WON_PRINT`, `MESSAGE_ROLL_YOU_WON_PRINT` or their `_NO_ROLL_` forms; name class-colored via `ns:GetGroupMemberClassColor`, plain once the roster no longer holds them. Fed by `ns.RecordRollLine` (see Loot Toasts → Winning rolls), so it depends on `Features/Loot-Toasts-Winning-Rolls.lua` loading.

### Roll Macro

- `Features/Roll-Macro.lua`. One General (account-wide) macro while `ns.db.global.rollMacro` (global because the macro is). `ns.ROLL_MACRO_NAME`, `ns.ROLL_MACRO_ICON` (a file ID, since `GetMacroInfo` returns one), `ns.ROLL_MACRO_BODY` (`Data/Data.lua`): one `/run` choosing `RandomRoll`'s top by `GetMouseButtonClicked()`.
- `AddRollMacro`: exists → `EditMacro` only if icon or body differ (body compared with trailing whitespace stripped; the client may add a newline). Missing → `CreateMacro` under `pcall` (throws on a full General tab). Failure prints `ROLL_MACRO_FULL_LOADING` on every switch-on and once a session for load attempts (`warnedMacrosFull`).
- `rollMacro` defaults on, so every player who never turned it off gets the macro at login, and a full General tab prints the warning (`warnedMacrosFull`, once a session).
- Kept, not just made: `PLAYER_ENTERING_WORLD` re-adds/repairs while on. Deleted only by switching off (`ns.ApplyRollMacro`, from the `rollMacro` `ns.FEATURES` record). Combat: see Combat Lockdown.
- Panel `Options/Options-Roll-Macro.lua`: switch, three click rows (`MENU_CLICK_*` captions in a column measured by `ns.MeasureCaptionPixels` plus `CLICK_COLUMN_PADDING_PIXELS`), then the Raid Rolls section (shown regardless of the macro switch).

### Raid Roll Winner

- `Features/Raid-Roll-Winner.lua`. On `CHAT_MSG_SYSTEM` only (anyone can type a roll's words in chat), `ns.ParseRandomRollMessage`; counts a roll when `raidRollWinner` is on, grouped with at least two members, range exactly 1..`GetNumGroupMembers()`, roller in the roster.
- Winner by roster place (`ns.GetRaidRollPlayer`): raid → `GetRaidRosterInfo(place)`; party → player first, then party1-4 (party-frame order). Name read when the roll is read, so a roster change during the wait can't move it.
- `raidRollOutput`: `ns.RAID_ROLL_OUTPUT_SELF` prints `ns.BuildRaidRollPrint`; `ns.RAID_ROLL_OUTPUT_GROUP` posts `MESSAGE_RAID_ROLL` via `ns:Announce`, but prints while `lootNotifications` is off. The panel's Example (`RaidRollExampleLine`, `Options/Options-Roll-Macro.lua`) repeats that test.
- Dedup across GogoLoot users: `PostWhenUnclaimed` sends a `RAIDROLL:<place>:<key>` add-on message, waits `ns.RAID_ROLL_CLAIM_WAIT`, posts only if no earlier place claimed. A claim with no place counts as place 0 and holds everyone back. Own echoes ignored. Claims forgotten after `CLAIM_MEMORY_SECONDS`.
- **Ties**: in a party every client counts itself first, so every claim says place 1. `RecordClaim` keeps the sender's `ns:NormalizePlayerName` key, and an equal place goes to the name that sorts first (and the claim's own key carries the roller's normalized name, so that function must give the same bytes on every computer: Shared Utilities → Names); `PostWhenUnclaimed` stays quiet when an equal claim's sender sorts before its own name. Diagnostics' Raid Roll lines print the name used for the tie.
- Registers `ns.ADDON_MESSAGE_PREFIX` at `PLAYER_LOGIN` itself, because parked Roll Calls (which also registers it) isn't loaded.

### Speedy Loot

- `Features/Speedy-Loot.lua`; panel `Options/Options-Speedy-Loot.lua` (`ns.FeatureSwitch("speedyLoot")` and a `Kit.Example` of `MESSAGE_LOOT_LEFT_ON_CORPSE` with the client's `ERR_INV_FULL`, hidden while off). Setting `ns.db.global.speedyLoot`.
- Owns the add-on's one slot-emptying `LOOT_READY` handler, `OnLootReady`: `HookReplacementLootWindows` → `ns.StampWorldLoot` → `ns.PlayPickPocketSound` → `RunSpeedyLoot`. Anything that reads loot slots on `LOOT_READY` goes in here before the pass; other modules hear `LOOT_READY` only for the fact it fired (Automated Opening's open confirmation).
- `RunSpeedyLoot` gates, in order: switch; `ns:AreWeMasterLooter()` (stands down for the whole master-loot session, wider than `WillAutoMasterLoot`: `LootSlot` would vacuum threshold loot into the ML's bags or pop `MasterLooterFrame_Show`, which errors on some clients); Auto Loot CVar XOR `IsModifiedClick("AUTOLOOTTOGGLE")`; throttle `LOOT_THROTTLE_SECONDS`, only for repeat `LOOT_READY`s within one loot session (`LOOT_CLOSED` resets it, since Automated Opening opens containers closer together than that).
- Loots bottom-up (mirrors client auto loot, no index shift). Locked slot (6th return of `GetLootSlotInfo`) is still being rolled for: skipped. Non-item slots (`GetLootSlotType ~= ns.LOOT_SLOT_TYPE_ITEM`) take no space and are always taken. A corpse's or chest's Bind on Pickup item is never taken: it stays in the window for the player (maintainer). A container's is taken like anything else (maintainer).
- Bag model, per pass: `ReadBagSpace` once (general slots, each specialty bag with its family through `ns.GetItemFamily`, keyring as `KEY_FAMILY` where `ns.HasKeyring()`; both shims in `Features/Utilities.lua`). `TakeSpaceFor` spends per item, cheapest first: a carried stack (room counted as if every stack but the last were full; `space.incoming` counts what this corpse already sent), then a family-matching specialty bag, then a general slot. A looted bag/quiver never goes in a specialty bag. Uncached item → general slot. Separate from `ns.CountFreeBagSlots` (general only).
- Window suppression, by where the loot came from (`fromBagItem` = `ns.CurrentLootSource() == "item"`, `Features/Loot-Sounds.lua`):
  - Corpse, chest, unknown source: hidden only when the pass took everything (`tookEverything = not leftBehind and not bagsTight`). `leftBehind` = a BoP item, an item with no room, or a taken item with a nil bind type (uncached, so it may ask `LOOT_BIND`, which works only while the loot session is open); it also forces `ns.GetLootWindow():Show()`. `bagsTight` = took an item and left fewer than `ns.MinFreeSlots()` general slots (hiding closes the loot before the server answers any `LootSlot`).
  - Container opened in the bags: always hidden, room or not, loaded or not, except while `holdForBind`, set for a container only by `LOOT_BIND_CONFIRM` (`OnLootBindConfirm`; for a corpse, also by a BoP item left for the player): hiding closes the loot, which cancels the question. The toasts show what came out, and what wasn't taken stays in the container, which opens again (maintainer).
  - `ShouldHideLootWindow` is the one test every hook asks: `suppressLootWindow`, or a pass that ran this session (`passRanThisSession`) with a bag-item source now and no `holdForBind`. The second half catches a source GUID that arrives after the pass.
  - `OnLootOpened` asks it again for a window already up, because a `Show()` on a shown frame fires no `OnShow`. `LOOT_CLOSED` clears all of it.
- Three loot windows, one hook each: old `LootFrame` (Era, Anniversary, MoP) and ElvUI/Tukui replacements (`ns.LOOT_WINDOW_REPLACEMENTS`) get `HookScript("OnShow", HideFromOnShow)` (each is shown by one `Show()` and closes the loot from its own `OnHide`, so a hide from `OnShow` is clean); WoW Forever's Retail `LootFrameMixin` gets `hooksecurefunc(LootFrame, "Open", ...)` calling `CloseForeverLootFrame` (`Close`, `StopAllAnimations`, `HideUIPanel`). Told apart by `IsForeverLootFrame`, on `rawget(LootFrame, "Open")` (mixin method on the table vs widget methods behind the metatable). Replacements are hooked lazily on first `LOOT_READY`, once per frame (`hookedReplacements`).
- Refused pickup after the pass closed the loot: `closedPassAt` stamps a pass that took everything, an item included (never a container's window hidden over leftovers); `UI_ERROR_MESSAGE` within `ns.LOOT_BOUNCE_WINDOW` matching `ns.IsLootBounceErrorID` prints `MESSAGE_LOOT_LEFT_ON_CORPSE` with the client's reason via `ns:StatusPrint`, and plays `ns.PlayBagFullSound` for full bags only, under `ns.ClaimBagFullWarning`. Never reopens the loot. The line names no corpse (its key still does), since a chest's or container's loot prints it too.
- `ns.GetSpeedyLootState` (pass ran, held for a bind, suppressed) exists for the Speedy Loot Context report; all three clear on `LOOT_CLOSED`.
- Openables List Ignore does not affect Speedy Loot (deliberate).

### Auto Loot CVar

- `Features/Auto-Loot.lua`. `ns:IsAutoLootNeeded()` = `global.speedyLoot or profile.autoOpen`. `ns.EnsureAutoLoot` writes `autoLootDefault` = 1 only when `ns:IsAutoLootCVarEnabled()` reads off; prints nothing (disclosed in both switch descriptions via `AUTO_LOOT_DEFAULT_TEXT`).
- Callers: first `PLAYER_ENTERING_WORLD` that needs it, after a fixed delay in `OnPlayerEnteringWorld` (`hasCheckedAutoLoot` set when scheduled); the `apply` of the `autoOpen` and `speedyLoot` `ns.FEATURES` records when turned on; `ns:ApplyProfile` while needed.
- No saved setting of its own: the two feature switches are the opt-out. Rolls, master loot and trade announcements never touch the CVar.

### Automated Opening

- `Features/Automated-Opening.lua`; panel `Options/Options-Automated-Opening.lua`. Profile keys: `autoOpen`, `autoOpenWhere` (`"ALWAYS"`/`"OUTSIDE_INSTANCES"`), `autoOpenGroup` (`"ALWAYS"`/`"SOLO_ONLY"`), `autoOpenWithFishingPole`, `autoOpenMinFreeSlots`. Hold-off rows are `Kit.SubToggleRow`s over those strings; Minimum Free Bag Slots is a `Kit.SubLabelRow` dropdown (`minFreeSlotsRow`) from `ns.MIN_FREE_SLOTS_LOWEST` to `ns.MIN_FREE_SLOTS_HIGHEST`, read through `ns.MinFreeSlots`. Each setter forces a scan. The panel description is a function, so it names the count the dropdown holds now. Timing constants in `Data/Data.lua` → Automated Opening (`ns.OPEN_TICK_INTERVAL`, `ns.SCAN_DEBOUNCE`, `ns.WORLD_LOAD_DELAY`, `ns.OPEN_RECHECK_DELAY`, `ns.OPEN_ANSWER_TIMEOUT`, `ns.OPEN_REFUSAL_LIMIT`, `ns.PICK_LOCK_RESCAN_DELAY`, `ns.STATUS_FLUSH_DELAY`).
- **Scan.** `ns.ScheduleOpeningScan(force)` returns silently until `worldReady` (`ns.WORLD_LOAD_DELAY` after an initial login/reload `PLAYER_ENTERING_WORLD`). Unforced: debounced `ns.SCAN_DEBOUNCE`, later requests absorbed (`scanPending`/`scanDueAt`).
  - Forced: setting changes, world load, `PLAYER_REGEN_ENABLED`, `UPDATE_STEALTH` (leaving stealth), Pick Lock settle (`ns.RescanAfterUnlock`, also on `TRADE_CLOSED` for boxes another Rogue unlocked), interaction close (`BANKFRAME_CLOSED`, `GOSSIP_CLOSED`, `MAIL_CLOSED`, `MERCHANT_CLOSED`, `QUEST_FINISHED`, `PLAYER_INTERACTION_MANAGER_FRAME_HIDE`, `TRADE_CLOSED`), and `LOOT_CLOSED` of a window one of our opens produced (`lootWindowFromOpen`).
  - Debounced: `BAG_UPDATE_DELAYED`, `BAG_NEW_ITEMS_UPDATED`, own `CHAT_MSG_LOOT`, other `LOOT_CLOSED`, zone change (non-initial `PLAYER_ENTERING_WORLD`), solo↔grouped flip only (`GROUP_ROSTER_UPDATE`, `wasGrouped`), main-hand `PLAYER_EQUIPMENT_CHANGED`, `PLAYER_LEVEL_UP`.
- `RunScan`: recount free slots → set `isPaused` → `AnnounceStatus`; stop if off or in combat; while Open Now runs, only restart the tick (see Open Now); stop under hold `BAGS`/`INSTANCE`/`GROUP` (each lifts through a rescan); `FISHING` still builds the queue (its notice is owed only when something waits); `BuildQueue`; start tick if safe; `AnnounceFishingPoleHold`. `RunScan` and `OnScanDebounceElapsed` are file locals so a bag event allocates no closures.
- **Queue.** Flat `(bag, slot, itemId)` triple array with head/tail cursors, wiped when drained. `ShouldOpen`: `ns:GetOpeningAction == ns.OPENING_OPEN`, not in `refusedItems`, level ≤ `UnitLevel` (`ns.OPENABLE_ITEM_LEVELS` first, else 5th return of `C_Item.GetItemInfo`; uncached = tried), and not `ns.IsItemLocked` (every Open item is lock-checked, not just lockboxes).
- **Open.** `OpenTick` (`openTimerLive`: only `StartOpenTick` sets it, only `OpenTick` clears it, so one chain): combat or secret cast → return without re-arming; cast/channel → re-arm; `IsSafeToOpen` false or empty queue → stop; `IsWaitingOnPlayer` → re-arm; last open unanswered within `ns.OPEN_ANSWER_TIMEOUT` → re-arm; else `CountRefusedOpen`, pop, `C_Container.UseContainerItem` only if the same item still sits there, `RecheckSlot` after `ns.OPEN_RECHECK_DELAY` (re-queues a stack or an untaken open).
- **Refused opens** (holiday-gated items on WoW Forever, uncached level, a unique item already carried, rules no API reports): only a shrinking stack proves an open used the container.
  - `LOOT_READY`/`LOOT_OPENED` (`OnLootAnswer` → `AnswerOpen`) only stops the wait: it moves `pendingOpenSlot` (bag, slot, `stackBefore`, set in `OpenTick`) into `answeredOpen`. A loot session is no proof: when the game refuses the loot, the container stays and its window closes.
  - `LOOT_CLOSED` of that window → `SettleAnsweredOpen`: after `ns.OPEN_ANSWER_TIMEOUT`, the same container at a stack ≥ `stackBefore` counts a refusal (`CountRefusal`); fewer clears the streak.
  - `RecheckSlot` seeing the stack shrink → `ConfirmOpen(itemIdentifier, openedAt)`, which clears the streak and ends the wait only for its own open (`openedAt == pendingOpenAt`), so a late signal can't claim a newer open. Covers a Speedy-Loot-emptied session that closes before either loot event reaches us.
  - An open unanswered past the timeout counts (`CountRefusedOpen`). `ns.OPEN_REFUSAL_LIMIT` in a row puts the ID in file-local `refusedItems` until level-up (wiped) or reload. `ns.IsOpeningSetAside(itemId)` reads it for Diagnostics' Locked Boxes.
- **Safety gates.** `IsSafeToOpen` (stops the tick until next scan): switch; any `ns:GetAutomatedOpeningHold()` (Open Now lets its listed holds through) (`"BAGS"`, `"FISHING"` via `ns.IsFishingPoleEquipped` using `GetItemInfoInstant` class/subclass, `"INSTANCE"`, `"GROUP"`; also read by the mini-map menu); combat; `IsInteractionActive` (merchant, mail, trade, bank, guild bank, `AuctionFrame`/`AuctionHouseFrame`, gossip, quest, `ns.IsLootWindowShown`); `IsPlayerStealthed` (stealth, or Shadowmeld aura, treated as present while `C_Secrets.ShouldSpellAuraBeSecret` says it would read secret); `C_Secrets.ShouldUnitSpellCastingBeSecret`; `ns.CountFreeBagSlots() >= ns.MinFreeSlots()`. `IsWaitingOnPlayer` (tick waits, since no event ends these): `StaticPopup1`, `SpellIsTargeting`, `CursorHasItem`, item in `GameTooltip`.
- **Pause/resume** on `ns.MinFreeSlots()` (also Speedy Loot's bags-tight line and the menu's waiting note). `AnnounceStatus` holds while an interaction window is open; `OnInteractionClosed` flushes after `ns.STATUS_FLUSH_DELAY`; a line `ns:StatusPrint` refuses stays owed (`announcedPaused` unchanged). A full-bag `UI_ERROR_MESSAGE` (`ns.IsBagFullErrorID`) pauses at once only while our open is pending; the warning (`ERR_INV_FULL` + `ns.PlayBagFullSound`) plays only if `ns.ClaimBagFullWarning`.
- Fishing pole notice: `MESSAGE_OPENING_FISHING_POLE` once a session (`toldFishingPoleHold`), only when something is queued; retried if the quiet window drops it.
- **Open Now** (`ns.OpenNow`, `ns.CountOpenNow`; the mini-map menu's row): opens what waits despite a hold the player chose. `OPEN_NOW_HOLDS` is `FISHING`, `INSTANCE`, `GROUP`, never `BAGS`; every other `IsSafeToOpen` check and the free-slot minimum still apply.
  - `ns.OpenNow` sets `openingNow`, builds the queue once and starts the tick; `IsSafeToOpen` lets a listed hold through only while `openingNow`.
  - `SettleOpenNow` clears it once nothing is queued, ticking, waiting on an answer (`pendingOpenItem` within `ns.OPEN_ANSWER_TIMEOUT`) or on a recheck (`rechecksInFlight`), or once the switch is off or no hold is left. Called from `ns.OpenNow`, `RecheckSlot` and `RunScan`.
  - While set, `RunScan` neither rebuilds nor holds the queue, only restarts the tick, so a bag event mid-drain can't add containers or stop it.
  - `ns.CountOpenNow` counts what `ShouldOpen` takes, stacks in full; 0 unless a listed hold is all that stands in the way.
- `ns.GetOpeningPipelineState` hands Diagnostics the private scan, queue and timer state. No hold, items queued and no timer running = a stalled queue.
- Panel: `pausedExampleRow` shows `MESSAGE_OPENING_PAUSED` with `ns.MinFreeSlots()`, hidden while opening is off.

### Openable Items

- `Features/Openable-Items.lua`; panel `Options/Options-Openable-Items.lua` (child of Automated Opening). Data: `ns.OPENABLE_ITEMS` (`{ [itemId] = default }`) and `ns.OPENABLE_ITEM_LEVELS` (`{ [itemId] = requiredLevel }`) in `Data/{Folder}/Openable-Items-{Folder}.lua`.
- Five defaults (`Data/Data.lua`): `ns.OPENING_OPEN`, `OPENING_UNLOCKED` (lockbox), `OPENING_IGNORE` (may hold BoP), `OPENING_IGNORE_RAID`, `OPENING_IGNORE_UNIQUE`. `DEFAULT_ACTIONS` maps each to Open/Ignore. Only `OPENING_OPEN`/`OPENING_IGNORE` are saved or offered (`VALID_ACTIONS`, `ns.OPENING_ACTION_ORDER`); the reason is data.
- API: `ns:GetOpeningDefault` (raw default, nil if unlisted), `ns:GetDefaultOpeningAction`, `ns:GetOpeningAction` (player choice else default; nil for unlisted or removed, so only listed items open; Loot Toasts' Openables row keys off it), `ns:GetOpenableItemList`, `ns:SetOpeningAction` (no-op for unlisted; setting back to default deletes the entry), `ns:AddOpeningItem` (removed listed item → its default; new item → Open), `ns:RemoveOpeningItem` (listed → `ns.OPENING_REMOVED` sentinel; added → nil), `ns:RestoreDefaultOpeningActions` (wipe), `ns:AreOpeningActionsDefault`. Every change → forced scan + `ns.RefreshSettings`.
- Saved: `ns.db.global.openingActions`, differences only, so new data and defaults reach every player with no migration.
- `ns:CanAddOpeningItem`: `C_Item.DoesItemExistByID` and no equip slot (`""`, nil or Retail's `INVTYPE_NON_EQUIP_IGNORE`), since using gear equips/binds it. The panel's `AddItem` prints `MESSAGE_ITEM_NOT_OPENABLE` for an existing item refused; nonexistent IDs drop silently.
- Reason tags come from the default, never the action: `ns:GetOpeningTag` (`DEFAULT_TAGS`: client `LOCKED`, `OPENING_TAG_SEALED` for both sell-sealed reasons, `OPENING_TAG_UNIQUE`).
- Bag rows (`CollectBagRows`, on demand, never cached): `ns.GetLockedBoxes` (Open + reads Locked; mini-map Locked Items, Diagnostics), `ns.GetSealedContainers` (Ignore, with tag; mini-map Automated Opening block).
- Panel: `ns:BuildItemListOptions` with `tagFor` (silver reason tag) and an Open/Ignore `actionColumn`; feature-off line via `ns.AddFeatureOffLine(args, 3, "autoOpen")`; Enable Ignore Notifications (`profile.openingIgnoreNotifications`) never hides, its `Kit.Example` hides while opening is off; example item `ns.ExampleIgnoredContainer` (lowest plain-`OPENING_IGNORE` ID in this flavor's data).
- Data invariants the code relies on: every `OPENABLE_ITEMS` value is one of the five defaults; every `LOCKBOX_SKILL_LEVELS` key is an `OPENING_UNLOCKED` row.

### Opening Notices

- `Features/Opening-Notices.lua`, own `CHAT_MSG_LOOT` via `ns.ParseOwnLootMessage`. Both notices need `autoOpen`.
- Open + default `OPENING_UNLOCKED` + `profile.lockboxNotifications` + `ns.LockboxScopeAllows(lockboxNotificationsScope)` → `MESSAGE_ITEM_WILL_AUTO_OPEN` via plain `ns:PrintMessage` (no cooldown).
- Ignore + `openingIgnoreNotifications` → `ns:AnnounceItemOnce` with `IGNORED_NOTICES[default]` (`MESSAGE_ITEM_IGNORED_RAID`, `_UNIQUE`) else `MESSAGE_ITEM_IGNORED` (also for player-set Ignore).

### Lockbox Tooltips

- `Features/Lockbox-Tooltips.lua` (not in the Mists TOC); panel `Options/Options-Lockboxes.lua` (child of Automated Opening, status line while opening is off). Data `ns.LOCKBOX_SKILL_LEVELS` in `Data/{Folder}/Lockbox-Skill-Levels-{Folder}.lua`. Profile keys `lockboxTooltips`/`lockboxTooltipsScope`, `lockboxNotifications`/`lockboxNotificationsScope`; scope `"ROGUES"`/`"ALL"` through `ns.LockboxScopeAllows` (`Features/Utilities.lua`).
- Skill name from the skill line, `C_TradeSkillUI.GetTradeSkillDisplayName(ns.SKILL_LINE_IDS.LOCKPICKING)` (`ns.GetLockpickingSkillName`, cached once read): never from the tooltip (circular) or the Lockpicking spell (different record, differs in esMX). Rank via `ns.GetSkillLineRankByName`, Rogue only; nil on WoW Forever. Mists' `ns.SKILL_LINE_IDS` is empty; `BuildLockboxOptions` drops the tooltip row and uses `LOCKBOXES_SECTION_DESCRIPTION_NO_TOOLTIPS` when `ns.GetLockpickingSkillName` is nil.
- `AddLockboxLine`: one `ScanTooltipLines` pass finds our block (a left line equal to the skill name whose right line holds `ADDON_SHORT_NAME` as substring = already added; the right side alone isn't enough, since every block's `ns:AddTooltipHeader` carries the Short Name) and the client's own requirement line (pattern from `ITEM_MIN_SKILL` via `ns.BuildFormatPattern`). Two shapes: client states the requirement → add only the player's rank (none if unreadable); otherwise `ITEM_REQ_SKILL` with the required skill, green/red when rank is known.
- Hooks installed at `PLAYER_LOGIN` (behind add-ons that hooked at load): `GameTooltip:SetBagItem`, `SetInventoryItem` (bank slots where bank is container -1), and where present `SetLootItem`, `SetTradePlayerItem`, `SetTradeTargetItem`, `ItemRefTooltip:SetHyperlink` (`LINK_HOOKS`). Adds synchronously inside the build.

### Loot Sounds

- `Features/Loot-Sounds.lua`; panel `Options/Options-Loot-Sounds.lua`. Profile: `lootSoundsEnabled` (master), `lootSounds` (chime) + `lootSoundThreshold`, `pickPocketSound`. Chime `ns.LOOT_SOUND_FILE`; Pick Pocket `ns.SOUND_KIT_IDS.PICK_POCKET`. Rows carry `Kit.SoundPreview` speakers (README-Notes exception). Chime dropdown starts at Uncommon (`ns.OptionsQualityChoices(2, "+")`).
- Chime only for corpse/chest loot. `ns.CurrentLootSource` (Speedy Loot reads it too, for its window) reads slot GUID prefixes: `Creature`/`Vehicle`/`GameObject` → `"world"`; only `Item` → `"item"`; nothing → `"unknown"`. `ns.StampWorldLoot`: world opens `worldLootOpen`, item closes it, unknown leaves it. Runs on `LOOT_READY` (inside Speedy Loot's handler) and `LOOT_OPENED`. `LOOT_CLOSED` stamps `worldLootClosedAt`; the chime stays allowed for `ns.LOOT_SOUND_WINDOW` after.
- `ns.PlayLootSound` from own `CHAT_MSG_LOOT`, quality via `ns.GetLinkQuality` ≥ threshold. Group loot, item-made loot and roll wins stay silent.
- Pick Pocket: `UNIT_SPELLCAST_SUCCEEDED` (player, `ns.SPELLS.PICK_POCKET`, after `C_Secrets.ShouldUnitSpellCastingBeSecret`) arms `pickPocketAt`; `ns.PlayPickPocketSound` plays once a non-empty loot window opens within `ns.PICK_POCKET_LOOT_WINDOW`, disarming. Same two call sites as the stamp.

### Loot Toasts

- Files: `Features/Loot-Toasts.lua` (rows, stack, motion, entry points), `Loot-Toasts-Filters.lua` (`ns.IsLootToastWanted`), `Loot-Toasts-Money.lua`, `Loot-Toasts-Winning-Rolls.lua`, `Loot-Toasts-Handle.lua` (anchor, handle, intro, `ns.SetLootToastsEnabled`). Panels `Options/Options-Loot-Toasts.lua`, `Options/Options-Loot-Toast-Filters.lua` (child). All settings profile except `ns.db.global.lootToastPosition`. Switch `profile.lootToasts`, off by default.
- Item pipeline: `CHAT_MSG_LOOT` → skip if switch off or a roll line → own parse first, then the crafted-item parse (`ns.ParseCreatedItemMessage`, a toast with no looter or roll), else group parse → `ns.ShowLootToast(link, qty, looter, ns.ClaimWinningRoll(...))` → `ns.IsLootToastWanted` → `ItemToastText` (strip brackets, add `ITEM_QUANTITY`, looter through `LOOT_TOASTS_LOOTED_BY[_ROLL]`, class color via `ns:GetGroupMemberClassColor` else silver, or `LOOT_TOASTS_YOU_WON_ROLL`) → `PushToast` (merge, else queue) → `EnterToast(entry)`. A group item turned down while uncached: `C_Item.RequestLoadItemDataByID` and one retry after `GROUP_ITEM_RETRY_SECONDS`.
- Merging: the client can print one loot line per item for a single purchase or move. An item row carries `merge = { key, count, build }` (key = looter plus exact link; `build(total)` rewrites the text); `PushToast` adds a matching line to a row still in `pending` (`MergeIntoQueued`, no time limit) or to one on screen whose last addition was within `ns.LOOT_TOAST_MERGE_WINDOW` (`MergeIntoShown`, which restarts the fades). `countQuantity` follows the total, for Bag Count. A roll win never carries a merge, so it is always its own row; money and currency don't either.
- Filters (`ns.LOOT_TOAST_FILTER_ROWS`, `Data/Data.lua`): Mine (`lootToastMine`) / Group (`lootToastGroup`) tables keyed by row; rarity rows (Armor, Weapon, Gem, Trade Goods) add `lootToastMineQuality`/`lootToastGroupQuality`. Subclass rows (Mount, Companion Pet) win over their class row. Check order by cost: no item ID → shown; Openables (any listed item, `ns:GetOpeningAction ~= nil`, Open or Ignore alike: the toast is the player's cue that GogoLoot may act on it); type row (+quality; unreadable quality passes); bind type BoP / `ns.BIND_QUEST_ITEM` (Quest row); quest starter last via `ns.ItemStartsQuest` (README-Notes exception). `minimumExpansion` hides a row (Gem, Currency) on older clients. Group defaults: Armor, Weapon, Quest; rows absent from defaults read off.
- Money: `CHAT_MSG_MONEY` → `ns.ParseMoney` (client `GOLD_AMOUNT`/`SILVER_AMOUNT`/`COPPER_AMOUNT`) → `ns.ShowMoneyToast` (Mine `MONEY` only; `ns.MONEY_ICON_*` by magnitude; text from `ns.FormatMoney`, numbers colored too). Currency: `CHAT_MSG_CURRENCY` → `ns.ParseCurrencyMessage` (`CURRENCY_GAINED*`, fallback any currency link = 1) → `ns.ShowCurrencyToast` (Mine `CURRENCY`; icon/quality from `C_CurrencyInfo.GetCurrencyInfo`). No Group boxes: the game reports only own coin/currency.
- Winning rolls (`Loot-Toasts-Winning-Rolls.lua`): reads every `CHAT_MSG_LOOT` regardless of the toast switch, because the winner summary needs it. `ns.RecordRollLine` keeps `openRolls[historyLink or itemLink][player]` until the won line, calls `ns.OnRollWon` on every won line if defined (roll from the no-spam won line or that player's recorded roll), then holds `winningRolls[player\nlink]` for the winner's loot line to claim once (`ns.ClaimWinningRoll`). Pruned after `ROLL_RECORD_SECONDS`. Shown per side by `lootToastWinningRollMine`/`Group`.
- Stack: `active` oldest-first; `Restack` offsets from the end so the newest sits at the anchor; rows pin to a corner of `ns.GetLootToastAnchor()` (`lootToastGrowth` top/bottom × `lootToastAlign` left/right), never center. `MaxVisible` resolves `ns.LOOT_TOAST_UNLIMITED` to `math.huge`; the cap retires the oldest.
- Row: sizes on a grid scaled from `GRID_FONT_SIZE` through `GridSize` (`ROW_UNITS`, `BORDER_UNITS`, `TEXT_GAP_UNITS`, `ROW_SPACING_UNITS`, `BACKDROP_TAIL_UNITS`, `SLIDE_UNITS`); quality-colored frame (`ns.GetQualityColorRGB`), art cropped by `ICON_CROP`, rounded by two mask TGAs (`ICON_BORDER_MASK`, `ICON_ART_MASK`); `Measure` sizes text to the string (`SetWidth(0)`), truncating only past `TEXT_WIDTH_RATIO`. A test pins the default measures.
- Motion: entry staggered by `ns.LOOT_TOAST_ENTRY_INTERVAL` via `pending` + one drain timer (the test loader sets it to 0); slide = two `Translation` animations netting zero; `RestartFades` resets every non-hovered, non-sample row on each new row; Epic+ (`FLASH_MIN_QUALITY`) additive flash. `PlayFade` stamps `lootToastDuration` at play time.
- Hover (`lootToastTooltips`, off by default, so the stack never takes the pointer over the world): `toast.hover` child over icon+text only, motion-only (never clicks), enabled only for item rows with the setting on (`TakesPointer`); tooltip anchored to the hover child; fade paused while hovered. `ns.ApplyLootToastTooltips` re-applies to live rows.
- Bag Count (`lootToastBagCount`): own-loot rows keep `countItem`; text re-read on entry and every `BAG_UPDATE_DELAYED` (the loot line can precede or follow the bag update); shown only when carried > looted.
- Fonts: LibSharedMedia list rebuilt per dropdown open (`ns.GetLootToastFontChoices`); `"DEFAULT"` = `GameFontNormal`'s face; flags carry weight (`"NONE"` → `""`); `ApplyFont` falls back keeping flags.
- Handle (`Loot-Toasts-Handle.lua`): `GogoLootLootToastAnchor`, created on first use, fixed size; a window title (`ns.MenuKit.WindowTitle(LOOT_TOASTS_HANDLE_TITLE)`) over the body lines, both laid out per alignment by `ApplyHandleLayout`. Unlocked: drag to move (`ns.SaveLootToastPosition`), right-click locks, Escape locks (in `UISpecialFrames`; its `OnHide` locks while `unlocked`, which `ApplyUnlocked` sets before hiding so a lock never runs twice), Lock Position and Disable buttons; samples (`ns.RefreshLootToastSamples`, below) rebuilt on every appearance change. `ns.SetLootToastsEnabled` raises/lowers the handle and syncs Standard Loot Messages and the game's loot pop-ups. Intro: `lootToastsIntroSeen` per profile, shown at `PLAYER_LOGIN` and after `ns.ApplyLootToastSettings` (profile change, which first locks); any way out (right-click, Escape, Lock Position, Disable, the panel's Lock) dismisses it.
- Samples: one per cap row (`SAMPLE_COUNT_UNLIMITED` on Unlimited), each the real `ns.SAMPLE_ITEM_IDS` item of its quality, from the lowest Mine rarity quality to Epic (`MAX_SAMPLE_QUALITY`), running through the qualities in turn from a random start so each shows before one repeats. An unloaded item reads `LOOT_TOASTS_EXAMPLE_ITEM` and sets `awaitedItem`; `OnSampleItemLoaded` puts the name on the sample already standing, never a rebuild, and the watcher leaves once nothing waits.
- Options: everything below the switch goes through local `Add` so it hides with the switch; order is tooltips, position, Stack, Text, then Blizzard Windows (Blizzard Loot Pop-ups); Stack/Text rows through `SettingRow`, which calls `ns.RefreshLootToastSamples` (or `ns.ApplyLootToastLimit` for the cap). The font size dropdown also offers a saved off-step value. Filters panel: three groups (rarity in data order; types A–Z by client name; own rows), then Bag Count and Winning Roll rows in the same columns.

### Standard Loot Messages

- `Features/Standard-Loot-Messages.lua`; dropdown beside Enable Loot Toasts (`profile.standardLootMessages`, `ns.STANDARD_LOOT_MESSAGES_DISABLE` default).
- Wanted hidden = `lootToasts` and dropdown on Disable. `ns.SyncStandardLootMessages` acts only when that differs from `ns.db.char.standardLootMessagesHidden`; hiding removes shown `LOOT`/`MONEY` groups from `ChatFrame1` and records them in `char.lootGroupsHiddenByGogoLoot`; showing restores only recorded ones. Uses `ContainsMessageGroup`/`AddMessageGroup`/`RemoveMessageGroup` (the client persists them). Waits for `ChatFrame1.isInitialized == 1`.
- Callers: `ns.SetLootToastsEnabled`, the dropdown setter, `ns:ApplyProfile`, and `ns:After(STANDARD_LOOT_SYNC_TIMER, STANDARD_LOOT_SYNC_DELAY, ...)` on `PLAYER_ENTERING_WORLD`/`UPDATE_CHAT_WINDOWS`. Prints nothing. Toasts and `print` are unaffected.

### Blizzard Loot Pop-ups

- `Features/Blizzard-Roll-Won-Window.lua` (file name predates the other two). `SPLASHES` (exported `ns.BLIZZARD_LOOT_SPLASHES`) lists each game pop-up the toasts repeat: `key`, the drawing `frame` (by global name), `setting`, panel `option` key, locale `label` stem (`_MENU` its name on both surfaces, `_DESCRIPTION`) and its `events`:
  - `rollWon`: `AlertFrame`, `LOOT_ITEM_ROLL_WON` ("You Won"); `profile.lootToastBlizzardRollWon`.
  - `lootReceived`: `AlertFrame`, `SHOW_LOOT_TOAST` and its kin (upgrade, legendary, PvP rewards; honor rides `SHOW_LOOT_TOAST` too); `profile.lootToastBlizzardLootReceived`.
  - `bossLoot`: `BossBanner`, `ENCOUNTER_LOOT_RECEIVED` (the item rows under a boss kill's banner); `BOSS_KILL` is left, so the banner still plays; `profile.lootToastBlizzardBossLoot`.
- All three default off (maintainer). `ns.IsBlizzardLootSplashMuted(key)` = `lootToasts` on and the pop-up's setting off. `ns.SyncBlizzardRollWonWindow` (name kept) walks every splash: muted → `UnregisterEvent`, else `RegisterEvent`, but only for events `Listened` recorded as registered. Other events on those frames and other add-ons' registrations are untouched; neither frame is protected, so no taint.
- `Listened(frameName, event)` reads `IsEventRegistered` once per event, before GogoLoot first touches it, and caches it. `ns.HasBlizzardLootSplash(key)` is true when any of its events listened; it reads every event, so each records its original state. Classic clients' `AlertFrame` listens for none and they have no `BossBanner`, so nothing is registered there and every row hides. `ns.HasBlizzardLootSplashes` asks for any.
- Surfaces: a Blizzard Windows section closing the Loot Toasts panel (`MENU_BLIZZARD_POPUPS`, the menu section's own title; header hidden while `ns.HasBlizzardLootSplashes` is false; one toggle per splash, looped from `ns.BLIZZARD_LOOT_SPLASHES`, hidden where the client lacks it, its spacer only when a shown toggle sits above it); a Blizzard Windows section in the mini-map's Roll Messages flyout (Mini-map Button and Menu); the Loot Toasts Context report.
- Callers of the sync: `ns.SetLootToastsEnabled`, each option and menu toggle, `ns:ApplyProfile`, `PLAYER_ENTERING_WORLD`.

### Tint Tradable Gear

- `Features/Tint-Tradable-Gear.lua`; switch and color rows on the Automated Master Looting panel (`BuildTradableTintToggle`, `BuildTradableTintColorRow` in `Options/Options-Master-Looter.lua`) but answers only to `profile.tradableTintEnabled` / `tradableTintColor`, independent of automation.
- Carried bags only. `PaintButton` pre-filters from `C_Container.GetContainerItemInfo` (bound, quality ≥ `ns.TRADABLE_MIN_QUALITY`), then `IsTradableGear` (`ns:SafeGetItemInfo` BoP check, then `ns.GetBagSlotTradeSeconds`). Verdicts cached as expiry time keyed `bag:slot:link`, wiped on `BAG_UPDATE_DELAYED`; `C_Timer.NewTicker(ns.TRADABLE_TINT_CHECK_SECONDS)` repaints when a kept clock runs out. `shownItemId` mismatch (window drawing something other than the live slot) → no tint.
  - `paintedButtons[button]` keeps the call's own `bag`, `slot`, `shownItemId` as asked, before any early return, so `ns:RefreshTradableTints` (which repaints every record with a `bag`) repeats the same question: default bags name no item, and a window that names one still has to match.
- `TINT_ADAPTERS`: default bags (`ContainerFrame_Update` on Era/TBC, per-frame `UpdateItems` + `EnumerateValidItems` on WoW Forever), Baganator (corner widget whose `onUpdate` returns false; marker `OnHide` clears), Bagnon/Bagnonium, AdiBags, BetterBags (tint on the decoration button), ArkInventory, ElvUI. Uninstalled adapters retry on every `ADDON_LOADED` and one frame after `PLAYER_LOGIN`. `ns:RefreshTradableTints` repaints known buttons and asks redraw-capable windows (`adapter[4]`) to redraw; called from both rows, `OnBagUpdateDelayed` (after wiping verdicts) and `ns:ApplyProfile`. `ns:GetTradableTintAdapterNames` for Diagnostics.

### Parked Loot Windows

- In no TOC: `Features/Roll-Calls.lua`, `Loot-Master.lua`, `Drops-By-Boss.lua`, `Loot-Windows.lua`, `Loot-Master-Window.lua`, `Loot-Tracker-Window.lua`, `Options/Options-Loot-Master.lua` (README-Notes exception "Unfinished features ship parked"). `Features/Roll-Calls.lua` is the roll engine for the Loot Master/Tracker windows; `ns.ROLL_LENGTHS` / `ROLL_*_SECONDS` / `ROLL_REJECT_*` in `Data/Data.lua` are its, not Automated Rolls'.
- Guards in loaded code (keep them): `profile.lootMaster` defaults `false`; `/gogo master|tracker|drops` run only if `ns.ShowLootMaster` exists (`Options/Options.lua`); `Announcements-Trade.lua` calls `ns.OnLootMasterTradeCompleted` only if defined; `FEATURE_PANELS` skips the `LootMaster` row while `ns.BuildLootMasterOptions` is nil; `ns.OPTIONS_REGISTRY.LootMaster` stays defined.
- Tests load them (`FILES` in `Tests/Run.lua`); `PARKED_FILES` only lets the TOC-match test drop them. Their events stay in `ns.EVENT_NAMES`, their strings in every locale, their saved keys in `Data/Default-Settings.lua`.
- How they work (in brief, for un-parking):
  - `Features/Loot-Windows.lua`: list widgets pooled (`ns.LootWindowPool`), so a list never makes more frames than its longest showing; repaints merge into one on the next frame through named timer `lootWindowsRefresh` (`ns.RefreshLootWindows`). Only a window's `titleBar` drags it; its place is saved in `global.lootWindowPositions`, and the panel's Reset (`ns.ResetLootWindowPositions`) wipes both windows' places and centers them.
  - `Features/Drops-By-Boss.lua`: the first corpse looted within `ns.BOSS_LOOT_WINDOW` of `ENCOUNTER_END` is the boss's; its opener sends each drop as a `DROP` add-on message (encounter ID, boss name, source key, count, link; `ns.OnLootAddonMessage`), so raiders who never open it still record the drops. Raids are keyed by instance ID and bosses by encounter ID; names are display only, a sender's standing in until this client's own `ENCOUNTER_END` names the boss.
  - `Features/Loot-Master.lua`: the Roll List fills with every still-tradable BoP item in the bags (`ns:ScanTradableLoot`), keyed by item GUID (`BagItemKey`) so an entry survives a bag move. Corpse entries leave on `LOOT_CLOSED` except a won or rolling one, which waits for the window to reopen.
  - `Features/Roll-Calls.lua`: a roll counts only as a plain 1-100, the player's first that round, from a group member, while the roll is open plus `ns.ROLL_GRACE_SECONDS` (`RejectionFor`); a tie-break counts only the tied. Own calls go out as add-on messages (`Broadcast`) so other users' Trackers follow; a call made without GogoLoot is spotted from its chat line (`IsRollCall`) and counted locally, the caller's result having the final say. `IsRollCall` knows GogoLoot's own lines by the ` // ` + `ADDON_SHORT_NAME` ending `ns:BuildAnnounceMessage` gives them, so the two change together. Both chat handlers test `ns.IsSecretValue` before comparing anything.
  - `Features/Loot-Tracker-Window.lua`: opens itself when someone else calls a roll, and closes afterwards only if it opened itself (`WatchRolls`).
- Loaded helpers they call: `ns.ParseOwnLootMessage`/`ParseGroupLootMessage` (Loot-Master, Drops-By-Boss), `ns.ParseRandomRollMessage` (Roll-Calls), `ns.GetBagSlotTradeSeconds`/`ns.GetBagItemTooltipLines` and `ns.TRADABLE_MIN_QUALITY` (Loot-Master), `ns.MenuKit.WindowTitle` (every window's title), `ns:AddTooltipHeader` (Loot-Master), `ns.LowerAtoZ` (Loot-Master, its window, Roll-Calls), `ns.IsSecretValue` (Roll-Calls).

### Shared Utilities

- `Features/Utilities.lua`: the one home for API differences between engines. Each accessor resolves once at load and picks by **availability, never by truthy result**. Namespaced APIs every target client ships (`C_Item`, `C_Container`, `C_AddOns`, `C_CVar`) are called directly (`ns:IsAutoLootCVarEnabled`).
  - Loot method/threshold accessors and `ns:AreWeMasterLooter`: see Master Looter Detection.
  - `ns.LOOT_SLOT_TYPE_ITEM` (`Enum.LootSlotType.Item` on WoW Forever's Retail engine, else `LOOT_SLOT_ITEM`), `ns.GetItemStats`, `ns.GetItemFamily`, `ns.IsSecretValue` (`issecretvalue` or always-false).
  - `ns.HasKeyring`: picked once at load; always false without `KEYRING_CONTAINER`, else `C_ActionBar.ShouldShowKeyring` first, `IsKeyRingEnabled` fallback (MoP Classic defines `KEYRING_CONTAINER` with no keyring).
  - `ns.AddMessageEventFilter` (nil on neither API).
  - `ns.HookItemTooltips(callback)`: the older script goes first on purpose; see Roll Preview Tooltip.
  - `ns.GetSkillLineRankByName`: always nil on Camelot, even when another add-on (Questie) defines `GetSkillLineInfo`. A non-number skill count reads as unknown on every client.
- Colors: `ns.COLORS` / `ns.COLORS_RGB` built from `ns.PALETTE` at load. Accessors (`ns.GetColor`, `ns.GetColorRGB`, `ns.GetQualityColor[RGB]`, `ns.GetClassColor`, `ns.GetMoneyColor`) are dot functions each file aliases to a local.
- Money: `ns.FormatMoney(copper, colorLetters?, numberColorKey?)` writes every amount, in the client's own coin letters: largest coin first with no leading zero, a whole amount of one coin alone, else every coin below it in two digits. Plain for sent chat, letters colored for a print, numbers too for a toast.
- Text matching: `ns.LowerAtoZ(text)` lowercases A to Z only; both sides of a name, search or word comparison go through it (the item-list filter has its own `FoldCase`).
- Names: `ns:NormalizePlayerName` (realm cut, then `ns.LowerAtoZ`) is the one comparison key. It and `ns:CapitalizeFirstLetter` change ASCII letters only: `string.lower`/`upper` work byte by byte and, under some computers' locales, change the first byte of a Cyrillic, Hangul, Chinese or accented letter, which breaks the text (chat then refuses the whole message, issue #180) and makes two clients' keys differ. `ns:GetCleanUnitName` rejoins WoW Forever's `First Last` (`UnitName` returns the last name in the realm slot) and returns nil for a secret name. `ns:FormatPlayerName` capitalizes each word and drops the realm for chat. `ns:GetGroupMemberClassColor` scans the roster.
- `ns.MeasureCaptionPixels`: a hidden `GameFontHighlight` font string; sizes the item lists' Add button and Roll Macro's click column. Checkbox width in options units is the kit's `Kit.ToggleWidth`.
- `ns:SafeGetItemInfo` returns a table or nil (cold cache). The two skip halves: see Item-Type Skips.
- `ns.GetLootWindow`: ElvUI's or Tukui's replacement (`ns.LOOT_WINDOW_REPLACEMENTS`), else `LootFrame`; asked at loot time, never cached, because those UIs build their frames at login, after GogoLoot loads.
- `ns.LockboxScopeAllows`: the `"ROGUES"` / `"ALL"` rule both lockbox features share.
- `ns:AddTooltipHeader(tooltip, title)`: every GogoLoot block on a tooltip opens with it, title gold on the left, `ADDON_SHORT_NAME` gray on the right; rows under it start with `ns.TOOLTIP_INDENT`. Users: Lockbox Tooltips (title = the skill name), Roll Preview Tooltip, the trade checkbox, parked Loot Master.

### Timers

- `Features/Utilities-Timers.lua`: `ns:After(identifier, seconds, callback)`, `ns:CancelTimer`, `ns:IsTimerPending`. Scheduling a pending identifier replaces it. A superseded or cancelled `C_Timer.After` still fires and no-ops on a generation check.
- Generations are **globally** unique, not per identifier: cancelling forgets the identifier, so a per-identifier counter would restart, let the cancelled callback match its replacement's generation, run it and swallow the replacement.
- Two uses: replace-on-schedule is a trailing debounce (item-list filter, `FILTER_TIMER_PREFIX`); `if ns:IsTimerPending(...) then return end` is a leading throttle (`RefreshOptionsAfterDelay`).

### Bags and the Inventory-Full Error

- `Features/Utilities-Bags.lua`.
- `ns.CountFreeBagSlots` counts general-purpose bags only (family 0 or nil), since specialty bags can't hold what a container opens into. Automated Opening pauses on it; Speedy Loot keeps its own model.
- `ns.MinFreeSlots()`: the one free-slot minimum, `profile.autoOpenMinFreeSlots` when it is a whole number from `ns.MIN_FREE_SLOTS_LOWEST` to `ns.MIN_FREE_SLOTS_HIGHEST`, else `ns.MIN_FREE_SLOTS` (no profile yet, or a value from elsewhere). Automated Opening, Speedy Loot's bags-tight line, the menu and the panel all read it.
- `ns.GetBagItemIdentifier` falls back to the slot's link when the ID call is empty for an unloaded item. `ns.GetItemIconByID` uses `GetItemInfoInstant`, which never returns a cold nil.
- `ns.IsBagFullErrorID` (`LE_GAME_ERR_INV_FULL`) is the **only** inventory-full test; Automated Opening classifies through it. `ns.IsLootBounceErrorID` adds `LE_GAME_ERR_ITEM_MAX_COUNT`, nil-safe; Speedy Loot and Diagnostics' event-log classes (`IsCorrelatedMessageId`) use it. Both compare globals directly, no message-id walk.
- `ns.ClaimBagFullWarning`: one warning per `ns.BAG_FULL_COOLDOWN` for all callers combined (Automated Opening and Speedy Loot hear the same refusal). `ns.PlayBagFullSound` plays the race and sex voice line from `ns.SOUND_KIT_IDS.BAG_FULL_BY_RACE`, fallback `BAG_FULL_FALLBACK`.

### Scan Tooltip

- `Features/Utilities-Scan-Tooltip.lua`: one hidden `GameTooltipTemplate` named `GogoLootScanTooltip`, created on first use. The name is required: the template's line font strings are reachable only as `<name>TextLeftN`.
- `PrepareScanTooltip` sets the owner **on every call** (hiding drops the owner; an unowned tooltip reads nothing). Hidden after every read, so it never renders.
- Readers:
  - `ns.IsItemLocked(bag, slot)` returns locked and the line count (zero lines = read nothing, what Diagnostics' Locked Boxes looks for). Matches `LOCKED` against the **whole line**.
  - `ns.ItemStartsQuest(itemId)` reads by hyperlink, since loot may never reach the bags. Cached in `startsQuestByItem` only once the item is loaded (a cold tooltip lacks the line).
  - `ns.GetBagItemTooltipLines`, then `ns.GetBagSlotTradeSeconds` through `ns.ParseTradeTimeLine`: the trade clock (Tint Tradable Gear, parked Loot Master).
  - `ns.GetTooltipLines(kind, id)` for Validate Data, chosen at load: `C_TooltipInfo` when both `GetItemByID` and `GetSpellByID` exist (WoW Forever), else the scan tooltip. `ns.GetItemLinkTooltipLines(link)` reads the whole link so a random suffix's stats show (Character Rules), via `C_TooltipInfo.GetHyperlink` where present.

### Chat Lines

- `Features/Utilities-Chat-Lines.lua`: the client's own format strings read as patterns, so every locale works without shipped translations. Every reader rejects non-strings and `ns.IsSecretValue` lines (WoW Forever) before its memo.
- `ns.BuildFormatPattern(format)` → Lua pattern + `argumentOrder` (numbered `%2$s`). `PlaceholdersToCaptures` routes through stand-in bytes so a capture already written is never re-read as a placeholder. Used for loot, money, currency, lockbox requirement, trade clock and roll lines.
- Memo: each parser and matcher list keeps its last message and answer, because one `CHAT_MSG_LOOT` reaches sounds, opening, notices, toasts and roll readers. Roll matcher answers are one shared table: read only.
- **Loot lines**: `ns.ParseOwnLootMessage` → link, quantity (`OWN_LOOT_FORMATS`: `LOOT_ITEM_SELF_MULTIPLE`, `LOOT_ITEM_PUSHED_SELF_MULTIPLE`, `LOOT_ITEM_SELF`, `LOOT_ITEM_PUSHED_SELF`); `ns.ParseGroupLootMessage` → looter, link, quantity (`GROUP_LOOT_FORMATS`). Counted forms first, whole-line anchored, so `x2` isn't swallowed into the item. Own before group: the zhCN own line also matches the group format. `FindItemLink` accepts a hex or named (`|cnIQ`) link color.
- **Crafted lines**: `ns.ParseCreatedItemMessage` (`CREATED_ITEM_FORMATS`: `LOOT_ITEM_CREATED_SELF_MULTIPLE`, `LOOT_ITEM_CREATED_SELF`) shares `MatchSelfItemLine` with the own parser but keeps its own patterns and memo. Only Loot Toasts reads it; the own parser never matches a crafted line, so loot sounds, Automated Opening and Opening Notices ignore crafting. Diagnostics' Loot Line report checks both halves (`AppendCreatedLines`).
- **Roll lines** (from `LOOT_ROLL_*` formats):
  - Most open on a hidden `|HlootHistory:…|h[Loot]|h: ` link with its own number. `BuildRollMatcher` strips `LEADING_HISTORY_LINK` from the format and `FindRollLine` from the message, leaving the roll as the only number; `HISTORY_LINK_CAPTURE` returns the link as the roll's key (5th return of `ns.ParseRollResultMessage`, 6th of `ns.ParseRollWonMessage`), so two copies rolled at once stay two rolls.
  - Captures read by content, not position (translations reorder): item-link capture is the item, `%d` the roll, other text the player.
  - Matcher lists: `rollResultMatchers` (`LOOT_ROLL_ROLLED_*`, role-bonus Need first), `rollWonMatchers` (`*_WON_NO_SPAM_*` first, since the plain won format also matches them and would lose the roll), `rollChatterMatchers` (picks/passes/lost plus the result matchers). A format the client lacks is skipped.
  - Roll Audit's two: `ns.ParseRollPassMessage` (`rollPassMatchers`: the `LOOT_ROLL_PASSED_SELF*` forms first, flagged self, since the plain form would read "You" as a name; nil name = the player) and `ns.ParseRollAllPassedMessage` (`LOOT_ROLL_ALL_PASSED`). Ask the all-passed one first: its line also matches the plain pass form with "Everyone" as the name.
  - `ns.IsRollChatterMessage` recognises `LOOT_ROLL_STARTED` (bare `%s`) by shape: history link then an item link alone.
  - `ns.ParseRandomRollMessage` (from `RANDOM_ROLL_RESULT`) reads `/roll` lines; trust it only on `CHAT_MSG_SYSTEM`.
- `ns.ParseTradeTimeLine` expands `|4a:b;` plural forms (`ExpandPluralForms`), longest form first; right to the minute.
- `ns.GetLinkQuality`: link hex via `ns.QUALITY_COLORS`, Retail named color `|cnIQn:`, then `C_Item.GetItemInfo`; nil = unknown, caller decides.

### Game Message IDs

- `ns.GetGameMessageInfo` and `ns:ResolveGameMessageIds(names)` in `Features/Utilities.lua`. One walk maps this client's numeric ids back to whichever requested constant names resolved; the second return (scan count) separates "resolved nothing" from "no message table". Ids differ per flavor, and several `ERR_*` globals aren't bound as strings on 1.15.9, so everything matches on the number.
- Callers, each resolving lazily on first use into a runtime table never saved:
  - master-loot errors (`ERROR_CONSTANT_TO_LOCALE_KEY` → `ns.LOOT_ERROR_CONSTANTS`, `Features/Master-Looter-Distribution.lua`)
  - trade results (`TRADE_RESULT_BY_CONSTANT` → `ns.TRADE_RESULT_CONSTANTS`), the only caller with a text fallback (`ERR_TRADE_*`) for a client where neither constant resolved
  - Diagnostics' event-log allowlist (`IsCorrelatedMessageId` in `Diagnostics/Manifests.lua`, union of both tables plus `ns.IsLootBounceErrorID`, built on first use) and the Loot Method report (see Diagnostics Manifest)

### Outbound Messages

- `Features/Announcements.lua`.
- `ns.BuildPrintMessage(text)` / `ns:PrintMessage` print `L["ADDON_SHORT_NAME"] // body` in branded colors; printed bodies carry their own end punctuation. Options Examples reuse `ns.BuildPrintMessage`.
- `ns:BuildAnnounceMessage(formatKey, ...)` builds `ns.TARGET_MARKER .. " " .. body .. " // " .. L["ADDON_SHORT_NAME"]`, the same on every channel; sent templates carry no end punctuation. Returns nil for a missing locale key. Pipes are never stripped (bodies carry item links).
- `ns:Announce(channel, target, formatKey, ...)` is the only sender (`C_ChatInfo.SendChatMessage`). It no-ops on a nil channel **and while `profile.lootNotifications` is off**, so Enable Loot Announcements is the master switch for everything sent to chat: trades, destinations, hand-outs. Two paths print to the player instead of going silent: master-loot failure lists (`FlushLootError`, also when ungrouped; see Pending Hand-out Registry) and Raid Roll Winner's group output. The trade `self` print checks `lootNotifications` itself.
- `ns:GetGroupChatChannel()`: `INSTANCE_CHAT`, `RAID` or `PARTY`; nil solo.
- `ns:AnnounceParts(channel, target, formatKey, parts, formatArguments)` packs parts joined by `", "` into messages of at most `ns.CHAT_MESSAGE_MAX_LENGTH` bytes. Measures the decorated message, splits only at part boundaries, repeats the template. `formatArguments(joined)` returns the template's arguments, since templates place the list differently. A single part over the limit is sent anyway.
- Status channel: `ns:StatusPrint` and `ns:SetQuiet` carry Automated Opening's pause/resume and Speedy Loot's left-on-corpse lines. The quiet window is set by `LOADING_SCREEN_ENABLED`/`_DISABLED` (fixed delays in their handlers). An identical line within `ns.STATUS_REPEAT_COOLDOWN` prints once. `StatusPrint` returns false only when the quiet window held the line back; the caller still owes it.
- `ns:AnnounceItemOnce`: one print per item per `ns.ITEM_ANNOUNCE_COOLDOWN`; both Ignore notices share the stamp on purpose.
- Welcome line on `PLAYER_LOGIN` while `global.showWelcome`.

### Trade Announcements

- `Features/Announcements-Trade.lua`.
- `TRADE_SHOW` starts the trade: `tradeState` is wiped in place. Records the partner's display name, class and whisper target (`Name-Realm` cross-realm, or `First Last` on Camelot through `ns:GetCleanUnitName`).
- **Snapshot**: every `TRADE_ACCEPT_UPDATE` with either side at 1 re-reads both sides, both enchant slots and the money. Any change clears both acceptances, so the last accept reads the final window. The per-slot change events are deliberately unregistered: WoW Forever empties our side as the trade executes, just before the result. `TRADE_REQUEST_CANCEL` resets.
- **Result**: `UI_INFO_MESSAGE`, read only while a trade is open (`tradeState.player`), because every quest update lands on that event. The id maps through `GetTradeResult`: complete → announce, call `ns.OnLootMasterTradeCompleted` if loaded, reset; cancelled → reset.
- **Enchant slot asymmetry** (`ns.TRADE_ENCHANT_SLOT`): `GetTradePlayerItemInfo` puts the service text at return 5 (6 is `canLoseTransmog`); `GetTradeTargetItemInfo` puts it at 6 (5 is `isUsable`). `SafeGetTradeEnchantName(fn, slot, index)` takes the position from its caller (`TRADE_ENCHANT_RETURN_PLAYER`, `TRADE_ENCHANT_RETURN_TARGET`). Attribution is crossed: an item in **our** slot means **they** performed the service (`theirEnchantDescription`, listed on the received side), and vice versa.
- Summary: `BuildTradeSummaryParts` lists item links (merged by link, with `L["ITEM_QUANTITY"]`), then the enchant, then money (`ns.FormatMoney`; its last argument, `isPrinted`, colors the coin letters and is true only for the Me Only print). `ns.FormatTradeSummary` gives one line, for the panel Example.
- Routing (`AnnounceTradeComplete`): `announceTradeCondition` (always, `party_or_raid`, `raid_only`); `announceTradeOutput`: `self` prints through `PrintTradeSummary` (`_PRINT` templates, partner in class color, no byte limit); `whisper` whispers the partner; `group` uses the group channel and falls back to a whisper when solo. A two-sided summary goes out as one `MESSAGE_TRADE_GAVE_RECEIVED` if it fits, else splits into `MESSAGE_GAVE` (shared with the master-loot hand-out) and `MESSAGE_TRADE_RECEIVED` through `AnnounceParts`.
- `Features/Announcements-Trade-Checkbox.lua`: `GogoLootTradeAnnounceCheckbox`. Created at the first `TRADE_SHOW` where `TradeFrame` exists; parented to UIParent, only anchored to `TradeFrame`, so nothing is written into Blizzard's frame. `ns:SyncTradeCheckbox` shows it only while a trade is open **and** `lootNotifications` is on, re-reading `TradeFrame`'s strata and level each time. Clicking writes `profile.announceTrade` and calls `ns.RefreshSettings()`. Its tooltip lists When before Channel, because a ticked box under When in Raid stays silent in a party.

### Options Panel Architecture

- `Options/Options-Kit.lua`: copied Common-Core kit, CI byte-checked, never edited here. Reads `ns.PALETTE`, `ns.L`, `ns.db`, `ns.OPTIONS_REGISTRY`, `ns.FEATURES`, `ns:PrintMessage`, plus `ns.RefreshMenu`, `ns.UpdateMinimapIcon` and `ns.CLASS_COLORS` where they exist. Publishes its grid as `ns.OPTIONS_*` (`ROW_WIDTH`, `LABEL_WIDTH`, `CONTROL_WIDTH`, `SUB_INDENT_WIDTH`, ...). `Data/Data.lua` defines only GogoLoot's own widths (`ns.ROLL_ACTION_DROPDOWN_WIDTH`, `ns.OPTIONS_ITEM_TAG_WIDTH`, `ns.OPTIONS_RESTORE_BUTTON_WIDTH`, the filter-grid widths). `Options/Options-Utilities.lua` hands it its strings once (`Kit.SetText`).
- What GogoLoot relies on from the kit:
  - **One refresh**: `ns.RefreshSettings()` calls `NotifyChange` on **every** `ns.OPTIONS_REGISTRY` entry (Diagnostics included), then `ns.RefreshMenu` (every open menu, the Quick Settings window included), then `ns.UpdateMinimapIcon`. Every writer ends there. `Kit.Set(store, path, onSet)` writes, runs `onSet`, refreshes; hand-written setters call `ns.RefreshSettings()` themselves. Settings resolve through `ns.db[store]` on every read (`Resolve`), since a profile switch replaces `ns.db.profile`.
  - Rows: `Kit.Row` (one unnamed inline group per line; `hidden` goes on the group), `Kit.SubRow` (a real indent cell, since AceConfig pins a checkbox to its widget's left edge), `Kit.LabelRow` / `Kit.SubLabelRow`, `Kit.SubToggleRow`, `Kit.ToggleRow(order, toggle, { control, preview, helper })` (the toggle's one setting or speaker rides its line and hides while it's off; a caption wider than the label column by `Kit.ToggleWidth` takes the whole line), `Kit.Pairs` (two to a line at `Kit.PAIR_WIDTH`), `Kit.Section`, `Kit.FieldSets`, `Kit.Helper`, `Kit.StatusLine`, `Kit.WarningLine`, `Kit.ResetRow`, `Kit.SoundPreview`.
  - Examples: `Kit.Example(order, hidden, getLines)`, `Kit.SentLine(formKey, msg, channelIndex?, channelName?)` (`PARTY` for every group channel, `WHISPER`, `SAY`, `YELL`, `GUILD`, `CHANNEL`; draws `{rtN}` as icons, in the channel color as the player set it), `Kit.PrintedLine`, `Kit.You`.
  - Items: `Kit.ParseItem` (bare ID or link, must pass `DoesItemExistByID`), `Kit.SortItems` (by name, uncached last, ties by ID), `Kit.ItemName`, `Kit.ITEM_LINK_WIDGET` (the row's item cell; hover tooltip uses bare `item:id` so a loading row still gets one).
  - Panels: `Kit.RegisterPanel(key, builder, displayName, parentKey)` registers the **builder function**, so every repaint rebuilds it; a child nests by the parent's captured category ID; `Kit.SubPanelTitle` gives "Parent > Child". Also `Kit.PrepareTree`, `ns:OpenOptionsPanel(key)` (the combat guard, routing by category ID) and `ns.IsOptionsPanelOpen`.
  - Unused here: `Kit.ItemList`, `Kit.WarmItems`, `Kit.HideAllExcept`, `Kit.FeatureSwitches`.
  - `ns.validatingOptions`: set by the Diagnostics kit while its Options Tables report builds every panel only to validate it; `Kit.WarmItems` stands down then. GogoLoot's own builders don't read it, so a list panel built for that report still joins `panelItemLists` (`ns.WatchItemList`) and can arm the item-cache watcher.
- `Options/Options.lua`: `FEATURE_PANELS` lists `{ key, builder, title, parent? }` in tree order; a row is skipped when its builder is missing or its parent didn't register (how the parked Loot Master row stays harmless). On `SettingsPanel` OnHide it calls `ns.ForgetNewListItems` and `ns.ForgetPanelItemLists`; it starts `ns.WatchScrolledDropdowns` and `ns:WarmItemCache`.
- **`ns.FEATURES`** (`Options/Options-Utilities.lua`): the one list of master switches, in mini-map menu order: blocks first (`block = true`: Automated Rolls, Automated Opening, Loot Announcements), then the More Features switches.
  - Fields: `store`, `setting`, `name`, `caption`, `desc`, optional `descArgs`, `apply`, `notCore`. No `click`: no feature has a mini-map click (Mini-map Button and Menu).
  - `apply` writes the value plus side effects: Auto Loot enforcement and an opening scan, the trade checkbox sync, the not-master-looter print, `ns.SetLootToastsEnabled`, `ns.ApplyRollMacro`.
  - Three surfaces build from these records: each panel's switch (`ns.FeatureSwitch(setting, order)`), the General panel's Features section (`ns.FeatureSwitches(order)`: an `ns.FeatureSwitch` per record without `notCore`, captioned with the feature name alone, through `Kit.Pairs`) and the menu (a block's Toggle through `ns.FlipFeature`, More Features through `Kit.MoreFeatures`, `notCore` records included).
  - `notCore` (GogoLoot's own field) keeps a switch out of the General Features section only: `tooltipRollPreview` lives on its own child panel and in More Features.
  - `descArgs` is GogoLoot's own field: values for a description's `%s` slots naming game settings (`AUTO_LOOT_DEFAULT_TEXT`, `MASTER_LOOTER`, `ns.ROLL_MACRO_NAME`), filled by `ns.FeatureDescription` through the `ns.` wrappers; `Kit.FeatureSwitch` would not.
- **Hidden-when-off**: a panel opens on its description, then its switch; what the switch tunes hides with it, spacers included, with no `disabled` state.
  - Announcements and Loot Toasts use a local `Add(key, entry)` that hands out the next order and composes the switch's gate with the entry's own `hidden`. The Filters child panel's `Add` only hands out the order.
  - `ns.AddDestinationMessagesRow` (Announcements) carries its own master-switch gate, since it is added outside `Add`.
  - A child panel never hides behind its parent (it would open blank). `ns.AddFeatureOffLine(args, order, setting)` adds a silver `OPTIONS_FEATURE_OFF_STATUS` line naming the parent feature in gold, plus a spacer, shown only while the parent is off; returns the next order.
- **Examples** hide with their own toggle (and the master switch through `Add`), built through the feature's real builder on every draw: `ns:BuildAnnounceMessage`, `ns.FormatTradeSummary`, `ns.OptionsPrintedLine` (`Kit.PrintedLine(ns.BuildPrintMessage(text))`). Stand-ins from `ns.SAMPLE_NAMES` via `ns.OptionsExampleOther(classFile)` and real items via `ns.OptionsExampleLink(id)` (a loading line until cached). The trade Example follows `announceTradeOutput`; the automated hand-out Example takes the threshold's quality.
- `ns.OptionsQualityChoices(lowest, suffix)`: values plus sorting in quality colors. Announcements starts at Common, so a Poor hand-out is never announced, and stays Common+ whatever the group's loot threshold, so a saved choice isn't moved when the threshold changes.
- `Options/Options-Utilities-Dropdown-Watch.lua`: an AceGUI dropdown list is parented to UIParent and rides out of the window when its scroll area moves; `ns.WatchScrolledDropdowns` closes it (`AceGUI:ClearFocus`) when the open dropdown's offset changes, only while `SettingsPanel` is shown.
- `Options/Options-General.lua`: welcome toggle (`global.showWelcome`), Enable Mini-map Button (`profile.minimap.hide` inverted, then `ns:ApplyMinimapButton`), the Features section, the `/gogo` line. `Options/Options-Feedback-Support.lua`: link boxes (inputs with a no-op `set`, so the URL can be selected) from `ns.LINKS`, and the version line.

### Item Lists

- `Options/Options-Utilities-Item-Lists.lua`: `ns:BuildItemListOptions(spec)` draws Item Overrides, the Ignore List and the Openables List. Its own builder rather than `Kit.ItemList`, for kind sections, filter, New section, tags and refused-ID handling.
  - Spec fields: `getSourceTable`, `onRestore`, `isDefault` (`ns.ItemListsMatch` against a freshly built default), `onAdd`, `canAdd`, `onRemove`, `notifyKey` (registry name; keys the filter, New and the watch), `labels`, `actionColumn`, `tagFor`, `refillsWhenEmpty`, `startOrder`, `rowWidth`.
  - Layout: add line (`args.addRow`, only with `onAdd`), `spacerAfterAddRow`, filter line (`args.filterRow`), `spacerBeforeItems`, sections, the no-match or refills note, Restore Defaults right-aligned at `ns.OPTIONS_RESTORE_BUTTON_WIDTH` (always confirms; gray while `isDefault`).
  - Row: an inline group of the item cell (`Kit.ITEM_LINK_WIDGET`), optional silver tag column (`ns.OPTIONS_ITEM_TAG_WIDTH`, blank when untagged so dropdowns stay in one column), optional action dropdown (`ns.ROLL_ACTION_DROPDOWN_WIDTH`), and the remove icon (`ns.ITEM_LIST_REMOVE_ICON`, `name = ""`, label in `desc`). Remove confirms only with an action column.
  - IDs not on the client (`ns.IsItemOnClient`) get no row and no request, but stay saved.
  - Names read once through `ReadItemNames` into `knownItemNames`. Rows sort inline in `Kit.SortItems` order from the names in hand, so the comparator never queries. Building arms the watcher if any row is cold.
  - Add (`AddItem` in `AddAddRow`) silently drops an ID `DoesItemExistByID` rejects. Re-adding a listed item keeps its setting and moves it to New.
  - Add from Bags (`GetAddableBagItems`): each distinct carried item the list lacks and `canAdd` accepts, A to Z, summed counts; rests on first choice `BAGS_CAPTION` (`ITEM_LIST_ADD_FROM_BAGS`, or `ITEM_LIST_BAGS_EMPTY` disabled); read afresh every repaint.
- `Options/Options-Utilities-Item-List-Filter.lua`: per-list, per-session state keyed by registry name, never saved.
  - Kind sections: `GetItemKindHeading` uses the class name from `GetItemInfoInstant` (no server question), never the subclass. A non-quest-class item with bind type `ns.BIND_QUEST_ITEM` goes under `C_Item.GetItemClassInfo(ns.ITEM_CLASS_QUEST)` once loaded. Headings cached in `knownKindHeadings` only for loaded items. `GroupByItemKind` sorts headers A to Z; untyped rows (`""`) go above the first header.
  - New (`newListItems`, newest first) is pulled out of the kind sections by `WithNewSection` and skips both filters. It ends when the list is filtered by text (`SetListFilter`) or kind, and when Options closes (`ns.ForgetNewListItems`). Kind choices are read before New is pulled out.
  - Text filter (`listFilters`): trimmed and case-folded by `FoldCase` (ASCII plus two-byte Latin-1 and Cyrillic capitals); matches item ID, name, the setting as its dropdown reads, or the tag. Typing redraws after `FILTER_REFRESH_DELAY`; Enter or clear applies at once.
  - Kind filter (`listKindFilters`, `ns.ITEM_LIST_ALL_KINDS`): choices keyed by header text, so no translation. A picked kind that leaves the list is forgotten in `BuildItemListOptions`.
- `Options/Options-Utilities-Item-List-Widgets.lua`: two AceGUI widgets (`ns.ITEM_LIST_FILTER_WIDGET_TYPE`, `ns.ITEM_LIST_ADD_WIDGET_TYPE`).
  - Filter box: magnifier, placeholder, clear button (the remove icon); writes the list's filter itself on user typing. **Focus handover**: losing focus while its frame is hidden means a redraw released it, which opens `FILTER_FOCUS_HANDOVER_SECONDS`; the rebuilt box for the same list (identified through the entry's `arg = { registryName }`, which AceConfigDialog hands to `SetCustomData` after `SetText`) takes keyboard and cursor back on show.
  - Add box: the button, Enter, a drag-drop and a click-with-cursor-item all fire `OnEnterPressed`, reaching the entry's `set`. Button sized by `ns.MeasureCaptionPixels` (at least `ADD_BUTTON_MIN_WIDTH`). The box starts at `FILTER_BOX_LEFT`, so add and filter boxes stack in one column.

### Mini-map Button and Menu

- `Features/Minimap-Button.lua`: LDB launcher and LibDBIcon button.
  - The icon follows Automated Rolls (`ns.MINIMAP_ICONS` on/off) through `ns.UpdateMinimapIcon`, which `ns.RefreshSettings` calls.
  - Position and hide live on `profile.minimap`. `ns:ApplyMinimapButton` is `LibDBIcon:Refresh`, called again after a profile switch.
  - `OnEnter` opens the menu (`ns.ShowMenu(frame, nil, "hover")`); `OnClick` goes to `ns.RunButtonClick(frame, button)`.
  - On Camelot and Mainline the icon is masked round, resized and nudged by hand to sit in LibDBIcon's off-center Retail ring. Set directly, not through `SetButtonIcon`, whose `ResetButtonIcon` errors when another add-on has replaced the icon.
- `Features/Menu-Kit.lua`: Common-Core's Menu-Kit v2 (`ns.MenuKit`), CI byte-checked, with its art at `Includes/Images/Menu-Plate.tga` and `Menu-Arrow.tga`. Entry kinds, opening, placement, closing and click handling are the kit's (its header and Common-Core's Menu-Kit spec); GogoLoot only builds entries.
- `Features/Minimap-Menu.lua`: hands the kit its strings (`Kit.SetText`) and one `Kit.CreateMenu` with `name = "GogoLootMenu"` (named so it joins `UISpecialFrames`: Escape closes it), `build = ns.BuildMenuEntries`, `FLYOUTS`, `afterChange = ns.RefreshSettings`. Being the first published menu, it sets `ns.ShowMenu`, `ns.HideMenu`, `ns.RefreshMenu`, `ns.IsMenuShown`, `ns.IsMenuFrame`, `ns.OpenFlyout`.
  - **Clicks**: `ns.RunButtonClick` → the kit's `HandleClick`. Left-Click opens the menu held (click close delay) and closes one it holds; no row carries a `click`, and there is no `fallback`, so every other click does nothing. Before `ns.db` exists no click does anything.
  - **No hover text**: Menu-Kit never reads a row's `tooltip` field, here or in the Quick Settings window; what a row needs said is a `note` row or its options page.
  - Order in `ns.BuildMenuEntries`: header; Locked Items (`ns.GetLockedBoxes`, at most `Kit.LIST_MAX` rows plus a count note, then the Rogue or non-Rogue hint; the Rogue hint waits for Pick Lock's spell name); three feature blocks through `AddFeature` → `Kit.FeatureBlock` (title with state, description, optional note and rows, blue Toggle); More Features (`Kit.MoreFeatures`); `Kit.OptionsRow`.
  - Automated Rolls' block: a `value` row per `ROLL_CONTEXTS` entry (Party or Raid, the game's word) reads back `ns.MenuRollSetting` and opens `RollContextFlyout` (action and threshold `choice` rows, the Bind on Pickup toggle, a spacer and separator, an overrides note, `PageLink`s to Item Overrides (marked Off while `customRollList` is off) and Character Rules; on `ns.MANUAL` the threshold and Bind on Pickup rows leave, as on the panel, and `OverridesNote` names Item Overrides alone, or is gone while they're off too); then a Roll Messages row reading back `ns.MenuRollMessagesSetting` and opening `RollMessagesFlyout` (no heading; Summary or Standard `choice` rows: Summary sets `hideRollMessages` and `winnerSummary` to Print, Standard clears `hideRollMessages`; hidden with no summary checks neither and reads the one short word `MENU_ROLL_MESSAGES_HIDDEN`; then, only while `lootToasts` is on, a Blizzard Windows section from `BlizzardSplashRows`: one toggle per `ns.BLIZZARD_LOOT_SPLASHES` entry this client has, writing its setting and calling `ns.SyncBlizzardRollWonWindow`); then a Recent Rolls row (its count on the right, blank while empty) opening `RollAuditFlyout` (Roll Audit below); then a Loot Roll Sanity Check action row (`TAB_SANITY_CHECK`, the page's own name) opening Options there, the menu's only link to it. Thresholds read in their item quality color (`ThresholdLabel`; README-Notes "Quality names keep their item colors").
  - Automated Opening's block: On, Paused (`ns:GetAutomatedOpeningHold` reason, with a note) or Off; rows from `OpeningRows`: an Open Now action row first (`OpenNowRow`, only under a hold in `OPENING_HOLD_NOTES` and while `ns.CountOpenNow` > 0, calling `ns.OpenNow`), then the sealed containers (`SealedContainerRows` over `ns.GetSealedContainers`) while on, closed by a gray note per reason tag among them (`MENU_SEALED_NOTE`, `MENU_UNIQUE_NOTE`); a container the player set to Ignore has no tag and adds none.
  - Loot Announcements' block: its title opens `AnnouncementsFlyout` (`FLYOUTS.announcements`) through `Kit.FeatureBlock`'s `key`, passed only while `lootNotifications` is on, so the title carries no arrow to an empty flyout. Four toggles from `ANNOUNCEMENT_SWITCHES` (trade, destinations, automated and manual hand-outs, `MENU_ANNOUNCE_*`), plain profile writes; the trade one also calls `ns:SyncTradeCheckbox`, as its panel switch does.
  - More Features is the kit's (`Kit.MoreFeatures`): one row whose right side counts "N Off | M On" (a lone count when all are one way), opening a flyout of bare switches, no tooltips, for every `ns.FEATURES` record that isn't a `block` and passes its `gate`. A switch there writes through the kit (the feature's `apply`, or a plain write), not `ns.FlipFeature`. The local `MoreFeatures()` lists the same switches only for `ns.CountMoreFeatures`, which Diagnostics and the tests read.
  - Every change runs `ns.FlipFeature` (the feature's `apply`, or a plain write), the kit's More Features write, or a direct profile write; the kit then runs `afterChange` (`ns.RefreshSettings()`), which redraws the open menu, every panel and the icon. A row with `closes = true` (page links, the Sanity Check and Open Now actions) hides the menu **before** the refresh so it isn't redrawn on its way out; choices (`ChoiceRow`, `RollMessageChoice`) and toggles keep it open and redraw it.

### Roll Audit

- `Features/Roll-Audit.lua`, its own `CHAT_MSG_LOOT` handler; shown in the mini-map menu's Recent Rolls flyout (`RollAuditFlyout`, `Features/Minimap-Menu.lua`; no heading, newest `LIST_MAX`, then a note counting the rest) and the Rolls Context diagnostics report. Memory only.
- Reads roll lines through `ns.ParseRollResultMessage`, `ns.ParseRollAllPassedMessage` (asked before the pass parser: "Everyone passed" reads as a player named Everyone under the plain pass form), `ns.ParseRollPassMessage` and `ns.ParseRollWonMessage` (Chat Lines).
- Keyed by the roll's `[Loot]` history link, else the item link, so two copies rolled at once are two rolls. `OpenRoll` snapshots the group (`GroupMembers`, classes included) at a roll's first line: a member who never picked reads No Roll, and one who left keeps their class color.
- `FinishRoll` on the won or everyone-passed line moves it to `finishedRolls`. A roll whose won line arrives with no earlier lines (game roll spam turned down) has `printed` unset, so it lists the winner alone and nobody as No Roll.
- Open rolls older than `OPEN_ROLL_SECONDS` are pruned on the next line (a roll the loot window kept never ends). `PLAYER_ENTERING_WORLD` into an instance with a different `instanceID` clears both tables; the open world and the same instance (corpse run) keep them.
- `ns.GetRollAudit()`: newest first, each `{ itemLink, everyonePassed, winner, lines }`, lines sorted by `KIND_ORDER` then roll then name. Player keys come from `ns:NormalizePlayerName`; the player's own picks are stored under `PlayerKey()` with no name and drawn as You.

### Roll Preview Tooltip

- `Features/Roll-Preview-Tooltip.lua`: adds Automated Rolls' Party and Raid answer (`ns.DecidePlayerRoll` with the tooltip's exact link) after the game's lines on `GameTooltip` and `ItemRefTooltip` only. Headed by `ns:AddTooltipHeader` with `ROLL_PREVIEW_TOOLTIP_HEADER`. Shows while `autoGreed` and `tooltipRollPreview` (Automated Roll Preview Tooltips: profile, off by default; its own child panel `Options/Options-Tooltip-Roll-Preview.lua` and a More Features switch, `notCore`) are both on; adds nothing while the item loads or a context answers `OFF`.
- Hooked once at load through `ns.HookItemTooltips` (`Features/Utilities.lua`): `HookScript("OnTooltipSetItem")` on `GameTooltip` and `ItemRefTooltip` where `HasScript` says it has that script; only where neither does (WoW Forever), `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, ...)`. The Rolls Context report repeats that test in the same order (`ItemTooltipHook`).

### Open Sesame Handover

- Files: `TakeOverOpenSesame` and its three tables in `Features/Core.lua`; the mechanism is `Features/Handover-Kit.lua` (copied kit, never edited here; its header is the contract). Open Sesame is retired into GogoLoot (Automated Opening carries its auto-opening).
- Runs in `OnAddonLoaded` on the line after `PruneOtherClientCharacters()`, before `RebuildEmptyItemLists`. The kit's optional `charKey` (an unnamed login's real profile key) isn't used: GogoLoot never switches profile at load. `ns.HandoverKit.TakeOver` deep-copies `OpenSesameDB` into `global.handover["Open-Sesame"]` once (that copy is the source from then on, even after Open Sesame is deleted), runs `applyAccount` once per account and `applyProfile` once per profile (old values win, once), disables Open Sesame for every character, and shows a reload popup after the first `PLAYER_ENTERING_WORLD`.
- `OPEN_SESAME_DEFAULTS` is Open Sesame's own AceDB defaults (its `Data/Default-Settings.lua`), less `showWelcome` and `minimap`: AceDB stripped defaults from its saved file, so the kit fills each missing key from these, never from GogoLoot's.
- `applyProfile` carries the keys in `OPEN_SESAME_PROFILE_KEYS` (same names, except `ignoreListNotifications` → `openingIgnoreNotifications`) from the copy's profile for this character (`profileKeys`, else `"Default"`). `IsAcceptedValue` takes a value only if it is one `OPEN_SESAME_CHOICES` lists for a choice key (`lootSoundThreshold` only the Loot Sounds dropdown's qualities), else only if it has the type of GogoLoot's current value.
- `applyAccount` carries `speedyLoot` into `global.speedyLoot`, and turns each item on Open Sesame's `global.ignoreList` to `ns.OPENING_IGNORE` in `global.openingActions` only where `ns:GetOpeningAction` would open it, so an empty list writes nothing.
- Not carried: Open Sesame's welcome-line switch and mini-map button.
- Not a migration: no `MIGRATION` tag and no removal date, since a player can install Open Sesame at any time. Diagnostics' Automated Opening Context prints whether `OpenSesameDB` is loaded, the copy made, the account applied, and the Open Sesame profile this character used and whether this profile took it; `ns.DIAGNOSTIC_API_CHECKS` checks the add-on and popup APIs the kit calls.
- Tests: `Tests/Fakes/WoW.lua` reports every add-on loaded but Open Sesame and lists `OpenSesameDB` as absent, so the suite's loads find nothing to take over.

### Diagnostics Manifest

- `Diagnostics/Diagnostics-Kit.lua`: the whole shared tool (runner, panel, Event Log, Taint Log, shared reports, Validate Data, Game Names, `ns.DiagnosticsStrings`), copied kit, never edited here; its header lists every manifest it reads. `Diagnostics/Manifests.lua` is GogoLoot's own and fills them in:
  - `ns.DIAGNOSTIC_API_CHECKS`: `{ label, test }` rows for every API GogoLoot calls or guards. Modern and legacy listed separately, so a FAIL on one half shows which branch the client took. The kit adds its own reads.
  - `ns.DIAGNOSTIC_REPORTS_OWN`: `settings` holds the context probes, each `Report(id, title, description, method)` calling an `ns:Build*Report` (LootMethod, SpeedyLootContext, OpeningContext, LockedBoxes, RollsContext, RollVerdicts, GearStats, LootToastsContext, LootLine, AnnouncementsContext, RollMacroContext, Player, DisplayContext); `localization` holds Message Length (`ns:BuildMessageLengthReport`, `count` on `OVER`). No `code` reports of its own. Probes read state through the feature files' exported accessors, so a report shows the values the features act on; where a gate is private, they print its inputs.
  - Display Context (`ns:BuildDisplayContextReport`): screen size, UI scale, the mini-map button's placement, whether its menu loaded and closes on Escape (`MenuClosesOnEscape`), the toast anchor, slash-command claims.
  - Event Log: `ns.DIAGNOSTIC_EVENT_EXAMPLES`, `ns.DIAGNOSTIC_EVENT_PRIVACY`, `ns.DIAGNOSTIC_MESSAGE_EVENTS` classifying `UI_ERROR_MESSAGE`/`UI_INFO_MESSAGE` by id through `IsCorrelatedMessageId`, and `ns.DIAGNOSTIC_GATED_EVENTS`: `CHAT_MSG_ADDON` logs in full only for `ns.ADDON_MESSAGE_PREFIX` (the test Raid Roll Winner's handler makes), every other add-on's message is counted in one row, since boss mods bury a raid log. No `DIAGNOSTIC_EVENT_EXCLUDE`: every registered event is signal.
  - Locked Boxes' verdict (`OpeningVerdict`) follows `ShouldOpen`'s order; `SET ASIDE` = refused too often (`ns.IsOpeningSetAside`).
  - Rolls Context prints the saved `char.level` beside the live one, since the panel words its Low-Level Gear choices from the saved one.
  - Rolls Context's safety lines add the empty-slot settings and the equip locations `ns.HasOpenGearSlot` counts open now (`OpenGearSlotLocations`).
  - Lines that mirror a private gate: the leaver check (`AppendLeaverCheckLine`, Loot Method), Open Now's hold and count and the Open Sesame handover record (Opening Context), the Raid Roll tie name (Roll Macro Context), whether the Quick Settings window is open, the open loot's source and bind hold (`ns.GetSpeedyLootState`, Speedy Loot Context), the opening queue and its timer (`AppendOpeningPipelineLine`, Opening Context), crafted lines read as crafted and never as loot (`AppendCreatedLines`, Loot Line).
  - Loot Method resolves `ns.LOOT_ERROR_CONSTANTS` and `ns.TRADE_RESULT_CONSTANTS` in **one** `ns:ResolveGameMessageIds` walk and prints `constant = id` or `NOT FOUND`, plus the scan count: the only output that shows a per-flavor id failure.
  - `ns.DIAGNOSTIC_NAME_LOOKUPS`, built at load from `UI_LABELS` (every client format and label GogoLoot reads or shows) plus loops over Data tables (Character Rules groups, gear subclasses, stats, `ITEM_MOD_*` formats, class names, spells, the Lockpicking skill line where present, `ns.LOOT_TOAST_FILTER_ROWS`). A new data row appears in Game Names with no edit here.
  - `ns.DIAGNOSTIC_SPELLS`, `ns.DIAGNOSTIC_SAVED_SUMMARIES` (saved tables printed as a row count, keyed by name with a noun: the parked Loot Master lists).
  - `ns.DIAGNOSTIC_DATA_SOURCES`: one entry per flavor-folder file. `label` is the file stem (`ns.DataSourceFileName` names this client's file from it). `table` is a **name string**, so a table this folder never built still gets a row. `kind` is `item`, `spell` or `other` (row count only). `rowId(key, row)` copes with the three table shapes; `dataColumns` carry the shipped values.
- `RollVerdict` is declared `local` ahead of `AppendOpenRolls` and defined later with `function RollVerdict(...)`, which assigns the upvalue, not a global.

## Files That Change Together

- **New registered event**: `ns:RegisterModuleEvent` in the owning file (same unit as any existing handler on that event); `ns.EVENT_NAMES` in `Features/Core.lua`, alphabetical (a test fails on an unsorted list or any developer-warning print); a red/yellow message firehose also goes in `ns.DIAGNOSTIC_MESSAGE_EVENTS` (`Diagnostics/Manifests.lua`).
- **New setting**: key in `ns.DATABASE_DEFAULTS` (`Data/Default-Settings.lua`) in the scope Saved Variables decides; control in its `Options/Options-*.lua` panel via `Kit.Get`/`Kit.Set`; reader in the feature, reading `ns.db.<scope>` at use time; a repaint in `ns:ApplyProfile` (`Features/Core.lua`) if the feature caches or shows profile state; locale keys in `Locales/enUS.lua`. Renaming a saved key needs a migration.
- **New master switch**: an `ns.FEATURES` record (`Options/Options-Utilities.lua`) and `ns.FeatureSwitch(setting, ...)` on its panel; a menu block also needs `block = true` and an `AddFeature` call in `ns.BuildMenuEntries` (`Features/Minimap-Menu.lua`) plus a `MINIMAP_*_DESCRIPTION` string. The General section (unless `notCore`) and More Features follow on their own.
- **New options panel**: `Options/Options-<Name>.lua` defining `ns.Build<Name>Options`; a key in `ns.OPTIONS_REGISTRY` (`Data/Data.lua`); a `FEATURE_PANELS` row in `Options/Options.lua` (parent listed first); a `TAB_*` key in `Locales/enUS.lua`; the file in all four TOCs' Options block at the same position; `FILES` in `Tests/Run.lua` at the same place; the `expected` list in the test "the settings tree nests each child panel under its parent".
- **New item list panel**: everything for a new options panel, plus `ns:BuildItemListOptions` with `notifyKey = ns.OPTIONS_REGISTRY.X`, and a `watchedItemLists` entry in `ns:WarmItemCache` if the saved list should warm at login.
- **New Options utility or widget file**: all four TOCs' Options block (after `Options/Options-Kit.lua`, before the files that capture its exports) and `FILES` in `Tests/Run.lua`.
- **New feature file**: all four TOCs at the same position and `FILES` in `Tests/Run.lua`; a flavor that can't run it leaves it out of its TOC and adds it to `leftOut` in the test "every flavor TOC loads the Vanilla TOC's files, with its own data folder".
- **New announcement**: a `MESSAGE_*` key in `Locales/enUS.lua`; the send through `ns:Announce`, or `ns:AnnounceParts` for multi-link bodies; a line in `ns:BuildMessageLengthReport` (`Diagnostics/Manifests.lua`, which lists messages by hand); a `Kit.Example` on its panel; `ns:BuildAnnouncementsContextReport` (same file) if it adds a setting, plus an `ANNOUNCEMENT_SWITCHES` row and `MENU_ANNOUNCE_*` key (`Features/Minimap-Menu.lua`) if that setting is a switch on the Loot Announcements panel.
- **New correlated game message**: the constant table in its feature file, exported as `ns.*_CONSTANTS`, added to the event-log allowlist union (`IsCorrelatedMessageId`) and the Loot Method walk, both in `Diagnostics/Manifests.lua`.
- **New mapped loot error**: `ERROR_CONSTANT_TO_LOCALE_KEY` (`Features/Master-Looter-Distribution.lua`) and a two-arg `ERROR_*` locale key (Message Length walks `ns.LOOT_ERROR_CONSTANTS` through `LootErrorKeys`).
- **New distribution skip or gate**: `TryDistributeSlot` (or `ShouldSkipItemForMasterLoot`) in `Features/Master-Looter-Distribution.lua`, `MasterLootSlotVerdict` in `Diagnostics/Manifests.lua`, the `SAFETY_SKIP_NOTE_MASTER_LOOTER` / panel copy in `Locales/`.
- **New Quick Settings row**: an entry in `ns.BuildQuickSettingsEntries` (plus a `FLYOUTS` builder for a picker) in `Features/Quick-Settings-Window.lua`, and its panel twin in `ns.BuildMasterLooterOptions`; nothing shares rows between them, so both are edited by hand.
- **New loot method (enum)**: `LOOT_METHOD_BY_ENUM` in `Features/Master-Looter.lua`; `BuildLootTypeValues` and `THRESHOLDLESS_LOOT_METHODS` in `Options/Options-Master-Looter.lua` (the Quick Settings window reads the same list through `ns.LootMethodValues`).
- **New GogoLoot block on a game tooltip**: open it with `ns:AddTooltipHeader` and indent rows with `ns.TOOLTIP_INDENT`; a block that must not repeat on a re-processed tooltip detects itself by its own title plus the Short Name, as `ScanTooltipLines` (`Features/Lockbox-Tooltips.lua`) does.
- **New `ns.DecideRoll` reason**: `Features/Automated-Rolls.lua`; `REASONS` in `Options/Options-Sanity-Check.lua` plus its locale key; `ROLL_REASON_LABELS` (and `RULE_REASONS` if rule-derived) in `Diagnostics/Manifests.lua`.
- **New `ns.DecideRoll` caller**: pass `ns.HasOpenGearSlot(itemInformation.equipLocation)` as `openSlot`, as `EvaluateRoll`, `ns.DecidePlayerRoll` and `RollVerdict` do.
- **New equip location for open gear slots**: a row in `ns.OPEN_SLOT_INVENTORY_SLOTS` in every folder's `Game-IDs-{Folder}.lua` whose client has it (Mists names the main hand for ranged).
- **New per-context roll setting**: `Data/Default-Settings.lua`; `GetContextRollSettings` / `ns.RollsBindOnPickup`; the context loop in `Options/Options-Automated-Rolls.lua`; readback rows in `Features/Minimap-Menu.lua`; rolls and safety lines in `Diagnostics/Manifests.lua`.
- **New Character Rules stat**: a row in `ns.CHARACTER_RULE_STATS` (`Data/Data.lua`: `key`, `group`, `label` from an `ITEM_MOD_*_SHORT` global, `itemMods`); that global in `read_globals` (`.luacheckrc`); the key in each folder's `CHARACTER_RULE_STAT_KEYS`; `CHARACTER_RULE_EQUIP_SPELLS` rows in Vanilla, Discovery and TBC where the stat is an item spell (a test requires Discovery's two stat tables to match Vanilla's); `ns.CLASS_STAT_STARTER` or `everyClass = true`; the pinned stat counts in the `Tests/Run.lua` flavor tests.
- **New gear row**: the flavor's `CHARACTER_RULE_ARMOR_TYPES`/`_ITEM_TYPES`/`_WEAPON_TYPES` and starters (Item Types shares `CLASS_ARMOR_STARTER` and saves under `ARMOR_` keys); a slot-named row also needs `ns.CHARACTER_RULE_GEAR_SLOT_ROWS` and `ns.CHARACTER_RULE_GEAR_ROW_LABELS`.
- **Roll Macro body or icon**: `Data/Data.lua`, the `Tests/Run.lua` macro assertions, the Message Length report (`Diagnostics/Manifests.lua`).
- **New default list item**: a row in `ns.DEFAULT_IGNORE_LIST_SOLO` (`{ itemId, action }`) or `ns.DEFAULT_IGNORE_LIST_MASTER` (`{ itemId }`) in each `Data/{Folder}/Default-Item-Lists-{Folder}.lua` whose client has the item. Existing profiles get it only through an empty list or Restore Defaults.
- **New openable or lockbox row**: `ns.OPENABLE_ITEMS[itemId] = ns.OPENING_*` in `Data/{Folder}/Openable-Items-{Folder}.lua`; `ns.OPENABLE_ITEM_LEVELS[itemId]` there when the required level is above 1; a lockbox also gets `ns.LOCKBOX_SKILL_LEVELS[itemId]` and must be `ns.OPENING_UNLOCKED`. Tests hold all three invariants per folder.
- **New Openables default reason**: constant in `Data/Data.lua`; `DEFAULT_ACTIONS`/`DEFAULT_TAGS` in `Features/Openable-Items.lua`; `IGNORED_NOTICES` in `Features/Opening-Notices.lua`; locale tag/notice keys; data folders' `Openable-Items-*.lua`; the data-invariant test.
- **New Automated Opening hold-off**: `ns:GetAutomatedOpeningHold`, `RunScan`'s skip list, a rescan event for when it lifts (plus `ns.EVENT_NAMES`), the mini-map menu's Paused reason, a row in `Options/Options-Automated-Opening.lua`, a default in `Data/Default-Settings.lua`.
- **New `ShouldOpen` condition**: `Features/Automated-Opening.lua` and `OpeningVerdict` in `Diagnostics/Manifests.lua`, in the same order.
- **New Openables reason tag shown in the menu**: also its note line in `SealedContainerRows` (`Features/Minimap-Menu.lua`).
- **New window that should block opening**: `IsInteractionActive`, its close event registered to `OnInteractionClosed`, `ns.EVENT_NAMES`.
- **New loot-window replacement UI**: `ns.LOOT_WINDOW_REPLACEMENTS` only (Speedy Loot hooks and Automated Opening's gate follow `ns.GetLootWindow`).
- **New bag add-on for the tint**: one `TINT_ADAPTERS` entry (plus a redraw function if its buttons can show a new slot without redrawing).
- **New Loot Toasts filter row**: `ns.LOOT_TOAST_FILTER_ROWS` (`Data/Data.lua`); `lootToastMine`/`lootToastGroup` (+ `*Quality` for rarity) in `Data/Default-Settings.lua`; caption/desc keys (and `OWN_ROW_DESCRIPTIONS` for an own row) in `Options/Options-Loot-Toast-Filters.lua`; logic in `ns.IsLootToastWanted` if it isn't a plain class/subclass row.
- **Anything keyed on `lootToasts`**: `ns.SetLootToastsEnabled` (Handle) and `ns:ApplyProfile` both re-sync it, as they do Standard Loot Messages and the game's loot pop-ups.
- **New game loot pop-up to mute**: a `SPLASHES` row (`Features/Blizzard-Roll-Won-Window.lua`: `key`, `frame`, `setting`, `option`, `label`, `events`); its default in `Data/Default-Settings.lua`; `<label>_DESCRIPTION` and `_MENU` keys in every locale; a fake frame in the tests (a missing one goes in `absentGlobals`, as `BossBanner` does). The panel toggle, the menu row and the sync follow from the row.
- **New diagnostics report**: an `ns:Build*Report` in `Diagnostics/Manifests.lua` and its entry in the right tab of `ns.DIAGNOSTIC_REPORTS_OWN` (most through `Report`).
- **New Example item**: `ns.SAMPLE_ITEM_IDS` (flavor `Game-IDs`; one per quality, Poor to Epic, also the sample toasts, whose top is `MAX_SAMPLE_QUALITY` in `Features/Loot-Toasts.lua`) or an `ns.Example*Container` helper, plus `exampleItems` and a `watchedItemLists` entry for the panel's registry in `ns:WarmItemCache`.
- **New data table in an existing flavor file**: declare it in all seven folders, Wrath and Mainline included; its name in the key list of the test "every data folder declares every table"; a source row under the file's label in `ns.DIAGNOSTIC_DATA_SOURCES` (`Diagnostics/Manifests.lua`).
- **New data file**: everything for a new data table, plus a new `ns.DIAGNOSTIC_DATA_SOURCES` entry (label = the file's table-name part); each TOC's data block (Vanilla: its own line and the Discovery line, each file guarded on `ns.IS_DISCOVERY`); the Vanilla and Discovery lines in `FILES`; the `LoadDataFolder` list in `Tests/Run.lua`.
- **New locale key**: `Locales/enUS.lua` with an argument comment; the test "every locale carries the same keys as enUS" fails until all ten other locales carry it. Placeholder parity is checked by hand only.
- **New WoW API or global**: a shim in the accessor block of `Features/Utilities.lua` if clients differ; `read_globals` in `.luacheckrc`; a row in `ns.DIAGNOSTIC_API_CHECKS` (`Diagnostics/Manifests.lua`); a concrete fake in `Tests/Fakes/WoW.lua` (plus `absentGlobals` if a test needs it missing); an `ns.DIAGNOSTIC_NAME_LOOKUPS` row for a game name it supplies.
- **New migration**: the function in `Features/Core.lua` (or the owning feature, exported on `ns`); a call in `OnAddonLoaded` after `RecordCharacterClass`, before the profile callbacks, tagged `-- MIGRATION (remove after YYYY-MM-DD)`; a test in `Tests/Run.lua` with the same tag; a seeding hook in `Tests/Fakes/WoW.lua` if the test needs a saved active profile (the last one, `state.savedActiveProfile`, left with the 2026-12-16 migrations); any Diagnostics line checking whether it ran leaves with it.
- **Open Sesame key carried over**: `OPEN_SESAME_DEFAULTS` (Open Sesame's own default), `OPEN_SESAME_PROFILE_KEYS` (its key → GogoLoot's) and, for a choice setting, `OPEN_SESAME_CHOICES` (the values GogoLoot's control accepts), all in `Features/Core.lua`. A GogoLoot choice gaining or losing a value updates `OPEN_SESAME_CHOICES` too.
- **New vendored library**: `.pkgmeta` externals (CI checks folder parity with `Includes/Libraries/`), the Includes block of all four TOCs in dependency order, the committed folder.
- **Un-parking a file**: all four TOCs; remove it from `PARKED_FILES` (`Tests/Run.lua`); flip the `lootMaster` default (`Data/Default-Settings.lua`) for the loot windows. The `/gogo` subcommands, the `LootMaster` `FEATURE_PANELS` row and the parked events in `ns.EVENT_NAMES` are already in place.

## Saved Variables

- **Table**: `GogoLootDB`, the only SavedVariables table; an AceDB-3.0 database, `ns.db`, created in `OnAddonLoaded` (`Features/Core.lua`). `ns.SAVED_VARIABLES_NAME` (`Data/Data.lua`) names it for Diagnostics; `AceDB:New` receives the literal.
- **Model**: Simple. `AceDB:New("GogoLootDB", ns.DATABASE_DEFAULTS, true)` puts every character on the one shared `"Default"` profile. Profiles exist for a player who wants separate loot rules (stock Profiles panel).
- **Profile scope**: all loot policy, the item lists, `destinations`, the mini-map button (`minimap`, handed straight to LibDBIcon), the toasts' look and Filters, `lootToastsIntroSeen`, and the parked Loot Master settings.
- **Global scope** (a profile switch, copy, reset or delete never moves these):
  - `showWelcome` and `automatedRollsOnNoticeShown`: notices shown per account.
  - `speedyLoot`: changes the client's loot window, not loot policy.
  - `rollMacro`: the macro is a General macro shared by every character.
  - `openingActions`: a decision about items; storing only changes lets new data reach everyone.
  - `lootToastPosition`: a decision about the screen; parked `lootWindowPositions` likewise.
  - `handover`: Handover-Kit's copy of `OpenSesameDB` and its done-marks (Open Sesame Handover); no default, the kit creates it. A Reset Profile can't re-run the takeover.
- **Char scope** (characters share the one profile; README-Notes "Character Rules save per character"):
  - `characterRules`, `classFile`, `sex` and `level` (see Character Rules).
  - Chat marks `lootGroupsHiddenByGogoLoot` and `standardLootMessagesHidden` (chat settings are per character in the client too).
  - Parked Loot Master lists (`rollList`, `floorLoot`, `awarded`, `dropRaids`, `pickedUp`, `pickedUpInstance`).
- **Keys without defaults**: `characterRules`, `classFile`, `sex`, `level`, `standardLootMessagesHidden`.
- **Reset Profile therefore**: clears every profile key (loot policy to install defaults, mini-map button to its default spot and shown); empties the item lists, which `ns:ApplyProfile` re-seeds at once; resets `lootToastsIntroSeen`, so the toast intro is owed again; leaves `global` and every `char` section untouched.
- **Defaults**: AceDB applies `ns.DATABASE_DEFAULTS`; nothing else reads it, so no hand-rolled merge and no migration debt. Scalar and table defaults are `rawset` into the live table when a scope is first touched and stripped at logout; only `*` and `**` defaults stay behind metatables (`copyDefaults` in AceDB-3.0).
- **Default-list seeding**: `RebuildEmptyItemLists` (`Features/Core.lua`) runs on load and in `ns:ApplyProfile`. An empty `ignoredItemsSolo` or `ignoredItemsMaster` means "never configured" and is rebuilt from this client's `Default-Item-Lists` rows via `ns:BuildDefaultIgnoreListSolo` / `ns:BuildDefaultIgnoreListMaster`; `BuildListFromRows` skips rows whose item fails `C_Item.DoesItemExistByID`. Never overrides a non-empty list. The Openables List needs none: defaults are read from the data on every lookup.
- **Other-client prune**: `PruneOtherClientCharacters` runs right after `AceDB:New`, silently. AceDB keys characters `"Name - Realm"` on realm clients and `"First Last"` on WoW Forever; a `char` or `profileKeys` key shaped the other way from `ns.db.keys.char` came from a copied WTF folder and is dropped. A profile named after a dropped character goes too, unless a this-client character (or the active profile) still uses it. Namespaces get the same prune (GogoLoot registers none). Era and Anniversary realm keys can't be told apart, so those stay.
- **Profile apply**: `ns:ApplyProfile` is registered for `OnProfileChanged`, `OnProfileReset` and `OnProfileCopied`. It runs `RebuildEmptyItemLists`, `ns.EnsureAutoLoot` (when `ns:IsAutoLootNeeded`), `ns.ScheduleOpeningScan(true)`, `ns.ApplyLootToastSettings`, `ns:ApplyMinimapButton`, `ns.SyncStandardLootMessages`, `ns.SyncBlizzardRollWonWindow`, `ns:SyncTradeCheckbox` and `ns:RefreshTradableTints`, then `ns.RefreshSettings`. Each feature hook is nil-guarded, so a file a flavor's TOC leaves out drops its repaint.

### Load Sequence

`OnAddonLoaded` (`Features/Core.lua`), in order: `AceDB:New`, `PruneOtherClientCharacters`, `TakeOverOpenSesame` (not a migration), `RebuildEmptyItemLists`, `RecordCharacterClass`, the three profile callbacks, `ns:InitMinimap`, `ns.RegisterOptionsPanels`. `char.level` is saved later, at `PLAYER_LOGIN`. No migrations run: the three dated 2026-12-16 left with their tests, and with them the fake's `state.savedActiveProfile`.

## Pitfalls & Why

### Core, Load Order and Saved Data

- **Unlisted event**: `ns:RegisterModuleEvent` warns, and the test "every registered event is listed for diagnostics, and the list is sorted" fails on any developer-warning print. The harness loads parked files too, so their events stay in `ns.EVENT_NAMES`.
- **`ns:UnregisterModuleEvent` inside a handler**: shifts the live list, so the next handler on that event is skipped for that firing. Unregister from a named timer or user path (as the item cache does).
- **A second unit on a unit event**: the first registration's filter wins for every handler; a later registration with another unit only prints a developer warning, and its handler hears the first unit.
- **`rawget(profile, key) == nil` as "never set" in a migration**: by the time migrations run, AceDB has `rawset` every scalar default into the active profile (`RebuildEmptyItemLists` touches `ns.db.profile` first), so the test only works on non-active profiles. A migration that must not overwrite a player's choice tests the old key's presence instead, and its test seeds the active profile too (the fake needs that hook back first; see Files That Change Together → New migration).
- **Capturing `ns.db.profile` in an upvalue**: a profile switch replaces the table. Read it at use time.
- **Toast anchor in global, mini-map position in profile**: looks inconsistent, deliberate. The mini-map follows the Simple-model mini-map rule; the toast position is "a decision about the screen" (`Data/Default-Settings.lua`).
- **Per-character state in the profile**: every character shares `"Default"`, so it applies account-wide. Character Rules, class and chat marks live in `ns.db.char`.
- **Changing a default reaches existing players**: AceDB saves only diffs, so everyone who never set the key gets the new value with no migration; `autoGreed` ships on with its one-time notice for this reason.
- **Mutating `AceDBOptions-3.0:GetOptionsTable`'s result**: its `args` is shared by every Ace3 database on the client. `Options/Options-Profiles.lua` returns it untouched; extend only through a wrapper.
- **Working out the flavor from the client**: `ns.FLAVOR` comes from the TOC's `X-Flavor`; `WOW_PROJECT_ID` isn't stable on WoW Forever. Season of Discovery is `ns.IS_DISCOVERY` on the Vanilla TOC.
- **Dropping `Diagnostics/Diagnostics-Kit.lua` from a TOC**: `OnEvent` reads `ns.diagnostics.logging` unguarded, and the kit is what creates `ns.diagnostics`, so every event errors.
- **Reordering TOC lines**: file-scope captures (`ns.OptionsKit`, `ns.GetColor`, `ns.L`, `ns.BuildFormatPattern`) break, and `AceConfigCmd-3.0` must precede `AceConfig-3.0.lua`. The TOC tests compare every flavor TOC to Vanilla's line by line, and `FILES` to the Vanilla TOC minus `PARKED_FILES`.
- **Un-parking through the TOCs alone**: the TOC test fails on `PARKED_FILES`, and `lootMaster` still defaults off.
- **Adding an enUS key alone**: the locale-parity test fails until all ten other locales carry it. A renamed key must be a new name: AceLocale falls back to English only for an undefined key, so a stale translation under a reused name wins. No test compares `%s`/`%d` placeholders.
- **Localizing Diagnostics text**: the kit's lives in `ns.DiagnosticsStrings` (`Diagnostics/Diagnostics-Kit.lua`) and GogoLoot's report titles and lines in `Diagnostics/Manifests.lua`, all plain English, outside `Locales/`.
- **Running the suite from another folder**: `ROOT` comes from `arg[0]`, but the Discovery-equals-Vanilla stat check (`statFileBody`) opens `Data/...` relative to the working directory. Run `lua5.1 Tests/Run.lua` from the add-on root.
- **Trusting the fake for client gaps**: `C_EventUtils.IsEventValid` always answers true, every fake frame's `HasScript` answers true, and an undefined global resolves to a permissive stub. Client absence is tested only through `absentGlobals` (`BossBanner` is there, as on Classic) or a `loadAddon(nil, beforeFiles)` override.
- **Changing a load-time shim's inputs after `loadAddon` in a test**: `ns.HasKeyring`, `ns.GetItemFamily`, `ns.AddMessageEventFilter` and the other accessors pick their branch at load, so setting `KEYRING_CONTAINER`, `C_ActionBar` and friends afterwards changes nothing. Set them in the `beforeFiles` hook.
- **Handler errors in tests**: the fake `securecallfunction` swallows them like the client; `test()` turns each into a failure via `env.__state.handlerErrors`. The helper `fire()` calls handlers directly.
- **Tagging or dating the Open Sesame takeover as a migration**: it never expires, since a player can install Open Sesame at any time. Removing it when dated migrations leave would strand anyone who installs it later.
- **Filling `OPEN_SESAME_DEFAULTS` from GogoLoot's defaults, or dropping the table**: AceDB stripped Open Sesame's defaults from its saved file, so a missing key means Open Sesame's default; without its own table the kit would carry GogoLoot's value back over the player's.
- **Dropping `## OptionalDeps: Open-Sesame`**: GogoLoot may load first, `OpenSesameDB` is still nil at its `ADDON_LOADED`, and nothing is copied that session.
- **A vendored library missing from `.pkgmeta` externals, or listed but not committed**: CI fails, and the release would never update it.
- **Renaming legacy saved keys**: `profile.lootNotifications` (Enable Loot Announcements), `profile.ignoredItemsSolo` (Item Overrides) and `profile.ignoredItemsMaster` (Ignore List) keep their names on purpose; renaming saved data needs a migration.

### Master Looting

- **Announcing inline with `GiveMasterLoot`**: posts "Gave X to Y" for gives that then fail, twice after a retry. Register a pending hand-out; `LOOT_SLOT_CLEARED` emits.
- **Clearing the registry without flushing manual entries**: any new path that wipes `pendingHandouts` calls `FlushPendingManualAnnouncements` first, as `OnLootOpened`/`OnLootClosed` do.
- **Dropping the `true` third arg to `GiveMasterLoot`**: the manual hook registers every automated give a second time.
- **Retrying a refused give**: `distributedSlots` is set before the give resolves on purpose; the registry reports the failure and the ML hands it out by hand.
- **One "last attempt" value for error attribution**: `UI_ERROR_MESSAGE` names no item; attribute to the oldest pending entry.
- **Matching loot errors on text, or mapping an ML-side error**: match numeric ids; `ERR_INV_FULL`/`ERR_LOOT_BAG_FULL`/`ERR_ITEM_MAX_COUNT`/`ERR_TOO_FAR_TO_INTERACT` are the ML's own and would blame the recipient.
- **Confusing `ERR_*` globals with `ERROR_*` locale keys**: `ERROR_CONSTANT_TO_LOCALE_KEY` maps unquoted Blizzard constant names to GogoLoot locale keys; different namespaces.
- **Gating failure reports on the success toggles**: always register; `silentSuccess` silences only the success line.
- **Expecting Loot Announcements off to silence failures**: `FlushLootError` prints them to the ML instead; deliberate.
- **Changing the distribution gate order without Diagnostics**: `MasterLootSlotVerdict` restates `TryDistributeSlot`'s order and candidate-map logic.
- **Renaming `ZONE_SETTLE_TIMER` or `LOGIN_SOLO_TIMER`** (`Features/Master-Looter.lua`): `Diagnostics/Manifests.lua` keeps its own copies of both names; a mismatch reads as never waiting.
- **Clearing destinations on a `/reload`, or folding the login-solo check into the settle window**: a reload never left the group unseen, and the settle window would hold the pop-up's login reading.
- **Testing unreadable loot state with `ns:SafeGetLootMethod()`**: it maps nil to `"group"`, so a loading screen reads as a method change and wipes destinations. Use `ns:SafeCallLootMethod() == nil` (as `IsLootStateUnreadable` does).
- **Recording readings taken during the settle window**: freeze instead, so a real change mid-loading-screen is caught when `BeginZoneChangeSettle` replays `OnGroupRosterUpdate`.
- **Resetting destinations on every `PARTY_LOOT_METHOD_CHANGED`**: wipes a live setup on ML reassignment. Compare against `lastObservedLootMethod`, refreshed from roster updates too.
- **Narrowing the pop-up trigger to the loot-method event**: misses the role falling to you when the ML leaves.
- **Refreshing on every `GROUP_ROSTER_UPDATE`**: closes any open dropdown mid-raid. Keep the `PanelSignature` + on-screen gate.
- **Treating an unnameable roster unit as gone**: secret or unloaded names would read as leavers; `GetCurrentGroupMemberLookup` aborts the sweep instead. An unloaded member doesn't read nil: `UnitName` returns `UNKNOWNOBJECT` ("Unknown"), so that name aborts too, or a login moves every named destination back to the ML.
- **Resetting or falling back to `"self"`**: setup resets go to unset; only a reachable quality whose named player left becomes `"self"`.
- **Seeding `destinations` or saving Loot Window**: unset is the only "nobody picked"; a seeded value is re-applied by AceDB every login and a saved one reads as a real destination.
- **Giving the Quick Settings window its own `OnUpdate`**: it would replace the kit's, which settles hover (`SettleRow`) and runs the `stayOpen` close timer, so flyouts stop opening. Keep window behavior in the kit's `stayOpen`.
- **Creating the Quick Settings menu without `publish = false`**: the kit publishes the first such menu as the mini-map menu (`ns.ShowMenu`, `ns.RefreshMenu`), and the window file loads before `Features/Minimap-Menu.lua`.
- **Closing the Quick Settings window when the cursor leaves or a click lands elsewhere**: it is a window, not a menu; `stayOpen = true` closes only flyouts, and a pick calls `CloseFlyouts`, never `closes = true`.

### Automated Rolls and Character Rules

- **Letting Item Overrides bypass `autoGreed`**: the switch gates everything; `DecideRoll` and `EvaluateRoll` both check it first (the latter so an off switch never schedules a retry).
- **Moving `ns:IsQuestClassItem` ahead of Item Overrides, or merging it into `ns:IsNeverAutomatedItem`**: the default list's war-effort tokens are quest-class, so the list silently stops rolling them (right IDs, right action, no roll, no error). `ShouldSkipItemForMasterLoot` is the combined form, for distribution only.
- **Treating a nil `GetLootRollItemLink` as a dead roll, or adding a liveness probe to the retry tick**: it is nil for cold items too. Return false and let `CANCEL_LOOT_ROLL` tear down.
- **Shrinking `ROLL_RETRY_MAX_ATTEMPTS` into a give-up point**: slow item queries then drop rolls with no error. It must outlast the roll window.
- **Gating rolls on the loot method**: silently stops rolls that do open during a master-loot session.
- **Calling `ns.DecideRoll` without `openSlot`**: nil reads as no open slot, so the empty-slot option silently stops applying on that path; nothing errors.
- **Reading the character's gear inside `ns.DecideRoll`**: it stays pure; the caller asks `ns.HasOpenGearSlot` and passes the answer, so the Sanity Check and Diagnostics see the same gate.
- **A roll test that expects Character Rules or the threshold on gear**: `loadAddon` turns `rollEmptySlotsManually` off because the fake character wears nothing; a test that turns it on must fill `state.equipped` first, or every gear roll stops at `OPEN_SLOT`.
- **Moving Item Types rows to their own saved key**: `savedKey = "ARMOR"` keeps the keys saved before the split; a new prefix would silently drop every player's ticks for rings, shields and the rest.
- **Low-Level Gear Greeds gear the character wants**: deliberate; it runs before the `WANTED` check. Required level 0 counts as low-level, so a no-requirement wanted ring within the context's quality Greeds unless the row is Off.
- **Expecting Everything Else to have its own quality cap**: it uses the context's Up to Quality.
- **Reading `ns.CHARACTER_RULE_STATS` / `_GROUPS` / `_GEAR_GROUPS` at file scope before the prune**: `KeepOfferedStats` and `KeepOfferedGearGroups` mutate them at load; such code loads after `Features/Character-Rule-Stats.lua` (as `Diagnostics/Manifests.lua` does).
- **A flavor folder without `ns.CHARACTER_RULE_EQUIP_SPELLS`**: `EquipLinePatterns` calls `pairs()` on it with no nil guard. Every folder declares it (`{}` when empty); only Diagnostics nil-guards.
- **Trusting `GetItemStats` alone**: base item only on the Classic clients, and secondaries are Equip spells there. `ns.ReadCharacterRuleStats` adds tooltip and Equip lines.
- **Building tooltip patterns from `ITEM_MOD_*_SHORT`**: several locales word the line apart from the label; use the full format and strip deDE's `%1$`.
- **Reusing an Equip spell ID across folders**: the same ID words different stats per client.
- **Keying a Character Rules multiselect by label**: AceConfigDialog sorts by key, so keys are zero-padded places mapped back to rows.
- **Keying the character tree by position**: the tree remembers selection by key; a shifting index silently opens another character's rules.
- **Expecting the Hide Roll Messages filter to stop other handlers**: chat filters only change drawing.
- **Gating roll-line recording on the toast switch, or dropping `Features/Loot-Toasts-Winning-Rolls.lua`**: the winner summary (`ns.OnRollWon`) is fed from it, toasts on or off.
- **Changing `ROLL_RETRY_TIMER_PREFIX` or the safety-warning conditions**: `Diagnostics/Manifests.lua` keeps its own copy of the prefix and re-derives the warning gate in `AppendRollSafetyLines`.
- **Need with no Need button**: `ExecuteRollOverride` falls back to Greed, and Greed with no Greed button rolls nothing; Diagnostics' NEED verdict may roll Greed.
- **Asking `ns.ParseRollPassMessage` before `ns.ParseRollAllPassedMessage`**: "Everyone passed" reads as a pass by a player named Everyone. Roll Audit and the Loot Line report ask all-passed first.
- **Choosing the item-tooltip hook by `TooltipDataProcessor` being there**: TBC Anniversary and MoP Classic ship it, but their tooltips still fire `OnTooltipSetItem` and never its post-call, so the roll preview silently vanishes on both. The script goes first (`ns.HookItemTooltips`), and `ItemTooltipHook` in `Diagnostics/Manifests.lua` keeps the same order.
- **Dropping the tooltip check in `AddRollPreview`**: the `TooltipDataProcessor` post-call is registered for the item data type, not a tooltip; the `GameTooltip`/`ItemRefTooltip` check keeps the rows off every other item tooltip.
- **Calling `DecidePlayerRoll` without the exact link where one exists**: the base item's link carries no random suffix, so Character Rules misses those stats.
- **Editing the macro in combat, or calling `CreateMacro` bare**: refused in combat (deferred to `PLAYER_REGEN_ENABLED`); throws on a full General tab (`pcall`).
- **Deleting the Roll Macro at login when the switch is off**: would destroy a same-named player macro. Only the switch deletes.
- **Reading raid rolls from party/raid chat events**: spoofable. Only `CHAT_MSG_SYSTEM`.
- **Dropping Raid Roll Winner's prefix registration as redundant with Roll Calls**: Roll Calls is parked; without it claims never arrive.
- **Breaking Raid Roll Winner claims by place alone**: in a party every client counts itself place 1, so every GogoLoot user would post. The sender's name breaks the tie; keep `RecordClaim` and `PostWhenUnclaimed` comparing it the same way.

### Looting, Opening and Toasts

- **A second `LOOT_READY` handler that reads loot slots**: it runs after Speedy Loot's pass (TOC order) and finds them empty. Put it inside `OnLootReady`, before `RunSpeedyLoot`.
- **Gating Speedy Loot on `WillAutoMasterLoot()`**: too narrow; any `LootSlot` in a master-loot session can steal threshold loot or pop `MasterLooterFrame_Show`. Keep `ns:AreWeMasterLooter()`.
- **Hiding the loot window on `LOOT_READY`**: no-op; the default UI shows it afterwards. Suppress through the `OnShow` hook, or on WoW Forever the `Open` post-hook; a hide from `OnShow` on the mixin frame strands an empty, un-closable "Items" window.
- **Hooking ElvUI/Tukui windows at load, or caching `ns.GetLootWindow()`**: they don't exist until login. Hooked on first `LOOT_READY`, once per frame (`HookScript` stacks).
- **Taking a corpse's Bind on Pickup item in the pass**: the maintainer wants the player to take it by hand; `LootSlot` on it is not a missing case. Holding a container's back is the opposite mistake: its window then flashes on every open.
- **Hiding a corpse's window over an uncached item**: nil bind type may be BoP; hiding cancels its bind question and leaves it on the corpse. Nil counts as possibly BoP there. A container's window hides anyway, since the item stays in the container; only a bind question (`holdForBind`) keeps it up.
- **Reading the loot source once, in the pass**: GUIDs can arrive later, so a container's loot is first taken for a corpse's and its window shown. `ShouldHideLootWindow` reads the source again at each show, and `OnLootOpened` catches a window already up.
- **Dropping the throttle reset on `LOOT_CLOSED`**: containers open closer together than `LOOT_THROTTLE_SECONDS`, so the next one's pass would be skipped.
- **Reopening loot after a refused pickup**: would mean holding every session open invisibly, which strands WoW Forever's close animation. It is reported, not reopened.
- **Counting a loot window as a used open**: when the game refuses a container's loot (a unique item already carried), the window still opens and closes with the container left in its slot. Only a shrinking stack clears the refusal streak (`SettleAnsweredOpen`, `ConfirmOpen`), or that container is reopened every tick forever.
- **Storing the read item ID in a tint record**: `PaintButton` keeps the window's own `shownItemId` (nil for default bags) so a repaint asks what the window asked.
- **Skipping Ignore items in Speedy Loot**: Ignore only keeps a container sealed; loot left in the window (a fishing catch) is lost for good.
- **Reacting to every full-bag error in Automated Opening**: loot, trade and mail raise it too. Pause only while our open is pending.
- **Lock-checking only lockboxes**: any Open item can read Locked; unchecked, it is tried every tick into "Item is locked".
- **Confirming an open only on `LOOT_OPENED`**: a session Speedy Loot empties can close before it fires. `LOOT_READY`, `LOOT_OPENED` and a shrunken stack in `RecheckSlot` all confirm.
- **Re-arming `OpenTick` on combat or secret cast**: it would poll through a battleground. It returns; regen and the next scan restart it.
- **Starting a second open chain**: only `StartOpenTick` sets `openTimerLive`, only `OpenTick` clears it.
- **Calling `ns.ScheduleOpeningScan` before the world load**: it returns silently until `worldReady`.
- **Letting Open Now set aside full bags**: `BAGS` is left out of `OPEN_NOW_HOLDS` on purpose; the free-slot minimum is a safety check, not a player's choice.
- **A path that can strand `openingNow`**: while it is set, a listed hold no longer stops opening and scans stop rebuilding the queue. Anything that adds a wait (a new timer, a deferred recheck) counts in `SettleOpenNow`'s idle test, as `rechecksInFlight` does, and calls `SettleOpenNow` when it ends.
- **Folding `CREATED_ITEM_FORMATS` into `OWN_LOOT_FORMATS`**: every crafted item would play the loot chime and wake Automated Opening and its notices. Only Loot Toasts asks `ns.ParseCreatedItemMessage`.
- **Changing `ns:AddTooltipHeader`'s layout**: Lockbox Tooltips finds its own block by the header's shape (title left, Short Name right); a different shape adds the block again each time the tooltip is re-processed.
- **Setting `unlocked` after hiding the toast handle**: `OnHide` (Escape) locks while `unlocked` is true, so a lock from a button would run twice. `ApplyUnlocked` sets it first.
- **Saving an Openables default, or a choice equal to its default**: freezes the row against later data changes. `SetOpeningAction` deletes such entries.
- **Deleting a removed listed item's entry instead of writing `ns.OPENING_REMOVED`**: the data row reappears. Only player-added items are deleted outright.
- **Reading the reason tag from the player's action**: the tag comes from the data default, so a row set to Open still reads Sell Sealed.
- **Letting gear or bags into the Openables List**: using them equips and binds. `ns:CanAddOpeningItem` also treats `INVTYPE_NON_EQUIP_IGNORE` as no slot.
- **Treating an `"unknown"` loot source as item loot**: GUIDs can arrive after the window opens; closing the chime window there silences a real corpse.
- **Playing the Pick Pocket sound on the cast**: the cast succeeds on empty pockets. The cast arms; a non-empty loot window plays.
- **A toast cap of literal zero**: Unlimited is stored as `ns.LOOT_TOAST_UNLIMITED` and resolves to `math.huge` first.
- **A `ns.ReleaseLootToast` that can remove nothing**: callers loop until a list shrinks; list removals always run, only pooling is guarded.
- **A toast test that loots the same item twice**: within `ns.LOOT_TOAST_MERGE_WINDOW` the second joins the first row, so a row count doesn't move. Compare the text, or advance the clock past the window.
- **Rebuilding the samples when an item name arrives**: the rebuild starts from a random quality, so the preview would reshuffle under the player. The name goes on the standing sample.
- **Stopping a toast fade without `restarting`**: `Stop` can fire `OnFinished`, which releases the row.
- **Mouse-enabling the toast row frame**: it is `RowWidth()` wide, an invisible strip over the world. Only the hover child, motion only, only with tooltips on.
- **Calling `SetJustifyH` before `SetFont`**: `SetFont` resets justification; `Measure` sets the font first.
- **Anchoring toast rows or the tooltip to row center/width**: font or width changes walk the stack; rows pin to an anchor corner, the tooltip to the hover child.
- **Deriving the handle's size from the font**: it marks where rows start; a drifting size moves the stack.
- **Syncing Standard Loot Messages on every login**: undoes a box the player re-ticked. Act only on a change of wanted state; give back only groups GogoLoot took.
- **Registering a muted pop-up's event back unconditionally**: Classic `AlertFrame` never listened for these and Classic has no `BossBanner`, and WoW Forever may not listen for every listed event. `Listened` caches each event's original state before any touch; only events it recorded are re-registered.
- **Muting a whole frame, or `BOSS_KILL`**: `AlertFrame` also draws achievements and other alerts, and `BOSS_KILL` is the boss-defeated banner itself. Only a splash's listed events move.
- **Reading `ns.MIN_FREE_SLOTS` for the free-slot line**: it is only the default; the player's pick is `profile.autoOpenMinFreeSlots`. Read `ns.MinFreeSlots()`, which also refuses a saved value outside the dropdown's range.
- **Passing `key` to `Kit.FeatureBlock` while its flyout is empty**: the title shows an arrow to nothing. Loot Announcements passes it only while `lootNotifications` is on, and its flyout returns no rows while off.
- **Deferring the lockbox tooltip block with `C_Timer.After(0)`**: strobes, since a hovered bag button re-runs `SetBagItem` every frame. Add inside the build; hook at `PLAYER_LOGIN`.
- **Learning the Lockpicking name from the tooltip or spell**: circular, or wrong in esMX. Skill line only.
- **Assuming `ns.GetLockpickingSkillName` exists**: Lockbox Tooltips is out of the Mists TOC; callers check the function (as `BuildLockboxOptions` and Diagnostics' `HasLockboxTooltips` do). The same goes for `ns.GetPlayerLockpickingSkill`.
- **Relying on a constant defined in a parked file**: it is nil in game, and the tests load parked files, so they miss it. A constant both sides use goes in `Data/Data.lua`, as `ns.QUESTION_MARK_ICON` (currency toasts and the parked windows) does.

### Shared Code, Options and Messages

- **A new sender that skips `ns:Announce`**: it escapes the Enable Loot Announcements switch. Route through `Announce` / `AnnounceParts`, and give any print-instead path its own `lootNotifications` check, as `PrintTradeSummary` does.
- **Stripping pipes in `Announce` / `BuildAnnounceMessage`**: destroys the item links the bodies carry.
- **Splitting a long message anywhere but a part boundary**: a link cut mid-escape is rejected. Build a parts list for `ns:AnnounceParts`, which measures bytes (ruRU is the overflow canary).
- **A missing locale key in `Announce`**: `BuildAnnounceMessage` returns nil and the send is silently dropped.
- **Reading the trade enchant slot at one fixed return**: player 5, target 6; pass the position per function or every service on our item drops, Pick Lock included. Attribution is crossed: our slot means they did the service.
- **Following `TRADE_PLAYER_ITEM_CHANGED` to the end of a trade**: WoW Forever empties our side before the result. Record at acceptance.
- **Treating `group` trade output as silent when solo**: it falls back to whispering the partner.
- **Matching a game message on its text**: only the trade path keeps an `ERR_TRADE_*` text fallback, for a client where no id resolved. Match numeric ids, resolve lazily, never save them.
- **A second inventory-full test beside `ns.IsBagFullErrorID`**: Automated Opening and the event log would disagree exactly when a bug report needs the line.
- **Raw `C_Timer.After` for anything cancellable**: use `ns:After` with a named identifier, and keep its global generation counter (see Timers).
- **Setting the scan tooltip's owner once, or testing `LOCKED` as a substring**: every box reads unlocked, or another add-on's line reads as locked.
- **Caching `ns.ItemStartsQuest` for a cold item**: the tooltip lacks the line yet, so the cache would hold a permanent "no".
- **Asking `ns.ParseGroupLootMessage` before `ns.ParseOwnLootMessage`**: in zhCN the player's own line parses as a looter named 你.
- **Matching uncounted loot/currency formats first**: `"%s."` swallows `x2` into the link. Counted forms first, whole-line anchored.
- **Mutating a roll parser's answer table**: the matchers memoize and return one shared table per list.
- **Putting plain won formats before `*_NO_SPAM_*`**: the plain form matches the no-spam lines too and loses the winning roll.
- **Matching `LOOT_ROLL_STARTED` as a pattern**: it is bare `%s` and would hide any line with a link. Recognise it by shape.
- **Picking a compatibility API by truthy result** (`modern() or legacy()`): a legitimate false falls through to the legacy read. Decide by availability, once, in `Features/Utilities.lua`, and add an `ns.DIAGNOSTIC_API_CHECKS` row.
- **Comparing names raw, or with `UnitName` alone**: use `ns:NormalizePlayerName` and `ns:GetCleanUnitName` (WoW Forever's realm slot holds the last name; secret → nil).
- **`string.lower`/`string.upper`/`strlower` on a name or word that is sent or compared**: byte-wise, so on some computers they break non-Latin letters; chat refuses the message, and two Raid Roll Winner claims never match, so both post. Use `ns.LowerAtoZ` and `ns:CapitalizeFirstLetter`, which change `[A-Z]` or `[a-z]` only (`%l` follows the locale too).
- **`%s` or `%S` on player or typed text**: on those computers `%s` also matches the second byte of "à", so a trim or word split cuts the letter in half. Name the bytes (`[ \t\r\n]`, `[^ ]+`), as `ns:FormatPlayerName`, the item-list filter and Floor Loot do.
- **Formatting money by hand**: `ns.FormatMoney` is the one shape. Pass its color arguments only for text the player alone sees; sent chat stays plain.
- **Testing non-Latin text without `withLatin1Lowercase`**: the plain runner lowercases ASCII only, so broken code passes. The helper stands in for such a computer, but for `lower` alone: a `string.upper`, `%s` or `%S` mistake still passes.
- **Wording Low-Level Gear from `UnitLevel`**: the page may belong to another character. Read the saved `char.level`, which is nil until that character logs in.
- **Calling `ns.RefreshSettings()` from a frequent event**: it calls `NotifyChange` on every panel, and each closes any open dropdown. Repaint only on a real change (the master looter's roster signature is the precedent).
- **Expensive work in a panel builder**: panels rebuild on every refresh. Building an item list queries every item and arms the watcher, so Item Overrides builds no list while its switch is off.
- **Migrating the item lists to `Kit.ItemList` / `Kit.WarmItems`**: loses refused-ID handling (`success = false`), kind sections, filter, New and tags.
- **Editing `Options/Options-Kit.lua`, `Data/Flavor.lua`, `Features/Menu-Kit.lua`, `Features/Handover-Kit.lua` or `Diagnostics/Diagnostics-Kit.lua` here**: the kits are byte-checked against Common-Core by CI and `Data/Flavor.lua` is Common-Core's canonical file; change upstream and sync. Put add-on behavior in `Options/Options-Utilities.lua` / `Features/Minimap-Menu.lua` / `TakeOverOpenSesame` in `Features/Core.lua` / `Diagnostics/Manifests.lua`.
- **Calling `Kit.FeatureSwitch` / `Kit.FeatureSwitches` for a feature with `descArgs`**: the tooltip shows a raw `%s`. Use `ns.FeatureSwitch` / `ns.FeatureSwitches`, which also honors `notCore`.
- **Putting `hidden` on a cell instead of its row group**: the line stays as a blank. Gate the `Kit.Row` / `Kit.SubRow` group.
- **Hiding a child panel behind its parent's switch**: it opens blank. Use `ns.AddFeatureOffLine`.
- **A text caption on the item-row remove column**: an `execute` with no `image` renders as a Button whose insets clip the text. Keep `name = ""` and the label in `desc`.
- **Filtering on Enter only, or redrawing per keystroke**: the stock EditBox reports Enter alone, and a redraw per key rebuilds hundreds of rows and drops focus. The filter widget writes its own filter, redraws after `FILTER_REFRESH_DELAY` and hands focus back via the entry's `arg = { registryName }`.
- **Lower-casing a filter with `string.lower` alone**: misses Cyrillic and accented capitals. Use `FoldCase`.
- **Reordering the Options block of the TOC**: `Options/Options-Kit.lua` loads first (its grid is read at load), and `Options/Options-Utilities-Item-List-Widgets.lua` captures `ns.SetItemListFilter`, `ns.ITEM_LIST_REMOVE_ICON` and `ns.MeasureCaptionPixels` at load, so the filter and list files load before it.
