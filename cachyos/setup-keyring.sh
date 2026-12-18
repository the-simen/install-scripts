#!/usr/bin/env bash
set -euo pipefail

# Let greetd pass the login password to GNOME Keyring via PAM. Never store
# passwords, remove keyrings, or make the secret collection passwordless.
if (( EUID != 0 )); then
    echo "Run with sudo: sudo bash $0" >&2
    exit 1
fi

if [[ ! -f /usr/lib/security/pam_gnome_keyring.so ]]; then
    echo "Install gnome-keyring before configuring greetd keyring unlock." >&2
    exit 1
fi

pam_file=/etc/pam.d/greetd
if [[ ! -f "$pam_file" ]]; then
    echo "$pam_file is missing; install greetd first." >&2
    exit 1
fi

tmp="$(mktemp /etc/pam.d/greetd.keyring.XXXXXX)"
trap 'rm -f -- "$tmp"' EXIT

# Keep distro/custom authentication intact. Missing optional hooks are appended
# after the existing stacks so the password and user session are available.
awk '
    /^[[:space:]]*-?auth[[:space:]]/ &&
        /[[:space:]]pam_gnome_keyring[.]so([[:space:]]|$)/ { auth = 1 }
    /^[[:space:]]*-?session[[:space:]]/ &&
        /[[:space:]]pam_gnome_keyring[.]so([[:space:]]|$)/ {
        session = 1
        if ($0 !~ /[[:space:]]auto_start([[:space:]]|$)/) {
            # Insert before a possible comment, not inside it.
            sub(/[[:space:]]*(#.*)?$/, " auto_start &")
        }
    }
    { print }
    END {
        if (!auth) print "auth       optional     pam_gnome_keyring.so"
        if (!session) print "session    optional     pam_gnome_keyring.so auto_start"
    }
' "$pam_file" > "$tmp"

if cmp -s "$tmp" "$pam_file"; then
    echo "greetd GNOME Keyring unlock is already configured."
    exit 0
fi

backup="$(mktemp /etc/pam.d/greetd.bak.keyring.XXXXXX)"
cp -a -- "$pam_file" "$backup"
install -m 0644 "$tmp" "$pam_file"
echo "Configured greetd GNOME Keyring unlock (backup: $backup)."
echo "Applies at the next password login; the login keyring password must match your account password."
