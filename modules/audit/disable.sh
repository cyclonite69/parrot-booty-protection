#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
set -euo pipefail

echo "Disabling audit rules..."

rm -f /etc/audit/rules.d/pbp.rules
systemctl restart auditd

echo "Audit module disabled"
