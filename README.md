# ai search engine
https://www.google.com/search?&udm=50&q=%s


# fast login
sudo loginctl enable-linger ayu

# brahwalla steam commands
PROTON_ENABLE_WAYLAND=1 gamemoderun %command% -setfps 144
sudo resolvectl dns wlan0 192.168.49.1
sudo resolvectl domain wlan0
sudo resolvectl flush-caches
sudo resolvectl revert wlan0
sudo resolvectl flush-caches

## Bluetooth
```bash
# enable
sudo rfkill unblock bluetooth
sudo systemctl start bluetooth

# disable auto-start
sudo systemctl disable bluetooth.service
```
### File transfer
- install `bluez-obex`
- start: `sudo systemctl start blueman-mechanism.service bluetooth.service`
- check obex: `ps aux | rg obe`
# install wifi hotspot app! #


# max open files
cat /proc/sys/fs/epoll/max_user_watches
cat /proc/sys/user/max_inotify_instances
change these to the as max as possible

# nvidia.conf 
options nvidia-drm modeset=1 fbdev=1
options nvidia NVreg_InitializeSystemMemoryAllocations=0
options nvidia NVreg_DynamicPowerManagement=0x03
options nvidia NVreg_EnableS0ixPowerManagement=1
options nvidia NVreg_UseKernelSuspendNotifiers=1

# disbale suspend for device
grep 60a9  /sys/bus/usb/devices/*/idProduct
echo on | sudo tee /sys/bus/usb/devices/3-1/power/control


# Config & Notes

add tun2socks in local/bin or modify script to use systemwide one

## Gaming
```bash
PROTON_USE_NTSYNC=1 PROTON_ENABLE_WAYLAND=1 -noeac -setfps 140 -triplebuffer -nonetworknext -high
```
Change TTL to 65 to trick ISP (not a hotspot):
```bash
# TODO: add command
```

### Nvidia EGL on Wayland (Proton/Lutris)

**Problem:** Nvidia EGL driver not found in Steam Runtime containers. GLVND shows `libEGL warning: driver (null)` because pressure-vessel overrides `__EGL_VENDOR_LIBRARY_FILENAMES` to non-existent paths inside the container, and strips custom `__EGL_*` env vars set by Lutris.

**Fix:** Set `__EGL_VENDOR_LIBRARY_DIRS` via Proton's `user_settings.py`, which runs **inside** the container after pressure-vessel can't strip it.

**Step-by-step:**

Create `user_settings.py` in the Proton version dir:
   ```bash
   PROTON_DIR=/usr/share/steam/compatibilitytools.d/proton-cachyos-slr
   cat > "$PROTON_DIR/user_settings.py" << 'EOF'
user_settings = {
    "PROTON_LOG": "1",
    "DXVK_LOG_LEVEL": "info",
    "DXVK_NVAPI_LOG_LEVEL": "info",
    "VKD3D_DEBUG": "warn",
    "VKD3D_SHADER_DEBUG": "fixme",
    "WINE_MONO_TRACE": "E:System.NotImplementedException",
    "GST_DEBUG_NO_COLOR": "1",
    "__EGL_VENDOR_LIBRARY_DIRS": "/run/host/usr/share/glvnd/egl_vendor.d",
}
EOF
   ```

3. In Lutris runner config (`~/.local/share/lutris/runners/wine.yml`), set:
   ```yaml
   system:
     env:
       PROTON_ENABLE_WAYLAND: '1'
   ```

**Why it works:**

| Layer | `__EGL_VENDOR_LIBRARY_DIRS` | `__EGL_VENDOR_LIBRARY_FILENAMES` |
|---|---|---|
| Lutris (wine.yml) | Set ✓ | N/A |
| UMU debug output | Visible | N/A |
| pressure-vessel | **Stripped** ✗ | Overwritten to broken paths |
| Proton user_settings.py | **Set inside container** ✓ | Can't override (already set) |
| GLVND reads env | Finds `/run/host/usr/share/glvnd/egl_vendor.d/10_nvidia.json` | Skips non-existent files |

GLVND search order: `__EGL_VENDOR_LIBRARY_FILENAMES` → `__EGL_VENDOR_LIBRARY_DIRS` → default paths. Non-existent files in FILENAMES are skipped, DIRS adds the host's GLVND directory which has both `10_nvidia.json` and `50_mesa.json`.

**Verification:** Launch the game and check logs for the absence of:
```
libEGL warning: pci id ... driver (null)
libEGL warning: egl: failed to create dri2 screen
```

**Note:** `__EGL_VENDOR_LIBRARY_DIRS` in `wine.yml` alone doesn't work — pressure-vessel strips it. It must be set via `user_settings.py` inside the container.

**Persistence:** Proton updates (`pacman -Syu`) may wipe `user_settings.py`. A pacman hook recreates it automatically post-update:

File: `/etc/pacman.d/hooks/proton-cachyos-egl-fix.hook`
```
[Trigger]
Operation = Install
Operation = Upgrade
Type = Package
Target = proton-cachyos-slr

[Action]
When = PostTransaction
Exec = /bin/sh -c 'printf "%s\n" "user_settings = {" "    \"PROTON_LOG\": \"1\"," "    \"DXVK_LOG_LEVEL\": \"info\"," "    \"DXVK_NVAPI_LOG_LEVEL\": \"info\"," "    \"VKD3D_DEBUG\": \"warn\"," "    \"VKD3D_SHADER_DEBUG\": \"fixme\"," "    \"WINE_MONO_TRACE\": \"E:System.NotImplementedException\"," "    \"GST_DEBUG_NO_COLOR\": \"1\"," "    \"__EGL_VENDOR_LIBRARY_DIRS\": \"/run/host/usr/share/glvnd/egl_vendor.d\"," "}" > /usr/share/steam/compatibilitytools.d/proton-cachyos-slr/user_settings.py'
```

## Sway / Wayland
put in `/etc/sway/config.d/`:
```
exec --no-startup-id dbus-update-activation-environment --systemd \
   WAYLAND_DISPLAY XDG_CURRENT_DESKTOP=sway XDG_SESSION_DESKTOP=sway XDG_SESSION_TYPE=wayland
exec --no-startup-id systemctl --user start pipewire wireplumber xdg-desktop-portal xdg-desktop-portal-wlr
```

### Caps Lock <-> Escape swap (XWayland) — commit 4e1ca5c3940a
Sway's `xkb_options caps:swapescape` (in `~/.config/sway/keyboard`) only remaps at
the compositor/XKB keysym level and does not propagate to XWayland, so X11/Proton
games that read XKB keysyms never see the swap.

Changes made to push the swap into XWayland:
- `~/.config/sway/env` (loaded by `sway.service`) sets `XKB_DEFAULT_OPTIONS=caps:swapescape`
  and `XKB_DEFAULT_LAYOUT=us,ru` so sway/XWayland inherit the option.
- `~/.config/environment.d/xkb.conf` mirrors the same env vars for the user session.
- `~/.config/sway/autostart` adds
  `exec_always --no-startup-id sh -c 'sleep 2; setxkbmap -layout us,ru -option caps:swapescape'`
  which applies the layout + swap to the XWayland keymap on startup and on every reload.

The `exec_always ... sh -c 'sleep 2; setxkbmap ...'` line spawns a short-lived `sh`
that exits after ~2s + setxkbmap; it leaves no persistent stray process (setxkbmap
also exits). Rapid reloads can briefly overlap but each finishes quickly.


## Pacman / Paru downloads

Pacman uses its built-in downloader with `ParallelDownloads = 3`. AUR source downloads use the standard curl `DLAGENTS` in `~/.config/pacman/makepkg.conf`. `paru` inherits both settings from pacman and makepkg.


### Screen sharing
- https://bbs.archlinux.org/viewtopic.php?id=291201
- `screensy` https://screensy.marijn.it
### Recording
- use `gpu-screen-recorder-gtk`
- use `h264ify` for youtube hardware accel & less battery

## Packages
| Category | Packages |
|---|---|
| System | `btop`, `dysk`, `dua-cli`, `eza`, `fd`, `fzf`, `rg`, `zoxide`, `jq`, `tmux` |
| Editors | `nvim` (latest), `st` (suckless), `foot` |
| WM/DE | `sway`, `waybar`, `rofi`, `nitrogen` |
| Shell | `fish`, `lynx` |
| Fonts | `JetBrainsMono Nerd Font` (save in `~/.local/share/fonts` & `/usr/share/fonts/`, use `fc-list`) |
| Media | `vlc`, `GIMP` |
| Dev | `rust`, `gcc`, `clang`, `nodejs` (v20), `sccache`, `pomo` |
| Fun | `lavat`, `pipes.sh`, `cboansi`, `cmatrix`, `fastfetch`, `rain.sh` |

### Install Methods
```bash
# nodejs
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo bash -
sudo apt-get install -y nodejs

# pomodoro
sudo ln -sf /opt/pomodoro/pomo.sh /usr/local/bin/pomo
```

## Misc
- install `bleachbit` to clean old files
- `pip install i3ipc`
- install `gammastep`
- install waybar from my github
- set fish default term
- `astrortm`, `delta` (git pager), `so` (tui for stackoverflow)
- remove all `fish.tmp.*` from fish dir to clear temp env vars
- install `unp`
- font check: `fc-list`
- switch to g++ 12 if nvim errors
- add to `/etc/environment`: `EDITOR=nvim`

## Neovim Config
https://github.com/ayuuuvauuu/nvchad

## Fish Key Bindings
```bash
fzf_configure_bindings --help
```

## Fiefox media controls

Disable Firefox/Zen's built-in hardware media-key handling in `user.js` so
media controls can be provided by MPRIS per tab. Install `zen-mpris-tabs`:

```bash
git clone https://github.com/Afesant/zen-mpris-tabs
```

Follow the repository's instructions to install or enable MPRIS per tab after
cloning it. Restart Zen after changing `user.js`.

### Applied: instant track changes

- **Tampermonkey userscript** `~/.local/share/zen-mpris-tabs/zmt-spotify-fix.user.js`
  **v1.3.0**, installed in both Firefox profiles (`~/.config/mozilla/firefox/gm3gso89.ayu`
  and `wqtjtjse.pw`). It hooks `navigator.mediaSession.metadata` on `*://*/*` and fires
  zen-mpris-tabs' `refresh` only when `title` / `artist` / `album` / `artwork` really
  change (no timers; no refresh on duplicate assignments); it also fixes Spotify's
  detached `<audio>/<video>` player. Needs `zen-mpris-tabs` + Tampermonkey.
- **Waybar** `custom/playerctl` (`~/.config/waybar/modules`) already runs
  `playerctl -F | jq`, event-driven, no polling; unchanged. Its `jq` filter shows `cmus`,
  `spotify`, or `.url` matching `music.youtube.com`, `open.spotify.com`, `soundcloud.com`,
  `bandcamp.com`. Verified ~150 ms track changes. Sites that set
  `navigator.mediaSession.metadata` get an instant refresh; zen-mpris-tabs' own ~2 s
  check remains only a fallback.

#### Script source

Copy this into Tampermonkey, or keep the installed copy at
`~/.local/share/zen-mpris-tabs/zmt-spotify-fix.user.js` synced.

```js
// ==UserScript==
// @name         zen-mpris-tabs: Spotify detached player fix
// @namespace    local.zmt.spotify
// @version      1.3.0
// @description  Makes zen-mpris-tabs see Spotify's detached player and refresh only on real metadata changes, on every site
// @match        *://*/*
// @run-at       document-start
// @grant        none
// @sandbox      raw
// ==/UserScript==

// Two independent jobs:
//
// 1. Spotify's Encore player keeps its <video>/<audio> element detached. The
//    element still plays, but zen-mpris-tabs ignores it because page.js
//    requires el.isConnected.
// 2. page.js only checks navigator.mediaSession.metadata every 2 s, so a track
//    change can take up to ~2 s to reach MPRIS/Waybar on any site. Asking page.js
//    for an immediate refresh when the metadata setter fires makes it ~150 ms.
(() => {
  'use strict';

  const W = typeof unsafeWindow !== 'undefined' ? unsafeWindow : window;
  if (W.__zmtInstantMetaFix) return;
  W.__zmtInstantMetaFix = true;

  // --- 1. Spotify only: report a loaded detached media element as connected ---
  const esSpotify = /(^|\.)spotify\.com$/i.test((W.location && W.location.hostname) || '');
  if (esSpotify) {
    const NodeProto = W.Node && W.Node.prototype;
    const desc = NodeProto && Object.getOwnPropertyDescriptor(NodeProto, 'isConnected');
    if (desc && typeof desc.get === 'function') {
      try {
        Object.defineProperty(NodeProto, 'isConnected', {
          configurable: true,
          enumerable: desc.enumerable,
          get: function () {
            if (desc.get.call(this)) return true;
            try {
              // Only fake it for media that actually has a source loaded. This is
              // the exact case page.js drops: a detached element that is playing.
              // Compare tagName instead of instanceof: a getter exposed to the page
              // may see cross-compartment wrappers where instanceof fails.
              const tag = this.tagName;
              if (tag !== 'AUDIO' && tag !== 'VIDEO') return false;
              return !!this.currentSrc;
            } catch (_) {
              return false;
            }
          },
        });
      } catch (_) {
        // Leave the page untouched if the environment does not allow it.
      }
    }
  }

  // --- 2. Every site: refresh only when the metadata values really change ---
  // page.js listens for this event and already handles the "refresh" command,
  // so we use its own code path instead of duplicating any detection logic.
  const SessionProto = W.MediaSession && W.MediaSession.prototype;
  const mdDesc = SessionProto && Object.getOwnPropertyDescriptor(SessionProto, 'metadata');
  if (!mdDesc || typeof mdDesc.set !== 'function') return;

  function pedirRefresco() {
    try {
      W.dispatchEvent(new W.CustomEvent('zen-mpris-cmd', { detail: '{"cmd":"refresh"}' }));
    } catch (_) {}
  }

  // Mirror what page.js actually reads: title, artist, album and the largest
  // artwork. Duplicate assignments (same values, new object) are ignored.
  function firma(md) {
    if (!md) return '';
    let art = '';
    let mejor = -1;
    try {
      for (const a of md.artwork || []) {
        const lado = parseInt(String(a.sizes || '0').split(/[x ]/)[0], 10) || 0;
        if (lado > mejor) {
          mejor = lado;
          art = a.src || '';
        }
      }
      return JSON.stringify([md.title || '', md.artist || '', md.album || '', art]);
    } catch (_) {
      return '';
    }
  }

  let ultimaFirma = '';

  try {
    Object.defineProperty(SessionProto, 'metadata', {
      configurable: true,
      enumerable: mdDesc.enumerable,
      get: mdDesc.get,
      set: function (valor) {
        mdDesc.set.call(this, valor);
        const nueva = firma(valor);
        if (nueva === ultimaFirma) return;
        ultimaFirma = nueva;
        pedirRefresco();
      },
    });
  } catch (_) {
    // Leave the page untouched if the environment does not allow it.
  }
})();
```

---
# System Optimizations

## Power Saving

### Kernel Params
File: `/etc/default/limine` (reboot required)

| Param | What | Save |
|---|---|---|
| `kernel.nmi_watchdog = 0` (sysctl) | stop watchdog that bites CPU every sec | ~0.5W |
| `i915.enable_psr=2` | panel self-refresh, redraw only changes | ~0.3W |
| `i915.enable_fbc=1` | compress framebuffer data | ~0.1W |
| `i915.enable_dc=0` | keep display C-states disabled for panel stability | reliability |
| `iwlwifi.power_save=1` | wifi naps when idle | ~0.2W |
| `nvme_core.default_ps_max_latency_us=0` | NVMe deepest idle power state | ~0.3W |
| `usbcore.quirks=30c9:0069:b` | disable the dead webcam USB device | boot reliability |
| `snd_hda_intel.power_save=10` | audio codec sleeps after 10s idle | ~0.1W |

### Maximum battery profile

The following is the aggressive battery-saving profile while keeping the
known-stable `i915.enable_dc=0` display setting. It uses battery EPP `balance_power`, PCIe
`powersupersave`, PCI runtime PM `auto`, Wi-Fi power saving, USB autosuspend,
audio codec power saving, the `cool` HP platform profile, and LPMD automatic
P-core parking.

Apply the runtime settings immediately:
```bash
sudo systemctl restart auto-cpufreq
for f in /sys/devices/system/cpu/cpufreq/policy*/energy_performance_preference; do
    echo balance_power | sudo tee "$f" >/dev/null
done
echo cool | sudo tee /sys/devices/platform/hp-wmi/platform-profile/platform-profile-0/profile >/dev/null
```

Reboot after `limine-update`. Verify afterward:
```bash
cat /proc/cmdline
cat /sys/devices/system/cpu/cpufreq/policy*/energy_performance_preference
cat /sys/devices/platform/hp-wmi/platform-profile/platform-profile-0/profile
```


### FUCKING NOTE: THIS IS ONLY FOT THIS LAPTOP IF ON DIFF CPU THAT 
### THEN FUCKING CHANGE IT AI MFt.
### Intel LPMD — quick reference
Full LPMD config and explanation in the [Intel LPMD section](#intel-lpmd--p-core-parking-on-battery-only) below.

> **⚠️ System updates overwrite LPMD config.** `pacman -Syu` replaces `/etc/intel_lpmd/intel_lpmd_config.xml` with package defaults, resetting thresholds and hysteresis. To prevent:
> ```bash
> sudo chattr +i /etc/intel_lpmd/intel_lpmd_config.xml   # immutable
> sudo pacman -Syu --overwrite /etc/intel_lpmd/intel_lpmd_config.xml   # or preserve on update
> ```

### TLP

auto cpu freq disbals tlp, renable it

File: `/etc/tlp.conf`
```
TLP_DISABLE_DEFAULTS=1
TLP_AUTO_SWITCH=1
TLP_PROFILE_AC=PRF
TLP_PROFILE_BAT=SAV

PCIE_ASPM_ON_AC=performance
PCIE_ASPM_ON_BAT=powersupersave
SOUND_POWER_SAVE_ON_AC=1
SOUND_POWER_SAVE_ON_BAT=10
SOUND_POWER_SAVE_CONTROLLER=Y
RUNTIME_PM_ON_AC=on
RUNTIME_PM_ON_BAT=auto
WIFI_PWR_ON_AC=off
WIFI_PWR_ON_BAT=on
WOL_DISABLE=Y

USB_AUTOSUSPEND=0               # udev rules handle USB
```
**USB note:** `USB_AUTOSUSPEND=0` lets udev rules handle AC vs battery behavior.
See "USB autosuspend — udev rules" below.

Apply:
```bash
sudo systemctl enable --now tlp
tlp-stat -s   # status
tlp-stat -c   # config
```

### auto-cpufreq — CPU governor & EPP

Auto-detects AC/battery and switches governor + EPP automatically.

**Installation:**
```bash
# AUR
paru -S auto-cpufreq

# Enable service
sudo systemctl enable --now auto-cpufreq
```

**Config:** `/root/.config/auto-cpufreq/auto-cpufreq.conf`
```ini
[charger]
governor = performance
energy_performance_preference = performance
energy_perf_bias = balance_performance
turbo = auto

[battery]
governor = powersave
energy_performance_preference = balance_power
energy_perf_bias = balance_power
turbo = auto
```

**Behavior:**
| Power source | Governor | EPP | Turbo | CPU clocks |
|---|---|---|---|---|
| AC (charging) | `performance` | `performance` | auto | Full turbo (up to 4.4 GHz) |
| Battery light load | `powersave` | `balance_power` | auto | ~800-1500 MHz (E-cores) |
| Battery heavy load | `powersave` | `balance_power` | auto | Scales up as needed |

The `balance_power` EPP is a middle ground — not as aggressive as `power` (which capped at 1200 MHz), but still saves battery. Combined with LPMD parking P-cores, light work stays on E-cores at modest clocks.

Battery EPP should read `balance_power` in
`/sys/devices/system/cpu/cpufreq/policy*/energy_performance_preference`.
If it reads `balance_performance`, restart auto-cpufreq after confirming the
config above:
```
sudo systemctl restart auto-cpufreq
```

**Restart after config change:**
```bash
sudo systemctl restart auto-cpufreq
```

**Logs:**
```bash
journalctl -u auto-cpufreq -f
```

### ananicy-cpp — IO priority
Installed alongside auto-cpufreq to set IO priorities for processes.
```bash
paru -S ananicy-cpp
sudo systemctl enable --now ananicy-cpp
```

### CPU affinity & priority — per process

Use when the kernel scheduler places a process on E-cores instead of P-cores.

**On launch — pin to P-cores (CPUs 0-7):**
```bash
taskset -c 0-7 <command>
```

**On a running process (by PID):**
```bash
taskset -cp 0-7 <pid>                     # pin to P-cores
sudo chrt -f -p 99 <pid>                  # SCHED_FIFO max (dangerous — can hang system)
sudo chrt -b -p 0 <pid>                   # SCHED_BATCH (safe, throughput oriented)
renice -n -20 <pid>                       # max nice (best-effort, safe)
```

**Check current affinity:**
```bash
taskset -cp <pid>
```

Children inherit the parent's affinity mask, so `taskset -c 0-7 lutris` pins the game runner and all its wine/proton children to P-cores.

### Sysctl
`/etc/sysctl.d/powersave.conf`:
```
kernel.nmi_watchdog = 0
```

### NVIDIA D3Cold
```bash
cat /sys/bus/pci/devices/0000:01:00.0/power_state
cat /sys/bus/pci/devices/0000:01:00.0/power/runtime_status
```
GPU enters D3cold (~0W) when idle via RTD3.

### Dark Theme
System-wide dark theme for GTK + Qt.

**GTK 3/4** (`~/.config/gtk-3.0/settings.ini`, `~/.config/gtk-4.0/settings.ini`):
```ini
[Settings]
gtk-theme-name = Adwaita-dark
gtk-icon-theme-name = Adwaita
gtk-application-prefer-dark-theme = true
```

**Qt** — add to `/etc/environment`:
```
QT_QPA_PLATFORMTHEME=gtk3
GTK_THEME=Adwaita:dark
```
Requires `libqgtk3.so` (comes with qt6-base/qt5-base).

---

## Thunar Video Thumbnails

**Problem:** Thunar shows no thumbnails for video files even after installing `ffmpegthumbnailer`.

**Fix:**
```bash
# 1. Create user config so ffmpegthumbnailer is tried first
mkdir -p ~/.config/tumbler
cp /etc/xdg/tumbler/tumbler.rc ~/.config/tumbler/tumbler.rc
```
Edit `~/.config/tumbler/tumbler.rc` — set `FfmpegThumbnailer` priority to `1` and **disable** `GstThumbnailer`:
```
[FfmpegThumbnailer]
Disabled=false
Priority=1
Locations=
Excludes=
MaxFileSize=0

[GstThumbnailer]
Disabled=true
Priority=1
```
```bash
# 2. Create ffmpegthumbnailer config
mkdir -p ~/.config/ffmpegthumbnailer
cat > ~/.config/ffmpegthumbnailer/config << 'EOF'
[defaults]
filmstrip_size=64
thumbnail_size=256
quality=9
EOF

# 3. Restart tumbler and clear cache
pkill tumblerd
rm -rf ~/.cache/thumbnails/*
```

**Why:** GStreamer thumbnailer (`GstThumbnailer`) has default priority 1, which is higher than ffmpegthumbnailer's 2. GStreamer may silently fail on certain video files, and since it's tried first, tumbler never falls through to ffmpegthumbnailer. Raising ffmpegthumbnailer's priority to 1 and disabling GstThumbnailer ensures ffmpegthumbnailer handles all video thumbnails.

---

## Boot Optimization
### Baseline
```
Startup finished in 5.642s (firmware) + 748ms (loader) + 537ms (kernel) + 1.650s (initrd) + 4.003s (userspace) = 12.581s
```
**Current (after all fixes):** `5.516s (firmware) + 1.054s (loader) + 1.111s (kernel+initrd) + 3.160s (userspace) = 10.843s`
graphical.target reached after 2.267s in userspace.
**Expected after fixes:** ~8-9s

### mkinitcpio — initramfs
File: `/etc/mkinitcpio.conf`
```
MODULES=(nvme btrfs)
FILES=(/lib/firmware/i915/modified_vbt)
HOOKS=(base udev autodetect microcode modconf block resume filesystems)
COMPRESSION="cat"
```
| Change | Why | Save |
|---|---|---|
| `systemd` → `base udev` hook | busybox smaller than full systemd (~10MB→1MB) | ~200ms |
| Removed `keyboard`+`keymap` | no LUKS/rescue input needed | ~50ms |
| `MODULES=(nvme btrfs)` | early-load NVMe before udev | ordering |
| `COMPRESSION="cat"` (uncompressed) | NVMe reads ~3GB/s, no point decompressing | ~100ms |

Apply:
```bash
sudo mkinitcpio -P
```

> **⚠️ Warning:** `lsinitcpio -x` extracts all initramfs files (including busybox applets) to the current directory. If run from `/home/ayu/`, it creates a `bin/` directory with busybox symlinks (`ps`, `cat`, `chmod`, etc.). If your PATH contains bare `bin:`, these override system commands. Fix: `sudo rm -rf /home/ayu/bin`.

#### systemd vs busybox hook — tradeoffs

| Aspect | `systemd` hook | `base udev` (busybox) |
|---|---|---|
| Initramfs size | ~10MB | ~1MB |
| Boot time overhead | ~200ms | ~0ms |
| Disk decryption | LUKS2 tokens, TPM2, PIN, FIDO2 | Traditional passphrase only |
| Remote unlock | systemd-tty-ask-password-agent | No |
| `systemd-repart` | Supported | Not available |
| `systemd-homed` early mount | Supported | Not available |
| Early journald logs | Available in initrd | Not available |
| ZFS / complex volumes | Via systemd-importd/zpool | Via `zfs` hook |
| Microcode loading | Via systemd | Via `microcode` hook (same) |
| Resume from hibernate | systemd-hibernate-resume | systemd-hibernate-resume (same binary) |
| udev / device discovery | systemd-udevd | udev (same) |

**Bottom line:** For a standard NVMe + btrfs laptop with no LUKS or simple passphrase-only LUKS, busybox is strictly better (faster, smaller). Switch back to `systemd` if you add TPM2/FIDO2 disk unlock, systemd-homed, or systemd-repart.

### TPM — 3s delay fix
**Problem:** systemd waits 3s for /dev/tpm0 (TPM firmware init).

**Fix:** `tpm_tis.interrupts=0` in kernel cmdline → polling mode, skips slow interrupt init.

File: `/etc/default/limine` → `sudo limine-update`

### systemd-analyze blame (before fixes)
| Consumer | Time | Fix |
|---|---|---|
| TPM device | ~3.05s | `tpm_tis.interrupts=0` |
| nvidia-persistenced | ~859ms | Delayed off critical chain (below) |
| systemd-userdbd | ~995ms | Masked (below) |
| Serial ports | ~120ms | Minor |
| Other | ~250ms | — |

### Userspace — unnecessary services removed

**systemd-userdbd** — Dynamic user/group database for systemd-homed. On a standard
laptop with `/etc/passwd`, it's dead code (~995ms at boot).

```bash
sudo systemctl mask systemd-userdbd.service systemd-userdbd.socket
```

**lvm2-monitor** — LVM event monitoring daemon. Useless on btrfs (~107ms).

```bash
sudo systemctl mask lvm2-monitor.service
```

### Userspace — nvidia-persistenced off critical chain

nvidia-persistenced.service blocks `multi-user.target` (~791ms) because systemd
automatically adds `Before=multi-user.target` for services `WantedBy=multi-user.target`.

**Fix:** Drop-in removes default dependencies:

File: `/etc/systemd/system/nvidia-persistenced.service.d/delay-boot.conf`
```ini
[Unit]
DefaultDependencies=no
After=sysinit.target basic.target systemd-journald.socket
Before=shutdown.target
```

Effect: service still starts (via existing `WantedBy=multi-user.target` symlink), but
doesn't block reaching multi-user.target. ~791ms comes off the critical chain.

**NVIDIA impact:** No effect on GPU power management, suspend/resume, or driver
functionality. nvidia-suspend/resume/hibernate/powerd services have no dependency
on nvidia-persistenced. Only observable difference: first CUDA/GL call after login
may have a tiny mode-switch delay if initiated immediately (<1s window) — negligible
in practice since display manager + login takes longer than that.

**Verification:**
```bash
systemctl show -p Before,After,DefaultDependencies nvidia-persistenced.service
# Before=shutdown.target
# After=basic.target systemd-journald.socket system.slice sysinit.target
# DefaultDependencies=no
```

---
## CPU & Power Management

### Intel LPMD — P-core parking on battery only

**Source:** [Intel LPMD GitHub](https://github.com/intel/intel-lpmd)

The i5-12450H has 4 P-cores (with HT = 8 threads) + 4 E-cores. `intel_lpmd` parks
P-cores (restricts cgroup v2 cpuset) when on battery and CPU load is low — work
runs exclusively on E-cores. When util exceeds the exit threshold, P-cores come
back online (added back to cgroup cpuset).

**No impact on AC/gaming:** `PerformanceDef=-1` keeps LPMD fully off while charging.
All 12 threads available at full turbo. Zero performance penalty.

**How the thresholds work:** LPMD measures system-wide CPU utilization across
the cgroup. 4 E-cores at 100% = 100% util → exceeds exit threshold (40%) → P-cores
wake. 1-2 E-cores = ~25-50% → stays within hysteresis zone or below entry threshold.
This correctly distinguishes light work (browsing, terminal) from heavy workloads.

> **⚠️ System updates overwrite LPMD config.** `pacman -Syu` replaces this file
> with package defaults (e.g., `PowersaverDef=-1` = never enter LP mode on battery,
> `EntryHystMS=0` = no hysteresis → constant flapping). Fix:
> ```bash
> sudo chattr +i /etc/intel_lpmd/intel_lpmd_config.xml
> ```
> Or preserve on update:
> ```bash
> sudo pacman -Syu --overwrite /etc/intel_lpmd/intel_lpmd_config.xml
> ```

**Config:** `/etc/intel_lpmd/intel_lpmd_config.xml`
```xml
<Configuration>
  <lp_mode_cpus></lp_mode_cpus>
  <Mode>0</Mode>
  <PerformanceDef>-1</PerformanceDef>
  <BalancedDef>0</BalancedDef>
  <PowersaverDef>0</PowersaverDef>
  <HfiLpmEnable>0</HfiLpmEnable>
  <HfiSuvEnable>0</HfiSuvEnable>
  <util_entry_threshold>30</util_entry_threshold>
  <util_exit_threshold>40</util_exit_threshold>
  <EntryDelayMS>0</EntryDelayMS>
  <ExitDelayMS>0</ExitDelayMS>
  <EntryHystMS>5000</EntryHystMS>
  <ExitHystMS>1000</ExitHystMS>
  <IgnoreITMT>0</IgnoreITMT>
  <lp_mode_epp>192</lp_mode_epp>
</Configuration>
```

**Behavior:**
| State | LPMD profile | P-cores | E-cores |
|---|---|---|---|
| AC (charging) | Performance (`OFF`) | 8 threads @ full turbo | 4 cores @ full turbo |
| Battery idle (<30% util) | AUTO → LP mode | Parked via cgroup (C7, ~0W) | 4 cores active |
| Battery moderate (30-40%) | AUTO (hysteresis zone) | Stays in previous state | Stays in previous state |
| Battery load (>40% sustained) | AUTO → normal | 8 threads online | 4 cores online |
| Wake-up latency | ~1s (ExitHystMS) | P-cores re-added to cgroup | — |

**`nproc` shows 4 on battery:** When LPMD enters LP mode, it restricts
`user.slice` (your shell, apps) to CPUs 8-11 — the 4 E-cores. `nproc`
respects cgroup v2 CPU affinity, so it reports 4 instead of 12. This is
expected. Plug AC or load CPU >40% sustained to restore all 12.

### Powertop auto-tune service

The `powertop.service` auto-tune service is disabled. Its useful power-management
effects are already covered by TLP, the USB power rules/boot service, kernel
power-saving parameters, and device runtime-PM policies. Running Powertop's
one-shot auto-tune in parallel with those managers can also overwrite their
power-state choices and adds several seconds to userspace boot time.

Powertop remains available for read-only measurement through `idle-power`:
```
idle-power
```

To verify the replacement settings without changing anything:
```
~/.local/bin/check-powertop-state
```

Diagnostic script: `~/.local/bin/check-powertop-state`

Run it after boot, especially after changing or disabling power-management
services. It verifies that TLP is available, USB autosuspend and the USB
denylist are correct, PCI runtime PM matches the current AC/battery state, and
CPU EPP, Wi-Fi, audio, and PCIe power settings are present. It is read-only and
does not run `powertop --auto-tune`.

Diagnostic script source:
```bash
#!/usr/bin/env bash
# check-powertop-state - verify that TLP and power rules cover powertop.service
# without running powertop --auto-tune or changing any system state.

set -u

warnings=0

pass() {
    printf '[ OK ] %s\n' "$*"
}

warn() {
    printf '[WARN] %s\n' "$*"
    warnings=$((warnings + 1))
}

info() {
    printf '[INFO] %s\n' "$*"
}

read_value() {
    local file=$1
    if [[ -r "$file" ]]; then
        cat "$file"
    fi
}

echo '=== Powertop replacement check (read-only) ==='
echo

systemctl_enabled=''
systemctl_active=''
systemctl_enabled_output=$(systemctl is-enabled powertop.service 2>&1) || true
systemctl_active_output=$(systemctl is-active powertop.service 2>&1) || true

if [[ "$systemctl_enabled_output" == *'Failed to connect to system scope bus'* ||
      "$systemctl_active_output" == *'Failed to connect to system scope bus'* ]]; then
    info 'could not query systemd state from this session; run with system bus access for service checks'
else
    systemctl_enabled=$systemctl_enabled_output
    systemctl_active=$systemctl_active_output
    if [[ "$systemctl_enabled" == enabled ]]; then
        warn 'powertop.service is still enabled'
    else
        pass "powertop.service is $systemctl_enabled"
    fi

    if [[ "$systemctl_active" == active ]]; then
        warn 'powertop.service is currently active'
    else
        pass "powertop.service is $systemctl_active"
    fi
fi

ac_online=''
for supply in /sys/class/power_supply/*; do
    [[ -f "$supply/type" ]] || continue
    [[ $(read_value "$supply/type") == Mains ]] || continue
    ac_online=$(read_value "$supply/online")
    break
done

case "$ac_online" in
    1)
        power_state=AC
        expected_usb=on
        expected_runtime=on
        ;;
    0)
        power_state=BATTERY
        expected_usb=auto
        expected_runtime=auto
        ;;
    *)
        power_state=UNKNOWN
        expected_usb=''
        expected_runtime=''
        warn 'could not determine AC/battery state'
        ;;
esac
info "power source: $power_state"

tlp_state=$(systemctl is-active tlp.service 2>&1) || true
if [[ "$tlp_state" == *'Failed to connect to system scope bus'* ]]; then
    info 'could not query TLP state from this session'
elif [[ "$tlp_state" == active ]]; then
    pass 'TLP is active'
else
    warn "TLP is $tlp_state; it cannot replace powertop runtime power tuning"
fi

echo
echo '--- USB controls ---'
usb_count=0
usb_bad=0
usb_denylist_found=0
for device in /sys/bus/usb/devices/*; do
    [[ -f "$device/idVendor" && -f "$device/idProduct" ]] || continue
    [[ -r "$device/power/control" ]] || continue

    usb_count=$((usb_count + 1))
    vendor_product="$(read_value "$device/idVendor"):$(read_value "$device/idProduct")"
    actual=$(read_value "$device/power/control")
    expected="$expected_usb"

    if [[ "$vendor_product" == 17ef:60a9 ]]; then
        expected=on
        usb_denylist_found=$((usb_denylist_found + 1))
    fi

    if [[ -n "$expected" && "$actual" != "$expected" ]]; then
        warn "$vendor_product at ${device##*/}: power/control=$actual (expected $expected)"
        usb_bad=$((usb_bad + 1))
    fi
done

if (( usb_count == 0 )); then
    info 'no USB devices with readable power/control found'
elif (( usb_bad == 0 )); then
    pass "$usb_count USB devices match the current power policy"
fi

if (( usb_denylist_found > 0 )); then
    pass "USB denylist device 17ef:60a9 is present and checked"
else
    info 'USB denylist device 17ef:60a9 is not currently connected'
fi

echo
echo '--- PCI runtime power management ---'
pci_count=0
pci_bad=0
for control in /sys/bus/pci/devices/*/power/control; do
    [[ -r "$control" ]] || continue
    pci_count=$((pci_count + 1))
    actual=$(read_value "$control")
    if [[ -n "$expected_runtime" && "$actual" != "$expected_runtime" ]]; then
        if (( pci_bad < 12 )); then
            warn "${control%/power/control}: power/control=$actual (expected $expected_runtime)"
        fi
        pci_bad=$((pci_bad + 1))
    fi
done

if (( pci_count == 0 )); then
    info 'no PCI runtime power controls found'
elif (( pci_bad == 0 )); then
    pass "$pci_count PCI devices match the TLP runtime-PM policy"
else
    warn "$pci_bad of $pci_count PCI devices differ from the TLP runtime-PM policy"
fi

echo
echo '--- common powertop/TLP tunables ---'
if [[ -r /sys/module/snd_hda_intel/parameters/power_save ]]; then
    info "snd_hda_intel.power_save=$(read_value /sys/module/snd_hda_intel/parameters/power_save)"
fi

if [[ -r /sys/module/iwlwifi/parameters/power_save ]]; then
    info "iwlwifi.power_save=$(read_value /sys/module/iwlwifi/parameters/power_save)"
fi

if [[ -r /sys/module/pcie_aspm/parameters/policy ]]; then
    info "pcie_aspm.policy=$(read_value /sys/module/pcie_aspm/parameters/policy)"
fi

epp_values=''
for epp in /sys/devices/system/cpu/cpufreq/policy*/energy_performance_preference; do
    [[ -r "$epp" ]] || continue
    value=$(read_value "$epp")
    case " $epp_values " in
        *" $value "*) ;;
        *) epp_values+=" $value" ;;
    esac
done
if [[ -n "$epp_values" ]]; then
    info "CPU energy_performance_preference:$epp_values"
fi

echo
if (( warnings == 0 )); then
    pass 'No replacement gaps detected'
    exit 0
else
    warn "$warnings issue(s) need attention"
    exit 1
fi
```

### Idle power measurement

Script: `/home/ayu/.local/bin/idle-power`

Run after closing all apps to measure true idle power and find culprits:
```
idle-power
```

Does two 30s phases:
1. **turbostat** — CPU/package power breakdown (PkgWatt, CorWatt, GFXWatt, C-states)
2. **powertop** — device-level power usage + wakeup culprits

Output to `/tmp/idle-power-<timestamp>/` with summary showing:
- **Battery discharge vs PkgWatt gap** — unaccounted power (display, WiFi, NVMe, platform)
- **Device Power Usage** — which devices are active (Display backlight, NVMe, WiFi, Ethernet)
- **Untunable Issues** — devices missing runtime PM (e.g. I2C adapters)
- **Powertop Suggestions** — tunables to apply (auto-tune)

Target: <3W PkgWatt, <6W total discharge at true idle on battery.

Biggest idle culprits (typical):
  - Display backlight: ~1-3W
  - WiFi (iwlwifi): ~0.5W
  - NVMe: ~0.3W
  - Ethernet (r8169): ~0.5W (if link active)
  - I2C no-runtime-PM: ~0.1W (many devices, minor each)
- **Busy% / Bzy_MHz** — CPU utilization

Target: <3W PkgWatt at true idle (all apps closed, on battery).

**Why utilization-based over input-based:**

### Dirty writeback aggregation — reduce disk I/O

**Source:** [Arch Wiki — Power management / Writeback Time](https://wiki.archlinux.org/title/Power_management#Writeback_Time)

File: `/etc/sysctl.d/99-vm-dirty.conf`
```
vm.dirty_writeback_centisecs = 6000
vm.dirty_expire_centisecs = 12000
```
Increases writeback interval from 5s to 60s — aggregates disk writes into fewer, larger
I/O bursts, allowing the NVMe to stay in deeper power states longer.

### USB autosuspend + LPMD switching — udev rules + script

**Background:** Inline shell with `$` variables in `RUN=` keys stopped working with
systemd-udevd >= v255 — it treats `$` as its own substitution format, causing
`invalid substitution type` errors. Moved to a standalone script.

File: `/etc/udev/rules.d/99-usb-power.rules`
```
# AC: USB on, LPMD OFF (all cores, full perf)
ACTION=="add|change", SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="1", RUN+="/usr/local/bin/usb-power-switch on"

# BAT: USB auto, LPMD AUTO (util-based, exits LP when >25% CPU)
ACTION=="add|change", SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="0", RUN+="/usr/local/bin/usb-power-switch auto"
```

File: `/usr/local/bin/usb-power-switch`
```sh
#!/bin/sh
state=${1:-$(sed 's/1/on/; s/0/auto/' /sys/class/power_supply/ADP1/online)}
for f in /sys/bus/usb/devices/*/power/control; do
    echo "$state" > "$f" 2>/dev/null
done
for d in /sys/bus/usb/devices/*/; do
    idVendor=$(cat "$d/idVendor" 2>/dev/null)
    idProduct=$(cat "$d/idProduct" 2>/dev/null)
    case "$idVendor:$idProduct" in
        17ef:60a9) echo on > "$d/power/control" 2>/dev/null ;;
    esac
done
[ "$state" = "on" ] && /usr/bin/intel_lpmd_control OFF || /usr/bin/intel_lpmd_control AUTO
```

Script auto-detects AC state when called without an argument 
(`./usr/local/bin/usb-power-switch` with no arg reads ADP1/online).

**Install note:** `/usr/local/bin/usb-power-switch` must be a real file (not a
symlink into `/home`): systemd-udevd runs with `PrivateMounts=yes` and cannot
pin/exec a callout binary reached through a symlink into a protected home dir
(`Failed to find and pin callout binary`). Copy it instead of symlinking:
```
sudo install -o root -g root -m 0755 \
  ~/.local/bin/usb-power-switch \
  /usr/local/bin/usb-power-switch
sudo udevadm control --reload-rules
```
Keep `~/.local/bin/usb-power-switch` (tracked in this repo) as the source and
run the `sudo install` command again every time you edit it so the system copy
stays updated.

**Blacklisting devices from USB autosuspend (denylist):**

Devices on the denylist stay `control=on` even on battery — they never suspend.

1. Find the vendor:product ID:
   ```
   usb-list
   ```
   → Output: `17ef:60a9  Lenovo Essential Wireless Keyboard and Mouse Combo`

2. Add it to the `case` pattern in `/usr/local/bin/usb-power-switch`:
   ```sh
   case "$idVendor:$idProduct" in
       17ef:60a9) echo on > "$d/power/control" 2>/dev/null ;;  # Lenovo keyboard/mouse
       NEWID:xxxx) echo on > "$d/power/control" 2>/dev/null ;;  # your device name
   esac
   ```

3. Apply without rebooting:
   ```
   sudo /usr/local/bin/usb-power-switch auto
   ```

4. Verify it's working:
   ```
   usb-power-watch
   ```
   → The device should show `on` + `active` even when battery idle.

The script's denylist loop runs after the main `on`/`auto` assignment, so it
overrides battery state to keep those devices awake. Remove a line from the
`case` pattern to allow that device to suspend normally.

### HP platform profile switching on AC/battery — udev rule

**Why:** The `hp-wmi` platform profile (`performance`/`balanced`/`quiet`/`cool`)
controls CPU/GPU power limits, fan behavior and heat. Leaving it on
`performance` all the time drains battery and runs hotter/louder even when idle.
This laptop has no `low-power` profile; `cool` is the available battery-saving
profile, while `performance` is intended for gaming/heavy work on AC.

**What it does:** A udev rule watches the AC adapter (`power_supply` mains). When
unplugged (`online==0`) it writes `cool` to the HP platform profile sysfs
node. (Optionally add a plugged-in line to restore `balanced`/`performance`.)

**Files:**

Project file: `HPOmen-linux/data/99-victus-profile.rules`
```
# Victus Control: switch HP platform profile based on AC power state
ACTION=="add|change", SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="0", RUN+="/bin/sh -c 'echo cool > /sys/devices/platform/hp-wmi/platform-profile/platform-profile-0/profile'"
```

Install (system):
```
sudo install -m 0644 data/99-victus-profile.rules /etc/udev/rules.d/99-victus-profile.rules
sudo udevadm control --reload-rules
```

Verify current active profile:
```
cat /sys/devices/platform/hp-wmi/platform-profile/platform-profile-0/profile
```

Switch manually:
```
echo balanced    | sudo tee /sys/devices/platform/hp-wmi/platform-profile/platform-profile-0/profile
echo cool        | sudo tee /sys/devices/platform/hp-wmi/platform-profile/platform-profile-0/profile
echo performance | sudo tee /sys/devices/platform/hp-wmi/platform-profile/platform-profile-0/profile
```

Note: `victus-probe snapshot` / `inventory` also reports `active_hardware_profile`
and `active_fan_mode` by reading these same sysfs files (no daemon state).

**Boot-time service** (udev only fires on AC *changes*, so at boot if AC is already 
plugged no event occurs and USB stays in `auto` — this sets the initial state):
File: `/etc/systemd/system/usb-power-boot.service`
```ini
[Unit]
Description=Set USB power control based on AC state at boot
After=sysinit.target intel_lpmd.service
Wants=intel_lpmd.service

[Service]
Type=oneshot
ExecStart=/usr/local/bin/usb-power-switch
RemainAfterExit=yes

[Install]
WantedBy=basic.target
```

Calls the script without args → auto-detects ADP1. Overhead: ~12ms wall, ~97ms CPU, 
3.5MB peak once at boot, zero runtime footprint. `Wants=intel_lpmd.service` ensures 
the script's `intel_lpmd_control` call doesn't race against LPMD startup.

`lpmd-power-state.service` was removed because it duplicated the LPMD call already
made by `usb-power-switch`. Running both at boot caused concurrent D-Bus requests;
the loser was rate-limited and `usb-power-boot.service` failed. The boot service is
now the single initializer for both USB power and LPMD state.

**Effect:**
| State | USB autosuspend | Denylist (mouse) | LPMD |
|---|---|---|---|
| AC (charging) | Off (all `on`) | Off | OFF → all 12 cores |
| Battery idle | On (`auto`) | Stays `on` | AUTO → LP mode (E-cores 8-11 via cgroups) |
| Battery load (>40% sustained) | On (`auto`) | Stays `on` | AUTO → normal (all 12 cores, 1s hysteresis) |

TLP has `USB_AUTOSUSPEND=0` so it doesn't interfere.
LPMD config has `<Mode>0</Mode>` (OFF default), and the udev rules plus boot service
override it according to the current AC/battery state.

### Audio codec power saving — `snd_hda_intel.power_save`

The HDA audio codec (ALC245) can power down its DAC/ADC, amps, and internal
clocks when idle. `power_save=N` sets the idle timeout in seconds before the
codec enters D3 (power-off) state.

Set via kernel cmdline in `/etc/default/limine`:
```
snd_hda_intel.power_save=10
```

After 10s of silence → codec sleeps. First playback wakes it in ~50ms
(imperceptible). TLP's `SOUND_POWER_SAVE=1` in `/etc/tlp.conf` also writes
to the same sysfs parameter (`/sys/module/snd_hda_intel/parameters/power_save`)
with a 1s timeout — either way works.

To check current value:
```
cat /sys/module/snd_hda_intel/parameters/power_save
```

A value of `0` disables power saving (no clicks/pops on resume, used on AC by
the ALSA udev rule in `/usr/lib/udev/rules.d/20-audio-pm.rules`).

### Bluetooth — `rfkill block` persists across reboots

`rfkill block bluetooth` disables the radio completely (~0W). State is saved by
`systemd-rfkill.service` and restored on next boot. No udev rules or scripts needed.

- Disable: `rfkill block bluetooth` (one time, persists)
- Enable: `rfkill unblock bluetooth` (until next reboot or manual block)
- Check: `rfkill list bluetooth`

No auto-management — never force-disconnects an active BT device.

### Kernel cmdline cleanup
Removed redundant `nmi_watchdog=0` (already covered by `nowatchdog`).

---
## Suspend & Hibernate

### Lid close — screen off only
File: `/etc/systemd/logind.conf`
```
HandleLidSwitch=ignore
```
Apply: `sudo systemctl restart systemd-logind`

### NVIDIA — hibernate compatibility / skip VRAM preservation

> Note: the stale `NVreg_UsePageAttributeTable=0` option was removed from
> `/etc/modprobe.d/nvidia.conf` (kernel ignores it; only log noise). The
> active options are listed below.

The NVIDIA driver was aborting hibernate with `FBSR: could not reserve space for
video memory preservation`. Disable NVIDIA's VRAM-preservation path so the
kernel can complete hibernation:

File: `/etc/modprobe.d/nvidia.conf`
```
options nvidia NVreg_EnableS0ixPowerManagement=1
options nvidia NVreg_PreserveVideoMemoryAllocations=0
```

Apply the module option and rebuild the initramfs:
```bash
grep -q '^options nvidia .*NVreg_PreserveVideoMemoryAllocations=0' /etc/modprobe.d/nvidia.conf || sudo sed -i '/^options nvidia NVreg_EnableS0ixPowerManagement=/a options nvidia NVreg_PreserveVideoMemoryAllocations=0' /etc/modprobe.d/nvidia.conf
sudo mkinitcpio -P
sudo reboot
```

After reboot, verify it is loaded:
```bash
cat /sys/module/nvidia/parameters/NVreg_PreserveVideoMemoryAllocations
```
Expected output: `N`.

### i915 — PSR re-enabled with custom VBT

PSR was disabled (`i915.enable_psr=0`) due to AUX channel errors causing a 30s eDP link training loop on resume. A custom VBT (`/lib/firmware/i915/modified_vbt`) was created to fix the panel timing parameters (AUX timeouts, power sequencing, vswing levels).

**Fixed with custom VBT:** PSR re-enabled at `i915.enable_psr=2`, DC states stay disabled (`i915.enable_dc=0`).

| Metric | PSR off | PSR on + custom VBT |
|---|---|---|
| PSR AUX errors/boot | 0 | **0** |
| Suspend time | ~11s | **~13s** |
| Idle power | ~7.1W | **~4.4W** |

The custom VBT eliminated all PSR AUX errors. The 2s extra suspend time (vs PSR off) is the i915 driver waiting for the panel's PSR hardware to quiesce before shutting off the display pipeline — a panel-level limitation, not a driver bug.

**VBT details:**
- Platform: ALDERLAKE-P
- BDB version: 251
- Panel: LFP1 (internal BOE display) via eDP
- Key PSR timings: TP1 wakeup 200µs, TP2/TP3 200µs, PSR2 2500µs
- Panel power sequence: T1-T3=2000ms, T8=10ms, T9=2000ms, T10=500ms, T11-T12=5000ms

Decode:
```bash
intel_vbt_decode /lib/firmware/i915/modified_vbt
```

### Hibernate swap device
Swap UUID: `89bc64d4-f652-4586-bb5a-35b6ffa13719` (`/dev/nvme0n1p6`)

Kernel cmdline includes `resume=UUID=...` for hibernation image detection.

### Silent resume (suppress cold-boot message)
The `systemd-hibernate-resume.service` prints "Unable to resume from device" on every cold boot. Two layers suppress it:

**Initramfs** — wraps the binary to redirect output:
File: `/etc/initcpio/install/silent-resume`
```bash
build() {
    mv "$BUILDROOT/usr/lib/systemd/systemd-hibernate-resume" \
       "$BUILDROOT/usr/lib/systemd/systemd-hibernate-resume.real"
    cat > "$BUILDROOT/usr/lib/systemd/systemd-hibernate-resume" << 'WRAPPER'
#!/bin/sh
exec /usr/lib/systemd/systemd-hibernate-resume.real "$@" >/dev/null 2>&1
WRAPPER
    chmod +x "$BUILDROOT/usr/lib/systemd/systemd-hibernate-resume"
}
```
Hook added to mkinitcpio.conf: `HOOKS=(... resume silent-resume filesystems)`

**Main system** — drop-in silences stdout/stderr:
File: `/etc/systemd/system/systemd-hibernate-resume.service.d/silent.conf`
```
[Service]
StandardOutput=null
StandardError=null
```

The resume check still runs — if a hibernation image exists, it resumes; if not, it exits silently.

---

## Btrfs & Snapshots — disk usage cleanup

Root `/` is btrfs on `/dev/nvme0n1p7` (`subvol=/@`, plus `@root @srv @cache @tmp @log`); `/home` is a **separate btrfs** on `/dev/nvme0n1p5` (`subvolid=5`). Both mount `compress=zstd:1,ssd,discard=async,noatime`. Snapshots live in `/.snapshots`; there is **no `btrfs cleanup` command** — cleanup means deleting data/snapshots, pruning caches, TRIM, and (only rarely) balance.

**Snapshot policy: manual only.** `/etc/snapper/configs/root`: `TIMELINE_CREATE="no"`, `NUMBER_LIMIT="2-50"`, `NUMBER_LIMIT_IMPORTANT="4-15"`, `EMPTY_PRE_POST_CLEANUP="yes"`, `EMPTY_PRE_POST_MIN_AGE="1800"`. Automatic per-pacman pre/post snapshots are off via `/etc/snap-pac.ini` (`[root] snapshot = false`) plus masked snap-pac hooks in `/etc/pacman.d/hooks` (see below); `SNAPPER_CONFIGS="root"` in `/etc/conf.d/snapper`. Manual snapshot: `sudo snapper -c root create -d "before X" && sudo limine-snapper-sync`.

### Pacman snapshots + Limine sync — disabled (2026-12-15)

`snap-pac` creates a pre/post snapshot pair on every pacman transaction, and the
Snapper plugin runs `limine-snapper-sync` after each snapshot, rewriting
`/boot/limine.conf`. On 2026-12-13 a `snap-pac` reinstall reset
`/etc/snap-pac.ini` to the package default, silently re-enabling this
(snapshots 34–40; two Limine writes per transaction). It is now disabled in
three layers.

**1. Mask the pacman hooks in `/etc`.** Hooks in `/etc/pacman.d/hooks` override
the package-owned copies in `/usr/share/libalpm/hooks`, so `snap-pac` updates
cannot re-enable them:

```bash
sudo mkdir -p /etc/pacman.d/hooks
sudo ln -sf /dev/null /etc/pacman.d/hooks/05-snap-pac-pre.hook
sudo ln -sf /dev/null /etc/pacman.d/hooks/zz-snap-pac-post.hook
```

**2. Set the config false and keep it user-modified.** Because the file no
longer matches the package checksum, future `snap-pac` updates write
`/etc/snap-pac.ini.pacnew` instead of overwriting it:

```ini
[root]
snapshot = false
```

**3. Disable the Limine watcher:**

```bash
sudo systemctl disable --now limine-snapper-sync.service
```

The watcher was mostly a no-op here (`inotifywait` is not installed, so it
exited immediately at boot), but disabling it keeps boot clean. The Snapper
plugin (`/usr/lib/snapper/plugins/10-limine-snapper-sync`) still calls
`limine-snapper-sync` when a snapshot is created/deleted manually, so manual
snapshots still get Limine boot entries. `snapper-cleanup.timer` also still
calls `limine-snapper-sync` after its hourly cleanup.

**Verify:**

```bash
grep -A18 '^\[root\]' /etc/snap-pac.ini | grep '^snapshot'   # snapshot = false
ls -l /etc/pacman.d/hooks/05-snap-pac-pre.hook \
      /etc/pacman.d/hooks/zz-snap-pac-post.hook             # -> /dev/null
systemctl is-enabled limine-snapper-sync.service            # disabled
systemctl is-active  limine-snapper-sync.service            # inactive
pacman -Qkk snap-pac | grep snap-pac.ini                    # modified (expected)

# after the next real pacman transaction:
tail -40 /var/log/pacman.log | grep -E 'snap-pac|limine-snapper'   # expect nothing
```

> **Do not mask `90-mkinitcpio-install.hook` or `80-limine-efi-deploy.hook`.**
> Those rebuild the initramfs and deploy Limine after kernel/EFI updates; they
> are required for booting and are unrelated to snapshot sync.

> **⚠️ `cachyos-snapper-support` resets `/etc/snapper/configs/root`.** Its
> `pre_remove` deletes the config and `post_install` recreates it from
> `/etc/snapper/config-templates/cachyos-root`, so `NUMBER_LIMIT` and
> `NUMBER_LIMIT_IMPORTANT` revert to the template defaults (`2-50`, `4-15`).
> Back it up before upgrading that package:
> ```bash
> sudo cp -a /etc/snapper/configs/root /root/snapper-root.conf.bak
> ```
> Restore the old cap if wanted:
> ```bash
> sudo snapper -c root set-config NUMBER_LIMIT=2-20 NUMBER_LIMIT_IMPORTANT=4-15
> ```

> **Pacman itself has no read-only mode for install/remove.** The writes after
> a transaction come from the hooks above. If the goal is to keep
> `/etc/pacman.conf` from being replaced, add `NoUpgrade = etc/pacman.conf`
> under `[options]` (or `sudo chattr +i /etc/pacman.conf`, undo with
> `chattr -i` before editing). Do not copy `/etc/pacman.conf.pacnew` over the
> file — it is vanilla Arch and lacks the CachyOS repos/multilib.

### Safe cleanup (no side effects beyond the deleted, rebuildable data)

```bash
df -h / /home
sudo btrfs filesystem usage /

# 1. snapshots — biggest win; only unique extents are freed
sudo snapper -c root list
sudo snapper -c root cleanup number          # prune to NUMBER_LIMIT (2-50; min age 30 min)
sudo snapper -c root cleanup empty-pre-post  # drop empty pre/post pairs
# targeted (review `list` first):
# sudo snapper -c root delete --sync <N> [<N>...]
sudo btrfs subvolume sync /                  # wait for async subvolume deletion

# 2. package cache — /var/cache is @cache subvol
sudo paccache -rk2                           # keep last 2 versions per package
sudo paccache -ruk0                          # drop cache of uninstalled packages

# 3. logs — /var/log is @log subvol
sudo journalctl --vacuum-size=200M

# 4. SSD TRIM (fstrim.timer already weekly; discard=async also active)
sudo fstrim -a

# 5. re-measure
sudo btrfs filesystem usage /
```

These never touch mounted subvolumes, chunk layout, or config. Do **not** `rm` inside `/.snapshots`, `btrfs subvolume delete` `/@` / `@root` / etc., or `btrfs check --repair` on a mounted fs.

### Reading `btrfs filesystem usage /`

| Field | Meaning |
|---|---|
| `Device size` | raw size of the partition(s) |
| `Device allocated` | raw space already carved into chunks = data + metadata (DUP ×2) + system (DUP ×2) |
| `Device unallocated` | raw space not yet assigned to any chunk; btrfs grows chunks from here on demand |
| `Device missing` / `Device slack` | absent devices / unusable alignment leftovers (0 on single device) |
| `Used` | physically occupied space, including the DUP metadata copy |
| `Free (estimated)` / `(min: …)` | writable data estimate; `min` is the pessimistic guarantee |
| `Free (statfs, df)` | what `df -h` reports |
| `Data ratio` / `Metadata ratio` | copies per extent: `1.00` = single, `2.00` = DUP |
| `Global reserve` | metadata reserved for critical ops when nearly full |
| `Data,single: Size/Used (%)` | data chunks allocated / actually used inside them — this % is *chunk fullness*, not disk fullness |
| `Metadata,DUP: Size/Used` + device bytes | metadata chunks (logical / used) and the raw space they take (DUP → ×2) |
| `Unallocated:` | same as `Device unallocated`, per device |

### `btrfs balance -dusage=50` — what it does, when to use it

`btrfs balance` **relocates used blocks inside block groups (chunks)**, packing them together and freeing any chunk that becomes empty back to `Device unallocated`. With a usage filter it only processes chunks below a threshold:

- `-dusage=50` — only **data** chunks that are **less than 50% full**.
- `-musage=50` — same for **metadata**; `-usage` is the legacy alias for both.
- Effect: `Device allocated` ↓, `Device unallocated` ↑, layout compacted.
- It does **not** recompress or delete anything, and it does **not** directly raise `df` free space — `df` already counts free space inside allocated chunks. Its purpose is avoiding ENOSPC when `Device unallocated` is exhausted while chunks are half-empty.
- Run only after deletes, when `Device unallocated` is near zero and `Data,single Used(%)` is low:

```bash
sudo btrfs balance start -dusage=50 /   # raise to 80 and repeat if needed
sudo btrfs balance status /
sudo btrfs balance cancel /             # abort
```

Never run unfiltered `sudo btrfs balance start /`, never `-dusage=100`, and never `btrfs filesystem defragment -r /` (breaks CoW sharing with snapshots and can increase usage; defrag single files only, never `/.snapshots`). On this laptop: 30 GiB root, `Device unallocated ≈ 15 GiB` → balance not needed.

### Automatic cleanup already in place

| Mechanism | Schedule | Does |
|---|---|---|
| `snapper-cleanup.timer` | hourly (`OnBootSec=10m`, then every 1h) | `snapper cleanup` per config (`number` + `empty-pre-post`), then `limine-snapper-sync` |
| `fstrim.timer` | weekly | TRIM both btrfs disks |
| `discard=async` mount option | continuous | async discard on free |
| `snapper-timeline`, `snapper-boot`, `snapper-backup` timers | disabled | no automatic snapshot creation |
| `btrfs-scrub@.timer` | disabled | manual integrity check: `sudo btrfs scrub start /` (`sudo btrfs scrub status /`) |
| btrfs balance / btrfsmaintenance | not scheduled | manual only (see above) |

Deleting snapshots is asynchronous — after `snapper delete`, run `sudo btrfs subvolume sync /` before re-measuring. Space is only returned for extents not shared with other snapshots.

---
## Shutdown

### nvidia-persistenced — 10s+ delay fix
**Problem:** nvidia-persistenced ignores SIGTERM during shutdown; systemd waits 90s default.

**Fix:** `TimeoutStopSec=3` via drop-in.

File: `/etc/systemd/system/nvidia-persistenced.service.d/override.conf`
```
[Service]
TimeoutStopSec=3
```

---
## Config File Reference

### Kernel cmdline template
`/etc/default/limine`:
```
ESP_PATH="/boot"
KERNEL_CMDLINE[default]+="nvidia-drm.modeset=1 quiet nowatchdog i915.enable_psr=2 i915.enable_fbc=1 i915.enable_dc=0 iwlwifi.power_save=1 rw rootflags=subvol=/@ root=UUID=f7d828f3-6031-4f9b-a164-fed7f21a082b tpm_tis.interrupts=0 resume=UUID=89bc64d4-f652-4586-bb5a-35b6ffa13719 i915.vbt_firmware=i915/modified_vbt nvme_core.default_ps_max_latency_us=0 snd_hda_intel.power_save=10"
BOOT_ORDER="*, *lts, *fallback, Snapshots"
```
Apply: `sudo limine-update`


### NVIDIA GPU runtime PM
`/etc/udev/rules.d/80-nvidia-pm.rules`:
```
ACTION=="bind", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x030000", TEST=="power/control", ATTR{power/control}="auto"
ACTION=="bind", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x030200", TEST=="power/control", ATTR{power/control}="auto"
ACTION=="unbind", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x030000", TEST=="power/control", ATTR{power/control}="on"
ACTION=="unbind", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x030200", TEST=="power/control", ATTR{power/control}="on"
```

### Active services
- `auto-cpufreq` — CPU governor (powersave on battery)
- `nvidia-powerd` — NVIDIA dynamic power management
- `nvidia-persistenced` — NVIDIA persistence daemon
- `tlp` — power management (AC/battery profiles)

### UPower override
`/etc/systemd/system/upower.service.d/override.conf`:
```
[Service]
Type=simple
```

---
## hyprwhspr-rs (Voice Dictation)

Config: `.config/hyprwhspr-rs/config.jsonc`

GPU vs CPU toggle — change `gpu_layers`:
```jsonc
"gpu_layers": 0,   // CPU only (recommended — less battery, fast enough)
"gpu_layers": 999, // GPU via Vulkan (faster but drains battery)
```

For tiny.en model, CPU transcribes 1min audio in ~800ms. GPU saves ~550ms but draws 30-60W extra. No real-world difference for dictation.

---
---
## Battery Impact of Changes
| Change | Impact | Why |
|---|---|---|
| `systemd` → `base+udev` | None | Initrd only runs at boot |
| Removed `keyboard`+`keymap` | None | Initrd-only hooks |
| `COMPRESSION="cat"` | None | <10ms extra I/O on NVMe |
| `tpm_tis.interrupts=0` | Slightly positive | Fewer IRQs |
| `pcie_aspm=force` removed | Minimal | BIOS enables ASPM for working devices; TLP tunes policy |
| `nvme_core.default_ps_max_latency_us=0` | Positive | NVMe enters deepest idle power state |
| `TimeoutStopSec=3` services | None | Shutdown-only change |
| Masked `systemd-userdbd` + socket | None | Service removal — no runtime impact |
| Masked `lvm2-monitor` | None | Service removal — no runtime impact |
| `DefaultDependencies=no` nvidia-persistenced | None | Service still starts, just not on critical chain |
| `i915.enable_psr=2` with custom VBT | Positive | iGPU enters RC6 idle, saves ~2.7W at idle |
| `intel_lpmd` BalancedDef=0 | Positive | Utilization-based P-core parking on battery, E-cores only below 30% util (~1-2W saving) |
| `vm.dirty_writeback_centisecs=6000` | Slightly positive | Aggregates disk I/O, NVMe stays in deep power states longer |
| USB + LPMD udev switching | Positive | USB autosuspends on battery (~0.1-0.3W). LPMD parks P-cores under 30% util (~1-2W), wakes them above 40% sustained. |
| Bluetooth `rfkill block` | Positive (when off) | Radio fully disabled (~0W). Persists across reboots. Manual toggle — never force-disconnects. |
