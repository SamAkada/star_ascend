# STAR ASCEND

Famicom / NES vertical scrolling shooter built with CC65 (C + 6502 assembly).

```
   STAR ASCEND
   PRESS START

   STAR ASCEND  2026
```

## Overview

A single-stage vertical scrolling STG featuring:

- Sprite 0 hit raster split (fixed status bar + scrolling game field)
- Enemy spawn table with 4 movement patterns (straight, sine, swoop L/R)
- 3 enemy types: Scout, Fighter, Bomber
- Skull battlecruiser boss with dedicated tile art
- Power-up system (3 levels: single / wide / fast shot)
- Bomb with screen flash effect
- Minimal SFX (Sq2 + Noise channels)

## Requirements

- [CC65](https://cc65.github.io/) - 6502 C compiler toolchain
- [Mesen](https://www.mesen.ca/) - NES emulator (for running)

### Install (macOS)

```bash
brew install cc65
```

## Build

```bash
make          # Build star_ascend.nes (40,976 bytes)
make run      # Build and open in Mesen
make clean    # Remove build artifacts
```

## File Structure

```
star_ascend.c    Game logic (C, ~1,270 lines)
crt0.s           Startup, NMI/IRQ handlers, controller read (6502 asm)
chr_data.s       CHR-ROM tile data (BG + Sprite pattern tables)
nes.cfg          Linker configuration
Makefile         Build rules
```

## ROM Specs

| Item | Value |
|------|-------|
| Mapper | NROM (0) |
| PRG-ROM | 32 KB |
| CHR-ROM | 8 KB |
| Mirroring | Horizontal (vertical scroll) |
| ROM size | 40,976 bytes |

## Controls

| Button | Action |
|--------|--------|
| D-Pad | Move player |
| A | Shoot |
| B | Bomb |
| Start | Start / Pause |

## Architecture

```
Main Loop                    NMI Handler (VBlank)
 wait_nmi() -----.           .---- OAM DMA
 game logic      |   NMI     |     palette reload (if dirty)
 build_oam()     '----->-----'     score display (if dirty)
 prepare_score()                   lives display (if dirty)
                                   set scroll (0,0) for status bar
                             .---- sprite 0 hit wait (in wait_nmi)
                             |     set game scroll Y
                             '---- resume main loop
```

## License

MIT

## Credits

Developed with [Claude Code](https://claude.ai/claude-code) (Vibe Coding)
