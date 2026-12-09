# RESTORE.md — recovering this Arch install from ServerData

Backup lives on the Mac mini (`nas.lan`, 10.20.30.200), share `ServerData`
(2 TB APFS, encrypted at rest). Three access routes:

| Route | How |
|---|---|
| SSH | `ssh mini@nas.lan` (key `~/.ssh/id_ed25519`) |
| SMB from Linux | `mount -t cifs //nas.lan/ServerData /mnt/nas -o user=mini` |
| SMB from macOS/Windows | Finder/Explorer → `smb://nas.lan/ServerData` |

## What is stored where

```
ServerData/
├── arch/
│   ├── system/<YYYY-MM-DD>/etc-boot.tar.zst  FULL-fidelity /etc + /boot
│   │                                         (incl. shadow, sudoers, crypttab,
│   │                                         libvirt VM defs)
│   ├── system/<YYYY-MM-DD>/{etc,boot}/       readable mirror for browsing
│   ├── system/latest -> <date>               newest snapshot
│   ├── RESTORE.md                            this file (refreshed each run)
│   ├── MACHINE-NOTES.md                      kernel/audio/udev/eGPU surgery
│   └── keys/gpg-key-backup.gpg               passphrase-protected GPG key
├── code/                                     mirror of ~/code (no node_modules…)
└── git/yadm-dotfiles.git                     bare repo: dotfiles + encrypted secrets
```

Same content also mirrored to: GitHub (`T888R/yadm-dotfiles`) and Gitea
(`git-ssh.t8rclub.com:t8-admin/yadm-dotfiles.git`).

## Scenario A — disk died, fresh machine

1. **Boot the Arch ISO**, get on Wi-Fi: `iwctl`, then `station wlan0 connect <ssid>`.

2. **Mount the backup:**
   ```
   mkdir -p /mnt/nas
   mount -t cifs //10.20.30.200/ServerData /mnt/nas -o user=mini
   ```

3. **Partition + format the new disk** (EFI 1 GB vfat + root ext4), then mount
   at `/mnt` (ESP at `/mnt/boot`).

4. **Install base system first** (pacstrap wants a clean target):
   ```
   pacstrap -K /mnt base linux-zen linux-firmware amd-ucode networkmanager \
       sudo pacman-contrib git rsync
   ```
   (Exact kernel choice is in MACHINE-NOTES.md; linux-zen is the daily driver.)

5. **Restore system files** (adjust `<date>` or use `latest`):
   ```
   sudo tar --zstd -xpf /mnt/nas/arch/system/latest/etc-boot.tar.zst \
        --numeric-owner -C /
   ```
   Run as root from the ISO with the new root mounted at `/` (or extract to
   `/mnt` after adjusting `-C`). This restores /etc and /boot with ownership
   intact — including `/etc/shadow`, `sudoers`, `crypttab`, NetworkManager
   profiles (Wi-Fi passwords), libvirt VM/network/storage defs, modprobe.d,
   udev rules, docker config, sshd, custom units
   (`alsa-after-pipewire.service`). The `etc/`+`boot/` plain directories next
   to the tar are a browsable copy of the readable subset only.

6. **Fix identifiers** — fresh formats get new UUIDs:
   - `blkid` the new partitions.
   - Edit `/mnt/etc/fstab`: replace UUIDs with the new ones.
   - Edit `/mnt/boot/loader/entries/*.conf`: replace
     `PARTUUID=6faf6c44-…` with the new root PARTUUID.
   (Alternative: set the *new* partitions' UUIDs equal to the old ones with
   `tune2fs -U` / `fatlabel`-style tools and skip editing.)

7. **Bootloader:**
   ```
   arch-chroot /mnt
   bootctl install            # ESP must be mounted at /boot
   systemctl enable alsa-after-pipewire.service NetworkManager
   exit
   ```

8. **Packages:** boot into the system, then:
   ```
   sudo pacman -S --needed - < ~/.config/package-lists/packages.txt
   ```
   Filter to available repo packages first if any names drift:
   `comm -12 <(pacman -Slq | sort -u) <(sort packages.txt)`.
   AUR/foreign: `.config/package-lists/packages-foreign.txt` via your helper
   (`yay`/`paru`).

9. **Keys → dotfiles (the order matters — chicken-and-egg breaker):**
   The yadm secrets archive is GPG-encrypted *to your key*, and the key lives
   inside the archive — so import the escape hatch first:
   ```
   # passphrase is whatever you set when creating it (also in Bitwarden)
   gpg --decrypt /mnt/nas/arch/keys/gpg-key-backup.gpg | gpg --import
   ```
   Then, offline-capable (no GitHub needed):
   ```
   yadm clone file:///mnt/nas/git/yadm-dotfiles.git
   yadm decrypt                 # restores .ssh, .gnupg, pass, cloudflared, .aws
   yadm bootstrap               # installs listed packages incl. AUR helper
   ```
   Online alternative: `yadm clone git@nas.lan:/Volumes/ServerData/git/yadm-dotfiles.git`
   (or the GitHub/Gitea remotes).

10. **Code:**
    ```
    mkdir -p ~/code && rsync -a /mnt/nas/code/ ~/code/
    ```
    Repos that had remotes can instead be re-cloned; the mirror also preserves
    untracked + uncommitted work.

11. **Post-restore checklist** (details in MACHINE-NOTES.md):
    - groups: `sudo usermod -aG libvirt,realtime,docker,kvm,wheel,uinput t8`
    - enable: `systemctl --user enable ableton-linkd.service graphical-session-marker.service`
    - verify audio (PipeWire + easyeffects), eGPU, `mkinitcpio -P` if kernels changed
    - re-add machine to any new SSH trust as needed; update `known_hosts`

## Scenario B — system broken, disk fine

Boot ISO, mount root and `/mnt/nas`, then:
```
sudo tar --zstd -xpf /mnt/nas/arch/system/latest/etc-boot.tar.zst \
     --numeric-owner -C /
```
`mkinitcpio -P` in chroot only if kernel versions changed. fstab/PARTUUID
edits **not needed** (UUIDs unchanged).

## Ops

- Manual run: `~/.config/backup/serverdata-backup.sh`
- Timer: `systemctl status serverdata-backup.timer` (Sun 21:00, Persistent)
- Log: `~/.local/state/serverdata-backup.log`
- Retention: 8 dated snapshots of `etc` + `boot`; `code/` is a single mirror.
- Restore one file from the tar:
  `tar --zstd -xf etc-boot.tar.zst -O etc/hostname`
- The script logs `WARN: no sudo gather` when this prerequisite is missing:
  ```
  printf '#!/bin/bash\nexec tar -C / --numeric-owner --zstd -cf - etc boot\n' \
    | sudo tee /usr/local/bin/backup-gather >/dev/null \
    && sudo chmod 755 /usr/local/bin/backup-gather \
    && printf 't8 ALL=(root) NOPASSWD: /usr/local/bin/backup-gather\n' \
      | sudo tee /etc/sudoers.d/t8-backup-gather >/dev/null \
    && sudo chmod 440 /etc/sudoers.d/t8-backup-gather
  ```
  Without it, backups still run but `/etc` only captures world-readable files
  (the tar is the only artifact with shadow/sudoers/libvirt VM defs).

## Not backed up (by design)

Browser profiles, `~/.cache`, Steam/game data, Wine prefixes beyond Ableton
config, VM images (`/var/lib/libvirt`), docker images/volumes, `~/Documents`
and other bulk user data — keep those in TimeMachine or another scheme.

Two single-file exceptions are tracked in yadm anyway, because they are small,
hand-made and hard to reconstruct (both explained in MACHINE-NOTES.md →
Desktop (Hyprland) / browsers):

| File | Why it is in an excluded tree |
|---|---|
| `~/.config/thorium/thorium-flags.conf` | Thorium's Wayland flag must live inside the profile dir |
| `~/Documents/fireface-ucx2-linux/netflix-block-av1.user.js` | Violentmonkey userscript, kept with the audio notes it came from |

Restoring the browser profiles is not wanted; restoring those two files is.
