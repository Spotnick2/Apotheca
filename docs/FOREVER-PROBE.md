# Apotheca on WoW: Forever: probe results

These were measured with `/apo probe` (`ApothecaProbe.lua`) on build **1.60.1.69977**, interface 16001. Addon-agnostic findings live in `C:\Projects\WoW\References\Docs\PORTING-TBC-TO-FOREVER.md`. This file records only what Apotheca itself depends on.

**Running the probe (since #76).** The probe is a ForeverProbe module: `/fp apo` lists its commands, and every line goes to the `/fp` console and `ApothecaProbeDB.log`, not chat. The runs below name the commands as they were then: `/apo probe`, `/apo scan` and so on are now `/fp apo probe`, `/fp apo scan`, `/fp apo scan2`, `/fp apo scan3`, `/fp apo bar <label>`, `/fp apo prof <label>`, `/fp apo proftest`, `/fp apo applytest <itemID>`. Two are guided procedures (a panel of steps that saves each outcome):
- `/fp steps apo scan`: the three scans the item tables are built from, each waited for, then a `/reload` (AGENTS.md, Item Data);
- `/fp steps apo probe`: the probe out of combat, then again once combat lockdown is on, then a `/reload`.

The results stay in `ApothecaProbeDB` (`SavedVariables/ApothecaProbe.lua`) as before; each procedure's record is in `ForeverProbe.lua` (`steps.records["ApothecaProbe/<name>"]`).

## Run 1: 2026-09-23, out of combat (level 15 Hunter)

### Health and power are secret even out of combat

This is the headline, and it is not what the porting guide led us to expect for the player.

```
C_Secrets.ShouldUnitHealthMaxBeSecret = false
C_Secrets.ShouldUnitPowerBeSecret     = true
UnitHealth/Max = <secret>, 477
UnitPower/Max  = <secret>, 505
API.PlayerMissing -> nil, nil   (the guarded comparison threw)
```

The max values are readable, but the current values are not, even at rest. Any branch on "am I at full health or mana" is impossible. That means these three features have nothing to go on:

- **Waste prevention**, which blocks or asks for food/drink/potions at full.
- **Smart healthstone rank**, which picks the smallest stone that covers the missing health.
- **`hideWhenFull`** for the Food and Drink buttons.

The Foundation commit already degrades each one to its safe default through `API.PlayerMissing()` returning nil:
- Waste prevention never blocks.
- The healthstone button offers the strongest stone.
- The Food and Drink buttons stay shown.

Run 2 checks whether `UnitHealthMissing`, `UnitPowerMissing` or `UnitHealthPercent` are any different.

### Everything else

| Question | Result |
|---|---|
| `ActionButtonUseKeyDown` / `...KeyHeldSpell` | `1` / `0` (default: act on press, no hold-release) |
| Auras out of combat | readable: `Aspect of the Hawk#13165; Camp Benefits#1229741` |
| `GetWeaponEnchantInfo()` | works, 9 returns |
| `C_Container.GetContainerItemInfo` | struct; `stackCount` readable out of combat |
| Carried bags | `0,1,2,3,4,5`. The reagent bag, `Enum.BagIndex.ReagentBag` = 5, is included. |
| `C_Item.UseItemByName("<bogus>")` | no error, and no `ADDON_ACTION_BLOCKED`/`FORBIDDEN`. **Not conclusive**: a real item has to be tried. |
| `C_SpecializationInfo.GetSpecialization()` | `1`. `GetSpecializationInfo(1)` = `1485, "Hunter", "", 626000, "DAMAGER", ...`, and `GetNumSpecializationsForClassID` = **1**. |
| Templates | `InterfaceOptionsCheckButtonTemplate`, `OptionsSliderTemplate`, `UIDropDownMenuTemplate` and `UIPanelButtonTemplate` all applied. `UIRadioButtonTemplate` and `CooldownFrameTemplate` were created. |
| `GameTooltip.SetItemByID` | a function (present) |
| `AnimateTexCoords` | nil (absent). The glow pins the first flipbook frame. |
| Addon list icon | a question mark, because the TOC had no `## IconTexture`. Now set to `INV_Potion_76`. |

On specs: **each class has exactly one spec, named after the class, with no tree.** Healer detection by spec is meaningless on this client, which confirms that class-only detection is right. The `showOnlyHealingSpec` option has to be reworded as "healer classes only", or removed.

## Run 2: 2026-09-23, out of combat (Priest)

Run 2 was taken on a Priest and confirms run 1. **Every** current health and power reading is secret at rest:

```
UnitHealthMissing / UnitPowerMissing / UnitPower(Mana)   = <secret>
UnitHealthPercent / UnitPowerPercent                     = <secret>
UnitHealthMissing("player") == 0
    -> ERROR: attempt to compare a secret number value (execution tainted by 'Apotheca')
```

**There is no way for an addon to branch on the player's current health or mana on this build.** Secret values can only be handed to widgets for display, and cannot be compared.

On specs: the Priest also has one spec (`1487, "Priest", ..., "DAMAGER"`). The role reads `DAMAGER` even for a Priest, so neither the spec nor the role says who heals.

## Run 3: 2026-09-23, the bar itself (Priest, level 3)

- The bar renders with four empty-slot icons (mana, health, food, drink) and no Lua errors.
- **Forest Mushroom Cap (4604)** has a tooltip reading *"Restores 58 health over 18 sec."* That's 61 in Vanilla, so **Forever's restore values differ from Vanilla's** and can't be copied from a 1.12 database. Issue #4 reads them from the client's tooltip data instead.

## Run 4: 2026-09-23, IN combat (Priest)

| Question | Result |
|---|---|
| `ShouldAurasBeSecret` | **true**. `GetAuraDataByIndex` throws *"Auras cannot be accessed when secret while tainted by 'Apotheca'"*, and `API.PlayerAuras` returns nil, as designed. |
| `ShouldCooldownsBeSecret` | **true**. Item cooldowns are secret in combat. The swipe hands them straight to `SetCooldown` without comparing them (the `/code-review` fix on #7). |
| Health / power | secret, the same as at rest. `API.PlayerMissing` = `nil, nil`. |
| **StatusBar readback** | `bar:SetValue(UnitHealth("player"))`, then `bar:GetValue()`, gives `<secret>`. **There is no readback loophole.** Unit frame addons can *display* health, but no addon can *decide* on it. |
| Stack counts | readable in combat (`stackCount = 8`) |
| `GetWeaponEnchantInfo` | readable in combat (plain `false`, 12 returns) |
| `C_Item.UseItemByName("<bogus>")` in combat | no error, and no blocked event. Still inconclusive: a real item is needed. |

## Run 5: 2026-09-23, the consumable database (`/apo scan` + `/apo scan2`)

`C_Item.GetItemInfoInstant` over item IDs 1 to 300000 finds **2442 consumables** (classID 0). Their tooltips and item spells went into `docs/forever-consumables-69977.tsv`, from which `ApothecaItems.lua` is generated. The shared, readable catalog is `C:/Projects/WoW/References/Forever/consumables/forever-consumables-1.60.1.69977.md`.

- **Tooltips arrive without their "Use:" line until the item's SPELL is loaded.** After the first pass, only 17 of 106 potions had it. `C_Spell.RequestLoadSpellData` in a second pass brought that to 103.
- **Forever food is a new system.** Most cooked food uses a "Nutritious Food" spell that restores health, gives Well Fed and adds +5% kill XP. Restore values are rescaled (58 / 234 / 530 / 841 / 1338 / 2065 against Vanilla's 61 / 243 / 552 / 874 / 1392 / 2148).
- **New Forever items include:**
  - Mountain Spring Water, a **conjured** level-55 water (4903 mana) with no "Conjured" in its name
  - Teas: mana drinks with +healing
  - Smoothies: mana drinks with +spirit
  - Cleric's Elixirs: +healing
  - Mageblood, Minor to Greater
  - Elixirs of Spirit, of the Owl, and of the Whale
  - the Restored and Perishable potions
  - Darkspear Islands battleground bandages
- **Base healthstones restore what fully Improved stones did in Vanilla:** 120 / 300 / 600 / 960 / 1440.
- **Absent from the client:** Demonic Rune, Dark Rune, Lesser Mana Oil and Lesser Wizard Oil.
- **Wowhead is incomplete.** It lists no Scroll of Protection, but the client has ranks I to IV.

## Run 6: 2026-09-24, clicks (Priest, level 3)

With Forest Mushroom Cap on the Food button (secure button registered for both edges, `AnyUp` + `AnyDown`, and `ActionButtonUseKeyDown = 1`), out of combat:

- **Left click: one item eaten.**
- **Right click: one item eaten.**

This confirms the both-edges registration in game: the client's secure handler acts on exactly one edge, so one click uses one item.

## Run 7: 2026-09-24, role sources and talents (Hunter, level 15)

| Question | Result |
|---|---|
| `IsInGroup / IsInRaid`, solo | `false, false` |
| `UnitGroupRolesAssigned("player")`, solo | `NONE` |
| `GetLFGRoles()`, Damage ticked | `false, false, false, true` (leader, tank, healer, dps) |
| `C_LFGListRoles.GetRoles()` / `GetSavedRoles()` | `{ dps = true, healer = false, tank = false }` (the shape `API.SelectedRoles` reads) |
| `UnitPowerType / UnitPowerMax(Mana)` (Hunter) | `0, 505`: hunters have mana |
| Weapon slot 16 | `15424, "Weapon", "Two-Handed Axes", classID 2, subClassID 1`. The subclass tells a blade from a blunt weapon. |
| Classic talent query (`C_SpecializationInfo.GetTalentInfo{ specializationIndex, talentIndex }`) | nothing: 0 talents in any tree |
| `C_Traits` | **one** trait tree (1091) for the whole class, currency 3820, `spent 7`. All three Vanilla trees live in a single modern tree. |
| `UnitCharacterPoints`, `GetUnspentTalentPoints` | absent |

## Run 8: 2026-09-24, walking the talent tree (Hunter, level 15)

- The one tree (1091) has **52 nodes in 21 groups** (`groupIDs` 11370 to 11390). **No node has a `subTreeID`**, and `posX` does not split into three columns.
- The purchased talents are **Deadly Aspects** (5 points, x 1620, group 11372) and **Focused Fire** (2 points, x 1020, group 11390). Neither is a Vanilla talent.

**Conclusion: Forever has no Vanilla spec to detect.** The talent tree is a redesigned single tree, not Beast Mastery / Marksmanship / Survival, and the client reports one class-named spec per class (role `DAMAGER` even for a Priest). A player's role is what they tick in the game's **role selector**, which is readable (run 7). Apotheca's order is therefore:
1. its own override
2. the role selector
3. the class default

Talent-based detection would need a hand-made role map of every class's new tree; it isn't attempted.

## Build 1.60.1.70009 (client built Sep 23), 2026-09-25

- **SavedVariables load back.** The owner confirmed it with a **full exit and relaunch**: settings, the bar position and options survive. On disk, `svLoadCheck` was written as before; what changed is that the client now reads it. Through 69977 nothing loaded (account-wide or per-character). `API.SV_BROKEN_THROUGH_BUILD = 69977` limits the "not loaded" login line to those builds.
- **API dump** `C:/Projects/WoW/References/Forever/api/forever-api-1.60.1.70009.md`: 6596 documented functions (69977: 6577). Of 220 changed or removed lines against 69977, **none touches an API Apotheca or the probe calls**. The changes are UI mixins, LFG frames, a role-poll popup, and `C_UnitAuras.GetRefreshCarryOverDuration` (new).
- **Probe on 70009:** identical to 69977. Health and power are secret (max readable), cooldowns and auras are not secret out of combat, the role selector and talents read the same, and templates, bags and weapon slots are unchanged.
- **Consumable scan on 70009** (`docs/forever-consumables-70009.tsv`, catalog `C:/Projects/WoW/References/Forever/consumables/forever-consumables-1.60.1.70009.md`):
  - The first scan exposed a tool gap: `/apo scan2` skipped subclass 8 ("Other"), so healthstones, rations, mana gems, Holy Water and Dense Runecloth had no Use text, and regenerating would have dropped them silently. scan2 now covers subclass 8, and the generator's `--expect-present` (in CI) fails the build if a must-have item is missing.
  - Five Forever fruits (249791 to 249795: Shiny Green Apple, Sweetsour Grapes, Wayward Pomegranate, Tel'Abim Plantains, Flame Papaya) never loaded their item data. Their 69977 rows are carried over and marked `CARRIED FROM 69977`.
  - **Real changes vs 69977:**
    - Prowler Steak and Filet o' Flank became Well Fed food (+25).
    - Specklefin Feast and Grand Lobster Banquet lost their Well Fed bonus. They are feasts ("Use: Serve a delicious feast..."), placed for the group rather than eaten from the bag, so the generator skips them.
    - Wizard Oil went from +30 to +24, and Minor Wizard Oil from +15 to +8.
    - The Spellblasting, Frenzy and Mender's combat potions were retuned (not on the bar).
    - New: Shiny Silver Coin (286732).

## Full health / mana tint in game (#6), 2026-09-25, build 70009

Measured on a level 3 Undead at full health and mana: the Food and Drink buttons were grey, while the same items on the default action bar stayed in full colour. The client evaluates the colour curve itself (`UnitHealthPercent` / `UnitPowerPercent`), so the tint works although current health and mana are secret.

## XP food and the Well Fed buffs (#19), 2026-09-25, build 70009

**XP food's buff.** Eating Beer Basted Boar Ribs (item 2888, item spell 1248380 "Nutritious Food") gives **one** aura:
- Its name is **"Well Fed"**, the same as ordinary food. Its spell ID is **1248422**.
- The buff tooltip reads: *"Your Strength is increased by 1. Experience gained from kills increased by 5%."*
- There is no separate XP aura, and the aura ID is not the item's spell ID.

**`/apo scan3`** (`docs/forever-wellfed-70009.tsv`, COMPLETE):
- 31,716 spells exist; the highest is 1,322,007, and the scan went to 1,522,007.
- No unnamed spell was skipped.
- **13 names are hidden** (never served by the client): 27997, 32837, 32980, 32981, 34320, 34584, 37214, 37655, 38334, 39440, 243798, 243809, 245186. All are far below Forever's new food spells, which start at 1.22M. Blizzard keeps some data encrypted until it is discovered, so a later build may reveal them.
- (The first run was saved by an earlier probe; the TSV was converted to the new format from it, with the same data.)

**30 spells are named "Well Fed"**, in four groups:
- **Vanilla, 10 IDs:** 19705, 19706, 19708, 19709, 19710, 19711, 24799, 24870, 25694, 25941. The descriptions are empty except 19708.
- **Forever, item-style text, 4 IDs:** 1225778, 1225779, 1225780, 1225782, e.g. "gain 25 Strength and 10 Stamina". These match the non-XP Forever foods: Prowler Steak, Filet o' Flank, Sunrise Omelette and the feasts.
- **Forever, "nutritious" family, 15 IDs covering 13 stats:** "A nutritious meal / A tasty drink has made you Well Fed, increasing your <stat>."
  - 1248406 Stamina, 1248420 Agility, 1248421 Intellect
  - **1248422 and 1302064 Strength**
  - **1248688 and 1294007 movement speed**
  - 1249519 Attack Power, 1249520 Spell Damage, 1249521 Fishing, 1249523 crit
  - 1249907 herbalism, 1249926 Spirit, 1249927 Healing Power
  - 1319310 Armor
- **1283082:** no text at all.

**Neither `C_Spell.GetSpellDescription` nor `C_TooltipInfo.GetSpellByID` shows the XP line**; the two returned the same text for every Well Fed spell. Only an active buff's tooltip shows it, so XP can't be read from spell data. The evidence that the "nutritious" family **is** the XP set:
- The 105 XP foods give 13 kinds of Well Fed (movement speed counted once for Westfall and Hyjal), and each kind has a "nutritious" aura.
- None of the 18 non-XP Well Fed foods (Vanilla sweets, Dirge's Chops, the four item-style Forever foods) gives a stat in that wording.
- One in-game measurement: 1248422.

**Second XP aura measured (2026-09-27):** eating Herb Baked Egg (item 6888, item spell 1248377 "Nutritious Food", +1 Stamina) gives `Well Fed#1248406`, in the "nutritious" family (Stamina). That makes two of the 15 confirmed in game.

**Level APIs:**
- `UnitLevel` = 11 and `GetMaxPlayerLevel()` = 60 at level 11.
- `GetMaxLevelForPlayerExpansion()` = 60.
- `IsXPUserDisabled()` = false.

## Applying a weapon coating from a secure button (#24), 2026-09-27, build 70009

Measured with `/apo applytest 20744` (Minor Wizard Oil) on a warlock with a two-handed staff, out of combat, standing still, `ActionButtonUseKeyDown = 1`:

| Attempt | Result |
|---|---|
| **A** (`type=item` + `target-slot` 16), main hand | **Applied.** No targeting cursor after the click; a 3-second cast (spell 25117); the oil already on the staff renewed. |
| **B** (`/use item:20744` + `/use 16` macro), main hand | **Applied**, the same way. |
| A, off hand (empty) | Failed at once (+0.00 s after the click): "Item is not ready yet." Cause undetermined (the probe does not record the item cooldown), so it says nothing about an empty hand. |
| B, off hand (empty) | Left a **targeting cursor**: `/use 17` had no weapon to aim at. |

- **Events, in order:** `UNIT_SPELLCAST_START`; then after 3 s `UNIT_SPELLCAST_SUCCEEDED`, `ENCHANT_SPELL_COMPLETED (true, <item location>)`, `UNIT_INVENTORY_CHANGED (player)`, `WEAPON_ENCHANT_CHANGED`.
- **Re-applying the same oil** raised no replace popup.
- **`GetWeaponEnchantInfo()`** out of combat: `true, <ms left>, 0, 2623` for the main hand. Minor Wizard Oil is **enchant ID 2623**. An oil has **0 charges**.
- **What it shows:** method A applies to the main hand in one click, renewing the same oil on a two-handed staff, out of combat, standing still, with `ActionButtonUseKeyDown = 1`. **Not shown:**
  - coating an uncoated weapon, or replacing a different coating;
  - combat, or the key-up setting;
  - the off hand, or a one-hander with a held off-hand item;
  - what method A does on an empty or unsuitable slot.
- **Consequence:**
  - The Weapon Oil button's **left-click** sets `target-slot1` 16 and applies to the main hand. **Right-click** leaves the cursor to pick any weapon, as before. A main hand that can't take a coating gets no target.
  - The poison buttons use method A on both clicks. Poisons and the off hand are not measured yet.
- **Confirmed on the Weapon Oil button (owner, same day):** left-click applied the oil straight to the main hand, and right-click gave the targeting cursor to pick the weapon. So the left-button variant `target-slot1` works on Forever.

## Action Bar 1's layout (#40), 2026-10-09, build 70291

`/apo bar <label>`, with Action Bar 1's settings changed in Edit Mode between runs. UIParent scale 0.640.

- **The bar is `MainActionBar`.** `MainMenuBar` is absent. Its fields: `isHorizontal`, `numRows`, `numButtonsShowable`, `buttonPadding`, `system = 0` (ActionBar), `systemIndex = 1` (MainBar).
- **`MainActionBar:GetSettingValue(Enum.EditModeActionBarSetting.X)` returns plain values:** IconSize in percent (90, 100, 120), IconPadding in pixels (2, 6), NumRows (1, 2), Orientation 0 or 1 (`Enum.ActionBarOrientation`: Horizontal 0, Vertical 1). This holds for a preset (Modern) and a custom layout ("My UI").
- **It reports a change straight away, while Edit Mode is still open and before Save.** A change reverted on leaving Edit Mode is gone by the next read, and no event fires while a slider moves.
- **The stored layout encodes differently:** `C_EditMode.GetLayouts()` keeps IconSize as a step (4 = 90%, 5 = 100%), and the presets are not in its `.layouts`: `activeLayout` counts them first. Apotheca reads the bar, not the layout.
- **`Enum.EditModeActionBarSetting`:** Orientation 0, NumRows 1, NumIcons 2, IconSize 3, IconPadding 4, VisibleSetting 5, HideBarArt 6, DeprecatedSnapToSide 7, HideBarScrolling 8, AlwaysShowButtons 9.

Geometry in UIParent units (`ActionButton1` stays 45 x 45; the icon size is its effective scale):

| Run | Icon size | Padding | Rows | Orientation | Button | Gap 1 to 2 | Row or column 2 |
|---|---|---|---|---|---|---|---|
| Modern preset | 100% | 2 | 1 | horizontal | 45 | 2.0 | |
| My UI | 90% | 2 | 1 | horizontal | 40.5 | 1.8 | |
| size120 | 120% | 2 | 1 | horizontal | 54 | 2.4 | |
| pad6 | 120% | 6 | 1 | horizontal | 54 | 7.2 | |
| rows2 | 120% | 6 | 2 | horizontal | 54 | 7.2 | button 7 is **above** button 1, 7.2 apart |
| vertical | 120% | 6 | 2 | vertical | 54 | 7.2, downward | button 7 is to the **right**, 7.2 apart |

- **Button size = 45 x icon size, and the gap = padding x icon size.**
- **NumRows counts columns when vertical,** as Apotheca's Rows does.
- **Horizontal rows stack upward** from button 1; Apotheca's wrap downward. Vertical: top to bottom, then columns to the right, as Apotheca does.
- **All eight action bars carry Retail's names** (`/apo bar bars`, build 70291, every bar shown at 90%, padding 2): `MainActionBar`, `MultiBarBottomLeft`, `MultiBarBottomRight`, `MultiBarRight`, `MultiBarLeft`, `MultiBar5`, `MultiBar6`, `MultiBar7`, each with `<bar>Button1` 45 wide, and each `GetSettingValue` read plain values. `API.ActionBarLayout(n)` gave 40.5 / 1.8 for every one, the same as bar 1's measured geometry.
- **The button frame** is the `UI-HUD-ActionBar-IconFrame` atlas (`-AddRow` with Hide Bar Art), on file 7948326, with an `IconMask`.

## Professions (#42), 2026-10-10, build 70334

`/apo prof <label>` and `/apo proftest` (dev probe) on a level-18 Gnome warlock (Tailoring, Enchanting, First Aid, Cooking, Fishing), a level-16 hunter (Leatherworking, Skinning, First Aid, Cooking, Fishing) and a level-1 rogue with no profession.

- **`GetProfessions()` answers on 70334:** `7, 8, 5, 9, 6, nil, nil` for the warlock (Tailoring, Enchanting, First Aid, Fishing, Cooking), nil x7 for the rogue. On 70009 it returned nil x7 for everyone (porting guide). Each index is a spellbook skill line; `GetProfessionInfo(i)` returns Retail's tuple, e.g. `Enchanting, 136244, 75, 75, 2, 38, 333, 0, -1, 0, Enchanting` (name, icon, rank, max rank, number of spells, spell offset, skill line ID, ...).
- **The profession lines sit past `GetNumSpellBookSkillLines()`** (4 for the warlock: General and the three trees): lines 5 to 9 are First Aid, Cooking, Tailoring, Enchanting, Fishing, each a `GetSpellBookSkillLineInfo` like any other, with its spells in the Player bank.
- **What the lines hold:** each profession's opener (`Enchanting` 7411 "Apprentice", `Tailoring` 3909 "Journeyman"); Enchanting also has `Disenchant` 13262; Fishing has `Fishing` 7620 and **`Bait and Tackle` 1278067** (new in Forever). Skinning's line holds `Skinning` 8617, not passive by the API: **casting it opens a Skinning window** (Camping: Camp Chair, owner in game, 2026-10-10), so it is an opener like the crafting professions (#52). The owner reports that every gathering profession does so on Forever (Camping equipment recipes): Mining and Herbalism are on the bar as openers too, their spell IDs (Vanilla's) not measured yet.
- **Only the current rank is known:** Tailoring Journeyman 3909 is known and Apprentice 3908 is not; Skinning 8617 and not 8613. `C_SpellBook.IsSpellKnown`, `IsSpellKnown`, `IsPlayerSpell` and `C_SpellBook.IsSpellInSpellBook` agree on every candidate. So a family's spell is "the one candidate known".
- **Known at login:** the whole catalog answers at `PLAYER_LOGIN` and again at `PLAYER_ENTERING_WORLD`. `SKILL_LINES_CHANGED` fires on login and on skill changes (no learn or unlearn was measured).
- **Spell cooldowns:** out of combat `C_Spell.GetSpellCooldown` returns plain values; in combat `startTime`, `duration` and `modRate` are secret (`isActive`, `isEnabled` stay plain). Hearthstone: `C_Container.GetItemCooldown(6948)` reads `0, 0, 1`; its item spell is 8690.
- **Secure buttons (`/apo proftest`):** `type=spell`, `spell=<ID>`, both edges registered; the Hearthstone `type=item`, `item=item:6948`. By left click and by `CTRL-SHIFT-n` override CLICK binding (`SetOverrideBindingClick`), `ActionButtonUseKeyDown` 1:
  - Enchanting, Tailoring, Cooking, First Aid, Leatherworking: `TRADE_SKILL_SHOW` and `UNIT_SPELLCAST_SUCCEEDED` (no `SENT`). A second press closes the window (`TRADE_SKILL_CLOSE`). One press, one action.
  - Disenchant: the item cursor. Using another item while it is up targets that item ("That item is not a valid target."): normal client behaviour.
  - Fishing: "Must have a Fishing Pole equipped" without a pole.
  - Hearthstone: casts (8690), by key **in combat** too, from a **hidden** button.
  - **Every key press reached its button** (none SILENT), **a binding acts on a hidden button**, and nothing was blocked.

## API dump 1.60.1.70338 (client built Oct 9), 2026-10-11

Every API (90 names: the stubbed globals and each `C_*` call in the addon) and every event Apotheca uses is present in `forever-api-1.60.1.70338.md`, as it was in 70009; nothing was removed. Interface is still 16001. No behaviour was re-measured on this build.

## Build 1.60.1.70790 (client built Nov 3), 2026-11-06

- **API dump** `forever-api-1.60.1.70790.md`, diffed against 70338: documented functions +24 -7, events +8 -2, widget methods unchanged. None of it touches Apotheca. The removals are gamepad targeting, the Forever experience preset and SD/HD toggle (re-signatured), mail transfer info and title icons (re-signatured). `PLAYER_LEVEL_UP` gained a trailing `spiritDelta`, which Apotheca ignores.
- Every stubbed global (48), every `C_*` call in the addon (18) and every event it registers (34) is in the 70790 dump. Interface is still 16001.
- **No probe run.** The owner has played with Apotheca on this build since launch with nothing wrong, and judged that enough, with the API check (#88). The secret-value, aura and click-edge findings above were last measured on 70009.
- The item data is still generated from the 70009 consumable scan. Items Blizzard added or changed since then are not in it until a re-scan (`/fp steps apo scan`).

## The Mage Scrolls wheel (#94), 2026-11-09, build 70862

`/fp steps apo wheel`, three runs on a level 22 mage (two-handed staff; Imbue Lesser Flame, Minor Evocation and Confuse Beast in the bags), with the probe's trace of the wheel opening and closing, the casts and the red error text from the third run on.

- **The key binding** (`CLICK ApothecaButton_magescrolls:LeftButton`, bound to SHIFT-F1) works, and a `/reload` was enough for the new `Bindings.xml` line to show in Key Bindings: the game had run since before the deploy (the first run's "the keybind does not work" was a key not yet bound).
- **Esc** while the wheel is open runs the override binding (`CLICK ApothecaWheelClose:LeftButton`), closes the wheel and does not open the game menu, and Esc is `TOGGLEGAMEMENU` again after. All three runs.
- **A click on the bar button** opens the wheel and leaves it open; **a click on a scroll** then uses it once (Minor Evocation, 10 -> 9, `ActionButtonUseKeyDown` 0).
- **A tap of the key** opens it and leaves it open; a second tap closes it, nothing used (`ActionButtonUseKeyDown` 1).
- **Hold the key, move onto a scroll, let go** uses that scroll once (11 -> 10, `ActionButtonUseKeyDown` 0).
- **An imbue through `target-slot` 16:** Imbue Lesser Flame from the wheel (click, and hold and release) starts its cast (spell 1295720) straight away, with **no targeting cursor**: the slot reaches the scroll as it does an oil (above). The owner cancelled each cast on purpose, to keep the scroll, so the enchant landing on the staff was not seen.
- **The look:** in the third run, on LibGlass's Pearl glass with Glass UI's clear body, "it does, but we might need a bit more opacity" (the disc's backing now at least 0.6). The name readable on its plate.

Not measured yet: the wheel **in combat** (the combat steps were skipped or done by hand: the scrolls left were on cooldown or needed a beast), and **a familiar's aura** (no familiar scroll in the bags), which the ready-check glow reads.

## Build 1.60.1.70959 (client built Nov 13), 2026-11-17

- **API dump** `forever-api-1.60.1.70959.md`, diffed against 70790 (#100): documented functions +4 -2, events +1 -1, tables and widget methods unchanged. Nothing Apotheca calls was removed or changed. All 26 test files pass against the kit's 70959 data.
- **Probe** (`/fp steps apo probe`, run #371, a level 2 mage with a staff): the same as on 70009, out of combat and in combat.
  - Current health and power are **secret at rest**; their maximums are readable. `API.PlayerMissing` = `nil, nil`. The StatusBar readback is still `<secret>`.
  - Out of combat, auras and cooldowns aren't secret. In combat, `ShouldAurasBeSecret` and `ShouldCooldownsBeSecret` are true, and `GetAuraDataByIndex` throws.
  - In combat, the item cooldown of food **not** cooling down came back plain (`0, 0, 1`). Only the flag was measured on 70009. Apotheca hands cooldowns to `SetCooldown` without comparing them either way.
  - Stack counts, `GetWeaponEnchantInfo`, the bags (0 to 5), the role sources, the single class-named spec (Mage, 1482), the templates and `GameTooltip.SetItemByID` are unchanged. `AnimateTexCoords` is still absent.
- **Consumable scan** (`docs/forever-consumables-70959.tsv`, run #372, complete): 2476 consumables, 8 still without text. Catalog: `C:/Projects/WoW/References/Forever/consumables/forever-consumables-1.60.1.70959.md`. **Well Fed scan** (`docs/forever-wellfed-70959.tsv`): complete, the same 30 Well Fed spells as 70009, 13 hidden.
  - The five Forever fruits (249791 to 249795) still load no item data, so their 69977 rows are carried over again.
  - **The kill-XP bonus is gone from 13 Vanilla recipes**: Crocolisk Gumbo, Curiously Tasty Omelet, Gooey Spider Cake, Hot Lion Chops, Soothing Turtle Bisque, Lean Venison, Crocolisk Steak, Big Bear Steak, Crispy Lizard Tail, Murloc Fin Soup, Kaldorei Spider Kabob, Roasted Kodo Meat and Strider Stew. Their tooltips no longer say "experience gained from kills is increased by 5%", so they move from XP Food to Buff Food. Their food spells are unchanged, and **which aura eating one now applies isn't measured**. If it is still one of the XP Well Fed IDs, the XP Food reminder stays quiet after eating one.
  - Lightning in a Bottle lost its Well Fed (+6 Stamina and Spirit) and is plain food now.
  - Nerfs: Elixir of Wisdom went from +6 Intellect for 1 hour to +3 for 30 min. The four Hyjal flasks (Natural Accuracy, Aggression, Precision, Swiftness) went from +60 Stamina and 5% to +30 and 2%.
  - New copies of existing items, under new IDs. Account-bound: the Minor, Lesser and Greater Healing Potions and the Minor and Lesser Mana Potions ("cannot be used in profession recipes or quest turn-ins"), a Rough and an Elemental Sharpening Stone, Tender Wolf Steak and Grilled Squid (XP food, no level requirement), Roasted Quail and Morning Glory Dew. Not bound: a second Superior Healing Potion and Superior Mana Potion (288896, 288897).
  - Drinks restore a little more: Conjured Spring Water and its tier go from 1292 to 1344 mana, and the lower tiers rise alike.
  - **New: the "Endless" elixirs** (289082 to 289334: Power, Healing, Rapidity, Opportunity, Intellect, Mana, Growth, Experience). They last 1 hour, give percentages (damage 3%, healing 2%, haste 4%, crit 4%, Intellect 2%, mana regeneration 30%, experience 200%) and most stack up to 5 times. Wowhead knows them with no source. They're reported as skipped, since no role profile ranks percentages. The generator read "Intellect by 2%" as +2 Intellect, so a percentage is now never a flat stat.

## Visibility in combat (#110), 2026-11-18, build 70959

- `RegisterStateDriver(ApothecaFrame, "visibility", "[combat] show; hide")` (and `[combat] hide; show`) shows and hides the bar as combat starts and ends. The owner checked both modes in game, after the fix. Before it, the bar was shown or hidden only by the full update, which doesn't run in combat. The state driver is the porting guide's, measured since 70425.

## Build 1.60.1.71037 (client built Nov 18), 2026-11-20

- **API dump** `forever-api-1.60.1.71037.md`, diffed against 70959 (#114). It only grew: `C_BattleNet.IsGameAccountOnSameRealm` (new) and `BNetGameAccountInfo.hasRealmInfo`. Apotheca calls neither. All 30 test files pass against the kit's 71037 data (WowTestKit `a9b2ee0`).
- **Probe** (`/fp steps apo probe`, run #460, a level 1 paladin with a two-handed mace): the same as on 70959, out of combat and in combat.
  - Current health and power are **secret at rest**, and their maximums are readable. `API.PlayerMissing` = `nil, nil`, and comparing `UnitHealthMissing` throws.
  - Out of combat, auras and cooldowns aren't secret. In combat, `ShouldAurasBeSecret` and `ShouldCooldownsBeSecret` are true, and `GetAuraDataByIndex` throws. Food and drink not cooling down still come back plain (`0, 0, 1`) in combat.
  - These are unchanged: `GetWeaponEnchantInfo`, the bags (0 to 5), the role sources (all unset), the single class-named spec (Paladin, 1486), the templates and `GameTooltip.SetItemByID`. `AnimateTexCoords` is still absent.
- **Consumable scan** (`docs/forever-consumables-71037.tsv`, run #461, complete): 2476 consumables, 8 still without text. Catalog: `C:/Projects/WoW/References/Forever/consumables/forever-consumables-1.60.1.71037.md`. **Well Fed scan** (`docs/forever-wellfed-71037.tsv`): complete, identical to 70959's (30 Well Fed spells, 13 hidden).
  - **The kill-XP bonus is back on the 13 Vanilla recipes 70959 took it from** (Crocolisk Gumbo, Murloc Fin Soup, Roasted Kodo Meat, Strider Stew and the rest, listed above). Their tooltips say "Additionally, experience gained from kills is increased by 5%" again. Wowhead's Forever tooltip for Crocolisk Gumbo, fetched the same day, agrees. Their food spells (1248377 to 1248389) never changed. The generator puts them back on XP Food, and that's the only change to `ApothecaItems.lua`.
  - The two level-55 feasts (Specklefin Feast, Grand Lobster Banquet) now describe their Well Fed (+20 Attack Power, +23 Spell Damage, +44 Healing, +10 Stamina for 45 min). They're still reported as skipped: a feast is placed for the group, not eaten from the bag.
  - Scroll of Cryoblast and Greater Cryoblast hit a little harder (the wheel shows no numbers).
  - The five Forever fruits (249791 to 249795) still load no item data, so their 69977 rows are carried over again.
  - The other differences from 70959 are a spell description the client had cached or not (the TSV's `|| DESC:` suffix), not a change to the items.
- **The realm is hidden** since the 2026-11-20 server hotfix (porting guide). The 2.12.0 migration (#115) ran at this login without error: the character's `ApothecaCharDB.profile` is `Global`, and this account only ever used Global.

## Item data from build 1.60.1.71309, 2026-12-06 (#123)

Same Interface (16001), so per the root CLAUDE.md this is a data re-scan only: no `WoW.build` or `kit.pin` bump.

- **Mana Agate is not a consumable.** The client's Item table files it under Armor > Miscellaneous (ClassID 4, Subclass 0), where Mana Jade, Citrine and Ruby are Consumable > Other (0/8). The scan kept classID 0 only, so Agate (level 23, 375 to 425 mana) was never in the data and a mage under 38 had no Mana Gem button. The scan now also keeps every unequippable Armor > Miscellaneous item (28 on 71309: Agate, the warlock Firestones and Spellstones, toys, upgrade seals), the export writes the class as an 8th TSV column, and the generator reads them only for the mana gems.
  - Its first tooltip had no Use line, and scan2 skipped it: scan2 picks items by consumable subclass, which a class-4 item never has (the #16 trap again). scan2 now takes every class-4 item.
  - Which equip location `GetItemInfoInstant` gives an unequippable item on Forever (`""` or Retail's `INVTYPE_NON_EQUIP_IGNORE`) wasn't read; the scan accepts both, and Agate was kept.
- **A Use line can embed a spell that hasn't loaded.** Longjaw Mud Snapper's spell (1249506) is `$@spelldesc435 If you spend ... $@spelldesc1243969` in the Spell table: the restore and the XP line are other spells' text. The first pass read `Use:  If you spend at least 10 sec eating...`, with both empty, and the generator dropped it from XP Food. scan2 now re-reads a Use line that starts with that gap, and the generator prefers a complete description and lists any row whose only text is partial (three rune and lore items remain, none offered).
- **Consumable scan** (`docs/forever-consumables-71309.tsv`, runs #913 to #918, complete): 2504 items. Catalog: `C:/Projects/WoW/References/Forever/consumables/forever-consumables-1.60.1.71309.md`. **Well Fed scan** (`docs/forever-wellfed-71309.tsv`): complete, the same 30 Well Fed spells as 71037.
  - **Healing potions and food restore 25% more** (Blizzard, the week before; the owner confirmed). Major Healing Potion 1400 to 1750, Tough Jerky 58 to 72, Conjured Crystal Water 4038 to 5048, Conjured Cinnamon Roll 3057 to 3825, and every conjured food and water alike. Battleground rations, Windstone and a few Forever items (Major Healing Potion 223913 at 1500) didn't change, so conjured water now ranks above the rations of its tier.
  - **The clam foods became XP food**: Boiled Clams, Clam Chowder, Goblin Deviled Clams, Undermine Clam Chowder and Clam Linguine now give Well Fed Stamina and the 5% kill-XP bonus. They move from Food (and Buff Food) to XP Food.
  - **The five Forever fruits (249791 to 249795) are no longer carried.** At 71309 the client's ItemSparse has no row for them (wago.tools), only the bare Item rows: their data is withheld. Their 69977 values predate the food buff, so they are left out instead of carried a fifth time.

## Item data from build 1.60.1.71542 and the Dec 21-22 hotfixes, 2026-12-22 (#162)

Same Interface, so a data re-scan only. The tooltips show the server's hotfixed values, and match the client's `SpellEffect` with its hotfixes applied (`forever-spelleffect-1.60.1.71542-hotfix-115255.csv`).

- **A gap at the end of a text looks complete.** The first 71542 scan said COMPLETE, but eight XP foods (Crocolisk Gumbo, Crocolisk Steak, Murloc Fin Soup, Curiously Tasty Omelet, Gooey Spider Cake, Big Bear Steak, Hot Lion Chops, Soothing Turtle Bisque) had no kill-XP line: the line is `$@spelldesc1243969` at the end of their spell's text, and they were read before it loaded. Other foods with the same item spell had it, and the `Spell` rows are unchanged since 71139. scan2 now reads every item again until three rounds in a row change nothing (`spellPass.settled`), the export is INCOMPLETE without that, and the generator refuses food that lacks the XP line when its item spell embeds it in the `Spell` table (`XP_ITEM_SPELLS`, 61 spells, the same on 71139, 71309 and 71542).
- **Correction to 70959 and 71037 above:** the 13 recipes that "lost" and "regained" the kill-XP bonus were most likely this same gap. In the 70959 scan, each of those recipes shares its item spell with another food that kept the line.
- **Consumable scan** (`docs/forever-consumables-71542.tsv`, complete, settled): 2504 items, the same IDs as 71309. Catalog: `C:/Projects/WoW/References/Forever/consumables/forever-consumables-1.60.1.71542.md`. **Well Fed scan** (`docs/forever-wellfed-71542.tsv`): complete, the same 30 Well Fed spells as 71309.
  - **+25%:** every healthstone (Major 1440 to 1800); the enriched (2584 health, 5301 mana), iron and field rations; Enriched and Alterac Manna Biscuit; Essence Mango; Drinkable Stratholme Holy Water (7955); Morning Glory Dew 287964 (3525, as 8766 already was). Health only: Tessa's Tonic (1000) and Razorlash Root (750), whose tooltips now give health and mana separately.
  - Left out of the bar, but also changed: both Dreamless Sleep potions, Lily Root, Whipper Root Tuber, Night Dragon's Breath and Tea with Sugar restore 25% more health.
  - Most elixirs last 1 hour (30 min before). Apotheca uses no duration.

## Recently Bandaged in combat (#134), 2026-12-08, build 71309

`/fp steps apo bandage` (run #992), Linen Bandage (1251, spell 746), against a training dummy. Every check passed:
- **The debuff's end reads out of combat:** `expirationTime` of Recently Bandaged through `C_UnitAuras.GetAuraDataByIndex`, a plain number (59.3 s left just after the bandage).
- **The client refuses a bandage while Recently Bandaged is on**, from an armed secure item button: no channel started, a message showed (owner; its colour wasn't noted), and the bandage count didn't change. No `UI_ERROR_MESSAGE` or `UNIT_SPELLCAST_FAILED` reached the probe for that click, so how the client shows the message is not known.
- **The debuff carried into a fight and ended in it** (39.2 s left at the start of combat): the grey went at its stored end (within the 1-second poll) with no aura read in combat, the button armed throughout.
- **A click in the same fight once it ended used the bandage:** `UNIT_SPELLCAST_CHANNEL_START` with spell 746, `C_Item.GetItemSpell(1251)`'s own (readable in combat), then `UNIT_SPELLCAST_SUCCEEDED`. The channel's second argument (cast GUID) was nil. No "Interface action failed" and no Bugsy entry.

## Still to measure

- **The aura of one of the 13 recipes listed under 70959** (they most likely never lost the bonus, #162). Eat Crocolisk Gumbo (or any of the 13 above), then `/fp apo probe` out of combat: the `player auras` line shows the Well Fed ID. It should be one of `XP_WELL_FED_SPELLS`. If it isn't, the XP Food reminder keeps asking after eating one.

- **Professions (#42), still open:** the profession keys with `ActionButtonUseKeyDown` 0 (only 1 was measured; mouse clicks are measured on both). Characters with Mining, Herbalism, Alchemy, Blacksmithing, Engineering, Leatherworking at a higher rank, and a level-16 rogue (Pick Lock): `/fp apo prof <label>` and `/fp apo proftest`.

- **Poisons and the off hand (#24).** The main hand is measured with an oil (above). `/fp apo applytest <itemID>` shows four buttons:
  - method A (`type=item` + `target-slot`) for each hand;
  - method B (the `/use item:<id>` + `/use 16|17` macro) for each hand.

  Each click writes a verdict line to the `/fp` console and is kept in `ApothecaProbeDB.applyTests`. To measure, with a dual-wielding rogue and real poisons: each method on each hand, re-applying the same poison, replacing with another family (the replace popup), moving while applying, and in combat. Record which events fired.

- **The Mage Scrolls wheel (#94) in combat**, hold and release and click, with scrolls off cooldown; and **a familiar's aura** (the glow's `FAMILIAR_SPELLS`): `/fp steps apo wheel`.
- **`C_Item.UseItemByName` on a real item** from the right-click alternate "Use X instead?" popup.
- **Clicks in combat.** Measured out of combat only, since food can't be eaten in combat. Check once with a potion.
- **Clicks with `ActionButtonUseKeyDown = 0`**, the other edge. The porting guide measured it with a forced attribute; Apotheca hasn't been checked on it yet.
- **Elixir and flask stacking.** This needs a character high enough to use them, and waits on issue #4.
