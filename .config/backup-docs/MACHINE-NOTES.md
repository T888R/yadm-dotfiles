# MACHINE-NOTES — special surgery on this machine

Re-installation needs more than packages. Everything below was hand-done and is
restored from `ServerData/arch/system/<date>/` (i.e. `/etc` + `/boot`) unless a
manual step is listed. Companion guide: `RESTORE.md` in the same directory.

## Hardware

- Framework AMD laptop, INSYDE UEFI 2.90, Secure Boot **disabled**, TPM2 present.
- 3.6 TB NVMe (`nvme0n1`): `p1` 1 GB EFI (vfat, `5C14-DD1C`), `p2` root ext4.
- 4 GB zram swap (`zram0`). Wired via USB ethernet (`enp195s0f0u2`) + `wlan0`.

## Kernel

- Running: **linux-zen** (e.g. 7.3.6-zen1-1-zen); also linux + linux-lts installed.
- Bootloader: **systemd-boot** (`grub` package also present but unused).
  Entries live in `/boot/loader/` + `/boot/loader/entries/`.
- Kernel cmdline (from `/proc/cmdline` — the recovery source of truth):

  ```
  quiet root=PARTUUID=6faf6c44-6c8d-42b4-aabe-82c45299ffc1 zswap.enabled=0
  rw rootfstype=ext4 amdgpu.runpm=0 amdgpu.dcdebugmask=0x410
  ```

  - `zswap.enabled=0` — zswap deliberately off
  - `amdgpu.runpm=0`, `amdgpu.dcdebugmask=0x410` — AMD display/power quirks
- mkinitcpio: `HOOKS=(base systemd autodetect microcode modconf kms keyboard
  sd-vconsole block filesystems fsck)`; microcode: `amd-ucode.img` in `/boot`.

## /etc/modprobe.d (do not skip on reinstall)

| File | Effect |
|---|---|
| `amd-bar-fix.conf` | `options amdgpu vis_vramlimit=256` (BAR fix) |
| `amd-egpu-pcie-speed.conf` | `options amdgpu pcie_gen_cap=0x80000` (external GPU PCIe speed lock) |
| `framework-amd-audio.conf` | blacklist `snd_acp_mach`, `snd_acp_legacy_mach`, `snd_soc_nau8821`; `options snd-hda-intel model=laptop-amic` (Framework AMD audio fix) |

## Audio (PipeWire)

- Stack: pipewire + pipewire-alsa + wireplumber; no PulseAudio server.
- `/etc/systemd/system/alsa-after-pipewire.service` — runs `alsactl init` as
  root after graphical target. Must be **enabled** after restore:
  `sudo systemctl enable alsa-after-pipewire.service`.
- EasyEffects presets: tracked in yadm (`.config/easyeffects/db/*`).

## Music production

- Ableton via Wine: `~/.local/share/ableton-wine/`, anchored by user unit
  `~/.config/systemd/user/ableton-linkd.service` (Ableton Link daemon,
  `X-AbletonLinuxOwned=true`). Also Bitwig Studio, lsp-plugins, `.vst`/`.vst3`.
- User unit `graphical-session-marker.service` keeps
  `graphical-session.target` alive for the above.
- `realtime` group membership is required for low-latency audio (see groups).

## Desktop (Hyprland) / browsers

Thorium (`thorium-browser-avx2-bin`) defaults to the **X11/XWayland** backend.
Thunar is a native Wayland client, so dragging a file from Thunar onto an upload
drop zone in Thorium has to cross the Wayland↔X11 boundary and the drop never
lands. Brave already runs native Wayland, which is why it is unaffected.

Fix (verified 2026-12-09) — one line, no comments:

```
~/.config/thorium/thorium-flags.conf  →  --ozone-platform-hint=auto
```

- The path is **inside the profile dir**; the wrapper reads
  `$XDG_CONFIG_HOME/thorium/thorium-flags.conf`, not `~/.config/thorium-flags.conf`
  the way Brave does.
- **No `#` comments in that file.** Thorium's wrapper does
  `CHROME_USER_FLAGS="$(cat …)"` and then expands it unquoted, so there is no
  comment stripping — every word of a comment becomes an argument and opens junk
  startup tabs. (Brave's wrapper uses `mapfile`, which is why the heavily
  commented `~/.config/brave-flags.conf` is safe.)
- `-hint=auto` rather than `--ozone-platform=wayland` so it still starts outside
  a Wayland session.
- Needs a **full quit and relaunch** of all windows. Verify with:
  `hyprctl clients -j | jq -r '.[] | select(.class|test("horium")) | .xwayland'`
  → want `false`. Undo: delete the file and restart.
- Side effects of going native Wayland: the file picker moves to
  xdg-desktop-portal (`~/.config/xdg-desktop-portal/portals.conf` is
  `hyprland;gtk`; the Hyprland backend has no FileChooser, so GTK serves it),
  and the GPU path changes — `chrome://gpu` Video Decode is worth a glance.
  Do **not** expect VA-API flags to fix DRM playback; see below.

### Netflix stutter in Brave — block AV1, not a VA-API problem

VA-API flags do **not** help DRM video. Netflix's key system on Linux is
`com.widevine.alpha` with `SW_SECURE_DECODE`, which mandates a software decode
path regardless of flags (measured and written up in
`~/Documents/fireface-ucx2-linux/CHANGES-AND-PERSISTENCE.md`, "What is left is
not an audio problem"). Netflix now serves AV1, and 1080p AV1 in software
(dav1d) loaded this machine enough to disrupt audio on *every* output device —
which is what sent me through the whole Fireface/PipeWire investigation. The
audio stack was never the cause.

The fix is a userscript that refuses AV1 probes so Netflix falls back to VP9,
which is in the CDM's codec list and far cheaper in software:

```
~/Documents/fireface-ucx2-linux/netflix-block-av1.user.js   (tracked in yadm)
```

Measured, same title, same CDM 4.10.3112.0:

| Browser | Dropped frames |
|---|---|
| Brave / Chromium 158 | 20 of 4262 → audible stutter |
| Thorium / Chromium 138 | 2 of 742 → clean |

Install in Brave via **Violentmonkey** (`jinjaccalgkegednnccohejagnlnfdag`,
2.50.0 at time of writing — already installed, with this script loaded):

1. Add Violentmonkey from the Chrome Web Store.
2. **Enable `Allow User Scripts`** at `chrome://extensions/?id=jinjaccalgkegednnccohejagnlnfdag`
   → Details. Violentmonkey is Manifest V3 and requests the `userScripts`
   permission, so from Chromium 138 this per-extension toggle replaced the old
   global Developer Mode switch. **New installs default to off, and the failure
   is silent** — the dashboard opens, the script is listed and enabled, and
   nothing runs (`chrome.userScripts` is simply `undefined`). This is the step
   to check first after any reinstall or profile rebuild.
3. Violentmonkey dashboard → **+** → paste the file contents → save.
4. Verify: reload Netflix, `Ctrl+Shift+Alt+D`, Video Track codec should read
   `vp09.*` rather than `av01.*`. The script also logs
   `[block-av1] AV1 probes refused so far: N` to the console after 8 s.

Scope note: Hulu and Crunchyroll were clean without this; only Netflix needed
it. Tampermonkey works too, same toggle requirement.

### Backup exceptions for the two files above

Both live in trees RESTORE.md excludes by design, so they are tracked in yadm
explicitly:

- `~/.config/thorium/thorium-flags.conf` — inside a browser profile dir.
- `~/Documents/fireface-ucx2-linux/netflix-block-av1.user.js` — inside
  `~/Documents`. Note the surrounding audio write-ups in that directory are
  **not** tracked.

### Brave VA-API flags — ordinary video only

`~/.config/brave-flags.conf` is tracked in yadm (it sits at the top of
`.config`, not in a profile dir, so it needs no exception). Contents:

```
--enable-features=VaapiVideoDecoder,VaapiVideoDecodeLinuxGL
--disable-features=UseChromeOSDirectVideoDecoder
```

Measured 2026-12-08: Brave went from 228–548% CPU with `chrome://gpu` Video
Decode = software, to 88% CPU with Video Decode = HARDWARE. **Non-DRM video
only** — the Netflix/Widevine path above is unaffected by these.

- The file is the whole mechanism; verified against the running process, there
  is no companion env var or `.desktop` override. Brave's wrapper reads it with
  `mapfile`, so the extensive comments in it are safe (unlike Thorium's — see
  above).
- Decode lands on the eGPU because it follows the GL device, and the eGPU drives
  the displays; before that it ran on the iGPU and paid a cross-GPU copy. No
  flag names a render node, so the file's warning about node numbers
  renumbering across reboots is a verification aid rather than a breakage risk.
  As of 2026-12-09: `renderD128` → `0000:c1:00.0` (iGPU), `renderD129` →
  `0000:64:00.0` (eGPU).

## Groups (user `t8`)

```
t8 libvirt realtime docker kvm wheel uinput
```

Restore with: `sudo usermod -aG libvirt,realtime,docker,kvm,wheel,uinput t8`

## udev

- `/etc/udev/rules.d/99-uinput.rules`: `KERNEL=="uinput", GROUP="uinput", MODE="0660"`.

## Virtualization / containers

- libvirt + kvm groups; `/etc/libvirt` is in the system backup. **VM disk
  images in `/var/lib/libvirt` are NOT backed up** (heavy, by design).
- Docker: `/etc/docker` config is backed up; images/volumes are NOT.

## Networking

- NetworkManager; connection profiles (incl. Wi-Fi PSKs) live in
  `/etc/NetworkManager/system-connections` — included in the system backup.
- Cloudflare Access tunnels: `ssh.t8rclub.com`, `git-ssh.t8rclub.com` via
  `cloudflared access`; machine tokens in `~/.cloudflared/` (in the encrypted
  yadm archive). GitHub SSH uses `~/.ssh/id_ed25519.GitHub`.
- NAS: `nas.lan` (10.20.30.200) — Apple M2 Mac mini, SMB share `ServerData`,
  SSH user `mini` (key `~/.ssh/id_ed25519`). Both volumes APFS-encrypted.

## yadm quirks

- Repo config sets `status.showuntrackedfiles=no` — untracked files are
  invisible in `yadm status`. To see them:
  `git --git-dir=~/.local/share/yadm/repo.git status -unormal`.
- Secrets (ssh/gpg/pass/cloudflared/aws/docker) are **not** tracked directly;
  they ride in the encrypted archive `.local/share/yadm/archive`
  (`yadm encrypt` / `yadm decrypt`, recipient GPG key
  `1BA0662FA93EAE0FBE7D69009D1ECA8BC40F9DCF`).
- Remotes: `origin` (GitHub), `gitea` (git-ssh.t8rclub.com via tunnel),
  `serverdata` (bare repo on the NAS disk itself).
