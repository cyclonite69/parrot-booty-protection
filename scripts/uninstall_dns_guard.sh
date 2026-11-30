#!/usr/bin/env bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
#Code assessed and modified by hyperi0n & CODEX
# Uninstall DNS Sovereignty Guard

set -euo pipefail

if (( EUID != 0 )); then
    echo "Must run as root" >&2
    exit 1
fi

SERVICE="dns-sovereignty-guard.service"
UNIT="/etc/systemd/system/$SERVICE"
BIN="/opt/pbp/bin/dns-sovereignty-guard"

echo "Uninstalling DNS Sovereignty Guard..."
systemctl disable --now "$SERVICE" 2>/dev/null || true
rm -f -- "$UNIT" "$BIN"
systemctl daemon-reload
systemctl reset-failed "$SERVICE" 2>/dev/null || true

if [[ -t 0 ]]; then
    read -r -p "Remove DNS guard logs and state data? [y/N]: " answer
else
    answer="n"
fi
if [[ "$answer" =~ ^[Yy]$ ]]; then
    rm -rf -- /var/lib/pbp/dns-guard
    rm -f -- /var/log/pbp/dns-guard.log /var/log/pbp/dns-alerts.log
    echo "DNS guard data removed"
else
    echo "DNS guard data preserved"
fi

echo "DNS Sovereignty Guard uninstalled"
