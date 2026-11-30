#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
#Code assessed and modified by hyperi0n & CODEX
# Install PBP Reporting Dependencies

set -euo pipefail

echo "Installing PBP reporting dependencies..."

# Check root
if [[ $EUID -ne 0 ]]; then
    echo "Error: This script must be run as root"
    exit 1
fi

if ! command -v apt-get >/dev/null 2>&1; then
    echo "Error: apt-get is required (supported on Debian-derived systems)" >&2
    exit 1
fi

# Update package list using the distribution's signed package repositories
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq

# Install dependencies from distro-managed packages
echo "Installing reporting packages from configured repositories..."
apt-get install -y --no-install-recommends \
    pandoc wkhtmltopdf jq python3 python3-jinja2

# Verify installations
echo
echo "Verifying installations..."

for cmd in pandoc wkhtmltopdf jq python3; do
    if command -v "$cmd" &>/dev/null; then
        echo "✓ $cmd installed"
    else
        echo "✗ $cmd installation failed"
        exit 1
    fi
done

# Verify Jinja2
if python3 -c "import jinja2" 2>/dev/null; then
    echo "✓ jinja2 installed"
else
    echo "✗ jinja2 installation failed"
    exit 1
fi

echo
echo "✓ All dependencies installed successfully"
