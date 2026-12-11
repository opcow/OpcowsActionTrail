# Opcow's Action Trail

**An action trail for WoW: Forever.** The abilities, potions and trinkets you use show as a trail of icons: the newest at an anchor you place, the older ones sliding along and fading after a few seconds.

## The trail

- **Newest at the anchor.** Each ability you use pushes the older icons along, and they slide to their new spots.
- **Rows that wrap.** A full row wraps into the next one. Past the last row, the oldest icon goes away.
- **Your layout.** Pick the way a row runs from the anchor (left, right, up or down), where the next row goes, how many icons per row, how many rows, the icon size and the spacing.
- **Fades out.** An icon fades 10 seconds after you used it, or whenever you like, or never. It keeps its spot until newer ones push it off the end.
- **Fresh for each fight** (off by default). When a fight starts, the icons from before it fade out. The one you pulled with stays.

## Only what you did

- **Abilities from your spellbook** (on by default). The hidden spells the game casts, such as at login, and the recipes you craft stay out. Profession spells in your spellbook, like Herb Gathering, still show.
- **Potions and trinkets** still show, with the item's icon.
- **Always show** any spell or item you name, ex: Healthstone, Hearthstone or Linen Bandage.
- **Auto Attack, Auto Shot and Shoot** are left out (on by default).
- **Ignore** a spell by right-clicking its icon while unlocked, or by name. Ignoring wins over Always show.

## Placing it

Open the options with `/oat`, the minimap button or the addon compartment.

**Shift-click** the minimap button or the addon compartment entry to unlock. Unlocked, every spot is drawn and numbered, the anchor in gold: drag them to move the trail. Icons that faded out show again, dimmed, so you can right-click the ones you don't want. Shift-click again to lock.

## Commands

- `/oat` opens the options.
- `/oat lock`, `/oat unlock` lock or unlock the trail.
- `/oat test` plays made-up casts, to see the slide and the wrap.
- `/oat clear` empties the trail.
- `/oat reset` moves the anchor back to the middle of the screen.
- `/oat ignore <spell>`, `/oat unignore <spell>`, `/oat ignored` manage the ignore list.
- `/oat always <spell or item>`, `/oat unalways <spell or item>` manage the Always show list.

Settings are saved per character.
