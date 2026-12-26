# D3000M internal keyboard brightness hotkeys

This directory is the brightness-hotkeys package of the
[GreatWall-N80F3-Phytium-D3000M](../README.md) repository. It is needed on top
of either display driver: [`../backlight`](../backlight) or
[`../gpu-drivers`](../gpu-drivers).

## Symptom

After the FTD330 display driver is installed, the eDP backlight works
(`/sys/class/backlight/phytium_bl0`), but the laptop's own brightness keys
do nothing.

## Root cause

The internal keyboard is an AT keyboard. Its firmware sends the extended
scancodes `e0 41` and `e0 43` for the two brightness keys. The `atkbd`
driver has no keycode assigned to them, so it only logs:

```
atkbd serio0: Unknown key pressed (translated set 2, code 0xc3 ...)
atkbd serio0: Use 'setkeycodes e043 <keycode>' to make it known.
atkbd serio0: Unknown key pressed (translated set 2, code 0xc1 ...)
atkbd serio0: Use 'setkeycodes e041 <keycode>' to make it known.
```

Because `atkbd` emits no `KEY_BRIGHTNESSDOWN` / `KEY_BRIGHTNESSUP` event,
GNOME's `gsd-power` never receives the key press. The backlight driver is
fine; the missing piece is the scancode-to-keycode mapping.

## Mapping

| Key | Raw scancode (firmware / `setkeycodes`) | atkbd compat scancode (input layer / hwdb) | Linux keycode |
| --- | --- | --- | --- |
| Brightness down | `e043` | `c3` | `KEY_BRIGHTNESSDOWN` = 224 |
| Brightness up | `e041` | `c1` | `KEY_BRIGHTNESSUP` = 225 |

On this board `e041`/`c1` is the brightness-up key and `e043`/`c3` is the
brightness-down key. This direction was verified by testing; it is the
reverse of the initial guess.

There are two different interfaces and they use different scancode encodings:

- udev hwdb / `EVIOCSKEYCODE` uses the **input-layer** scancode. That is the
  compat code `c1` / `c3` that `atkbd` reports to evdev.
- The console tool `setkeycodes` uses the **raw** scancode `e041` / `e043`
  (the form printed by the kernel warning). The `setkeycodes` utility converts
  an `e0xx` argument to the compat form before the ioctl, so both paths end
  up setting the same `c1` / `c3` keymap index.

The hwdb rule is what makes the mapping persistent across reboots. The
installer also runs `setkeycodes e041 225 e043 224` once so the keys work
immediately in the current boot.

## Install

```bash
cd brightness-keys
sudo ./install.sh
```

The installer triggers a boot-style `add` event for the internal AT keyboard
and also forces `/dev/console` when it runs `setkeycodes`, because a graphical
terminal is a pty and the default console probe can select that pty instead
of the real VT. If the current session still does not pick up the mapping,
reboot once: udev applies the hwdb rule at boot, before the desktop starts.

## Verify

```bash
systemd-hwdb query "evdev:atkbd:$(cat /sys/class/dmi/id/modalias)"
```

It should print:

```
KEYBOARD_KEY_c1=brightnessup
KEYBOARD_KEY_c3=brightnessdown
```

Then press the laptop's Fn+brightness keys. The brightness should change and
`dmesg` should no longer contain the `Unknown key pressed ... code 0xc1/0xc3`
messages for those keys.

You can also check that the mapping reached the AT keyboard: the `B: KEY=`
line for `AT Translated Set 2 keyboard` in `/proc/bus/input/devices` should
now advertise keycodes 224 and 225.

If the brightness direction is reversed, edit
`/etc/udev/hwdb.d/70-phytium-d3000m-brightness.hwdb` and swap
`brightnessdown` / `brightnessup`, then rerun `sudo ./install.sh`.

## Uninstall

```bash
sudo ./uninstall.sh
```

Reboot to clear the immediate `setkeycodes` mapping applied during the
current boot.

## Scope

This rule matches the internal AT keyboard (`AT Translated Set 2 keyboard`)
of this Great Wall D3000M (`GreatWall` / `GW-XXXXXX-XXX` DMI data).

The external YICHIP wireless keyboard already advertises standard
`KEY_BRIGHTNESSUP` / `KEY_BRIGHTNESSDOWN` capabilities, so it is a separate
input device and is not remapped here. If the external keyboard's brightness
keys also do nothing, check the desktop/key handling for that device
separately.

The hwdb rule needs a working display driver (`../backlight` or
`../gpu-drivers`) so that `/sys/class/backlight/phytium_bl0` exists.
