#!/bin/sh
#
# READ-ONLY inventory of an unknown Steinel / Xiongmai camera (XLED CAM 1 SC...).
# Executed by /etc/init.d/rcS at boot, or by /etc/mdev/automount.sh when the card
# is inserted after boot. Writes ONLY to the SD card: it changes nothing in the
# camera (no u-boot variable, no network daemon, no telnet, no upgrade).
#
# Results on the SD card:
#   inventory/*.txt          system information (secrets masked, see mask())
#   firmwaredump-<mac>.bin   full flash dump (ipctool backup), once
#   DONE                     present when the script reached the end
#
# The folder inventory/ and the dump hold identifiers of the camera: keep them private.

SD=$(cd "$(dirname "$0")" && pwd)
LOCK=/var/tmp/xm_inventory.lock
[ -e $LOCK ] && exit 0
touch $LOCK

OUT=$SD/inventory
mkdir -p $OUT
LOG=$OUT/run.log
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> $LOG; }
log "start, sd=$SD, called as $0"

# hide lines that look like a secret (Wi-Fi key, password, unlock code, token...)
mask() { sed -E 's/((pass|pwd|psk|key|code|token|secret|auth)[A-Za-z_]*"?[=: ]+).*/\1<masked>/I'; }

# --- 1. system ---
log "system"
{
	echo "== date";        date
	echo "== uname";       uname -a
	echo "== version";     cat /proc/version
	echo "== cmdline";     cat /proc/cmdline
	echo "== mtd";         cat /proc/mtd
	echo "== mount";       mount
	echo "== df";          df
	echo "== meminfo";     head -8 /proc/meminfo
	echo "== cpuinfo";     cat /proc/cpuinfo
	echo "== ps";          ps
	echo "== lsmod";       lsmod
	echo "== busybox";     busybox 2>&1 | head -3
	echo "== uptime";      uptime
} 2>&1 | mask > $OUT/system.txt

# --- 2. hardware ---
log "hardware"
{
	echo "== interrupts";  cat /proc/interrupts
	echo "== iomem";       cat /proc/iomem
	echo "== devices";     cat /proc/devices
	echo "== misc";        cat /proc/misc
	echo "== tty drivers"; cat /proc/tty/driver/* 2>&1 | head -40
	echo "== ls /dev";     ls -l /dev
	echo "== ls /sys/class"; ls /sys/class
	echo "== gpio";        ls /sys/class/gpio 2>&1
	echo "== usb devices"
	for d in /sys/bus/usb/devices/*; do
		[ -f $d/idVendor ] && echo "$d vid=$(cat $d/idVendor) pid=$(cat $d/idProduct) $(cat $d/product 2>/dev/null) $(cat $d/manufacturer 2>/dev/null)"
	done
	echo "== sdio / mmc";  ls /sys/bus/sdio/devices /sys/bus/mmc/devices 2>&1
	echo "== net";         ifconfig -a 2>&1 | grep -E "^[a-z]|HWaddr"
	echo "== umap";        ls /proc/umap 2>&1; cat /proc/umap/sys 2>&1 | head -30
} 2>&1 > $OUT/hardware.txt

# --- 3. dmesg ---
dmesg > $OUT/dmesg.txt 2>&1

# --- 4. firmware: files, scripts, versions (names only for the config folders) ---
log "firmware"
{
	for f in /mnt/custom/FirmwareInfo /mnt/mtd/Log/ProductTrail /etc/os-release /etc/version /etc/issue; do
		[ -f $f ] && { echo "== $f"; cat $f; }
	done
	echo "== u-boot env (XmEnv)"; XmEnv -r 2>&1 | head -80
	echo "== fw_printenv";        fw_printenv 2>&1 | head -80
	echo "== ls /";               ls -la /
	echo "== ls mnt";             ls -laR /mnt 2>&1 | head -200
	echo "== modules and sensor libraries"
	find / \( -path /proc -o -path /sys -o -path /dev \) -prune -o \
		\( -name '*.ko' -o -name 'libsns*' -o -name 'libsensor*' -o -name '*.ini' \) -print 2>/dev/null
	echo "== binaries"; ls -l /usr/bin /usr/sbin /bin /sbin /mnt/custom 2>&1 | head -300
} 2>&1 | mask > $OUT/firmware.txt

cp /etc/init.d/rcS $OUT/rcS.txt 2>/dev/null
cp /etc/mdev/automount.sh $OUT/automount.sh.txt 2>/dev/null
cp /etc/mdev.conf $OUT/mdev.conf.txt 2>/dev/null
ls -l /etc/init.d > $OUT/init.d.txt 2>&1

# --- 5. ipctool: SoC, sensor, flash, Wi-Fi chip, registers ---
if [ -x $SD/ipctool ] || chmod +x $SD/ipctool 2>/dev/null; then
	$SD/ipctool > $OUT/ipctool.txt 2>&1
	$SD/ipctool reginfo > $OUT/ipctool-reginfo.txt 2>&1
	log "ipctool info done"
else
	log "ipctool missing or not executable"
fi

# --- 6. full flash backup, once. Read only. ---
MAC=$(ifconfig -a 2>/dev/null | sed -n 's/.*HWaddr \([0-9A-Fa-f:]*\).*/\1/p' | grep -v '^00:00:00' | head -1 | tr -d ':' | tr 'A-F' 'a-f')
[ -z "$MAC" ] && MAC=$(sed -n 's/.*mac: "\(.*\)"/\1/p' $OUT/ipctool.txt | tr -d ':')
[ -z "$MAC" ] && MAC=unknown
DUMP=$SD/firmwaredump-$MAC.bin
if [ -x $SD/ipctool ] && [ ! -s $DUMP ]; then
	log "backup to $DUMP"
	$SD/ipctool backup $DUMP > $OUT/ipctool-backup.txt 2>&1
	ls -l $DUMP >> $LOG 2>&1
	log "backup done"
else
	log "backup skipped (exists or no ipctool)"
fi

sync
date > $SD/DONE
sync
log "end"
