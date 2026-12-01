# SC223A sensor configuration for the Steinel XLED CAM 1 SC

The Steinel **XLED CAM 1 SC** uses a SmartSens **SC223A** sensor (I2C address `0x60`, MIPI, 2 lanes). OpenIPC detects it (`fw_printenv sensor` gives `sensor=sc223a`) and ships the driver `/usr/lib/sensors/libsns_sc223a.so` (it exports `stSnsSc223aObj`), but **no configuration file** for it in `/etc/sensors`. Majestic selects the `.ini` whose name contains the sensor name: without one, it stops with `No matches for 'sc223a' in /etc/sensors directory` and there is no image.

## File

| File | Install to |
|---|---|
| `sc223a_i2c_1080p.ini` | `/etc/sensors/sc223a_i2c_1080p.ini` |

The SD card procedure installs it from `autoconfig/etc/sensors/` (see [section 7 of the L620 README](../../README.md#7-steinel-xled-cam-1-sc)). No driver has to be built.

## Origin

The file is the `sc223a_i2c_1080p.ini` of the OpenIPC package `goke-osdrv-gk7205v200` (same loader format as the HiSilicon Hi3516EV200 SDK), with two changes taken from the working SC2235P file of this repository: `Isp_FrameRate=25` and `clock=27MHz`. Content: MIPI input, 10-bit RAW, `lane_id = 0|2`, BGGR, 1920x1080.

Tested on 2026-12-01 on three XLED CAM 1 SC (HI3518EV300, OpenIPC 2.6.11.08): Majestic starts and `http://<camera-ip>/image.jpg` returns a 1080p JPEG.

Not checked: image quality (white balance, exposure) against the Steinel firmware, and the 30 fps mode of the sensor.
