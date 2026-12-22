#!/bin/bash
# Fixes for the MacBookPro14,3 (15-inch, 2017, Touch Bar) on Ubuntu 26.04.
# Every command is one step: run it, check the result, go on to the next.
# Everything is built from this folder. Only Ubuntu packages (apt) and, for the
# T1 step, Apple's own firmware are downloaded.
set -euo pipefail

HERE=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
V=$HERE/vendor; S=$HERE/sources; F=$HERE/files
LOGS=/var/log/macbookpro14-3-ubuntu
ESP=${ESP:-/boot/efi}
T1DIR=$ESP/EFI/APPLE/EMBEDDEDOS
EXT=t1bridge-osd@t1bridge-ubuntu
R_IOMMU=/etc/udev/rules.d/70-bcm43602-iommu-identity.rules
R_USBMUX=/etc/udev/rules.d/39-usbmuxd.rules
R_USBMUX_STOCK=/usr/lib/udev/rules.d/39-usbmuxd.rules
NVRAM=/lib/firmware/brcm/brcmfmac43602-pcie.txt
SOCW=/etc/modprobe.d/t1-no-socw.conf
LID=/etc/systemd/logind.conf.d/50-t1-no-sleep.conf
KEYS_EXT=mac-keys@macbookpro14-3-ubuntu
KEYS_CONF=/etc/keyd/mac-keys.conf
SLEEP_TARGETS="sleep.target suspend.target hibernate.target hybrid-sleep.target suspend-then-hibernate.target"
YES=0 FORCE=0 MAC='' NO_NVRAM=0 FROM=''

usage() { cat <<'EOF'
usage: sudo ./install.sh COMMAND [options]

  check         look at this Mac and say what to do next (changes nothing)
  wifi          fix Wi-Fi (Broadcom BCM43602)          then: reboot
                  --mac aa:bb:cc:dd:ee:ff   use this address instead of the detected one
                  --no-nvram                only the required part of the fix
  speakers      install the speaker driver             then: reboot
  t1-firmware   rebuild the T1 chip's firmware (only if `check` says it is missing;
                writes to the T1 and cannot be undone)
                  --from STEP               resume a failed run at STEP
  t1-backup     save a private copy of the T1 startup files in your home folder
  touchbar      Touch Bar, camera and Touch ID drivers then: full shutdown
                (turns sleep off)
  fingerprint   load the sensor's data, then turn Touch ID on for sudo and pop-ups
                once a finger is enrolled
  mac-keys      optional: Mac keyboard shortcuts everywhere, also in terminals
                                                       then: restart
  mac-keys-test check the shortcut rules on a fake keyboard
  undo PART     PART is wifi, speakers, touchbar, fingerprint or mac-keys

  --yes         do not ask for confirmation
  --force       continue on an untested Mac model
EOF
}
die() { echo "error: $*" >&2; exit 1; }
say() { echo; echo "== $*"; }
ok()  { printf '  %-13s %s\n' "$1" "$2"; }
need_root() { [ "$(id -u)" -eq 0 ] || die "run with sudo"; }
need_user() {
	need_root
	U=${SUDO_USER:-}
	[ -n "$U" ] && [ "$U" != root ] || die "run with sudo from your own account, not from a root shell"
	UID_=$(id -u "$U"); UHOME=$(getent passwd "$U" | cut -d: -f6)
	[ "$(stat -c %u "$HERE")" = "$UID_" ] || die "$HERE must belong to $U (clone it without sudo)"
}
as_user() { sudo -u "$U" -H "$@"; }
in_session() {
	as_user env XDG_RUNTIME_DIR="/run/user/$UID_" \
		DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$UID_/bus" "$@"
}
confirm() { # confirm WORD TEXT
	[ "$YES" = 1 ] && return 0
	echo; echo "$2"; local a=''
	read -r -p "Type $1 to continue: " a || :
	[ "$a" = "$1" ] || die "stopped; nothing more was changed"
}
model() { cat /sys/class/dmi/id/product_name; }
need_model() {
	case "$(model)" in
	MacBookPro14,3) ;;
	*) [ "$FORCE" = 1 ] || die "this is a $(model); only MacBookPro14,3 was tested. Read docs/HOW-IT-WORKS.md before using --force" ;;
	esac
}
logged() { # logged NAME CMD...: output to a log, last lines on failure
	local log=$LOGS/$1.log; shift
	mkdir -p "$LOGS"; chmod 700 "$LOGS"
	"$@" > "$log" 2>&1 || { tail -n 25 "$log" >&2; die "failed; full log: $log"; }
}
apt_checked() { # refuse anything that removes packages or changes the kernel
	local plan
	plan=$(apt-get -s "$@" 2>&1) || { echo "$plan" | tail -5 >&2; die "apt cannot do this; try: sudo apt update"; }
	if grep -qE '^Remv|^Inst linux-(image|modules|firmware|generic)' <<<"$plan"; then
		grep -E '^Remv|^Inst linux-' <<<"$plan" >&2
		die "apt would remove packages or change the kernel. Run 'sudo apt upgrade', reboot and try again"
	fi
	DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=l logged apt apt-get -y -q "$@"
}
put() { # put SRC DEST
	if cmp -s "$1" "$2"; then echo "  unchanged: $2"; else install -D -m 0644 "$1" "$2"; echo "  installed: $2"; fi
}
t1_mode() { # 1281 (recovery), 8600 (running) or none
	local d v
	for d in /sys/bus/usb/devices/*; do
		[ "$(cat "$d/idVendor" 2>/dev/null)" = 05ac ] || continue
		v=$(cat "$d/idProduct"); case "$v" in 1281|8600) echo "$v"; return ;; esac
	done
	echo none
}
t1_config() {
	local d
	for d in /sys/bus/usb/devices/*; do
		[ "$(cat "$d/idVendor" 2>/dev/null):$(cat "$d/idProduct" 2>/dev/null)" = 05ac:8600 ] &&
			{ cat "$d/bConfigurationValue"; return; }
	done
	return 0
}
t1_files() { [ -s "$T1DIR/combined.memboot" ] && [ -s "$T1DIR/FDRData" ] && [ -s "$T1DIR/version.plist" ]; }
wifi_dev() { local d; for d in /sys/bus/pci/devices/*; do
	[ "$(cat "$d/vendor"):$(cat "$d/device")" = 0x14e4:0x43ba ] && { echo "$d"; return; }; done; return 0; }
on_ac() { local p; for p in /sys/class/power_supply/*; do
	[ "$(cat "$p/type")" = Mains ] && [ "$(cat "$p/online")" = 1 ] && return 0; done; return 1; }

wifi_mac() { # the card's own address, from its PCI serial number
	python3 -I - "$1/config" <<'EOF'
import sys
d = open(sys.argv[1], "rb").read()
o = 0x100
while o and o + 12 <= len(d):
    h = int.from_bytes(d[o:o + 4], "little")
    if h & 0xffff == 3:
        s = d[o + 4:o + 12]
        if s[3:5] == b"\xff\xff":
            print(":".join(f"{s[i]:02x}" for i in (1, 0, 5, 2, 7, 6)))
        break
    o = h >> 20
EOF
}

do_check() {
	local w next='' m c
	echo "Mac model:  $(model)$([ "$(model)" = MacBookPro14,3 ] || echo '  (not tested)')"
	echo "Ubuntu:     $(. /etc/os-release; echo "$VERSION_ID"), kernel $(uname -r)"; echo
	w=$(wifi_dev)
	if [ -z "$w" ]; then ok Wi-Fi "no BCM43602 card found"
	elif [ "$(cat "$w/iommu_group/type" 2>/dev/null)" = identity ]; then ok Wi-Fi "fix active"
	elif [ -e "$R_IOMMU" ]; then ok Wi-Fi "fix installed, reboot needed"; next=${next:-reboot}
	else ok Wi-Fi "not fixed"; next=${next:-"sudo ./install.sh wifi"}; fi
	if modinfo -n snd_hda_codec_cs8409 2>/dev/null | grep -q updates/dkms; then ok Speakers "driver installed"
	else ok Speakers "not fixed"; next=${next:-"sudo ./install.sh speakers"}; fi
	m=$(t1_mode); c=$(t1_config)
	case "$m" in
	1281) if [ "$(id -u)" -eq 0 ] && t1_files; then
			ok "T1 chip" "in recovery mode although its files exist: see docs/TROUBLESHOOTING.md"
			next=${next:-"read docs/TROUBLESHOOTING.md"}
		else ok "T1 chip" "in recovery mode, its firmware is missing"
			next=${next:-"sudo ./install.sh t1-firmware"}; fi ;;
	8600) ok "T1 chip" "running" ;;
	*) ok "T1 chip" "not found: shut down fully, wait 20 seconds, turn on"; next=${next:-"full shutdown"} ;;
	esac
	if ! dpkg-query -W -f='${db:Status-Status}' t1bridge-ubuntu 2>/dev/null | grep -qx installed; then
		ok "Touch Bar" "driver not installed"; next=${next:-"sudo ./install.sh touchbar"}
	elif [ "$c" = 2 ]; then ok "Touch Bar" "driver running (T1 mode 2)"
	else ok "Touch Bar" "driver installed but T1 mode is '${c:-off}': shut down fully, then see docs/TROUBLESHOOTING.md"
		next=${next:-"full shutdown"}; fi
	if grep -qs '# t1bridge-ubuntu' /etc/pam.d/sudo; then ok "Touch ID" "on for sudo and pop-ups"
	else ok "Touch ID" "not on"; next=${next:-"sudo ./install.sh fingerprint"}; fi
	if [ -e "$KEYS_CONF" ]; then
		if systemctl is-active -q keyd mac-keys-focus; then ok "Mac keys" "on"
		else ok "Mac keys" "installed, restart needed"; next=${next:-restart}; fi
	else ok "Mac keys" "off (optional: sudo ./install.sh mac-keys)"; fi
	echo; echo "Next: ${next:-nothing, everything is in place}"
}

do_wifi() {
	need_root; need_model
	local w tmp; w=$(wifi_dev); [ -n "$w" ] || die "no BCM43602 (14e4:43ba) Wi-Fi card found"
	say "Memory-protection exemption for the Wi-Fi card (required)"
	put "$F/wifi/70-bcm43602-iommu-identity.rules" "$R_IOMMU"
	udevadm control --reload
	if [ "$NO_NVRAM" = 0 ]; then
		say "Board settings file (stronger signal, 5 GHz)"
		[ -n "$MAC" ] || MAC=$(wifi_mac "$w")
		MAC=${MAC,,}
		[[ $MAC =~ ^([0-9a-f]{2}:){5}[0-9a-f]{2}$ ]] || die "could not read the Wi-Fi address; give it with --mac, or use --no-nvram"
		(( (0x${MAC%%:*} & 1) == 0 )) || die "$MAC is a multicast address, not a card address"
		tmp=$(mktemp); sed "s/@MAC@/$MAC/" "$F/wifi/brcmfmac43602-pcie.txt.in" > "$tmp"
		if [ -e "$NVRAM" ] && ! diff -q <(grep -v ^macaddr= "$NVRAM") <(grep -v ^macaddr= "$tmp") >/dev/null; then
			echo "  $NVRAM already exists and is different (maybe from Ubuntu): left alone"
		elif [ -e "$NVRAM" ] && ! cmp -s "$tmp" "$NVRAM"; then
			confirm yes "The installed file uses another Wi-Fi address. Replace it with $MAC?"
			put "$tmp" "$NVRAM"
		else
			[ -e "$NVRAM" ] || confirm yes "Detected Wi-Fi address: $MAC (the order of the last two pairs is a best guess). Use it?"
			put "$tmp" "$NVRAM"
		fi
		rm -f "$tmp"
	fi
	say "Done. Reboot, then connect to Wi-Fi normally and run: ./install.sh check"
}

do_speakers() {
	need_root; need_model
	local d=/usr/local/src/snd_hda_macbookpro kv; kv=$(uname -r)
	say "Installing build tools"
	apt_checked install --no-install-recommends gcc make patch bzip2 dkms "linux-headers-$kv" "linux-source-${kv%%-*}"
	if dkms status -m snd_hda_macbookpro -k "$kv" | grep -q installed; then
		say "The speaker driver is already installed for $kv"; return
	fi
	say "Building the driver for $kv"
	[ -e "$d" ] || { mkdir -p "$d"; cp -r "$V/snd_hda_macbookpro/." "$d/"; chown -R root: "$d"; }
	cd "$d"; logged speakers bash ./install.cirrus.driver.sh -i; cd "$HERE"
	modinfo -n snd_hda_codec_cs8409 | grep -q updates/dkms || die "the new driver is not the one in use; see $LOGS/speakers.log"
	say "Done. Set the volume to about 20%, reboot, and test the sound"
}

build_t1_revive() {
	local t=$V/t1-revive a c
	[ -x "$t/prefix/bin/idevicerestore" ] && return 0
	as_user mkdir -p "$t/vendor/src"
	for a in "$S"/libimobiledevice/*.tar.xz; do
		c=$(basename "$a" .tar.xz); c=${c%-*}
		[ -d "$t/vendor/src/$c" ] || as_user tar xJf "$a" -C "$t/vendor/src"
	done
	logged t1-revive-build as_user bash -c 'cd "$1" && ./build.sh --offline' _ "$t"
}

do_t1_firmware() {
	need_user; need_model
	local t=$V/t1-revive before rc=0; local -a from=()
	[ -z "$FROM" ] || from=(--from "$FROM")
	mountpoint -q "$ESP" || die "the EFI partition is not mounted at $ESP"
	case "$(t1_mode)" in
	8600) [ -n "$FROM" ] || { t1_files && { say "The T1 is running and its files are in place: nothing to do"; return; }
		die "the T1 is running but its files are not in $T1DIR. Do not rebuild; see docs/TROUBLESHOOTING.md"; } ;;
	1281) [ -n "$FROM" ] || ! t1_files || die "the T1's files exist already. Try a full shutdown first; see docs/TROUBLESHOOTING.md" ;;
	*) [ -n "$FROM" ] || die "T1 not found on USB. Shut down fully, wait 20 seconds, turn on, try again" ;;
	esac
	say "Installing build tools"
	apt_checked install --no-install-recommends git autoconf automake libtool pkg-config gcc g++ make patch \
		libzip-dev libusb-1.0-0-dev libssl-dev libcurl4-openssl-dev zlib1g-dev libreadline-dev \
		acpi-call-dkms "linux-headers-$(uname -r)"
	say "Building the restore tool"; build_t1_revive
	modprobe acpi_call || die "the acpi_call module does not load"
	say "Rehearsal (does not touch the T1)"
	cd "$t"; logged t1-dry-run bin/t1-revive --dry-run regenerate --no-confirm; echo "  passed"
	on_ac || die "connect the charger"
	[ "$(lsusb -d 05ac: | wc -l)" -le 1 ] || die "unplug every iPhone, iPad and other Apple USB device"
	confirm REBUILD "This writes new Apple firmware data to the T1 chip. It cannot be undone.
It downloads Apple's firmware from Apple and sends the chip's ID to Apple for signing.
It takes about 5 minutes. Keep the charger in and the lid open, and do not interrupt it."
	before=$(find "$ESP/EFI" -path "$ESP/EFI/APPLE" -prune -o -type f -exec sha256sum {} + | sort)
	trap 'systemctl unmask --runtime usbmuxd.service >/dev/null 2>&1' EXIT
	systemctl mask --runtime --now usbmuxd.service >/dev/null 2>&1
	mkdir -p "$LOGS"; chmod 700 "$LOGS"
	say "Rebuilding (follow it with: sudo tail -f $LOGS/t1-firmware.log)"
	( umask 077; systemd-inhibit --what=sleep:shutdown:idle:handle-lid-switch --who=t1-firmware \
		--why="T1 firmware restore" bin/t1-revive regenerate --no-confirm "${from[@]}" \
		</dev/null > "$LOGS/t1-firmware.log" 2>&1 ) || rc=$?
	grep -aE '^====' "$LOGS/t1-firmware.log" | tail -12 || :
	[ "$rc" = 0 ] || die "a step failed (code $rc). Shut down fully, wait 20 seconds, turn on, then resume with:
  sudo ./install.sh t1-firmware --from STEP      (STEP is the last 'step' named above)"
	[ "$(t1_mode)" = 8600 ] && t1_files || die "it finished, but the T1 is not running or its files are missing"
	[ "$before" = "$(find "$ESP/EFI" -path "$ESP/EFI/APPLE" -prune -o -type f -exec sha256sum {} + | sort)" ] ||
		echo "warning: another file on the EFI partition changed during the run" >&2
	do_t1_backup
	say "Done. Copy the backup off this Mac, shut down fully, wait 20 seconds, turn on, and run: ./install.sh check"
}

do_t1_backup() {
	need_user; t1_files || die "no T1 startup files in $T1DIR"
	local o
	o=$UHOME/macbook-t1-firmware-backup-PRIVATE-$(date +%Y%m%d-%H%M%S).tar.gz
	( umask 077; tar -C "$ESP" -czf "$o" EFI/APPLE ); chown "$U:" "$o"
	tar -C "$ESP" -dzf "$o" || die "the backup does not match the original"
	say "Backup: $o"
	echo "  It holds this Mac's hardware identity: never share it or put it in a repository."
}

build_t1bridge_deb() {
	say "Building T1Bridge"
	logged t1bridge-build as_user "$HERE/build-t1bridge.sh"
	logged t1bridge-deb as_user env CAMERA=1 SRC="$V/t1bridge" "$V/t1bridge-ubuntu/build-deb.sh"
}

usbmux_rule() { sed 's#|5ac/8600/\*##g' "$R_USBMUX_STOCK"; }

do_touchbar() {
	need_user; need_model
	local u=$V/t1bridge-ubuntu tmp
	[ "$(t1_mode)" = 8600 ] && t1_files || die "the T1 is not running yet. Run: sudo ./install.sh check"
	[ -S "/run/user/$UID_/bus" ] || die "run this from a terminal on your desktop"
	confirm yes "T1Bridge does not support sleep, so this turns sleep off: closing the lid will only
lock the screen. It also replaces Ubuntu's fingerprint packages with patched ones."
	if ! dpkg-query -W -f='${db:Status-Status}' t1bridge-ubuntu 2>/dev/null | grep -qx installed; then
		say "Installing build tools"
		apt_checked install --no-install-recommends rustc cargo pkg-config libcurl4-openssl-dev libarchive-dev \
			libssl-dev liblzma-dev libudev-dev libsystemd-dev devscripts dpkg-dev dkms iio-sensor-proxy \
			fprintd libpam-fprintd "linux-headers-$(uname -r)"
		logged fprint-fetch as_user env BUNDLED_SOURCES="$S/ubuntu" "$u/build-fprint.sh" --fetch-only
		apt_checked build-dep "$u"/out/fprint/src/libfprint-*/ "$u"/out/fprint/src/fprintd-*/
		say "Building the fingerprint packages"
		logged fprint-build as_user env BUNDLED_SOURCES="$S/ubuntu" "$u/build-fprint.sh"
		build_t1bridge_deb
	fi
	say "Settings that must be in place before the driver starts"
	put "$F/touchbar/t1-no-socw.conf" "$SOCW"
	put "$F/touchbar/50-t1-no-sleep.conf" "$LID"
	# shellcheck disable=SC2086
	systemctl mask $SLEEP_TARGETS >/dev/null 2>&1
	if [ -e "$R_USBMUX_STOCK" ]; then
		tmp=$(mktemp)
		{ echo "# Same as $R_USBMUX_STOCK, without 5ac/8600: that is this Mac's own"
		  echo "# T1 chip, not an iPhone, and the stock rule switches it off at boot."; usbmux_rule; } > "$tmp"
		! grep -v '^#' "$tmp" | grep -q 8600 || die "Ubuntu's usbmuxd rule has changed; see docs/TROUBLESHOOTING.md"
		if [ -e "$R_USBMUX" ] && diff -q <(grep -v '^#' "$R_USBMUX") <(grep -v '^#' "$tmp") >/dev/null
		then echo "  unchanged: $R_USBMUX"; else put "$tmp" "$R_USBMUX"; fi
		rm -f "$tmp"; udevadm control --reload
	fi
	if [ ! -e /var/lib/t1bridge-ubuntu-switch/installed ]; then
		say "Installing T1Bridge"; logged t1bridge-install "$u/t1-switch.sh" install
	fi
	say "Brightness buttons"
	as_user mkdir -p "$UHOME/.local/share/gnome-shell/extensions/$EXT"
	as_user cp "$F/touchbar/$EXT/metadata.json" "$F/touchbar/$EXT/extension.js" "$UHOME/.local/share/gnome-shell/extensions/$EXT/"
	in_session gsettings set org.gnome.settings-daemon.plugins.power ambient-enabled false
	in_session gnome-extensions enable "$EXT" 2>/dev/null ||
		echo "  after the next login run: gnome-extensions enable $EXT"
	say "Done. Save your work, SHUT DOWN fully (not Restart), wait 20 seconds, turn on, log in.
   Then: sudo ./install.sh fingerprint"
}

do_fingerprint() {
	need_user
	[ -e /var/lib/t1bridge-ubuntu-switch/installed ] || die "run the touchbar step first"
	[ "$(t1_config)" = 2 ] || die "the T1 is not in mode 2. Shut down fully first; see docs/TROUBLESHOOTING.md"
	if fprintd-list "$U" 2>/dev/null | grep -q -- '- #'; then
		confirm yes "A finger is enrolled. Did 'fprintd-verify' say verify-match?"
		"$V/t1bridge-ubuntu/t1-switch.sh" pam
		echo "Ctrl+C at the fingerprint prompt goes straight to the password."
		return
	fi
	say "Loading the sensor's calibration data"
	systemctl start t1bridge-import.service; echo "  loaded"
	cat <<'EOF'

Now enrol, in your own terminal and WITHOUT sudo:

  fprintd-enroll -f right-index-finger
  fprintd-verify -f right-index-finger

Touch the sensor lightly; pressing it is the power button. The first enrolment often
fails with enroll-unknown-error. If so, run this once and enrol again:

  sudo systemctl restart t1-touchid-auth.service

After verify-match, run this step again: sudo ./install.sh fingerprint
EOF
}

# GNOME settings the Mac shortcuts change: schema, key, new value
KEYS_SETTINGS=(
	"org.gnome.shell.keybindings|toggle-overview|['<Super>space']"
	"org.gnome.desktop.wm.keybindings|switch-input-source|['<Control>space', 'XF86Keyboard']"
	"org.gnome.desktop.wm.keybindings|switch-input-source-backward|['<Shift><Control>space', '<Shift>XF86Keyboard']"
	"org.gnome.Ptyxis.Shortcuts|copy-clipboard|'<ctrl><shift>c'"
	"org.gnome.Ptyxis.Shortcuts|paste-clipboard|'<ctrl><shift>v'"
	"org.gnome.Ptyxis.Shortcuts|reset-and-clear|'<ctrl><shift>k'"
)

do_mac_keys() {
	need_user
	local v entry schema key value saved=$UHOME/.local/state/mac-keys-settings.txt
	[ -S "/run/user/$UID_/bus" ] || die "run this from a terminal on your desktop"
	confirm yes "This makes Cmd work as on a Mac in every app and in terminals. A tap on Fn (or Ctrl+Space)
will switch the keyboard language, and Cmd+Space will open search. Your current settings are saved for undo."
	v=$(dpkg-query -W -f='${db:Status-Status} ${Version}' t1bridge-ubuntu 2>/dev/null || :)
	if [[ $v == installed* ]] && dpkg --compare-versions "${v#* }" lt 0.1.12-2; then
		# Older builds lose the Fn key when keyd takes the keyboard.
		build_t1bridge_deb
		say "Updating T1Bridge, so that the Touch Bar keeps seeing the Fn key"
		apt_checked install "$V/t1bridge-ubuntu/out/t1bridge-ubuntu_0.1.12-2_amd64.deb"
	fi
	say "Installing keyd and the rules"
	put "$F/mac-keys/mac-keys.conf" "$KEYS_CONF.new"
	apt_checked install --no-install-recommends keyd
	install -D -m 0755 "$F/mac-keys/mac-keys-focus" /usr/local/lib/mac-keys/mac-keys-focus
	put "$F/mac-keys/mac-keys-focus.service" /etc/systemd/system/mac-keys-focus.service
	if [ -e /etc/libinput/local-overrides.quirks ] && ! cmp -s "$F/mac-keys/mac-keys.quirks" /etc/libinput/local-overrides.quirks
	then echo "  /etc/libinput/local-overrides.quirks exists already: left alone"
	else put "$F/mac-keys/mac-keys.quirks" /etc/libinput/local-overrides.quirks; fi
	mv "$KEYS_CONF.new" "$KEYS_CONF"
	systemctl daemon-reload
	systemctl enable keyd mac-keys-focus >/dev/null 2>&1
	say "Desktop and terminal settings"
	as_user mkdir -p "$UHOME/.local/state" "$UHOME/.local/share/gnome-shell/extensions/$KEYS_EXT"
	as_user cp "$F/mac-keys/$KEYS_EXT/metadata.json" "$F/mac-keys/$KEYS_EXT/extension.js" \
		"$UHOME/.local/share/gnome-shell/extensions/$KEYS_EXT/"
	if [ ! -e "$saved" ]; then
		for entry in "${KEYS_SETTINGS[@]}"; do
			IFS='|' read -r schema key value <<<"$entry"
			value=$(in_session gsettings get "$schema" "$key" 2>/dev/null) && echo "$schema|$key|$value"
		done | as_user tee "$saved" >/dev/null
	fi
	for entry in "${KEYS_SETTINGS[@]}"; do
		IFS='|' read -r schema key value <<<"$entry"
		in_session gsettings set "$schema" "$key" "$value" 2>/dev/null || echo "  skipped: $schema $key"
	done
	extension_list add
	say "Done. Restart the Mac: the shortcuts start with the next login. See docs/MAC-SHORTCUTS.md"
}

extension_list() { # add or remove KEYS_EXT; works before GNOME has seen the extension
	local now
	now=$(in_session gsettings get org.gnome.shell enabled-extensions)
	now=$(python3 -I -c 'import ast,sys
v=ast.literal_eval(sys.argv[1].replace("@as ","")); e=sys.argv[3]
v=[x for x in v if x!=e]+([e] if sys.argv[2]=="add" else []); print(v)' "$now" "$1" "$KEYS_EXT")
	in_session gsettings set org.gnome.shell enabled-extensions "$now"
}

do_mac_keys_test() {
	need_root
	[ -e "$KEYS_CONF" ] || die "install mac-keys first"
	local rc=0; was=0
	systemctl is-active -q keyd && was=1
	trap 'rm -f /run/mac-keys-test.conf; mount | grep -q " $KEYS_CONF " && umount "$KEYS_CONF"; systemctl stop keyd; [ "$was" = 0 ] || systemctl start keyd' EXIT
	# The same rules, but for the fake keyboard only
	sed -e 's/^\*$/1234:5678/' -e '/^-05ac:8600$/d' "$F/mac-keys/mac-keys.conf" > /run/mac-keys-test.conf
	mount --bind /run/mac-keys-test.conf "$KEYS_CONF"
	systemctl restart keyd; sleep 1; systemctl stop mac-keys-focus
	timeout 60 python3 -I "$HERE/tests/mac-keys-test.py" || rc=$?
	return "$rc"
}

do_undo() {
	need_root
	case "${1:-}" in
	wifi)
		rm -fv "$R_IOMMU"
		if [ -e "$NVRAM" ] && diff -q <(grep -v ^macaddr= "$NVRAM") <(grep -v ^macaddr= "$F/wifi/brcmfmac43602-pcie.txt.in") >/dev/null
		then rm -v "$NVRAM"; fi
		say "Reboot to finish" ;;
	speakers)
		dkms remove snd_hda_macbookpro/0.1 --all
		[ ! -L /usr/src/snd_hda_macbookpro-0.1 ] || rm -v /usr/src/snd_hda_macbookpro-0.1
		say "Reboot to finish. The source is still in /usr/local/src/snd_hda_macbookpro" ;;
	fingerprint) need_user; "$V/t1bridge-ubuntu/t1-switch.sh" unpam ;;
	touchbar)
		need_user
		confirm yes "This removes the Touch Bar, camera and Touch ID drivers and turns sleep back on."
		"$V/t1bridge-ubuntu/t1-switch.sh" revert
		rm -fv "$SOCW" "$LID" "$R_USBMUX"
		# shellcheck disable=SC2086
		systemctl unmask $SLEEP_TARGETS
		in_session gnome-extensions disable "$EXT" 2>/dev/null || :
		rm -rf "$UHOME/.local/share/gnome-shell/extensions/$EXT"
		in_session gsettings reset org.gnome.settings-daemon.plugins.power ambient-enabled || :
		say "Shut down fully to finish" ;;
	mac-keys)
		need_user
		local schema key value saved=$UHOME/.local/state/mac-keys-settings.txt
		systemctl disable --now mac-keys-focus keyd 2>/dev/null || :
		rm -fv "$KEYS_CONF" /etc/systemd/system/mac-keys-focus.service /usr/local/lib/mac-keys/mac-keys-focus
		rmdir /usr/local/lib/mac-keys 2>/dev/null || :
		! cmp -s "$F/mac-keys/mac-keys.quirks" /etc/libinput/local-overrides.quirks || rm -v /etc/libinput/local-overrides.quirks
		systemctl daemon-reload
		if [ -e "$saved" ]; then
			while IFS='|' read -r schema key value; do in_session gsettings set "$schema" "$key" "$value" || :; done < "$saved"
			rm "$saved"
		fi
		extension_list remove
		rm -rf "$UHOME/.local/share/gnome-shell/extensions/$KEYS_EXT"
		say "The Mac shortcuts are off. keyd is still installed; remove it with: sudo apt remove keyd" ;;
	*) die "undo what? wifi, speakers, touchbar, fingerprint or mac-keys (the T1 firmware cannot be undone)" ;;
	esac
}

CMD=${1:-help}; [ $# -eq 0 ] || shift
PART=''
while [ $# -gt 0 ]; do
	case "$1" in
	--yes) YES=1 ;;
	--force) FORCE=1 ;;
	--no-nvram) NO_NVRAM=1 ;;
	--mac) MAC=${2:?--mac needs an address}; shift ;;
	--from) FROM=${2:?--from needs a step}; shift ;;
	-*) usage >&2; die "unknown option $1" ;;
	*) [ "$CMD" = undo ] && [ -z "$PART" ] || die "unexpected argument $1"; PART=$1 ;;
	esac
	shift
done
case "$CMD" in
check|status) do_check ;;
wifi) do_wifi ;;
speakers) do_speakers ;;
t1-firmware) do_t1_firmware ;;
t1-backup) do_t1_backup ;;
touchbar) do_touchbar ;;
fingerprint) do_fingerprint ;;
mac-keys) do_mac_keys ;;
mac-keys-test) do_mac_keys_test ;;
undo) do_undo "$PART" ;;
help|-h|--help) usage ;;
*) usage >&2; exit 2 ;;
esac
