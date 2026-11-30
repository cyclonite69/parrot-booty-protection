#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
set -euo pipefail

echo "Installing Fail2Ban..."
apt-get update -qq
apt-get install -y fail2ban
echo "Fail2Ban installed"
