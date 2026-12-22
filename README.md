# MacBookPro14,3 on Ubuntu

Fixes for the 15-inch 2017 MacBook Pro with Touch Bar, on Ubuntu 26.04. All the code is in this repository, so it does not depend on any other repository staying online.

| Part | Before | After |
|---|---|---|
| Wi-Fi (BCM43602) | Sees networks, never connects, keeps asking for the password | Connects by itself, 2.4 and 5 GHz |
| Speakers and microphone | Silent | Work |
| T1 chip | Stuck in recovery mode, firmware missing | Starts by itself at power-on |
| Touch Bar | Dark | Works: brightness, volume, media and function keys |
| Camera | Not found | Works, 1280×720 at most |
| Touch ID | Not found | Works for `sudo` and password pop-ups |
| Keyboard shortcuts, optional | Linux style | [Mac style](docs/MAC-SHORTCUTS.md) in apps and terminals |

> [!IMPORTANT]
> **Know these before you start**
> - **Sleep is turned off** by the Touch Bar step, because its driver does not support sleep. Closing the lid only locks the screen.
> - **Rebuilding the T1 firmware cannot be undone.** You only need it if the check says the firmware is missing.
> - Touch ID does not work on the login or lock screen. That is deliberate.
> - This worked on **one** MacBookPro14,3. The fixes were applied there by hand. The installer was written afterwards from those steps: its builds were tested offline and it was re-run on that Mac, but it has not yet been run from start to finish on a fresh system. Use it at your own risk.

## What you need

- A MacBookPro14,3. Check with `cat /sys/class/dmi/id/product_name`.
- Ubuntu 26.04, up to date. Tested on kernels 7.0.0-48 and 7.0.0-56.
- Internet that does not use the Mac's own Wi-Fi, such as USB tethering from a phone.
- The charger, and about an hour with several restarts.

## Option 1: use the installer

```bash
sudo apt update && sudo apt upgrade
sudo apt install git
git clone https://github.com/ashrafabulsoud/macbookpro14-3-ubuntu.git
cd macbookpro14-3-ubuntu
sudo ./install.sh check
```

`check` changes nothing. It shows what is fixed and names the next command. Run that command, restart if it says so, then run `check` again until it says everything is in place.

| Step | Command | Afterwards |
|---|---|---|
| 1. Wi-Fi | `sudo ./install.sh wifi` | Restart |
| 2. Speakers | `sudo ./install.sh speakers` | Restart |
| 3. T1 firmware, only if missing | `sudo ./install.sh t1-firmware` | Copy the backup off the Mac, then **shut down fully** |
| 4. Touch Bar and camera | `sudo ./install.sh touchbar` | **Shut down fully** |
| 5. Touch ID | `sudo ./install.sh fingerprint` | Enrol a finger as it explains, then run it again |
| 6. Mac shortcuts, optional | `sudo ./install.sh mac-keys` | Restart |

"Shut down fully" means Shut Down, wait 20 seconds, then turn the Mac on. Restart is not enough for the T1 chip.

Keep this folder afterwards. The undo command needs it.

## Option 2: use an AI agent

Clone the repository, start your agent (such as Claude Code) in the folder, and paste this:

```text
You are helping me fix my MacBookPro14,3 on Ubuntu using this repository.

First read AGENTS.md, README.md, docs/HOW-IT-WORKS.md and docs/TROUBLESHOOTING.md.
Then run `sudo ./install.sh check` and tell me in plain words what works and what does not.

Rules:
- Do one step at a time, in the order `check` gives. Check the result before the next step.
- Before each step, tell me what it changes and how to undo it, then wait for my yes.
- Ask me before any restart or shutdown, and before anything that could cut my internet.
- Never run the t1-firmware step without my clear yes to that step. It writes to the T1
  chip and cannot be undone. Skip it if the T1 is already running.
- Never interrupt a T1 firmware run. If it fails, stop and show me which step failed.
- Never print, upload or commit my Wi-Fi password, serial numbers, MAC address, or
  anything from /boot/efi/EFI/APPLE.
- I will enrol my finger myself, in my own terminal, without sudo.
- Mac keyboard shortcuts are optional. Ask me if I want them, and show me the list in
  docs/MAC-SHORTCUTS.md first.
- If something fails, find the cause in the logs before trying another fix, and tell me
  what you verified and what you did not.

After a restart I will come back and say "continue". Start again from `check`.
```

## Option 3: do it by hand

[docs/MANUAL.md](docs/MANUAL.md) has every command, one part at a time.

## Undo

```bash
sudo ./install.sh undo mac-keys
sudo ./install.sh undo fingerprint
sudo ./install.sh undo touchbar      # also turns sleep back on
sudo ./install.sh undo speakers
sudo ./install.sh undo wifi
```

The T1 firmware stays. It is Apple's own firmware, which the Mac needs anyway.

## Protect the T1 firmware

- **Never format the EFI partition** when you reinstall Ubuntu. The T1 loads its firmware from there at every power-on.
- Keep the backup from step 3 off the Mac, and **never share or upload it**. It holds your Mac's hardware identity and works only on that Mac.

## What is downloaded

Everything specific to these fixes is built from this repository. Two things still come from outside:

- **Ubuntu packages**, through `apt`: compilers, libraries and kernel sources.
- **Apple's T1 firmware**, from Apple, during step 3 only. It is Apple's property, so it cannot be included here. Apple also signs it for your chip, which sends them the chip's ID.

## In this repository

| Path | Contents |
|---|---|
| `install.sh` | The installer |
| `files/` | The settings and small fixes written for this Mac |
| `vendor/` | The four projects that do the heavy work |
| `sources/` | Pinned libraries those projects need, for building offline |
| [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md) | What was wrong and why each fix works |
| [docs/MANUAL.md](docs/MANUAL.md) | Every command, by hand |
| [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) | Known problems and answers |
| [docs/MAC-SHORTCUTS.md](docs/MAC-SHORTCUTS.md) | The Mac shortcuts, and how to change them |
| `tests/` | The automatic check of the shortcut rules |
| [AGENTS.md](AGENTS.md) | Rules for AI agents |

## Credits

Most of the hard work was done by other people:

- [t1-revive](https://github.com/niconistal/t1-revive) by Nicolás Nistal: T1 firmware rebuild
- [T1Bridge](https://github.com/standardagents/t1bridge) by its contributors: Touch Bar, camera and Touch ID
- [t1bridge-ubuntu](https://github.com/nonderbe/t1bridge-ubuntu) by Niels Onderbeke: T1Bridge for Ubuntu
- [snd_hda_macbookpro](https://github.com/davidjo/snd_hda_macbookpro) by davidjo and contributors: speakers
- [keyd](https://github.com/rvaiya/keyd) by Raheman Vaiya: keyboard remapping (installed from Ubuntu)
- [libimobiledevice](https://github.com/libimobiledevice), [libfprint and fprintd](https://fprint.freedesktop.org/), and [kernel bug 193121](https://bugzilla.kernel.org/show_bug.cgi?id=193121) for the Wi-Fi board settings

The scripts and documents written for this repository are under the [MIT licence](LICENSE). Everything in `vendor/` and `sources/` keeps its own licence: see [THIRD_PARTY.md](THIRD_PARTY.md).

This project is not connected to Apple or Canonical.
