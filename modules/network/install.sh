#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
set -euo pipefail

echo "Installing nftables firewall..."

# Install nftables
apt-get update -qq
apt-get install -y nftables

echo "nftables installed"
