# Opcow's Action Trail

The abilities, potions and trinkets you use as a trail of icons: the newest at an anchor you place,
the older ones sliding along and fading after a few seconds. Each new one pushes the older ones
along. A full row wraps into the next one, and past the last row the oldest goes away.

## Layout

- **Grow:** the way a row runs from the anchor: left, right, up or down.
- **Next row:** where the next row goes, across the grow direction. Growing left with the next row
  down, 8 per row and 2 rows: the 9th ability moves the oldest icon to the start of the second row,
  under the anchor, and after the 17th the oldest goes away.
- **Per row and rows** (per column and columns when growing up or down; 8 and 1 by default),
  **icon size** and **spacing**.

Icons slide to their new spot, and the newest fades in.

## Fading and clearing

- **Fade out after** (10 seconds by default, 0 for never): an icon fades out that long after you
  used the ability, but keeps its spot in the list until it's pushed off the end.
- **Clear the icons when a fight starts** (off by default): the icons from before the fight fade
  out. Abilities used in the last 1.5 seconds stay, so the one you pulled with still shows.

## What shows

- **Only abilities from your spellbook** (on by default): leaves out items you use, the recipes you
  craft and the hidden spells the game casts, as at login. Profession spells in your spellbook
  (opening Tailoring, Herb Gathering ...) still show.
  - **But show the potions you drink** and **your trinkets' uses** (both on by default), with the
    item's icon.
  - **Always show:** spell or item names that show even though they aren't in your spellbook, ex:
    Healthstone, Hearthstone, Linen Bandage.
- **Leave out Auto Attack, Auto Shot and Shoot** (on by default).
- **Ignored spells:** never shown. Ignoring wins over Always show.

## Moving it and ignoring spells

Shift-click the minimap button or the addon compartment entry to unlock. Unlocked, every spot is
drawn and numbered, the anchor in gold: drag to move them all. Icons that faded out show again,
dimmed. Right-click an icon to ignore its spell. Shift-click again to lock.

## Commands

- `/oat`: the options window
- `/oat lock`, `/oat unlock`
- `/oat test`: made-up casts, to see the slide and the wrap
- `/oat clear`
- `/oat reset`: moves the anchor back to the middle of the screen
- `/oat ignore <spell>`, `/oat unignore <spell>`, `/oat ignored`
- `/oat always <spell or item>`, `/oat unalways <spell or item>`

Settings are saved per character.
