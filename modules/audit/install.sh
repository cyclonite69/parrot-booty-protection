#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
set -euo pipefail

echo "Installing auditd..."

apt-get update -qq
apt-get install -y auditd audispd-plugins

echo "auditd installed"
