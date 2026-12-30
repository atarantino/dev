# Kinesis Advantage2 — kinT (kint2pp) QMK keymap

Keymap `tiny` for `kinesis/kint2pp` (stapelberg kinT controller, Teensy++ 2.0 / AT90USB1286, HalfKay bootloader).

Two base layers, one for Windows and one for macOS, so the same hand movements do the same things on both.

## Files

- `keymap.c` — source of truth. Drop into `qmk_firmware/keyboards/kinesis/keymaps/tiny/`.
- `tiny.json` — importable at <https://config.qmk.fm> to view the layers visually. Treat it as a viewer: it can't represent the LED code or the saved Windows/Mac choice, so the Keypad key is shown as `DF(1)` / `DF(0)`, which would reset to Windows on every power-up.

## Switching

The **Keypad** key switches between Windows and macOS. The choice is saved in EEPROM, so the keyboard remembers it when unplugged.

## Layers

The macOS layer only defines the keys that differ. Everything else falls through to the Windows layer.

| Key | Windows | macOS |
|---|---|---|
| Space (hold) | Ctrl | Cmd |
| Caps Lock (tap / hold) | Caps Lock / Ctrl | Esc / Cmd |
| Left thumb, outer | Alt | Option |
| Left thumb, inner | Meh (one-shot) | Hyper |
| Right thumb, inner | Ctrl | Ctrl |
| Right thumb, outer (above Enter) | Win | Hyper |
| Home / End | Home / End | Cmd+Left / Cmd+Right (line start / end) |
| Print Screen | Print Screen | Cmd+Shift+4 (region screenshot) |

On both layers, holding `'` is Right Alt and holding Page Down is Meh (Ctrl+Alt+Shift).

Hyper here is Ctrl+Option+Cmd **without Shift**, so Hyper+Shift shortcuts stay available. For example, [`hammerspoon/init.lua`](../hammerspoon/init.lua) uses Hyper+number to open or focus an app and Hyper+Shift+number to open a new window, like Win+number and Win+Shift+number on Windows.

## LED indicators

| LED | Meaning |
|---|---|
| Caps Lock | Caps lock is on |
| Num Lock | Windows layer |
| Keypad | macOS layer |
| Scroll Lock | Unused, always off |

The LEDs are only set once the computer is talking to the keyboard. Driving them during early boot sent the controller back into the bootloader.

## Build (Docker, no local toolchain)

```sh
docker run --rm -v "<qmk_firmware>:/qmk_firmware" -w /qmk_firmware qmkfm/qmk_cli make kinesis/kint2pp:tiny
```

## Flash

Open QMK Toolbox, load the built hex, set MCU to **AT90USB1286**, enable Auto-Flash, then press the **Progrm** key (mapped to `QK_BOOT`) on the keyboard.
