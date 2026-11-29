# Fallen-Misq: The Song of Eliab

A complete light-fantasy 2.5D action RPG written in Zig, calling Raylib's C API
directly. No external sprites, no audio files: every character, tile, prop,
portrait, texture effect, music track, and sound effect is generated in code at
runtime.

## Story

Eliab is a slave in the house of Master Kael Vane. He begins by drawing water,
chopping wood, and mucking the stable. Old Mara gives him a worn Bible; Overseer
Grim gives him orders. At night he is arrested, escapes the estate, and flees
into the Ashwood, where the hermit Anselm teaches him to fight and to pray.

He clears the north road, Faces Vane in his keep — and believes the fight is
the end. Instead, Vane reveals the truth: he was trying to save Princess Amara
from the house the King intended to marry her into. House Morvane means to use
Amara's blood to wake the Pale Crown. Eliab journeys to Lorn, learns the truth
from Lys, rescues Amara from Morvane Manor, defeats Darius, and descends into
the Sanctum Below to stop Lord Morvane.

The King refuses to let a slave stand beside his daughter as prince. Eliab and
Amara elope north toward the ruins of Misq. A Season II teaser,
**The Crown of Ash**, closes the tale.

God is present through scripture, prayer, providential whispers, and quiet
moments — never as a physical character. Thirty KJV passages can be found on
the road, at shrines, and in the Journal.

## Controls

| Action | Input |
| --- | --- |
| Move | `W` `A` `S` `D` (isometric) |
| Aim | Mouse |
| Sword slash | Hold left mouse button (3-hit combo) |
| Dodge roll | `Space` |
| Pray (faith → heal + resolve) | `Q` |
| Draught (potion) | `E` |
| Interact / advance dialogue | `F` / `Space` / `Enter` / left click |
| Journal | `Tab` |
| Pause | `Esc` |

## Build and run

Requirements: Zig 0.15.2, Raylib 6.0 development libraries, and DejaVu fonts at
`/usr/share/fonts/dejavu/`.

```sh
zig build
./zig-out/bin/fallen-misq
```

Or simply:

```sh
make run
```

## Debug / screenshot flags

```
--autostart          Start a new journey immediately
--zone=<name>        Jump to estate|ashwood|keep|capital|manor|sanctum
--scene=<name>       Jump to any story scene
--boss=<kind>        Wake a dormant boss (vane, darius, morvane)
--auto-advance       Auto-advance dialogue, verses, and upgrades
--smoke              Render N frames and exit
--frames=<n>         Frame count for smoke runs (default 90)
--shot=<path.png>    Save a screenshot, then exit (path relative to cwd)
--no-audio           Skip audio initialization
--help               Usage
```

Example:

```sh
./zig-out/bin/fallen-misq --no-audio --zone=sanctum --frames=120 --shot=shots/sanctum.png
```

## Progress and saves

The game saves into `fallen-misq.save` at campfires, shrines, zone entry, and
scene milestones. Continue from the title menu. Progress includes stage, zone,
checkpoint, level, equipment, unlocked verses, upgrades, and milestones.

## Code layout

| File | Purpose |
| --- | --- |
| `src/main.zig` | Window, render target, letterboxing, virtual mouse, debug CLI |
| `src/core.zig` | Types, enums, constants, math helpers, RNG |
| `src/iso.zig` | Isometric transforms, depth sorting, camera helpers |
| `src/story.zig` | All 22 scenes, dialogue, and 30 full KJV verses |
| `src/audio.zig` | Procedural WAV music and SFX synthesis |
| `src/draw.zig` | Fonts, text layout, panels, glow, vignette, gradients |
| `src/chars.zig` | Code-drawn characters and dialogue portraits |
| `src/props.zig` | Code-drawn world props and box geometry |
| `src/world_util.zig` | Tile/prop helpers, collision, movement |
| `src/zones_a.zig` | Vane's Hold and the Ashwood |
| `src/zones_b.zig` | Keep, capital, manor, sanctum |
| `src/world.zig` | Zone builder dispatch |
| `src/game.zig` | State machine, combat, prayer, AI, particles, save/load, all UI |
