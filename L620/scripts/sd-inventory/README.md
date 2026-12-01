# Read-only inventory of an unknown Steinel / Xiongmai camera

`xm_autorun.sh` collects information on a camera running the original Steinel firmware, **without changing anything in the camera**: no U-Boot variable is written, no network daemon or telnet is started, nothing is installed. It writes only to the SD card, and is the first thing to run on a model nobody has opened yet.

## Use

1. Format the card as FAT32 **on the whole card, without partition table** (see [section 1.1 of the L620 README](../../README.md#11-format-the-card-fat32-on-the-whole-card-without-partition-table)): the Steinel `rcS` mounts the whole device, and reformats the card when it does not find `xm_autorun.sh`.
2. Copy `xm_autorun.sh` and `ipctool` to the card. The `ipctool` binary is not in this repository: download the current one from the [ipctool releases](https://github.com/OpenIPC/ipctool/releases/tag/latest).
3. Insert the card in the switched-off camera, switch it on, wait 5 minutes (the backup of the flash is the long part). The file `DONE` appears when the script is finished.

## Result on the card

| File | Content |
|---|---|
| `inventory/system.txt` | kernel, command line, partitions, memory, processes, modules |
| `inventory/hardware.txt` | interrupts, memory map, USB and SDIO devices (Wi-Fi chip), serial ports, GPIO, network interfaces |
| `inventory/firmware.txt` | `FirmwareInfo`, U-Boot environment, file lists, kernel modules and sensor libraries |
| `inventory/ipctool*.txt` | SoC, board, sensor, flash and partitions (`ipctool`), pin mux (`reginfo`) |
| `inventory/dmesg.txt`, `rcS.txt`, ... | kernel log and the boot scripts of the firmware |
| `firmwaredump-<mac>.bin` | full backup of the flash (`ipctool backup`), once |

Lines that look like a secret (password, key, code, token) are masked, but the folder still holds identifiers of the camera and the backup holds its whole configuration: **do not publish it.**

Used on 2026-12-01 on a Steinel XLED CAM 1 SC: Hi3518EV300, Xiongmai `50H20L`, SmartSens SC223A sensor, RTL8188FU Wi-Fi, 16 MB NOR flash (see [section 7 of the L620 README](../../README.md#7-steinel-xled-cam-1-sc)).

The backup is named `firmwaredump-unknown.bin` on cameras whose `ifconfig` output the script cannot parse: the MAC address is in `inventory/ipctool.txt`.
