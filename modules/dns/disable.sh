#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
# DNS Guard - Disable and restore

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Disabling DNS Guard..."

# Unlock resolv.conf
chattr -i /etc/resolv.conf 2>/dev/null || true

# Stop Unbound
systemctl stop unbound
systemctl disable unbound

# Remove NetworkManager override
rm -f /etc/NetworkManager/conf.d/pbp-no-dns.conf
systemctl restart NetworkManager 2>/dev/null || true

echo "✅ DNS Guard disabled"
