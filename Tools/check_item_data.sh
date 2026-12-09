#!/usr/bin/env bash
# check_item_data.sh - ApothecaItems.lua is generated: it must match what the
# generator makes from the committed scan, or someone hand-edited it. Run by
# package-check's `check` job from the checked-out tree (#137), so a release
# retried later from main checks a tag against that tag's own scan and
# expectations, not main's. A new scan changes the TSV below, in the same
# commit as the regenerated ApothecaItems.lua.
#
# Items deliberately left out must be in the skipped report, not lost:
# Whipper Root Tuber and Full Moonshine (own cooldown), Restorative Bread
# (percentage), Scooby Snack (no Use text), Mana Ruby (off the potion
# buttons), Specklefin Feast (a feast), the Runecarving Test poison,
# Consecrated Sharpening Stone (undead only), Scroll of the Blade (a mage
# scroll for one quest object) and Scroll of Arcane Angling (no Use spell in
# the scan), and Elixir of Endless Intellect (a percentage, never a flat
# stat: 70959).
# And items the bar must offer are present: potions, healthstones, a ration,
# Holy Water, Dense Runecloth, Forest Mushroom Cap, and Mana Ruby and Mana
# Agate (Armor > Miscellaneous, #123) on their own mana gem button, Beer
# Basted Boar Ribs and Longjaw Mud Snapper (XP food; Longjaw's text embeds
# two spells', #123), Instant Poison, the stones (sharpening, weight,
# Elemental), and the mage scrolls on the wheel (#94): Imbue Chillknife,
# Minor Evocation, Familiar: Cat, Cryoblast.
set -euo pipefail
cd "$(dirname "$0")/.."

python3 Tools/build_item_tables.py docs/forever-consumables-71309.tsv \
  --expect-skipped 11951 1072 282018 8243 8008 5514 238641 202316 23122 217496 213549 289082 \
  --expect-present 13446 13444 9421 19013 19060 227813 232433 4604 8008 5514 4592 2888 6947 7964 12643 18262 255663 275067 213564 277493 217495 > /dev/null
git diff --exit-code --ignore-cr-at-eol ApothecaItems.lua
