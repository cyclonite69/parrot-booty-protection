#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
set -euo pipefail

echo "Disabling logs module..."
rm -f /etc/logrotate.d/pbp-security
echo "Logs module disabled"
