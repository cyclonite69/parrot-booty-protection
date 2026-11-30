#!/usr/bin/env bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
#Code assessed and modified by hyperi0n & CODEX
# Install DNS Sovereignty Guard

set -euo pipefail

if (( EUID != 0 )); then
    echo "Must run as root" >&2
    exit 1
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
PROJECT_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
SOURCE_BIN="$PROJECT_ROOT/bin/dns-sovereignty-guard"
SOURCE_UNIT="$PROJECT_ROOT/systemd/dns-sovereignty-guard.service"
TARGET_BIN="/opt/pbp/bin/dns-sovereignty-guard"

for source_file in "$SOURCE_BIN" "$SOURCE_UNIT"; do
    [[ -f "$source_file" && ! -L "$source_file" ]] || { echo "Missing or unsafe source: $source_file" >&2; exit 1; }
done

install -d -m 0750 /var/lib/pbp/dns-guard
install -d -m 0750 /var/log/pbp
install -d -m 0755 /opt/pbp/bin /etc/systemd/system
install -m 0755 "$SOURCE_BIN" "$TARGET_BIN"
install -m 0644 "$SOURCE_UNIT" /etc/systemd/system/dns-sovereignty-guard.service
systemctl daemon-reload

"$TARGET_BIN" init
systemctl enable --now dns-sovereignty-guard.service

echo "DNS Sovereignty Guard installed and started"
systemctl --no-pager --full status dns-sovereignty-guard.service
