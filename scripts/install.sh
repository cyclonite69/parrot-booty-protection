#!/usr/bin/env bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
#Code assessed and modified by hyperi0n & CODEX
# PBP Installation Script

set -euo pipefail

INSTALL_DIR="/opt/pbp"
STATE_DIR="/var/lib/pbp"
LOG_DIR="/var/log/pbp"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
PROJECT_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"

if (( EUID != 0 )); then
    echo "Error: This script must be run as root" >&2
    exit 1
fi

for required in bin core modules config bughunt reporting ui systemd; do
    [[ -d "$PROJECT_ROOT/$required" ]] || { echo "Error: Missing source directory: $required" >&2; exit 1; }
done

echo "Running pre-flight checks..."
# shellcheck source=../core/lib/validation.sh
source "$PROJECT_ROOT/core/lib/validation.sh"
if ! pre_flight_check; then
    if [[ ! -t 0 ]]; then
        echo "Pre-flight checks failed; refusing non-interactive install" >&2
        exit 1
    fi
    read -r -p "Continue anyway? (y/N) " answer
    [[ "$answer" =~ ^[Yy]$ ]] || exit 1
fi

echo "Installing PBP to ${INSTALL_DIR}..."
install -d -m 0755 "$INSTALL_DIR"/{bin,core,modules,config,bughunt,reporting,ui,systemd,scripts}
install -d -m 0750 "$STATE_DIR"/{state,backups} "$LOG_DIR"/{reports/json,reports/html,reports/checksums,modules}

for tree in bin core modules config bughunt reporting ui systemd scripts; do
    if find "$PROJECT_ROOT/$tree" -type l -print -quit | grep -q .; then
        echo "Error: Refusing to install symbolic links from $tree" >&2
        exit 1
    fi
    cp -a "$PROJECT_ROOT/$tree/." "$INSTALL_DIR/$tree/"
done

# Installation is a privileged boundary: never preserve ownership from a user checkout.
chown -R root:root "$INSTALL_DIR"
find "$INSTALL_DIR" -type d -exec chmod 0755 {} +
find "$INSTALL_DIR" -type f -exec chmod 0644 {} +
find "$INSTALL_DIR/bin" -maxdepth 1 -type f -exec chmod 0755 {} +
find "$INSTALL_DIR" \( -path "$INSTALL_DIR/modules/*" -o -path "$INSTALL_DIR/core/*" -o -path "$INSTALL_DIR/scripts/*" -o -path "$INSTALL_DIR/bughunt/*" -o -path "$INSTALL_DIR/reporting/*" \) -type f -name '*.sh' -exec chmod 0755 {} +
chmod 0755 "$INSTALL_DIR" "$INSTALL_DIR/bin" "$INSTALL_DIR/core" "$INSTALL_DIR/modules"
chmod 0750 "$STATE_DIR" "$LOG_DIR"

install -d -m 0755 /usr/local/bin
ln -sfn "$INSTALL_DIR/bin/pbp" /usr/local/bin/pbp
if [[ -f "$INSTALL_DIR/bin/pbp-dashboard" ]]; then
    ln -sfn "$INSTALL_DIR/bin/pbp-dashboard" /usr/local/bin/pbp-dashboard
fi

if [[ -d "$PROJECT_ROOT/systemd" ]]; then
    mapfile -d '' units < <(find "$PROJECT_ROOT/systemd" -maxdepth 1 -type f \( -name '*.service' -o -name '*.timer' \) -print0)
    if ((${#units[@]})); then
        install -m 0644 "${units[@]}" /etc/systemd/system/
        systemctl daemon-reload
    fi
fi

# state.sh defines the initializer as a function rather than a CLI dispatcher.
source "$INSTALL_DIR/core/state.sh"
init_state

echo "Installation complete. Run 'pbp list' to inspect available modules."
