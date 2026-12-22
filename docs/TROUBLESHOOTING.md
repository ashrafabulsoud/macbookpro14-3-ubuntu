# Troubleshooting

Start with `sudo ./install.sh check`. The installer's logs are in `/var/log/macbookpro14-3-ubuntu`. Read them before sharing: remove serial numbers and addresses.

## Wi-Fi

**The IOMMU type is not `identity` after a reboot.** The rule ran too late. As a fallback, add `iommu=pt` to `GRUB_CMDLINE_LINUX_DEFAULT` in `/etc/default/grub`, run `sudo update-grub` and reboot. This was not tested here, and it relaxes memory protection for every device.

**Wi-Fi is missing or unstable.** Remove `/lib/firmware/brcm/brcmfmac43602-pcie.txt` and reboot. Wi-Fi also worked without it, with a weaker signal.

## Speakers

**No sound after a kernel update.** Start the new kernel, then run:

```bash
KV=$(uname -r)
sudo apt install linux-headers-$KV linux-source-${KV%%-*}
sudo dkms autoinstall
```

Then reboot. On a much newer kernel the bundled driver may not build, and you may need a newer version of snd_hda_macbookpro.

## T1 chip

**A firmware step failed.** Do not start over. Shut down fully, wait 20 seconds, turn on, and resume at the failed step:

```bash
sudo ./install.sh t1-firmware --from STEP
```

The steps are `provision`, `reset-1`, `personalize`, `reset-2`, `boot`, `stage`, `handover`.

**`05ac:1281` although the three files exist.** Shut down fully once more. If that does not help, restore your backup and shut down fully again:

```bash
sudo tar xzf macbook-t1-firmware-backup-PRIVATE-*.tar.gz -C /boot/efi --no-same-owner
```

**`05ac:8600`, but no Touch Bar and no camera.** Look at the USB mode:

```bash
for d in /sys/bus/usb/devices/*; do
  [ "$(cat $d/idProduct 2>/dev/null)" = 8600 ] && echo "$d: mode '$(cat $d/bConfigurationValue)'"
done
```

It should be `2`. If it is empty, something switched the T1 off. Check that `/etc/udev/rules.d/39-usbmuxd.rules` exists and does not contain `8600`. To test at once, write `2` to that `bConfigurationValue` file as root.

## Touch Bar

**The bar is dark, but `sudo t1bridge status` says ready.** Log out and in again, so that your session gets the `t1bridge` group.

**Both brightness buttons make the screen brighter.** Turn off Settings > Displays > Automatic Screen Brightness.

**The brightness slider does not follow.** Run `gnome-extensions enable t1bridge-osd@t1bridge-ubuntu`, then log out and in.

**Previous, play and next do nothing.** They only work while a music or video app is open.

**It stopped after a kernel update.** Run `dkms status`. If `t1bridge` is not installed for the running kernel, install the matching `linux-headers` package and run `sudo dkms autoinstall`, then shut down fully.

## Camera

**An app shows no camera.** The camera only sends H.264 video, which some apps cannot use. Try Ubuntu's Camera app first. A snap may also need permission: `sudo snap connect APP:camera`.

**Poor picture.** 1280×720 is the camera's maximum. Choose that size, not 640×480, and add light.

## Touch ID

**`enroll-unknown-error`.** Common on the first try. Run `sudo systemctl restart t1-touchid-auth.service` and enrol once more, as your own user in a desktop terminal. If it fails again, look at `journalctl -b -u t1-touchid-auth` instead of repeating it.

**A firewall is on.** The T1 needs TCP port 61500 on its own private link. The package adds a rule for `ufw`, which was not tested with `ufw` on. Never open that port on Wi-Fi or Ethernet.

**It stopped working.** Shut down fully and turn on. **Do not run `fprintd-delete`**: it can leave a finger in the T1 that Ubuntu no longer sees.

**Do not run `t1bridge` recovery commands.** They can put the T1 back in recovery mode.

## Mac shortcuts

**Cmd+C does not copy in an app, or terminal rules apply everywhere.** The extension is not running. Log out and in, then run `gnome-extensions info mac-keys@macbookpro14-3-ubuntu`. It should say ACTIVE.

**The Touch Bar does not show F1 to F12 while Fn is held.** Check that `dpkg -s t1bridge-ubuntu` shows version 0.1.12-2 or newer, then run `sudo systemctl restart t1-touchbar-hw`.

**See which rules are in use.** Run `journalctl -b -u keyd -u mac-keys-focus`.

## The Mac does not start properly

Hold Esc during start, choose **Advanced options**, then an entry ending in **(recovery mode)** and the root shell:

```bash
systemctl disable t1-touchbar-hw.service t1-touchid-auth.socket t1bridge-fingerprint.socket
```

Restart, then run `sudo ./install.sh undo touchbar`.

## The fingerprint packages do not build

If Ubuntu has published a newer `libfprint` or `fprintd`, the build downloads that version and the bundled patches may not fit. Ask for the bundled versions:

```bash
LIBFPRINT_VERSION='1:1.95.1+tod1-0ubuntu2' FPRINTD_VERSION='1.94.5-4' \
BUNDLED_SOURCES="$PWD/sources/ubuntu" vendor/t1bridge-ubuntu/build-fprint.sh
```
