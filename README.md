# Hangar 64

[**Play Stock**](https://imperishableneet.github.io/hangar-64/pages/#stock) · [**Play EasyFlash**](https://imperishableneet.github.io/hangar-64/pages/#easyflash)

**Doom E1M1 on a Commodore 64** · Imperishable_NEET · v0.3

<p align="center"><img src="media/browser-title.png" width="576" alt="Hangar 64 title screen in the browser player, dedicated to the Angry Video Game Nerd"></p>

What can a 6510 and three SID voices do with the first level of Doom? Hangar 64 turns a local copy of `doom.wad` into two playable C64 programs. Both trace the walls in real time. The cartridge spends its extra storage on finer texture detail and more steps between near and distant walls.

| Stock · 64 KB | EasyFlash · banked cartridge |
|:--:|:--:|
| ![Stock gameplay in the starting room](media/stock-v03.png) | ![EasyFlash gameplay by the blue carpet](media/easyflash-v03.png) |
| ![Stock enemy animation](media/stock-v03.gif) | ![EasyFlash enemy animation](media/easyflash-v03.gif) |
| 8 texture columns × 16 wall scales | 16 texture columns × 48 wall scales |

[Build the game](#build-the-game) · [Controls](#controls) · [Prototypes](#prototypes) · [Release](https://github.com/ImperishableNEET/hangar-64/releases/tag/v0.3)

## Enemy animation and performance

Zombies and imps cycle through three walking poses. The attacking enemy winds up and fires while the others keep moving. Doomguy's nine expressions respond to combat, pickups and health.

The renderer keeps the ray's X position in a register, skips repeated cell reads and reuses the view until the camera, turning mode or world changes. It also skips redundant color and HUD writes. A raster timer limits cached updates to one every two video frames.

| Stock, 659 scripted updates | Previous build | v0.3 |
| --- | ---: | ---: |
| Average CPU cycles | 44,149 | 38,368 |
| Slowest update | 94,778 | 80,484 |

The screen, color RAM, map and tracked game state matched on every update. The GIFs show the new sprite animation in VICE.

## Play in your browser

Open the [GitHub Pages player](https://imperishableneet.github.io/hangar-64/pages/) and drop your PC **doom.wad** onto the page or select **Choose WAD**. Press Space when the title appears. Switch between Stock and EasyFlash without reselecting your file. Switching resets the game. Save PRG and Save CRT export the programs for your own C64 or emulator.

The browser reads the file locally. A worker builds the map, graphics, nine HUD expressions and SID score in memory. No WAD or converted game data is sent to a server. The player fetches checksum-pinned VICE and 7-Zip components from jsDelivr. Reloading discards the session. Use a current WebGL browser with OffscreenCanvas. The desktop builder below also creates a self-contained offline player.

Browser texture quantization and font rendering differ from the desktop build. The [template generator](pages/templates.py) assembles engine code with blank game-data slots and takes no WAD. After changing assembly, regenerate the templates with **python pages/templates.py /path/to/KickAss.jar** and check the data offsets in the worker.

## Build the game

Bring your own **original PC Doom or Ultimate Doom IWAD** containing E1M1. The tested IWAD was the 12,408,292-byte Ultimate Doom file. Doom II, Doom 64 and mod packages have different data. The converter is specific to Hangar.

Install Python 3.11, Java and [Kick Assembler 5.25](https://theweb.dk/KickAssembler/). Extract `KickAss.jar` beside `build.py` or pass `--kickass /path/to/KickAss.jar`. From the repository root, run these commands in a Python environment of your choice.

```sh
python -m pip install -r requirements.txt
python build.py "/path/to/doom.wad"
```

- **Stock** — Autostart `build/hangar/stock.prg` in [VICE x64sc](https://vice-emu.sourceforge.io/).
- **EasyFlash** — Attach `build/hangar/hangar.crt` as a cartridge and reset the C64.
- **Browser** — Install [7-Zip](https://www.7-zip.org/) with `7z` or `7zz` on PATH, then run the following command.

```sh
python build.py "/path/to/doom.wad" --web
```

Open `build/hangar/Hangar64.html` in a WebGL-enabled browser. Choose Stock or EasyFlash, click **Play Hangar**, then press Space at the title screen. Switching editions resets the machine. The first web build downloads a checksum-pinned EmulatorJS VICE core from npm. The finished HTML runs offline. The IWAD stays local.

The builder looks for Consolas Bold, DejaVu Sans Mono Bold or Courier New Bold. Pass `--font /path/to/font.ttf` to select another bold monospace font. The screenshots use Consolas Bold. Different fonts can change the title and HUD.

## Controls

| Action | Keyboard | Joystick in port 2 |
|---|---|---|
| Walk forward / backward | W / S | Up / down |
| Turn | A / D | Left / right |
| Strafe | Hold Shift in the browser or CTRL on the C64 while turning | Hold C64 CTRL while steering |
| Shoot, open a door or use the exit | Space | Fire |
| Pause on the overhead map | Hold M | Use keyboard |

Face doors at close range and fire. The map shows north at the top. Purple marks your position, green marks slime, red marks doors and yellow marks the exit. The early shotgun is in the west alcove. Move off your tile to dodge an incoming attack.

<details><summary>Route to the exit</summary>

From the blue carpet, head northeast. Cross the computer room eastward, then turn south and follow the walkway across the slime. Pass through the last two doors. In the final alcove, face west and fire at the switch.

</details>

## How it works

- [The converter](src/build.py) samples E1M1 geometry on a 64-unit grid, repairs passages and doors, and converts patch artwork to VIC-II characters and sprites. The game follows the main route with flat floors, simplified combat and no secret courtyard.
- [The renderer](src/engine.asm) casts 32 columns across the viewport and pairs peripheral columns during turns. The EasyFlash build selects a texture bank as each ray hits a wall.
- [The SID player](src/extras.asm) fits a two-voice arrangement of the full 96-second D_E1M1 sequence into two 1 KB event streams. [Six raster-timed effects](src/effects.asm) share the remaining voice.
- [The route test](src/route.py) feeds controls to the assembled Stock code in py65. Add `--test` to build `stockdemo.prg` and `demo.crt` for hands-off playback in VICE.

Both replays reached the exit in PAL VICE 3.10 with 70 health and 7 of 11 enemies killed. The py65 cycle counts exclude raster waits, interrupt handling, input polling and VIC-II bus contention. Physical hardware remains untested.

## Prototypes

| [Hangar v0.1](prototypes/v01) | [Arc Relay](prototypes/arc) |
|:--:|:--:|
| ![Early Hangar raycaster](media/v01.png) | ![Original Arc Relay test chamber](media/arc.png) |
| First WAD-based PRG, with stationary enemies | Original test maze, with precomputed views on Stock and EasyFlash |

```sh
python build.py "/path/to/doom.wad" --target v01 --test
python build.py --target arc --test
python build.py "/path/to/doom.wad" --target all --test --web
```

Arc Relay needs no WAD. Its standalone [Stock PRG and EasyFlash CRT](https://github.com/ImperishableNEET/hangar-64/releases/tag/v0.2) are available with the release. The builder writes the prototypes under `build/v01/` and `build/arc/`.

## Credits and licensing

An independent fan project by **Imperishable_NEET**, dedicated to the Angry Video Game Nerd. No affiliation with or endorsement by id Software, Bethesda or Cinemassacre.

The [MIT license](LICENSE) covers this project's original code. Doom and its artwork, maps, music and trademarks belong to their respective owners. The screenshots document the running programs and are excluded from the code license. No IWAD, converted Doom binaries or prebuilt Doom player is distributed here. Keep generated files containing game data local.

The engine was written for this project. [id Software's Doom source release](https://github.com/id-Software/DOOM) and the commercial game data are separate. Kick Assembler, fonts, [VICE](https://github.com/libretro/vice-libretro) and [EmulatorJS](https://github.com/EmulatorJS/EmulatorJS) retain their own licenses. The optional web build embeds the emulator core and its license locally.
