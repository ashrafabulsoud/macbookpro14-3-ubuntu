# What was wrong, and why each fix works

Measured on one MacBookPro14,3 with Ubuntu 26.04 in December 2026.

## Wi-Fi

**Symptom.** Networks are visible, but joining fails and Ubuntu asks for the password again. The logs show `ASSOC-REJECT status_code=16` and `Timeout on response for query command`.

**Cause.** When it joins a network, the card's firmware reads memory that the driver only allowed it to write. The kernel's memory protection (IOMMU) blocks the read, and the firmware hangs. The telling log line is:

```
DMAR: [DMA Read NO_PASID] Request device [03:00.0] ... PTE Read access is not set
```

**Fix.** A udev rule gives this one card an `identity` IOMMU domain before its driver starts. With it the card connected every time; without it, never.

**Cost.** The Wi-Fi card can access memory without that protection. Other devices keep theirs.

**Second part.** Ubuntu does not include the board settings (NVRAM) file for this card. Adding one raised the 2.4 GHz signal from about -70 dBm to about -54 dBm and made 5 GHz visible. It comes from kernel bug 193121 (attachment 290569, with the `swctrlmap_2g` line from comment 96), where it was reported to work on a MacBookPro13,2, so it is not an exact match.

**The address.** The file must contain the card's own MAC address. The installer reads it from the card's PCI serial number. The order of the last two pairs is a best guess. Use `--mac` if you know the right address.

**Tried, did not help:** lower transmit power, PMF off, power saving off, ASPM off, roaming off, and `feature_disable=0x82000` by itself.

## Speakers

Ubuntu's `cs8409` driver shows a sound output but never sets up this Mac's speaker amplifiers. The bundled driver does. DKMS rebuilds it for new kernels, which worked on the update from 7.0.0-48 to 7.0.0-56.

## The T1 chip

The T1 is a small separate computer that runs the Touch Bar, camera and Touch ID. At power-on it loads its firmware from three files on the EFI partition, in `EFI/APPLE/EMBEDDEDOS`. Formatting that partition deletes them, and the T1 then waits in recovery mode.

| `lsusb` shows | Meaning |
|---|---|
| `05ac:1281` | Recovery mode, no firmware |
| `05ac:8600` | Running |

t1-revive downloads Apple's firmware, has Apple sign it for this chip, lets the chip fetch its factory data again, and writes the three files back. It took 4 minutes 35 seconds here, and the T1 has started by itself since.

## Touch Bar, camera and Touch ID

T1Bridge switches the T1 to USB mode 2 and provides the drivers. Four extra changes were needed.

**1. Ubuntu switched the T1 off at every start.** The `usbmuxd` package supports iPhones. Its udev rule also matches `05ac:8600` and sets the USB mode to 0, which means off. The T1 stayed on USB, but the Touch Bar and camera never appeared. The fix is a copy of the rule in `/etc/udev/rules.d` without `8600`. iPhones and iPads keep their rules.

**2. A power call is blocked.** The Ubuntu package includes a module that calls the T1's `SOCW` method, which is reported to freeze some Macs. It is there for sleep, and sleep is off, so it is not loaded. The hang was not seen or tested here.

**3. Sleep is off.** T1Bridge does not support it.

**4. The brightness buttons.** Both seemed to raise the brightness. Ubuntu's automatic brightness was undoing every change within a quarter of a second, so it is turned off. GNOME 49 and later also keep their own brightness value and did not notice the Touch Bar's changes. A small change to the bundled GNOME extension passes the new level on, so the slider follows.

## Touch ID

The fingerprint is checked before the password for `sudo` and for desktop password pop-ups. The password always works. The login and lock screens are kept off it, because repeated prompts there are reported to lock up the T1's secure part.
