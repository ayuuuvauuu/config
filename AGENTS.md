# AGENTS.md — Home Config

> You are operating inside a live system's home directory (`/home/ayu`). Treat paths as
> the user's home; system-wide config lives in `/etc` and is **not** tracked here.

## Repo structure

Git repo `git@github.com:ayuuuvauuu/config.git` tracking a curated allowlist of
dotfiles. The `.gitignore` uses `*` + `!` pattern — **anything new you want tracked
must be added to `.gitignore` with a `!` rule**, otherwise it stays ignored.

637 files are tracked at last check (out of the full home dir). Verify with
`git ls-files | wc -l`. System configs in `/etc/` are **not** tracked in git —
document any changes in `README.md` and back up manually.

## Environment

- CachyOS Linux (Arch-based), kernel `7.3.8-1-cachyos`
- HP Victus 15-fa1xxx laptop (`victus`), Intel i5-12450H + NVIDIA RTX 2050
- Shell: fish; Wayland desktop: sway + waybar
- Power stack: TLP, auto-cpufreq, Intel LPMD, NVIDIA RTD3
- OpenCode runs with working directory `/home/ayu` (the home dir); relative paths are under home.

## Key docs

- **`README.md`** (~1660 lines) — target-state setup guide and single source of truth
  for system config, power, boot, NVIDIA, udev, TLP, LPMD, suspend/hibernate, and a
  grouped **Troubleshooting (TS)** section. Verify live state before assuming applied.
- `battery-report.md`, `suspend-and-hibernate-fix.md` — supplementary (some values stale)
- `fix.md` — audit findings and proposed fixes (not all applied)
- `cleanup.md` — read-only disk cleanup report (currently ignored/untracked)
- `SUMMARY_INDEX.txt` — referenced in older notes but not present in home dir

## Config locations

| Scope | Path | Tracked? |
|---|---|---|
| User dotfiles | `~/.config/*` | Selected dirs (see `.gitignore`) |
| Shell/scripts | `~/.local/bin/` | Yes (all) |
| System config | `/etc/` (tlp, udev, modprobe, sysctl, mkinitcpio, systemd, limine) | **No** |
| LPMD config | `/etc/intel_lpmd/intel_lpmd_config.xml` | No; set `chattr +i` after editing to survive updates |
| OpenCode config | `~/.config/opencode/` | No (ignored by `**`) |
| OpenSpec planning | `~/openspec/` | No (ignored by `**`) |
| Firefox profile settings | `~/.config/mozilla/firefox/<profile>/user.js` | No (profile-specific; tracked `~/user.js` is a source copy) |

## System quirks & gotchas

- **Dead webcam** (`30c9:0069` on `usb3-port6`): hardware failure — `Cannot enable.`
  adds ~3s to kernel boot. No software fix. Ribbon cable likely loose at display end.
  Mitigated via the `usbcore.quirks=30c9:0069:b` kernel parameter — see README Troubleshooting.
- **Udev RUN key bug**: systemd-udevd >= v255 treats `$` in `RUN+=` as substitution.
  Inline shell scripts with `$f` / `$d` fail silently. Use standalone scripts
  (e.g. `/usr/local/bin/usb-power-switch`) instead. See README § "USB autosuspend".
- **`intel_lpmd_control`**: custom tool, not part of standard intel_lpmd package.
  Usage: `intel_lpmd_control OFF|AUTO`.
- **`chattr +i`** on `/etc/intel_lpmd/intel_lpmd_config.xml` — should be set after
  editing because `pacman -Syu` resets thresholds; `--overwrite` flag needed on updates.
  Currently **not** set (package defaults are active).
- **Hardcoded API key** in tracked `.local/bin/codex-zen` — flagged in `fix.md`.
  Rotate and purge from history before publishing; never copy secrets into new files.
- **`~/openspec/` is ignored** by the `**` rule, so specs/proposals there are local
  only. Add `!openspec/` rules if they should be versioned.
- **Firefox `user.js`**: tracked `~/user.js` is a source copy; active profiles read
  `~/.config/mozilla/firefox/<profile>/user.js`. Sync/copy after editing tracked file.

## Commands

| Task | Command |
|---|---|
| List tracked files | `git ls-files` / `git ls-files \| wc -l` |
| Track a new path | add `!path` (and `!path/**` for dirs) to `.gitignore` |
| Rebuild initramfs | `sudo mkinitcpio -P` |
| Reload udev rules | `sudo udevadm control --reload-rules` |
| Test udev rule match | `sudo udevadm test /sys/class/power_supply/ADP1 2>&1 \| grep -E 'rule\|Invalid'` |
| Update LPMD config | edit `/etc/intel_lpmd/intel_lpmd_config.xml`, then `sudo chattr +i ...` (currently unset) |
| Boot analysis | `systemd-analyze blame`, `systemd-analyze critical-chain` |
| Verify NVIDIA PM | `cat /sys/bus/pci/devices/0000:01:00.0/power/runtime_status` |
| USB vendor:product | `lsusb` or `usb-list` (custom script in `~/.local/bin/`) |
| Apply kernel cmdline | edit `/etc/default/limine` then `sudo limine-update` |

Skills provide specialized instructions and workflows for specific tasks.
Use the skill tool to load a skill when a task matches its description.
