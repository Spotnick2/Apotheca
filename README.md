# Apotheca

**Apotheca** is a smart consumable bar for **World of Warcraft: Forever**. It scans your bags and shows the best potion, food, drink, buff food, flask, elixir, scroll, weapon oil, healthstone and bandage you carry as clickable buttons. The bar updates as your bags change.

![The Apotheca bar beside the action bars](https://raw.githubusercontent.com/Spotnick2/Apotheca/main/docs/screenshots/bar-context.png)

*Shown on TBC Anniversary; the bar looks the same on Forever.*

What it offers follows your role: Tank, Healer or Damage. Apotheca reads it from the game's role selector (or your class), or you set it per character in the options. Druids and Shamans also choose Spell or Physical damage. Warriors and Rogues get no mana buttons. "Only show the bar while my role is Healer" is there if you want the old healer-only bar.

Get it from [CurseForge](https://www.curseforge.com/wow/addons/apotheca), [Wago](https://addons.wago.io/addons/n6VYRZNd) or [GitHub Releases](https://github.com/Spotnick2/Apotheca/releases) (which WowUp reads).

> **TBC Classic Anniversary** players: 1.0.5 was the last Anniversary release. It stays available on CurseForge, but won't get updates.

## Settings

`/apo` opens them: Apotheca in Esc > Options > AddOns, with Consumables, Profession Bar, Button Order and Profile as its sub-pages. Your settings are saved per profile: the shared Global one, or your own for a character (the "Use character-specific profile" box affects only the character you tick it on). Your role choices are saved per character. The first WoW: Forever beta builds didn't load addon settings back at all. That was a client bug, fixed in build 1.60.1.70009.

## What it offers

| Button | Picks |
|---|---|
| Mana / Health | The strongest potion you carry and can use. Rejuvenation potions come after plain potions of the same strength. Percentage potions (Restored Healing 30%, Restored Mana 20%) are compared using your own maximum health and mana. |
| Mana Gem *(mages)* | The strongest gem that is off cooldown (Ruby, Citrine, Jade, then Agate): each gem has its own. |
| Mage Scrolls *(mages)* | The mage scrolls you carry and can use (familiars, weapon imbues, Minor Evocation, Cryoblast…), on a wheel that opens around your cursor. Hold its key, move onto a scroll and let go to use it; or click the button (or tap the key) and click a scroll. Esc or another tap closes it. It's built to work in combat, which hasn't been tried in game yet. Imbues go straight onto your main-hand weapon, and only those your weapon can take are shown. On a ready check it glows if your weapon has no imbue or your familiar isn't out. |
| Healthstone | The strongest stone. |
| Rune | A Demonic or Dark Rune, for mana. |
| Food / Drink | The best plain food and water. Conjured items are preferred unless vendor food is clearly better; the threshold is configurable. Food that restores both health and mana can appear on both buttons. Optionally, when a bought item wins, the conjured one you carry gets its own Conjured Food or Conjured Drink button too. |
| Buff food | Well Fed food for your role's stat priority, which you can reorder in the options. For a healer on Forever that means the teas (mana + healing), the smoothies (mana + spirit), and the new cooking. |
| XP food *(optional, off by default)* | While you're levelling: food or drink with Forever's 5% kill-XP bonus that you can eat at your level: a stat your role uses first, then the highest level. When you leave combat without that buff, it glows for a few seconds as a reminder. |
| Flask / Elixir / Elixir 2 | Three separate slots, each offering its best item for your role on its own (for a healer: Distilled Wisdom, Cleric's Elixirs, Mageblood…). Forever has no TBC-style battle/guardian elixir limit. Which elixirs stack with each other hasn't been measured yet; if two don't, please report it. Out of combat, a slot whose buff Apotheca sees running offers nothing until it wears off, and an elixir that fits both elixir slots goes to the free one. A scroll's buff never counts as an elixir's of the same name (Agility, Strength, Armor). A button set up before a fight keeps its item until the fight ends. |
| Scrolls | Spirit, Protection, Intellect, Stamina, Strength and Agility: the kinds your role uses, each its own button with the strongest scroll you carry. A scroll doesn't glow while a buff it doesn't stack with is on you (Divine Spirit, Arcane Intellect, Power Word: Fortitude). |
| Weapon oil | By role: healers get mana oil, casters wizard oil (a Druid or Shaman on Spell damage too), tanks and physical damage mana oil; you can choose instead. Only an oil you can use yet. Left-click applies it to your main-hand weapon; right-click lets you pick the weapon. |
| Weapon stones *(experimental, chosen per character and hand)* | Pick "Damage stone first" or "Elemental first" for a hand: a sharpening stone for a sharp weapon, a weightstone for a blunt one, Elemental (crit) for any. A stone on the main hand replaces the Weapon Oil button there. Not yet tried in game. |
| Poisons *(rogues, experimental, off by default)* | One button per hand: your strongest poison of the kind you pick for that hand (Instant and Deadly by default), applied to that weapon on click. Not yet tried on a rogue in game, so please report whether it works. |
| Bandage | The strongest bandage your First Aid allows. Battleground bandages are only offered inside their battleground. While Recently Bandaged is on, the button is greyed out but stays ready, so its key works again the moment the debuff ends, in combat too. |

Every button offers only what your character can use: an item above your level, or a bandage above your First Aid, is passed over for the strongest one you can use, and the button moves up when you level or train.

Every value comes from the WoW: Forever client itself, not from a Vanilla database, because Forever changed many of them. For example, Nightfin Soup now gives spell damage, and a plain Major Healthstone restores 1,800 health, more than an Improved one did in Vanilla. The items are re-scanned when Blizzard changes them: this release is from client build 1.60.1.71542 with the hotfixes of December 21 and 22, 2026, where healthstones, battleground rations and drinks such as Stratholme Holy Water restore 25% more.

Battleground-only items (PvP draughts, Warsong Gulch, Arathi Basin, Alterac Valley and Darkspear Islands rations and bandages) are offered only inside their battleground. Darkspear Islands is new in Forever, and its items are recognised on English clients only for now.

Windstone, which restores a little health and mana at once, is offered on the Food and Drink buttons on Zephras Isle only, where it can be used. It is ranked against the food and drink you carry, so it shows when it beats your food, or when you carry no other drink. While it cools down, the buttons offer your next food or drink.

Buffs are recognised on every client language.

Every button has its own key binding too (Options > Keybindings > Apotheca): the Mana Potion key always uses your best mana potion, whatever it is. A key does nothing while its button isn't on the bar, and keeps working if you hide the bar with the Visibility setting.

## Profession bar

An optional second bar (off by default: `/apo utility`, or the Profession Bar options page) that builds itself from the character's professions, so you don't set up the same action bar on every character:

- Cooking, First Aid and Fishing, and your professions' windows (Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking, Tailoring, Skinning, Mining, Herbalism, Smelting, Poisons). On Forever the gathering professions have windows too (Camping equipment).
- Their actions: Disenchant, Find Herbs, Find Minerals, Pick Lock, Bait and Tackle.
- A mage's Comprehend Scroll.
- Your Hearthstone.

Each action has its own key binding (Options > Keybindings > Apotheca). The key follows the action, so Disenchant on F9 is Disenchant on every character, wherever its button is. Tick what the bar may show and set the order in the options; it has its own position, layout and lock, and can match one of your action bars like the main bar.

Measured in game so far: Cooking, First Aid, Fishing, Enchanting, Tailoring, Leatherworking, Skinning, Disenchant and the Hearthstone. The others use the spell IDs from Vanilla and haven't been tried on Forever yet; please report one that doesn't show or doesn't work.

## Glass Action Bars

With [Glass Action Bars](https://www.curseforge.com/wow/addons/glass-action-bars) installed, Apotheca's buttons (both bars) wear its glass: the same theme, hover and click feedback as your action bars, following its settings. You can also dock the bar beside one of your action bars in Glass Action Bars' Dock settings; it then places the bar and can match that bar's icon size and padding. Apotheca keeps its own rows and orientation unless you also tick "Match the bar's rows and direction" there. Undock it and the bar goes back where you had it.

Without Glass Action Bars (or with its glass switched off), you can still have its glass: tick **Glass buttons** under Button Style in `/apo`. It's the same skin, on both bars, the Mage Scrolls wheel and the Alt-drag box, and it follows Glass UI's tint, hover and click settings if Glass UI is installed. Untick it for Apotheca's usual look, which stays the default.

The Mage Scrolls wheel is glass of its own, whether or not you use Glass Action Bars. With Glass UI installed, it follows Glass UI's tint (Clear, Smoked or Class) and accent, like Glass UI's windows. A Glass UI version that lists Apotheca gives it a card on Glass UI's page, where you can turn that off; the wheel and the glass buttons then keep their own look after a `/reload`.

## Also

- Ready check: out of combat, the buttons of missing buffs glow (buff food, XP food, flask and elixirs, scrolls, weapon oil, a mage's imbue or familiar), when they have an item and the game lets Apotheca read your buffs. They follow your weapon as you oil or imbue it, go out when a fight starts, and come back after it if the ready check is still going.
- A button whose last item you use up turns grey, in combat too as soon as the game shows the bag count, and comes back in colour if you pick one up. In combat the button can't change item, so it offers your next one after the fight.
- Potions, food, drink and healthstones turn grey while the health or mana they restore is full (on by default). An item that restores both, like a rejuvenation potion, keeps its colour. The game colours the icon itself, so this works even though addons can't read your health.
- Global or per-character profiles. You can switch profiles out of combat only: during a fight the switch is refused (the buttons can't change then), so switch again after it.
- Horizontal or vertical layout (a vertical bar fills each column from top to bottom), rows, icon size and padding, or the icon size and padding of one of your action bars (Edit Mode), followed as you change it.
- Visibility: always, in combat only, out of combat only, or hidden.
- Hold **Alt** to drag the bar (unless locked).
- Debug mode: clicks don't consume anything.

**Waste prevention** (not using food or water at full health or mana) and **smart healthstone rank** are greyed out on WoW: Forever. The client doesn't let addons read your current health or mana, even out of combat. They switch back on by themselves if Blizzard ever allows it.

## Slash commands

```text
/apo          open the options
/apo status   explain, per button, why it is or isn't clickable (for the Mage Scrolls wheel: how many scrolls are on it)
/apo debug    toggle debug mode (clicks don't consume items)
/apo utility  show or hide the profession bar
```

## Issues

Report bugs at <https://github.com/Spotnick2/Apotheca/issues>. For something wrong with a button, `/apo status` output helps.
