#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if (( EUID != 0 )); then
    echo "Run with sudo: sudo bash $0" >&2
    exit 1
fi

if ! command -v snapper &>/dev/null ||
   [[ ! -f /usr/share/libalpm/hooks/05-snap-pac-pre.hook ||
      ! -f /usr/share/libalpm/hooks/zz-snap-pac-post.hook ||
      ! -f /etc/snapper/configs/root ]]; then
    echo "Snapper root configuration and snap-pac hooks are required; skipping."
    exit 0
fi

mkdir -p /etc/pacman.d/hooks
post_hook=/etc/pacman.d/hooks/zz-snap-pac-post.hook
if [[ -e "$post_hook" || -L "$post_hook" ]] &&
   [[ "$(readlink -- "$post_hook")" != /dev/null ]]; then
    echo "$post_hook already has a custom override; refusing to replace it." >&2
    exit 1
fi

# Keep snap-pac's pre-transaction hook, but suppress its post snapshot.
ln -sfn /dev/null "$post_hook"
install -m 0755 "$SCRIPT_DIR/prune-snapshots.sh" /usr/local/bin/cachyos-prune-snapshots

cat > /etc/pacman.d/hooks/zzz-cachyos-prune-snapshots.hook <<'HOOK'
[Trigger]
Operation = Upgrade
Operation = Install
Operation = Remove
Type = Package
Target = *

[Action]
Description = Keeping the three newest pre-transaction root snapshots...
When = PostTransaction
Depends = snapper
Exec = /usr/local/bin/cachyos-prune-snapshots
HOOK

# Hourly Snapper cleanup is a fallback if a package transaction is interrupted.
snapper -c root set-config NUMBER_CLEANUP=yes NUMBER_LIMIT=3 \
    NUMBER_LIMIT_IMPORTANT=0 NUMBER_MIN_AGE=0

/usr/local/bin/cachyos-prune-snapshots
