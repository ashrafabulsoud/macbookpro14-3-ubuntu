# Doing it by hand

Run everything from this repository's folder, as your normal user. Do one part at a time and check it before going on.

Set this once in each new terminal:

```bash
REPO=$PWD
```

## 1. Wi-Fi

```bash
sudo install -m 0644 files/wifi/70-bcm43602-iommu-identity.rules /etc/udev/rules.d/
```

Optional but recommended, for a stronger signal and 5 GHz. Skip it if `/lib/firmware/brcm/brcmfmac43602-pcie.txt` already exists. Replace the address with your Mac's own Wi-Fi address:

```bash
MAC=aa:bb:cc:dd:ee:ff
sed "s/@MAC@/$MAC/" files/wifi/brcmfmac43602-pcie.txt.in | sudo tee /lib/firmware/brcm/brcmfmac43602-pcie.txt >/dev/null
```

Reboot, connect normally, then check:

```bash
W=$(lspci -D -d 14e4:43ba | cut -d' ' -f1)
cat /sys/bus/pci/devices/$W/iommu_group/type      # identity
sudo dmesg | grep 'fault addr'                    # nothing for the Wi-Fi card
```

Do not install `broadcom-sta` or `wl` for this card.

## 2. Speakers

```bash
KV=$(uname -r)
sudo apt install gcc make patch bzip2 dkms linux-headers-$KV linux-source-${KV%%-*}
sudo cp -r vendor/snd_hda_macbookpro /usr/local/src/
cd /usr/local/src/snd_hda_macbookpro
sudo bash ./install.cirrus.driver.sh -i
cd "$REPO"
modinfo -n snd_hda_codec_cs8409                   # contains updates/dkms
```

Set the volume to about 20% and reboot. Keep `/usr/local/src/snd_hda_macbookpro`; DKMS uses it.

## 3. T1 firmware, only if it is missing

```bash
lsusb | grep 05ac
sudo ls /boot/efi/EFI/APPLE/EMBEDDEDOS
```

Go on **only** if the first shows `05ac:1281` and the second says there is no such folder. With `05ac:8600`, skip to part 4.

Build the tool and rehearse. This does not touch the T1:

```bash
sudo apt install git autoconf automake libtool pkg-config gcc g++ make patch libzip-dev \
  libusb-1.0-0-dev libssl-dev libcurl4-openssl-dev zlib1g-dev libreadline-dev \
  acpi-call-dkms linux-headers-$(uname -r)
cd "$REPO/vendor/t1-revive"
mkdir -p vendor/src
for a in "$REPO"/sources/libimobiledevice/*.tar.xz; do tar xJf "$a" -C vendor/src; done
./build.sh --offline
sudo modprobe acpi_call
sudo bin/t1-revive preflight                      # one NO about Arch packages is normal on Ubuntu
sudo bin/t1-revive --dry-run regenerate --no-confirm
```

**The next block writes to the T1 and cannot be undone.** Connect the charger, keep the lid open, unplug any iPhone or iPad, and do not interrupt it. It takes about 5 minutes.

```bash
sudo systemctl mask --runtime --now usbmuxd.service
sudo systemd-inhibit --what=sleep:shutdown:idle:handle-lid-switch bin/t1-revive regenerate
sudo systemctl unmask --runtime usbmuxd.service
```

Check, then make a private backup and copy it off the Mac:

```bash
cd "$REPO"
lsusb | grep 05ac                                 # 05ac:8600
sudo ls -l /boot/efi/EFI/APPLE/EMBEDDEDOS         # FDRData, combined.memboot, version.plist
sudo ./install.sh t1-backup
```

Shut down fully, wait 20 seconds, turn on, and check that `lsusb` still shows `05ac:8600`.

## 4. Touch Bar and camera

Build:

```bash
sudo apt install rustc cargo pkg-config libcurl4-openssl-dev libarchive-dev libssl-dev liblzma-dev \
  libudev-dev libsystemd-dev devscripts dpkg-dev dkms iio-sensor-proxy fprintd libpam-fprintd \
  linux-headers-$(uname -r)
export BUNDLED_SOURCES="$REPO/sources/ubuntu"
vendor/t1bridge-ubuntu/build-fprint.sh --fetch-only
sudo apt build-dep ./vendor/t1bridge-ubuntu/out/fprint/src/libfprint-*/ ./vendor/t1bridge-ubuntu/out/fprint/src/fprintd-*/
./build-t1bridge.sh
vendor/t1bridge-ubuntu/build-fprint.sh
CAMERA=1 SRC="$REPO/vendor/t1bridge" vendor/t1bridge-ubuntu/build-deb.sh
```

Block the risky power call and turn sleep off:

```bash
sudo install -m 0644 files/touchbar/t1-no-socw.conf /etc/modprobe.d/
sudo install -D -m 0644 files/touchbar/50-t1-no-sleep.conf /etc/systemd/logind.conf.d/50-t1-no-sleep.conf
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target suspend-then-hibernate.target
```

Stop Ubuntu's iPhone rule from switching the T1 off:

```bash
sed 's#|5ac/8600/\*##g' /usr/lib/udev/rules.d/39-usbmuxd.rules | sudo tee /etc/udev/rules.d/39-usbmuxd.rules >/dev/null
grep 8600 /etc/udev/rules.d/39-usbmuxd.rules      # must show nothing
```

Install, from a terminal on your desktop:

```bash
sudo vendor/t1bridge-ubuntu/t1-switch.sh install
```

Fix the brightness buttons:

```bash
mkdir -p ~/.local/share/gnome-shell/extensions
cp -r files/touchbar/t1bridge-osd@t1bridge-ubuntu ~/.local/share/gnome-shell/extensions/
gsettings set org.gnome.settings-daemon.plugins.power ambient-enabled false
```

Shut down fully, wait 20 seconds, turn on and log in. Then:

```bash
gnome-extensions enable t1bridge-osd@t1bridge-ubuntu
sudo t1bridge status                              # rows say ready; keybag: not-enrolled is normal
ls /dev/video*                                    # the camera
```

## 5. Touch ID

Run the `fprintd` commands **without** `sudo`. Touch the sensor lightly; pressing it is the power button.

```bash
sudo systemctl start t1bridge-import.service
fprintd-enroll -f right-index-finger
fprintd-verify -f right-index-finger              # verify-match
```

If enrolling fails with `enroll-unknown-error`, run `sudo systemctl restart t1-touchid-auth.service` and enrol once more.

After `verify-match`, turn it on for `sudo` and pop-ups. Keep this terminal open until the test works in a new one:

```bash
sudo vendor/t1bridge-ubuntu/t1-switch.sh pam
sudo -k; sudo true                                # in a new terminal
```

Press Ctrl+C at the fingerprint prompt to use your password instead.

## Undo

```bash
# Touch ID for sudo
sudo vendor/t1bridge-ubuntu/t1-switch.sh unpam

# Touch Bar, camera and Touch ID, then shut down fully
sudo vendor/t1bridge-ubuntu/t1-switch.sh revert
sudo rm /etc/modprobe.d/t1-no-socw.conf /etc/systemd/logind.conf.d/50-t1-no-sleep.conf /etc/udev/rules.d/39-usbmuxd.rules
sudo systemctl unmask sleep.target suspend.target hibernate.target hybrid-sleep.target suspend-then-hibernate.target
gsettings reset org.gnome.settings-daemon.plugins.power ambient-enabled
rm -r ~/.local/share/gnome-shell/extensions/t1bridge-osd@t1bridge-ubuntu

# Speakers, then reboot
sudo dkms remove snd_hda_macbookpro/0.1 --all
sudo rm /usr/src/snd_hda_macbookpro-0.1

# Wi-Fi, then reboot
sudo rm /etc/udev/rules.d/70-bcm43602-iommu-identity.rules /lib/firmware/brcm/brcmfmac43602-pcie.txt
```
