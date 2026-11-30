#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
set -euo pipefail

echo "Disabling container hardening..."

# Remove security overrides
rm -f /etc/containers/containers.conf.d/security.conf

echo "Container module disabled"
