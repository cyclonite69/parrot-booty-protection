#!/usr/bin/env bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
#Code assessed and modified by hyperi0n & CODEX
# PBP Runtime Upgrade Script

set -euo pipefail

INSTALL_DIR="/opt/pbp"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
PROJECT_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"

if (( EUID != 0 )); then
    echo "Error: This script must be run as root" >&2
    exit 1
fi

for required in bin core modules config bughunt reporting ui systemd; do
    [[ -d "$PROJECT_ROOT/$required" ]] || { echo "Error: Missing source directory: $required" >&2; exit 1; }
done

echo "Upgrading PBP runtime in ${INSTALL_DIR}..."
install -d -m 0755 "$INSTALL_DIR"/{bin,core,modules,config,bughunt,reporting,ui,systemd,scripts}

# Copy trees without relying on unmatched globs (and include dotfiles).
for tree in bin core modules config bughunt reporting ui systemd scripts; do
    if find "$PROJECT_ROOT/$tree" -type l -print -quit | grep -q .; then
        echo "Error: Refusing to install symbolic links from $tree" >&2
        exit 1
    fi
    cp -a "$PROJECT_ROOT/$tree/." "$INSTALL_DIR/$tree/"
done

# Ensure the privileged runtime is not owned or writable by the checkout user.
chown -R root:root "$INSTALL_DIR"
find "$INSTALL_DIR" -type d -exec chmod 0755 {} +
find "$INSTALL_DIR" -type f -exec chmod 0644 {} +
find "$INSTALL_DIR/bin" -maxdepth 1 -type f -exec chmod 0755 {} +
find "$INSTALL_DIR" \( -path "$INSTALL_DIR/modules/*" -o -path "$INSTALL_DIR/core/*" -o -path "$INSTALL_DIR/scripts/*" -o -path "$INSTALL_DIR/bughunt/*" -o -path "$INSTALL_DIR/reporting/*" \) -type f -name '*.sh' -exec chmod 0755 {} +

install -d -m 0755 /usr/local/bin
ln -sfn "$INSTALL_DIR/bin/pbp" /usr/local/bin/pbp
if [[ -f "$INSTALL_DIR/bin/pbp-dashboard" ]]; then
    ln -sfn "$INSTALL_DIR/bin/pbp-dashboard" /usr/local/bin/pbp-dashboard
fi

if [[ -d "$PROJECT_ROOT/systemd" ]]; then
    find "$PROJECT_ROOT/systemd" -maxdepth 1 -type f \( -name '*.service' -o -name '*.timer' \) \
        -exec install -m 0644 {} /etc/systemd/system/ \;
    if find "$PROJECT_ROOT/systemd" -maxdepth 1 -type f \( -name '*.service' -o -name '*.timer' \) -print -quit | grep -q .; then
        systemctl daemon-reload
    fi
fi

echo "Upgrade complete"
echo "Next steps: sudo pbp list; /opt/pbp/bin/pbp-menu"
