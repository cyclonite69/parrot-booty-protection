#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
set -euo pipefail

echo "Installing MAC randomization dependencies..."
apt-get update -qq
apt-get install -y macchanger
echo "MAC randomization dependencies installed"
