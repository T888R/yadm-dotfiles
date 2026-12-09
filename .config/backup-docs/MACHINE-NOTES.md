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
  and the GPU path changes — recheck `chrome://gpu` Video Decode against the
  VA-API flags documented in `~/.config/brave-flags.conf`.

Backup exception: this file lives in a browser profile dir, which RESTORE.md
excludes by design, so it is tracked in yadm explicitly. `~/.config/brave-flags.conf`
is **not** tracked — the VA-API/eGPU measurements in its comments exist only on
this disk.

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
