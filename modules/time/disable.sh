#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
set -euo pipefail

echo "Disabling NTS time synchronization..."

systemctl stop chronyd
systemctl disable chronyd

echo "Time module disabled"
