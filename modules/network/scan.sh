#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PBP_ROOT="${PBP_ROOT:-$(cd "$SCRIPT_DIR/../.." && pwd)}"
source "${PBP_ROOT}/core/lib/report.sh"

findings='[]'

# Check if PBP's managed firewall unit and table are active.
if ! systemctl is-active pbp-firewall.service &>/dev/null; then
    findings=$(echo "$findings" | jq '. += [{
        "id": "NET-001",
        "severity": "CRITICAL",
        "title": "Firewall not active",
        "description": "PBP firewall service is not active",
        "remediation": "Enable the network module to load PBP's firewall table"
    }]')
fi

# Check for default drop policy
if ! nft list table inet pbp_filter 2>/dev/null | grep -q "policy drop"; then
    findings=$(echo "$findings" | jq '. += [{
        "id": "NET-002",
        "severity": "HIGH",
        "title": "No default drop policy",
        "description": "PBP's managed input chain does not have a default drop policy",
        "remediation": "Review the PBP network module firewall configuration"
    }]')
fi

# Check for open ports
open_ports=$(ss -tuln | grep LISTEN | wc -l)
if [[ "$open_ports" -gt 10 ]]; then
    findings=$(echo "$findings" | jq --arg ports "$open_ports" '. += [{
        "id": "NET-003",
        "severity": "MEDIUM",
        "title": "Many listening ports detected",
        "description": ("Found " + $ports + " listening ports"),
        "remediation": "Review and close unnecessary services"
    }]')
fi

# Check for IPv6 if disabled
if ! ip -6 addr show | grep -q "inet6" 2>/dev/null; then
    findings=$(echo "$findings" | jq '. += [{
        "id": "NET-004",
        "severity": "LOW",
        "title": "IPv6 disabled",
        "description": "IPv6 is not available on this system",
        "remediation": "None required if intentional"
    }]')
fi

risk_score=$(calculate_risk_score "$findings")

# Get listening ports for report
listening_ports=$(ss -tuln | grep LISTEN | awk '{print $5}' | sed 's/.*://' | sort -n | uniq | tr '\n' ',' | sed 's/,$//')

report_data=$(jq -n \
    --argjson findings "$findings" \
    --arg score "$risk_score" \
    --arg ports "$listening_ports" \
    '{
        module: "network",
        findings: $findings,
        risk_score: ($score | tonumber),
        listening_ports: $ports,
        status: (if ($score | tonumber) > 10 then "warning" else "pass" end)
    }')

report_id=$(create_report "scan" "$report_data")
echo "Network security scan complete: ${report_id}"
