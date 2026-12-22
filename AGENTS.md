# Rules for AI agents

This repository repairs a MacBookPro14,3 on Ubuntu. Mistakes can leave hardware unusable, so work slowly.

This file is the one to follow. `vendor/` holds other projects with their own agent files; those are for developing those projects.

## How to work

1. Read `README.md`, `docs/HOW-IT-WORKS.md` and `docs/TROUBLESHOOTING.md`.
2. Run `sudo ./install.sh check`. It changes nothing and names the next step.
3. Explain the step, how to undo it, and any restart. Wait for a yes, run it, verify it, then run `check` again.
4. After a restart, start again at `check`.

Run the installer with `sudo` from the user's own account. `touchbar` must run inside their desktop session. The installer asks for typed confirmation; pass `--yes` only for a step the user has just approved.

## Never

- Run `t1-firmware` without a clear yes to that exact step, or when the T1 shows `05ac:8600`. It cannot be undone.
- Interrupt a `t1-firmware` run, or let the Mac sleep or restart during one. Run it so that no command time limit can stop it. If a step fails, report it and ask before the shutdown.
- Call the ACPI method `SOCW`, load `apple_t1_socw`, or run `t1bridge` recovery commands.
- Run `fprintd-delete` as a fix.
- Enrol a finger for the user, or run `fprintd-enroll` as root. T1Bridge only accepts the desktop user.
- Install `broadcom-sta` or `wl`.
- Add the user to the `keyd` group. That group can run commands as root.
- Format or clean the EFI partition.
- Restart networking while the user depends on USB tethering.
- Print, upload or commit passwords, MAC addresses, serial numbers, ECIDs, or anything from `EFI/APPLE` or `/var/lib/t1-revive/private`.

## When something fails

Read the unfiltered logs for that time before changing anything. Filtering the kernel log to `brcm` hid the real Wi-Fi cause. Change one thing at a time, and say what you verified and what you did not.
