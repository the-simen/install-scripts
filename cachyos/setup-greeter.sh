#!/usr/bin/env bash
set -euo pipefail

# Configure Noctalia Greeter without stopping the current login session.
# install.sh and update.sh install the packages before invoking this script.
if (( EUID != 0 )); then
    echo "Run with sudo: sudo bash $0" >&2
    exit 1
fi

if [[ ! -x /usr/bin/noctalia-greeter-session ||
      ! -x /usr/share/noctalia-greeter/setup_greeter_system.sh ]]; then
    echo "Install the noctalia-greeter and greetd packages first." >&2
    exit 1
fi

if ! id -u greeter &>/dev/null; then
    echo "The greetd greeter user does not exist; reinstall greetd." >&2
    exit 1
fi

config=/etc/greetd/config.toml
# Run even when the display manager is already configured: existing installs
# still need new PAM integration on updates.
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
bash "$SCRIPT_DIR/setup-keyring.sh"

current_manager="$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null || true)"
if [[ "$current_manager" == /usr/lib/systemd/system/greetd.service ]] &&
   grep -qxF 'command = "/usr/bin/noctalia-greeter-session"' "$config" &&
   grep -qxF 'user = "greeter"' "$config"; then
    echo "Noctalia Greeter is already configured and enabled."
    exit 0
fi

# The package helper prepares PAM, the greeter state directory and appearance.
GREETER_USER=greeter /usr/share/noctalia-greeter/setup_greeter_system.sh

tmp_config="$(mktemp /etc/greetd/config.toml.noctalia.XXXXXX)"
trap 'rm -f -- "$tmp_config"' EXIT
cat > "$tmp_config" <<'GREETD_CONFIG'
[terminal]
vt = 1

[default_session]
command = "/usr/bin/noctalia-greeter-session"
user = "greeter"
GREETD_CONFIG
chmod 0644 "$tmp_config"

if ! cmp -s "$tmp_config" "$config"; then
    if [[ -f "$config" ]]; then
        backup="$(mktemp /etc/greetd/config.toml.bak.noctalia.XXXXXX)"
        cp -a -- "$config" "$backup"
        echo "Saved previous greetd configuration to $backup"
    fi
    mv -f -- "$tmp_config" "$config"
fi

# Both units provide display-manager.service. Disable the old unit's boot
# alias first, but never stop it: doing so would terminate the active session.
if [[ -n "$current_manager" && "$current_manager" != /usr/lib/systemd/system/greetd.service ]]; then
    previous_unit="${current_manager##*/}"
    echo "Disabling $previous_unit for future boots (leaving it running now)..."
    systemctl disable "$previous_unit"
fi

if ! systemctl enable greetd.service; then
    if [[ -n "${previous_unit:-}" ]]; then
        systemctl enable "$previous_unit" || true
    fi
    echo "Could not enable greetd; check the display-manager.service alias." >&2
    exit 1
fi

echo "Noctalia Greeter will be used at the next boot. The current session was not stopped."
