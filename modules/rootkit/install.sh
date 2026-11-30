#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
set -euo pipefail

echo "Installing rootkit scanners..."

apt-get update -qq
apt-get install -y rkhunter chkrootkit

echo "Rootkit scanners installed"
