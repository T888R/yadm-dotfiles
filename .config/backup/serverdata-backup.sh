#!/usr/bin/env bash
# serverdata-backup.sh — lightweight backup of this Arch install to the NAS.
#
# Destination: mini@nas.lan (Apple M2 Mac mini) → /Volumes/ServerData
#   arch/system/<YYYY-MM-DD>/{etc,boot}   hardlink snapshots (KEEP weeks)
#   arch/RESTORE.md, arch/MACHINE-NOTES.md  recovery docs (kept fresh)
#   arch/keys/gpg-key-backup.gpg          passphrase-protected GPG key (if present)
#   code/                                 mirror of ~/code (excl. build caches)
# Dotfiles + encrypted secrets archive: pushed to the bare git repo on
# /Volumes/ServerData/git/yadm-dotfiles.git plus GitHub and Gitea.
#
# Scheduled by systemd: serverdata-backup.timer (Sun 21:00, Persistent).
# Manual run: just execute this script. Log: ~/.local/state/serverdata-backup.log

set -euo pipefail

HOST="mini@nas.lan"
NAS_ROOT="/Volumes/ServerData"
SYSTEM_DIR="$NAS_ROOT/arch/system"
CODE_DIR="$NAS_ROOT/code"
KEEP=8                                  # dated system snapshots to keep
LISTS="$HOME/.config/package-lists"
DOCS="$HOME/.config/backup-docs"
GPG_KEY_BACKUP="$HOME/Documents/gpg-key-backup.gpg"
LOG="$HOME/.local/state/serverdata-backup.log"
LOCK="/tmp/serverdata-backup.lock"

SSH_OPTS=(-o BatchMode=yes -o StrictHostKeyChecking=accept-new -o IdentitiesOnly=yes -i "$HOME/.ssh/id_ed25519")
RSYNC_SSH="ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o IdentitiesOnly=yes -i $HOME/.ssh/id_ed25519"
# macOS sshd caps the soft fd limit at 256; openrsync's --link-dest comparison
# opens a descriptor per candidate file and dies on /etc-sized trees. Raise it
# in the remote process before the server starts.
RSYNC_REMOTE="--rsync-path=ulimit -n 4096; /usr/bin/rsync"

mkdir -p "$(dirname "$LOG")" "$LISTS"

log() { printf '%s %s\n' "$(date '+%F %T')" "$*" | tee -a "$LOG" >&2; }
rssh() { ssh "${SSH_OPTS[@]}" "$HOST" "$@"; }

exec 9>"$LOCK"
flock -n 9 || { log "another run holds the lock — exiting"; exit 0; }
log "=== backup run start ==="

# ---------------------------------------------------------------- package lists
log "refreshing package manifests"
pacman -Qqe > "$LISTS/packages.txt"
pacman -Qqm > "$LISTS/packages-foreign.txt"
if command -v flatpak >/dev/null; then
	flatpak list --app --columns=application > "$LISTS/packages-flatpak.txt"
fi

# ------------------------------------------------------------- docs + gpg blob
if [ -d "$DOCS" ]; then
	log "syncing recovery docs"
	rsync -a -e "$RSYNC_SSH" "$DOCS/" "$HOST:$NAS_ROOT/arch/" || log "WARN: doc sync failed"
fi
if [ -f "$GPG_KEY_BACKUP" ]; then
	log "syncing passphrase-protected GPG key blob"
	rssh "mkdir -p $NAS_ROOT/arch/keys"
	rsync -a -e "$RSYNC_SSH" "$GPG_KEY_BACKUP" "$HOST:$NAS_ROOT/arch/keys/" || log "WARN: gpg blob sync failed"
fi

# ------------------------------------------------------------ system snapshots
TODAY="$(date +%F)"
log "system snapshot $TODAY"
rssh "mkdir -p '$SYSTEM_DIR/$TODAY'"

# Full-fidelity capture (root-only files incl. shadow, sudoers, crypttab,
# libvirt VM/network/storage defs). Needs /usr/local/bin/backup-gather plus the
# matching sudoers rule; without it we degrade to readable-files-only rsync.
if [ -x /usr/local/bin/backup-gather ] \
	&& sudo -n /usr/local/bin/backup-gather 2>>"$LOG" \
		| ssh "${SSH_OPTS[@]}" "$HOST" "cat > '$SYSTEM_DIR/$TODAY/etc-boot.tar.zst'" \
	&& rssh "test -s '$SYSTEM_DIR/$TODAY/etc-boot.tar.zst'"; then
	log "full-fidelity etc-boot tar shipped"
else
	log "WARN: no sudo gather — /etc limited to readable files (see RESTORE.md ops)"
fi

LINK_ARGS=()
if rssh "test -e '$SYSTEM_DIR/latest'"; then
	LINK_ARGS=(--link-dest)
	log "using --link-dest against latest"
fi

for part in etc boot; do
	src="/$part/"
	set +e
	if [ "${#LINK_ARGS[@]}" -gt 0 ]; then
		rsync -a -e "$RSYNC_SSH" "$RSYNC_REMOTE" --stats \
			${LINK_ARGS[0]} "$SYSTEM_DIR/latest/$part" \
			"$src" "$HOST:$SYSTEM_DIR/$TODAY/$part/" \
			>> "$LOG" 2>&1
	else
		rsync -a -e "$RSYNC_SSH" "$RSYNC_REMOTE" --stats \
			"$src" "$HOST:$SYSTEM_DIR/$TODAY/$part/" \
			>> "$LOG" 2>&1
	fi
	rc=$?
	set -e
	if [ "$rc" -eq 0 ]; then
		log "$part done"
	elif [ "$rc" -eq 23 ] || [ "$rc" -eq 24 ]; then
		log "WARN: $part partial transfer (rc=$rc) — root-only files covered by tar"
	else
		log "FAIL: rsync $part (rc=$rc)"
		exit 1
	fi
done

# prune old snapshots (portable: BSD head lacks `head -n -N`)
rssh "cd '$SYSTEM_DIR' && rm -f latest && ln -s '$TODAY' latest && ls -1 | grep -E '^[0-9]{4}-[0-9]{2}-[0-9]{2}\$' | sort | awk -v k=$KEEP '{c[NR]=\$0} END{for(i=1;i<=NR-k;i++) print c[i]}' | xargs -r rm -rf" \
	|| { log "FAIL: snapshot rotate"; exit 1; }
log "snapshot rotated (keep $KEEP)"

# ------------------------------------------------------------------ code mirror
log "mirroring ~/code"
rsync -a -e "$RSYNC_SSH" "$RSYNC_REMOTE" --delete --stats \
	--exclude node_modules --exclude .venv --exclude venv \
	--exclude __pycache__ --exclude .pytest_cache --exclude target \
	--exclude dist --exclude .turbo --exclude .next --exclude .DS_Store \
	"$HOME/code/" "$HOST:$CODE_DIR/" >> "$LOG" 2>&1 \
	|| { log "FAIL: code mirror"; exit 1; }
log "code mirror done"

# ---------------------------------------------------------------------- dotfiles
log "re-encrypting secrets archive"
yadm encrypt || log "WARN: yadm encrypt failed (archive may be stale)"

yadm add -u
# curated untracked configs (kept explicit so junk never sneaks in)
for f in .config/systemd/user/ableton-linkd.service .config/i3blocks/netspeed \
	.config/gtk-3.0/bookmarks .config/btop/btop.conf .config/gh/config.yml; do
	[ -f "$HOME/$f" ] && yadm add "$f"
done

if ! git --git-dir="$HOME/.local/share/yadm/repo.git" diff --cached --quiet; then
	yadm commit -m "auto: dotfiles + manifests + archive sync $(date '+%F %T')" || log "WARN: commit failed"
else
	log "dotfiles: nothing new to commit"
fi

for remote in origin gitea serverdata; do
	if git --git-dir="$HOME/.local/share/yadm/repo.git" remote | grep -qx "$remote"; then
		git --git-dir="$HOME/.local/share/yadm/repo.git" push "$remote" main --quiet 2>>"$LOG" \
			&& log "pushed $remote" || log "WARN: push $remote failed (offline?)"
	fi
done

log "=== backup run complete ==="
