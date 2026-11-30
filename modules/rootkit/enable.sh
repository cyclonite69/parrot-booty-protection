#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
set -euo pipefail

echo "Initializing rootkit scanners..."

# Update rkhunter database
rkhunter --update || true
rkhunter --propupd || true

echo "Rootkit scanning enabled"
