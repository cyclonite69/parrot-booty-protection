#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
# DNS Guard - Unbound-based DNS with enforcement

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Installing Unbound DNS resolver..."

# Install packages
apt-get update -qq
apt-get install -y unbound dns-root-data

# Disable conflicting services
systemctl stop systemd-resolved 2>/dev/null || true
systemctl disable systemd-resolved 2>/dev/null || true

echo "✅ Unbound installed"
