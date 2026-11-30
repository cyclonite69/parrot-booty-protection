#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
set -euo pipefail

echo "Installing nmap..."

apt-get update -qq
apt-get install -y nmap

echo "nmap installed"
