#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
set -euo pipefail

is_active_service() {
    local svc="$1"
    if command -v systemctl &>/dev/null && systemctl is-active "$svc" &>/dev/null; then
        return 0
    fi
    if pgrep -x "$svc" &>/dev/null; then
        return 0
    fi
    return 1
}

if ! command -v nft &>/dev/null; then
    echo "nft command not found"
    exit 1
fi

ruleset="$(nft list table inet pbp_filter 2>/dev/null || true)"

# Check if any nftables rules are loaded at all.
if [[ -z "${ruleset//[[:space:]]/}" ]]; then
    echo "No firewall rules loaded"
    exit 1
fi

# Require inbound filtering presence, regardless of which service manages it.
if ! grep -qE "hook[[:space:]]+input.*policy drop" <<< "$ruleset"; then
    echo "PBP input chain is missing or does not use a drop policy"
    exit 1
fi

# Keep visibility when rules are externally managed.
if ! is_active_service nftables; then
    echo "nftables service not active (ruleset appears externally managed)"
fi

# Test network connectivity
if ! ping -c1 -W2 1.1.1.1 &>/dev/null; then
    echo "Network connectivity lost"
    exit 1
fi

exit 0
