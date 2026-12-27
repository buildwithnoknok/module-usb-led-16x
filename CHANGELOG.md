# Changelog - noknok LEDs 16x module firmware

Newest first. One entry per version bump, written in the same commit as the bump. Format:
`## <version> - <date>` then `- DEV-xx - what changed and why. Breaking: yes/no.`
Convention: Confluence "Development Conventions" (SD space, page 120160257).

## Full image - 2026-12-27

- DEV-380 - `firmware/bin/usb_leds_16x_full.bin` rebuilt in flash layout 4: stage-0 + stage-1 2.1.0 + app 2.3.0 (32768 B, crc32 `2a894b78`).
  A module flashed with it can update its bootloader over USB and is protected against a firmware that hangs at start. The same bytes were flashed and verified on a LEDs 16x on 15 Dec 2026 (DEV-102).
  `tools/mk_full_image.py` knows layout 4, takes a bootloader version only from the bootloader's index (never from source) and
  `--check` now also fails on an image of another layout. README: how a module on bootloader 1.x gets layout 4 (once, not over
  USB). The app and `firmware/index.json` are unchanged. Breaking: no.

## Full image - 2026-12-15

- DEV-102 - `firmware/bin/usb_leds_16x_full.bin` rebuilt with app 2.3.0 (still on USB bootloader 1.1.0, old layout; `firmware/full.json`). Layout-4 full images (stage-0 + stage-1 2.1.0) follow in DEV-380. Note: `mk_full_image.py` labels the V203 bootloader with the version in the bootloader SOURCE (2.1.0 since DEV-102) although it takes the 1.1.0 binary; corrected by hand in `full.json`, the tool fix is part of DEV-380. Breaking: no.

## 2.3.0 - 2026-12-15

- DEV-102 - watchdog-aware app (ADR-017, three strikes for USB modules). New 20-byte app header at app base `+0x200` (`NKA1`, `V203`, layout 4, version, flags bit 0 = watchdog-aware; placed by `app.ld`, which also ASSERTs the 1 KB vector-table alignment and now ends the app region at `0x7E00`, the layout-4 control block). The main loop kicks the IWDG on every pass and clears the attempt cell `0x200027FC` after 5 s of normal running. On USB stage-1 2.1.0 the module is then protected: a version that crashes or hangs early is booted three times and the module waits in its bootloader (PID `0x4E42`) for the brain's rescue instead of needing SWD. On stage-1 2.0.0 / 1.1.0 nothing changes (the IWDG is never started there). Test-only build flag `TEST_HANG_AT_BOOT` (never released) hangs before the first kick, for the bench. Bench 15 Dec 2026 (rig3, stage-1 2.1.0, brain paths only): 30/30 alive after the brain pushed it; the hang build parks after three strikes and the brain rescues it with 2.3.0, also with two power cuts during the count. Breaking: no.

## Full image - 2026-11-19

- DEV-197 - new `firmware/bin/usb_leds_16x_full.bin`: the full flash image (USB bootloader 1.1.0 + usb_leds_16x firmware 2.2.2 + valid-app marker) for a first flash or recovery over SWD, recorded in `firmware/full.json`. Built from released parts by the new `tools/mk_full_image.py`; `--check` fails when the full image no longer matches `firmware/index.json`, which still points at the app-only OTA image. README: how to flash it, and why the app image must never go to `0x08000000`. No firmware change. Breaking: no.

## 2.2.2 - 2026-11-19

- DEV-78 - Fix random LED glitches (one LED off-colour or a whole-ring flash) when frames are re-sent quickly, e.g. a brightness fade: each LED frame now starts from a stopped bit timer with a leading low slot, and interrupts are off for the ~0.9 ms of the frame. Before, ~4-5 % of re-sent frames arrived shifted by one bit. Parser diagnostic counters (0x3E/0x3D) added behind -DDIAG_PARSER, off in the release build. New bench tool `tools/bench/leds16_stream.py` (fast-host 0x03 stream with version checks). Breaking: no.

## Tools - 2026-11-17

- DEV-77 - `tools/bench/heat_run.sh` / `heat_stop.sh` (housing heat logging) taken into git, plus a README for `tools/bench/`. Tools only. Breaking: no.

## 2.2.1 - 2026-10-02

- DEV-28 - Fix USB-C source detection: the CC pins are read through the board's 3.3 k / 1.8 k Rd divider and are now scaled back to the line voltage. Before, a 3 A USB-C source was treated as standard USB (LED budget stuck at 450 mA); now budget 1000 mA, measured 0.63 A / 3.18 W on a 5 V / 3 A charger. The PA3/PB0 LED-rail rule is now a hard check inside the LED driver (reads PB0's output register). Breaking: no.

## Baseline - 2026-10-02

- Changelog starts here. Current: firmware 2.2.0 (FW_VERSION in firmware/src/noknok_leds.c). Earlier release notes: firmware/readme.md. Earlier history: git log and the README.
