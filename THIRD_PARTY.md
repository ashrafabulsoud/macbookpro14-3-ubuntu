# Third-party code

Each part keeps its own licence. The licence texts are inside each folder or archive.

## `vendor/`

| Folder | Source | Version | Licence |
|---|---|---|---|
| `t1-revive` | https://github.com/niconistal/t1-revive | 0.1.5, `eb70a6339c05286e0dafe807e0db014b7fe11687` | MIT |
| `t1bridge` | https://github.com/standardagents/t1bridge | v0.1.12, `81cbdf81026a16e02f0bea74735c6b029a8ffae2` | MIT; kernel modules GPL-2.0 (see `kernel/LICENSE.md`) |
| `t1bridge-ubuntu` | https://github.com/nonderbe/t1bridge-ubuntu | `e0199196f18175a5e38ddb1634133969ce58bd5d` | MIT; `kernel/apple-t1-socw` GPL-2.0 |
| `snd_hda_macbookpro` | https://github.com/davidjo/snd_hda_macbookpro | `1931615d72` | GPL-2.0 |

Changes made here:

- `t1bridge-ubuntu/build-fprint.sh` can use the bundled Ubuntu sources (marked "Local change").
- `t1bridge-ubuntu/build-deb.sh` builds package revision 2.
- `t1bridge/crates/t1-touchbar-hw/src/service.rs` also reads Fn from the kernel's key state, so that it works together with keyd (marked "Local change").
- `t1-revive/build.sh` was made executable.
- `snd_hda_macbookpro` is without its two large test recordings (`tests/*.wav`).

## `sources/`

| Folder | Contents | Licence |
|---|---|---|
| `libimobiledevice/` | Eight libraries at the commits pinned in `vendor/t1-revive/vendor/refs.env` | LGPL-2.1, LGPL-3.0, GPL-2.0, GPL-3.0; details in `vendor/t1-revive/THIRD_PARTY_NOTICES.md` |
| `ubuntu/` | Ubuntu's source packages `libfprint 1:1.95.1+tod1-0ubuntu2` and `fprintd 1.94.5-4` | LGPL-2.1-or-later, GPL-2.0-or-later |
| `cargo/` | Rust libraries from crates.io, as pinned in `vendor/t1bridge/Cargo.lock` | MIT, Apache-2.0, Unicode-3.0 or Unlicense, as each states |

The Windows-only import libraries (`*.a`) were removed from the two `winapi-*-pc-windows-gnu` folders. Linux does not use them.

## `files/`

- `wifi/brcmfmac43602-pcie.txt.in` comes from attachment 290569 of [kernel bug 193121](https://bugzilla.kernel.org/show_bug.cgi?id=193121), with one line from comment 96 and the MAC address removed. The attachment states no licence.
- `touchbar/t1bridge-osd@t1bridge-ubuntu` is from t1bridge-ubuntu (MIT), changed to update GNOME's brightness slider.

## Not included

Apple's T1 firmware. The tool downloads it from Apple.
