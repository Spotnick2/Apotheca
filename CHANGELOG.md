# Changelog

All notable changes to this project will be documented in this file.

## v2.15.1 - 2026-12-22

### Changed: the item data is from client build 71542
- **Blizzard's new values for healthstones and special food and drink.** Healthstones, the enriched, iron and field battleground rations, Enriched Manna Biscuit, Alterac Manna Biscuit, Essence Mango, Stratholme Holy Water and the account-bound Morning Glory Dew restore 25% more. Tessa's Tonic and Razorlash Root restore 25% more health, and the same mana. This includes the hotfixes of December 21 and 22.
- **The bar picks some of them where it didn't before.** Food and Drink keep your conjured item unless a bought one restores 1.5 times as much, and more of them now do: Stratholme Holy Water over Conjured Crystal Water, the enriched rations and biscuits over Conjured Sparkling Water and Conjured Sourdough. To keep the free one on the bar too, tick "Also offer my conjured food and drink when a bought one is picked" in the options. Tessa's Tonic now comes before Greater Healing Potion.
- The Healthstone button's tooltip shows the new amounts.

### Correction
- The notes for v2.13.0 and the release before it said Blizzard took the 5% kill-XP bonus away from 13 Vanilla recipes and then gave it back. That was most likely a mistake in Apotheca's own item scan, not a change in the game. The scan now checks for it.

## v2.15.0 - 2026-12-09

### Read this after updating
- **A vertical bar now fills each column from top to bottom.** With the bar (or the profession bar) set to Vertical and two or more columns, the buttons ran across the columns, so your first two buttons sat side by side. They now go down the first column, then the next, in your Button Order. If you arranged your order around the old layout, check it once. The bar's size is unchanged, and horizontal bars and single columns look the same as before.

### Fixed
- **The bar offers what your character can use.** Carrying a stronger potion, food, drink, scroll, elixir or bandage than your level or First Aid allows (a Major Healing Potion at level 20, a Heavy Runecloth Bandage with First Aid 1) put that item on the button, and clicking it or its key did nothing. The button now offers the strongest one you can use, and switches to the stronger one when you level up or your First Aid goes up (after combat, if you're fighting). An item that's only waiting on a cooldown, or on Recently Bandaged, stays on its button as before.
- **Profiles can only be switched out of combat.** Ticking "Use character-specific profile" during a fight switched the settings, but the buttons can't change in combat. A profile with debug mode on said your potion wouldn't be used while clicking it still drank it, and a profile with the bar turned off left its keys working. The switch is now refused in combat, like the debug mode switch: Apotheca says so in chat and the box goes back. Tick it again after the fight.
- **The Bandage key works again when Recently Bandaged ends mid-fight.** If you bandaged before a fight and the debuff was still on when it started, the Bandage button and its key did nothing for the rest of the fight. The button now stays ready: it's greyed out while Recently Bandaged is on, and the game itself refuses a bandage until the debuff ends. The grey goes when the debuff runs out, in combat too.
- **A potion used up in combat shows it.** When you used your last potion (or any item on the bar) during a fight, the button kept its icon until the fight ended, and once the cooldown finished it looked ready again. It now greys out once the game shows the last one gone (it can hide your bag counts in combat; then the grey waits until it shows them), and comes back in colour if you pick one up during the fight. As before, the button moves to your next potion after the fight.
- **A /reload in combat no longer touches the bar's position.** The main bar moved itself back to its saved spot as you entered the world, which the game refuses during combat. It now waits until the fight is over, and logging out before then keeps your saved spot.
- **The profession bar keeps a move that combat interrupted, even if you log out.** When combat caught the bar mid-drag, its new spot was only saved once the fight ended, so logging out or reloading first lost it. It is now saved at logout too.
- **A scroll no longer hides an elixir of the same name.** Scroll of Agility and Elixir of Agility both give a buff called "Agility" (Protection scrolls and Defense elixirs share "Armor"), so with the scroll running the Elixir button disappeared as if the elixir were drunk. Only the elixir's own buff fills the slot now.
- **An elixir that fits both slots moves to the free one.** A healer with Cleric's Elixir running and only Elixir of the Sages in the bags saw no elixir button at all. Sages is now offered on Elixir 2.
- **Less work with Elixir / Flask buttons switched off.** With a flask running, every buff change made the bar rebuild itself for nothing.
- **Ready-check highlights follow your weapon.** During a ready check, oiling your weapon (or the oil running out) now updates the Weapon Oil and Mage Scrolls highlights too, not only the poison and stone ones. Highlights also no longer stay lit into a fight that starts during the ready check, and come back after the fight if the ready check is still on.
- **`/apo status` tells the truth about the Mage Scrolls wheel.** It said "no item in bags" for a wheel full of scrolls, because the wheel's button never holds an item itself. It now says how many scrolls are on the wheel and whether a release uses one, is held back by debug mode, or the wheel is empty or off.
- **Less work on every bag change.** The bar rewrote every slot of the Mage Scrolls wheel on each update, for every class, even when nothing on it had changed. It now does so only when the scrolls on it change.

## v2.14.0 - 2026-12-06

### Fixed
- **Mana Agate gets the Mana Gem button.** Mages under level 38, whose only gem is Mana Agate, had no Mana Gem button: the game files Agate apart from the other gems, and Apotheca never saw it. Agate is now offered after Ruby, Citrine and Jade.

### Changed: the item data is from client build 71309
- **Blizzard's new values for healing potions and food.** Healing potions and food, conjured food and water included, restore 25% more, and Apotheca ranks them by the new amounts. Battleground rations didn't change, so conjured water now comes before a ration of its tier on the Drink button.
- **The clam dishes are XP food.** Boiled Clams, Clam Chowder, Goblin Deviled Clams, Undermine Clam Chowder and Clam Linguine now give Well Fed Stamina and 5% more kill XP, so they move to the XP Food button.
- Five Forever fruits the game no longer describes (Shiny Green Apple, Sweetsour Grapes, Wayward Pomegranate, Tel'Abim Plantains, Flame Papaya) are no longer offered.

### Changed
- **No more login line about the client build.** Blizzard ships new builds twice a week, so the "this client build is different from the one Apotheca was tested on" note showed up for everyone most of the time. It's gone, and so is the "may not load addon settings" line a first install could see.

## v2.13.0 - 2026-11-20

### Changed: the item data is from client build 71037
- **XP Food offers 13 Vanilla recipes again.** Blizzard took their 5% kill-XP bonus away in the previous build and gave it back in this one: Crocolisk Gumbo, Curiously Tasty Omelet, Gooey Spider Cake, Hot Lion Chops, Soothing Turtle Bisque, Lean Venison, Crocolisk Steak, Big Bear Steak, Crispy Lizard Tail, Murloc Fin Soup, Kaldorei Spider Kabob, Roasted Kodo Meat and Strider Stew. They move from Buff Food back to the XP Food button.
- The login note about a different client build no longer shows on 1.60.1.71037: Apotheca was re-checked on it.

## v2.12.0 - 2026-11-20

### Read this after updating
- **"Use character-specific profile" now affects only the character you tick it on.** Before, ticking it moved **every** character onto that character's settings, although the options said it didn't. After updating, the character whose profile was in use keeps it, and every other character goes back to the shared (Global) settings. Nothing is deleted: tick the box on another character to give it its own settings again.

### Fixed
- **Character-specific profiles work with the realm hidden.** Since the 2026-11-20 server hotfix the game no longer tells addons which realm you're on, so ticking "Use character-specific profile" made a new profile from defaults instead of finding the one you had. It now finds your existing profile by your character's full name, and a new one no longer needs the realm. Two characters who share a first name but not a surname each get their own and never share one. If Apotheca can't tell which character an old profile belonged to (one saved under the first name only), that character starts from the shared settings; the old profile isn't deleted.

## v2.11.1 - 2026-11-18

### Fixed
- **Visibility "In combat only" and "Out of combat" work.** With "In combat only" the bar never showed at all, and with "Out of combat" it stayed up during fights; only "Always" behaved. The bar now appears and disappears as combat starts and ends.

## v2.11.0 - 2026-11-18

### Added
- **Glass buttons without Glass Action Bars** *(option, off by default)*. Tick "Glass buttons" under Button Style on Apotheca's main options page, and the bar wears Glass Action Bars' glass without it: the same rim over each icon, rounded icons, the soft glow on hover and the flash on a click. It covers both bars, the Mage Scrolls wheel's scrolls and the Alt-drag box, and it follows Glass UI's tint (Clear, Smoked or Class) and its hover and click settings when Glass UI is installed. Switching it on or off takes effect at once, or when combat ends. With Glass Action Bars styling the buttons nothing changes, and the option is greyed out: if you turn Glass Action Bars' glass off, the option works after a `/reload`.
- **Glass UI lists Apotheca.** With a Glass UI version that knows Apotheca, it gets its own card on Glass UI's page, for the glass Apotheca draws itself (the Mage Scrolls wheel). The wheel follows Glass UI's look as before; turn Apotheca's switch off there and, after a `/reload`, the wheel keeps its own look. The bar's buttons still follow Glass Action Bars, under its own switch. With an older Glass UI nothing changes.

## v2.10.0 - 2026-11-17

### Added
- **Mage Scrolls wheel (mages).** One button, with its own key binding (Options > Keybindings > Apotheca > Mage Scrolls), for all the mage scrolls you carry: familiars, weapon imbues, Minor Evocation, Cryoblast and the rest. It opens a wheel of them around your cursor.
  - **Hold the key**, move onto a scroll and let go: that scroll is used. Or **click the button** (or tap the key) and the wheel stays open: click a scroll. Esc, or another tap, closes it. It works in combat.
  - Weapon imbues go straight onto your main-hand weapon, with no cursor to aim, and only the imbues your weapon can take are shown.
  - On a ready check the button glows if you carry an imbue and your weapon has none, or a familiar scroll and no familiar is out.
  - The wheel is glass. With Glass UI installed it follows Glass UI's tint (Clear, Smoked or Class) and accent, as its windows do. A short sound plays as it opens and closes. The button, its glow and the sound each have a switch in the Consumables options (Scrolls & Weapon Oil).
- **Your conjured food and drink next to a bought one** *(option, off by default)*. When Food or Drink picks a bought item over the conjured one you carry, the conjured one also gets its own button, Conjured Food or Conjured Drink, with its own key binding, so you can eat the free one when there's time. Tick "Also offer my conjured food and drink when a bought one is picked" on Apotheca's main options page.
- **Also on Wago and GitHub.** Each release now goes to [Wago](https://addons.wago.io/addons/n6VYRZNd) and [GitHub Releases](https://github.com/Spotnick2/Apotheca/releases) as well as CurseForge, so the Wago app and WowUp can install and update Apotheca too.

### Changed: the item data is from client build 70959
The consumables were re-scanned on the current client (the last scan was from 70009), so the bar follows what Blizzard changed since:
- **XP Food:** 13 Vanilla recipes no longer give the 5% kill-XP bonus (Crocolisk Gumbo, Murloc Fin Soup, Roasted Kodo Meat, Strider Stew and others). The XP Food button doesn't offer them any more; they are on Buff Food now, for their stat.
- **Lightning in a Bottle** no longer gives Well Fed: it's plain food.
- Elixir of Wisdom (+3 Intellect now) and the four Hyjal flasks (+30 Stamina now) are ranked by their new, lower values.
- New items are offered: the account-bound potions, stones and food (including Tender Wolf Steak and Grilled Squid as XP food), and the second Superior Healing and Mana Potions.
- The new "Endless" elixirs (percentage bonuses that stack) aren't offered: none of the bar's slots ranks a percentage yet.

## v2.9.0 - 2026-11-06

### Added
- **Comprehend Scroll on the profession bar.** Mages who know it get a button for it, with its own key binding under Apotheca in the game's Key Bindings.
- **Windstone.** On Zephras Isle, Windstone is offered on the Food and Drink buttons: it restores a little health and mana at once. It's ranked against the food and drink you carry, so it shows when it beats your food, or when you carry no other drink. While it cools down, the buttons offer your next food or drink. Anywhere else it isn't offered, since it can't be used there.

### Changed
- Apotheca is now checked against client build 1.60.1.70790, so the "this client build is different" note no longer appears at login on it.

## v2.8.0 - 2026-11-05

### Added
- **Glass Action Bars.** With [Glass Action Bars](https://www.curseforge.com/wow/addons/glass-action-bars) installed, Apotheca's buttons (both bars) wear its glass: the same theme, hover and click feedback as your action bars, following its settings. Without it, Apotheca looks as it always has.
  - You can dock the bar beside one of your action bars on Glass Action Bars' **Dock** options page. It then places the bar, and can match that bar's button size and spacing. Apotheca keeps its own rows and direction unless you also tick "Match the bar's rows and direction" there.
  - Undock it and the bar goes back where you had it. While docked, Alt-drag doesn't move it.

### Changed
- **The options are pages, not tabs.** Apotheca in Esc > Options > AddOns holds the general settings, and Consumables, Profession Bar, Button Order and Profile are its sub-pages (click the **+** next to Apotheca). `/apo` still opens them.
- Every options page now has a scrollbar when it's longer than the window. The mouse wheel still scrolls too.

### Fixed
- The options were blank the first time you opened them in a session, and appeared only on the second opening.

## v2.7.0 - 2026-10-14

### Added
- **Key bindings for the main bar.** Every button has its own entry under Apotheca in the game's Key Bindings (Options > Keybindings > Apotheca). The key follows the button, not the item: your Mana Potion key always uses your best mana potion, whatever it is. The bound key shows on the button, like on an action bar.
  - A key does nothing while its button isn't on the bar (switched off, used up, or a flask slot hidden by a running flask), so it never uses an item you can't see.
  - If you hide the bar with the Visibility setting, the keys keep working, so you can play from keys alone. With the bar switched off, or "only while my role is Healer" not met, every key does nothing.

### Fixed
- Apotheca no longer fills the game's taint log (`Logs/taint.log`) with "arithmetic on a secret value was blocked" lines, about a hundred in a session. Nothing was broken in game; Apotheca now checks first whether your health and mana are hidden instead of trying the sum.

## v2.6.0 - 2026-10-11

### Added
- **Profession Bar (optional, off by default).** A second bar that builds itself from what this character knows, so you no longer set up the same professions bar by hand on every character. Turn it on with `/apo utility` or in the options' new Profession Bar tab. It can show:
  - Hearthstone
  - Cooking, First Aid, Fishing and Bait and Tackle
  - Your professions' windows: Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking, Tailoring, Skinning, Mining, Herbalism, Smelting and Poisons
  - Disenchant, Find Herbs, Find Minerals and Pick Lock

  Only what the character has appears, and a newly learned or trained profession shows up by itself (after combat, if you learn it in combat). Tick what the bar may show and set its order in the options. It has its own layout (icon size, padding, rows, or matching an action bar) and its own position per character: hold Alt and drag it, or lock it in the options. Some professions haven't been tried in game yet, so please tell us if one doesn't open.
- **Key bindings for the Profession Bar.** Every action has its own entry under Apotheca in the game's Key Bindings, so a key (say F9 for Disenchant) does the same thing on every character. A binding does nothing for an action the bar isn't showing.
- **Match an action bar's size.** Under Layout, pick one of the game's action bars and Apotheca uses its icon size and padding, and follows it when you change the bar in Edit Mode. Your own rows and orientation are kept.
- **Drag and drop to reorder.** In the options, drag a row in Button Order or in the Profession Bar's list to move it. A gold line shows where it will land; let go away from the list to cancel. The arrows still work.

### Fixed
- If combat starts while you're moving the bar, the bar now drops back where combat caught it once combat ends, and that spot is saved. Before, it could stay stuck to the cursor.
- The layout options no longer show a stale note or greyed-out sliders after the matched action bar is lost or comes back.

## v2.5.0 - 2026-09-28

### Added
- **Weapon stones, experimental.** Choose a stone for each hand, per character, in the options under Scrolls & Weapon Oil: None (the default), "Damage stone first" or "Elemental first". The button offers a sharpening stone for a sharp weapon (axes, swords, daggers, polearms), a weightstone for a blunt one (maces, staves), or the Elemental Sharpening Stone (crit) for any melee weapon, whichever you can use. A stone on the main hand replaces the Weapon Oil button there, and a rogue's chosen poison keeps its hand. It hasn't been tried in game yet, so please tell us whether it works.

## v2.4.0 - 2026-09-27

### Read this after updating
- **Weapon Oil follows your role now.** Unless you had ticked "Include Wizard Oils", your Weapon Oil button may offer a different oil:
  - Damage as a caster (including a Druid or Shaman set to Spell damage): wizard oil, then mana oil.
  - Healer: mana oil, then wizard oil.
  - Tank and physical Damage: mana oil only.

  If you had ticked it, you get "Mana oil first", the same as before. Pick any other choice in the options under Oil.

### Changed
- **Weapon Oil applies straight to your main hand.** Left-click: a 3-second cast and no weapon to pick. Right-click still lets you pick the weapon.

## v2.3.0 - 2026-09-27

### Added
- **Rogue poisons, experimental (off by default).** One button per hand, offering your strongest poison of the kind you choose for that hand (Instant on the main hand and Deadly on the off hand by default; the choice is per character). A click should apply it to that weapon. Turn it on in the options under Scrolls & Weapon Oil. It hasn't been tried on a rogue in game yet, so please tell us whether it works. The buttons glow on a ready check when a weapon has no poison, and after combat too if you switch that on.

## v2.2.0 - 2026-09-27

### Added
- **XP Food button (optional, off by default).** Forever's "Nutritious" food and drink give 5% more experience from kills on top of Well Fed. Turn the button on in the options (Consumables, Buff Food) and, while you're below max level, it offers one you can eat at your level, preferring a stat your role uses, then the highest level. When you leave combat without the XP buff, it glows for a few seconds to remind you to eat, and it glows on a ready check too. Well Fed doesn't stack, so XP food replaces another Well Fed buff, and the reminder shows even over other buff food. While the XP Food button offers a food, XP food is its own: the Buff Food, Food and Drink buttons offer only your other food and drink, so the same item never shows twice, and only one of XP Food and Buff Food glows. At max level, or when you carry no XP food you can eat yet, those buttons offer everything again.

## v2.1.0 - 2026-09-25

### Read this after updating
- **Your settings are kept between sessions again.** The Forever client fixed its saved-settings bug in build 1.60.1.70009, so the "settings reset at login" notice is gone. The bar's position, your options and your role choices now stick.
- **Some items moved buttons, because the client changed them:**
  - Prowler Steak and Filet o' Flank now give Well Fed, so they're on the Buff Food button instead of Food.
  - Specklefin Feast and Grand Lobster Banquet are no longer offered: they're feasts you set out for the group, not food you eat from your bags.
- **Wizard Oil is weaker on this client build:** +24 spell damage (was +30), and Minor Wizard Oil +8 (was +15).
- An old "prevent waste" on/off setting from Apotheca 1.0.1 or earlier is now read correctly, and a mode you chose later is kept.

### Added
- **Apotheca is for every role now, not just healers.** It follows the role you tick in the game's own role selector (Tank / Healer / Damage), or your class if you haven't picked one. You can also set the role yourself in the options. That's handy for a healer questing solo who wants caster food. In a group, you can opt in to use the role set on the party frame.
- **A Tank role:** stamina and armor buff food, Flask of the Titans, and armor and stamina elixirs.
- **Damage roles pick the right items:** casters get spell damage and intellect, warriors strength, and rogues and hunters agility. Druids and Shamans choose Spell or Physical damage in the options.
- **Intellect, Stamina, Strength and Agility scroll buttons**, next to Spirit and Protection. Each role gets the scrolls it uses:
  - Healers and casters: Spirit and Intellect
  - Tanks: Stamina
  - Melee and agility classes: Strength and Agility
  - Every role: Protection
  - Every class with mana (hunters, paladins, druids…): Intellect as well

  A scroll counts as not needed while a buff it doesn't stack with is up, such as Arcane Intellect for Intellect or Power Word: Fortitude for Stamina.
- **Mana Gem button for mages** (Jade, Citrine, Ruby), separate from mana potions because gems have their own cooldown.
- **Full health / mana tint:** food, drink, potions, healthstones, bandages and runes turn grey while what they restore is full. Display only: a click still uses the item.

### Changed
- The bar shows for every class. "Only show on healer classes" became "Only show the bar while my role is Healer", and it's off by default.
- Warriors and rogues no longer see mana buttons.
- Buff food priority is saved per role, so switching from Healer to Damage switches your food too.

## v2.0.0 - 2026-09-24

**Apotheca now runs on World of Warcraft: Forever.** It is no longer for TBC Classic Anniversary: Anniversary players should stay on 1.0.5, which remains on CurseForge.

### Read this after updating
- **Your settings reset at every login.** The WoW: Forever client doesn't load addon settings back yet, and this is true for every addon. Apotheca tells you so in chat. When Blizzard fixes it, settings will stick without an update.
- **Waste prevention, the right-click alternate and smart healthstone rank are greyed out.** WoW: Forever doesn't let addons read your current health or mana, even out of combat, so Apotheca can't tell whether you're full. The options come back by themselves if that ever changes. Until then, food and water are never blocked, and the Healthstone button offers your strongest stone.
- **"Only show in healing spec" is now "Only show on healer classes".** Forever has one spec per class and no talent trees, so the class is all there is to go on.
- **The Battle and Guardian elixir buttons are now Flask, Elixir and Elixir 2**, and they work differently: see below.

### Added
- Every table is rebuilt from what the Forever client itself reports. That brings in:
  - the teas (mana with +healing) and smoothies (mana with +spirit)
  - Cleric's Elixirs, the Mageblood tiers, and the Owl and Whale elixirs
  - Mountain Spring Water, the new conjured water
  - Drinkable Stratholme Holy Water
  - Dense Runecloth Bandage
  - the Restored and Perishable potions
  - Forever's new cooking
- Restore values are Forever's own, which often differ from Vanilla's.
- Flask, Elixir and Elixir 2 are offered as separate slots, because Forever has no TBC battle/guardian elixir limit. A slot whose buff is already running offers nothing, and any active flask counts, so a misclick can't waste a two-hour flask. Which elixirs stack with each other isn't measured yet: please report any pair that doesn't.
- Percentage potions (Restored Healing Potion 30%, Restored Mana Potion 20%) are compared with your other potions using your own maximum health and mana. The choice updates when your maximum changes.
- Battleground-only items (PvP draughts, and the Warsong Gulch, Arathi Basin, Alterac Valley and Darkspear Islands rations and bandages) are offered only inside their battleground. Darkspear Islands items are recognised on English clients only for now.
- Buff food priorities now cover Healing Power, Spell Damage, Intellect, Spirit, Stamina, Strength, Agility, Attack Power, Crit and Armor. Forever buff food has no mp5.
- A login note when your game build differs from the one Apotheca was tested on.

### Fixed
- Buffs are recognised on every client language. Previously the ready-check glows only worked in English.
- Buttons respond however your client is set to act, on press or on release. One click still uses one item.
- Food that restores both health and mana appears on both the Food and Drink buttons. It no longer merges them into a single button.
- The addon list shows an icon instead of a question mark.

## v1.0.5 - 2026-09-23

**This is the final release for TBC Classic Anniversary.** From 2.0.0, Apotheca targets World of Warcraft: Forever. 1.0.5 stays available on CurseForge for Anniversary players, but it will not get further updates.

### Added
- Added live cooldown swipes on bar buttons, so the cooldown animation starts the moment an item is used instead of only after combat ends.
- Added live stack counts, so item counts tick down during combat instead of waiting for combat to end.
- Added mana-aware food handling: food that also restores mana is now only blocked when both health **and** mana are full.
- Added `/apo status`, which prints why each visible button is or isn't clickable (debug mode, waste prevention, missing item, combat).
- Added a dedicated **Healthstone** button covering every rank from Minor through Master, in all three Improved Healthstone variants. Because all healthstone ranks share one cooldown, the button offers the smallest stone that still covers your missing health rather than burning the biggest one on a scratch; the tooltip shows how much it restores and why that stone was chosen. Smart ranking can be turned off in the options to always offer the strongest stone.

### Fixed
- Fixed the Drink button missing **Conjured Glacier Water** entirely. It was dropped in 1.0.4, so a mage's best water could never be offered and **Purified Draenic Water** was picked instead. Glacier Water is back and, restoring the same 7200 mana, is now preferred as the conjured option with Purified Draenic Water as the right-click alternate.
- Fixed wrong mana values and wrong names throughout the drink list. **Purified Draenic Water** was listed as "Filtered Draenic Water" at 4800 (really 7200), **Filtered Draenic Water** as "Sweetened Goat's Milk" at 3600 (really 5100), **Conjured Mountain Spring Water** at 4800 (really 5100), and **Morning Glory Dew** at 2400 (really 2934). Drinks are now ranked by their real tooltip values.
- Fixed the Food button badly undervaluing **Conjured Croissant** at 4800 health when it restores 7500, which made vendor food win the conjured comparison and offered a mage the wrong food.
- Fixed the food list containing item IDs that are not food at all. `33662`, listed as **Homemade Cherry Pie**, is a weapon; `27636`, listed as **Roasted Quail**, is Bat Bites, a level 5 food restoring 247 health. Homemade Cherry Pie and Roasted Quail are now present under their real IDs, and Homemade Cherry Pie no longer claims to restore mana — it restores health only.
- Fixed six more mislabelled food entries whose IDs pointed at different items than their names claimed, including **Talbuk Steak**, **Mag'har Grainbread**, **Lynx Steak**, **Ogri'la Chicken Fingers**, **Alterac Swiss**, and **Dried King Bolete**. Every food entry now matches its real item and tooltip value.
- Fixed three food entries (**Sour Goat Cheese**, **Crusty Flatbread**, **Salted Venison**) that are Wrath-era items and do not exist on this client. They have been removed.
- Fixed the Food and Drink buttons ignoring several common vendor consumables at tiers they already covered: **Mag'har Mild Cheese** and **Zangar Trout** (7500 health), **Garadar Sharp** and **Sunspring Carp** (4320 health), and **Silverwine** (5100 mana). Carrying only one of these left you with no item on the button at all.
- Fixed **Conjured Cinnamon Roll** being treated as a combined food-and-drink item. It restores health only, so carrying one collapsed the Food and Drink buttons into a single biscuit button and left you with no water. It is now ranked as ordinary conjured food, and **Conjured Sourdough** was added to cover the level 35 tier.
- Fixed instance-restricted potions being offered outside the instances they work in. **Cenarion Mana Salve**, **Auchenai Mana Potion**, and the matching healing versions showed up on the bar anywhere, even though they can only be drunk inside Coilfang Reservoir and Auchindoun respectively. All six restricted potions — Cenarion, Auchenai, and Bottled Nethergon — are now offered only while you are inside their own instances, and the bar rescans on zone change so they appear the moment you zone in.
- Fixed the Health button missing **Bottled Nethergon Vapor** and **Cenarion Healing Salve** entirely, and mislabelling **Auchenai Healing Potion** as a Tempest Keep item.
- Fixed waste-prevention **Block** giving no feedback. A blocked button — most often a conjured mana biscuit at full health and mana — simply did nothing when clicked. The tooltip now says why the button is blocked, and clicking it prints an explanation instead of silently ignoring the click.
- Fixed the bar unlocking itself: the purple **Drag to move** overlay could get stuck on after a missed Alt key press, leaving the bar movable for a while. The overlay now follows the real Alt key state and clears itself automatically.
- Fixed the bar staying attached to the cursor when a drag was interrupted.
- Fixed bar buttons responding to both the press and the release of a click, which could use an item twice from a single click. Buttons now act on press only.
- Fixed every bar button being completely unclickable. Making buttons act on release alone stopped them from doing anything at all on this client, which only performs a button's action on the press.
- Fixed the waste-prevention confirmation appearing for resources that were no longer full. The bar cannot refresh during combat, so a conjured mana biscuit blocked at full health and mana would keep asking for confirmation even after mana had been spent. Buttons now re-check current health and mana when clicked and use the item without prompting when nothing would be wasted.

## v1.0.4 - 2026-04-08

### Added
- Added right-click alternate support for recovery items when waste prevention is set to **Ask**.
- Added a configurable **Conjured preference threshold** to control when non-conjured food or drink should be preferred over conjured items.
- Added a dedicated **Button Order** tab in the options panel with move up / move down controls and a reset to default option.
- Added a **Profile** tab with support for switching between global and character-specific settings from the UI.
- Added tooltip hints showing the alternate item available on right-click for food and drink buttons.
- Added support for many more recovery food and drink items, including additional conjured, vendor, quest, drop, and cooked options.

### Changed
- Reworked the options panel into a tabbed layout for easier navigation.
- Food and drink selection is now smarter:
  - conjured food and drink are preferred by default,
  - non-conjured alternatives are chosen only when they are significantly better based on the configured threshold,
  - the non-primary choice is preserved as an alternate right-click option.
- Health consumable handling now separates **healthstones** from healing potions instead of mixing them in the same item list.
- Recovery buttons now expose clearer alternate behavior and better waste-prevention flow.

### Fixed
- Corrected healthstone priority and expanded healthstone coverage to include the proper improved and base ranks.
- Added missing healing potion tiers to improve fallback health consumable selection.
- Added missing drink tiers and corrected food/drink coverage for lower and mid-level consumables.
- Prevented secure button updates while in combat to avoid combat-lockdown issues during bar refreshes.
- Cleared temporary alternate-item swaps on refresh so buttons always return to their proper primary item state.

## v1.0.3 - 2026-04-05

- Fixed changelog packaging

## v1.0.2 - 2026-04-05

### Added
- Added a **Bandage** button that shows the best available bandage from your bags.
- Added **Bandage** options in the settings panel, including an enable/disable toggle.
- Added automatic **Recently Bandaged** detection to disable bandage usage while the debuff is active.
- Added **custom button ordering** in options, with up/down controls and a reset-to-default action.
- Added support for more **conjured food and drink** items, including stronger mage water/food entries.
- Added an **Ask first** waste-prevention mode that shows a confirmation popup before using recovery items at full health/mana.

### Changed
- Replaced the old boolean **preventWaste** setting with a new **preventWasteMode** setting:
  - `BLOCK`
  - `ASK`
  - `DO_NOTHING`
- Added profile migration so old saved settings automatically convert to the new waste-prevention mode.
- Updated food selection to always prefer the **highest healing food**, and prefer **conjured food on ties**.
- Updated drink selection to better prefer the **best available mana drink**, with **conjured drinks preferred on ties**.
- Updated layout logic so visible buttons now follow the user’s **custom button order**.
- Health and mana potion buttons now remain visible as **greyed-out empty slots** when no item is available.
- Food and drink buttons now remain visible as empty slots instead of disappearing when unavailable.
- Empty buttons now consistently show their **desaturated placeholder icon** outside of debug mode.

### Fixed
- Fixed compatibility for old saved profiles by migrating legacy waste-prevention settings.
- Fixed bandage usability handling so the bandage button is disabled when it cannot legally be used and re-enabled when the debuff expires.
- Fixed recovery-button waste prevention so it can now either block usage, ask for confirmation, or allow usage depending on configuration.
- Fixed layout refresh behavior so button visibility and ordering stay in sync after settings changes.

### Notes
- The new default button order now includes **Bandage** as a supported category.
- Existing custom orders are validated to remove duplicates/unknown keys and automatically append any missing buttons.


## v1.0.0 - 2026-04-01

### Added
- Initial full public release of Apotheca
- Smart consumable action bar for healer-focused gameplay
- Automatic bag scanning and best-item selection
- Support for recovery consumables
- Support for food and drink buttons
- Support for buff food buttons
- Support for spirit and protection scrolls
- Support for weapon oil management
- Support for elixir and flask handling
- Ready check glow support for missing consumable buffs
- In-game options panel
- Global and character-specific profile support
- Configurable visibility modes
- Configurable layout options:
  - orientation
  - rows
  - icon size
  - icon padding
- Optional healer-spec-only visibility
- Optional empty button display
- Optional prevent-waste behavior
- Debug mode with safe non-consuming clicks
- Slash commands for opening options and toggling debug

### Improved
- More complete consumable coverage beyond simple potion buttons
- Better configurability for healer and support gameplay
- Dynamic layout refresh based on active settings and available item categories

### Notes
- This release establishes the first complete configurable version of Apotheca
- Future updates may expand item coverage, polish UI behavior, and refine category logic
