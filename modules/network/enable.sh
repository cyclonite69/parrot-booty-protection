#!/bin/bash
# Changes made by hyperi0n & CODEX
# Manage only PBP's own nftables table; leave other firewall rules intact.

set -euo pipefail

RULES_FILE="/etc/pbp/pbp-firewall.nft"

echo "Configuring the PBP nftables input policy..."
install -d -o root -g root -m 0755 /etc/pbp
cat > "$RULES_FILE" << 'EOF'
table inet pbp_filter {
    chain input {
        type filter hook input priority 10; policy drop;
        ct state established,related accept
        iifname "lo" accept
        ct state invalid drop
        ip protocol icmp accept
        icmpv6 type { destination-unreachable, packet-too-big, time-exceeded, parameter-problem, nd-router-solicit, nd-router-advert, nd-neighbor-solicit, nd-neighbor-advert } accept
        tcp dport 22 accept
    }
}
EOF
chmod 0644 "$RULES_FILE"

# Replace only PBP's table. Other nftables tables are never flushed.
nft delete table inet pbp_filter 2>/dev/null || true
systemctl enable pbp-firewall.service
systemctl restart pbp-firewall.service

echo "PBP firewall policy enabled; unrelated nftables tables were preserved."
