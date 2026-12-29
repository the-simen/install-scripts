#!/usr/bin/env bash
set -euo pipefail

# Keep only the three newest pre-transaction root snapshots. Never remove the
# current filesystem; Snapper's snapshot #0 is not a real stored snapshot.
if (( EUID != 0 )); then
    echo "Run with sudo: sudo bash $0" >&2
    exit 1
fi

if [[ "$(findmnt -no SOURCE /)" == *'/.snapshots/'* ]]; then
    echo "Booted from a snapshot; refusing to prune snapshots." >&2
    exit 1
fi

listing="$(snapper -c root --csvout --no-headers --separator ';' list \
    --disable-used-space --columns number,type)"

declare -a snapshots=()
declare -a pre_snapshots=()
while IFS=';' read -r number type; do
    [[ "$number" =~ ^[0-9]+$ && "$number" != 0 ]] || continue
    snapshots+=("$number")
    if [[ "$type" == pre ]]; then
        pre_snapshots+=("$number")
    fi
done <<< "$listing"

# If there are no pre snapshots yet, do not erase the only recovery point.
if (( ${#pre_snapshots[@]} == 0 )); then
    echo "No pre snapshots found; leaving existing snapshots untouched."
    exit 0
fi

mapfile -t pre_snapshots < <(printf '%s\n' "${pre_snapshots[@]}" | sort -nr)
declare -A keep=()
for number in "${pre_snapshots[@]:0:3}"; do
    keep["$number"]=1
done

# Delete from newest to oldest: a post snapshot must go before its paired pre.
mapfile -t snapshots < <(printf '%s\n' "${snapshots[@]}" | sort -nr)
for number in "${snapshots[@]}"; do
    if [[ ! -v keep["$number"] ]]; then
        echo "Deleting root snapshot #$number..."
        snapper -c root delete "$number"
    fi
done

echo "Keeping pre snapshots: ${pre_snapshots[*]:0:3}"
