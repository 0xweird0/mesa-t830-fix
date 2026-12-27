# Mesa fix for the Mali-T830

Firefox on the GPU showed no text and black boxes on the SM-T585 (Mali-T830). With these two
patches on Mesa 26.3.3 it draws correctly.

<p>
<img src="results/firefox-before.png" height="330" alt="Before: Firefox without text">
<img src="results/firefox-fixed.png" height="330" alt="After: the text is there">
</p>

## Install

Download the file for your distro from [Releases](../../releases/latest):

| Distro | File | Tested |
|---|---|---|
| Debian 13, Ubuntu 26.04 | `mesa-t830-glibc.tar.xz` | Yes |
| Arch Linux ARM, Fedora 44 | `mesa-t830-glibc.tar.xz` | No |
| Alpine 3.25 | `mesa-t830-musl.tar.xz` | Only a short test |

It is unpacked with `xz`. If that is missing: `sudo apt install xz-utils`

```
sudo tar xJf mesa-t830-glibc.tar.xz -C /
sudo sh /usr/lib/mt830/setup.sh on
```

Restart. Now all programs use it, but not Flatpak and Snap apps: they bring their own Mesa.

| Command | What |
|---|---|
| `sh /usr/lib/mt830/setup.sh` | Is it on? Which version? |
| `sudo sh /usr/lib/mt830/setup.sh off` | Back to the Mesa of your distro |
| `sudo rm -r /usr/lib/mt830` | Remove it, after `off` |

The first release was in `/opt/mesa-t830`, where web pages in GNOME Web could not use it. Install
this one over it, restart, then `sudo rm -r /opt/mesa-t830`.

It is in its own folder, so the Mesa of your distro stays and updates do not overwrite it. It
needs 64-bit ARM and glibc 2.38 or newer. The only GPU driver in it is `panfrost`.

The installer of [sm-t585-linux](https://github.com/0xweird0/sm-t585-linux) can do this for you.

## Patches

| Patch | What |
|---|---|
| `0001-mr46050-unique-bundle-ids.patch` | By shai8tei, from [!46050](https://gitlab.freedesktop.org/mesa/mesa/-/merge_requests/46050) |
| `0002-midgard-aliased-spill.patch` | Load/store and texture inputs share r26/r27 on T720, T820 and T830. If nothing can be spilled in the class that failed, try the other one |

Issue: [#17397](https://gitlab.freedesktop.org/mesa/mesa/-/issues/17397)

## Result

Same page, Firefox ESR 153.9.0, about 50 seconds:

| | Mesa 26.3.3 | With both patches |
|---|---|---|
| `Failed to choose spill node` | 4 | 0 |
| `INSTR_INVALID_ENC` | 1422 | 0 |
| `DATA_INVALID_FAULT` | 1333 | 0 |
| Job timeouts | 22 | 0 |

The files in Releases: [test on Debian and Ubuntu](results/2026-12-27.md).

Long videos, games and speed are not tested. Chromium can still flicker green: the cause is
not proven yet.

## Build

`build/build.sh glibc` or `build/build.sh musl` in Debian 13 on a PC. It needs about 3 GB, and:

```
apt install gcc g++ gcc-aarch64-linux-gnu g++-aarch64-linux-gnu clang-19 lld-19 llvm-19-dev \
    libclang-19-dev libclang-cpp19-dev libclc-19 libclc-19-dev libllvmspirvlib-19-dev \
    spirv-tools meson ninja-build pkgconf python3-mako python3-yaml python3-packaging \
    python3-ply bison flex glslang-tools libdrm-dev libelf-dev libexpat1-dev zlib1g-dev \
    libzstd-dev libwayland-bin libwayland-dev patch file xz-utils
```

`wayland-protocols` must be 1.49 or newer, for example from Debian sid.

## Licence

Mesa and the patches: MIT, see [Mesa's licence](https://docs.mesa3d.org/license.html).
