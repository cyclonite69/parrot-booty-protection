#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
#Code assessed and modified by hyperi0n & CODEX
# Install DNS Hardening Enhancements
# See: DNS_HARDENING.md

set -euo pipefail

if [[ $EUID -ne 0 ]]; then
   echo "❌ This script must be run as root"
   exit 1
fi

STAGE_DIR="$(mktemp -d /tmp/pbp-dns-enhancements.XXXXXX)"
trap 'rm -rf -- "$STAGE_DIR"' EXIT

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "DNS HARDENING ENHANCEMENTS - INSTALLATION"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo

# 1. DNS Reality Check Command
echo "1. Installing dns-reality-check command..."
tee "$STAGE_DIR/dns-reality-check" > /dev/null << 'REALITY'
#!/bin/bash
# DNS Reality Check - Show actual DNS behavior vs metadata

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "DNS REALITY CHECK"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo

echo "1. System DNS Configuration (/etc/resolv.conf):"
    grep -m 3 '^[[:space:]]*nameserver[[:space:]]' /etc/resolv.conf || true
echo

echo "2. Actual DNS Server Answering Queries:"
RESOLV_NS=$(awk '$1 == "nameserver" { print $2; exit }' /etc/resolv.conf)
ACTUAL=""
if [[ -n "$RESOLV_NS" ]]; then
    ACTUAL=$(dig +short +time=2 example.com "@$RESOLV_NS" 2>/dev/null || true)
fi
if [ -n "$ACTUAL" ]; then
    echo "   ✅ Resolving via: $RESOLV_NS"
    dig example.com "@$RESOLV_NS" 2>/dev/null | grep "SERVER:" | sed 's/^/   /' || true
else
    echo "   ❌ DNS resolution failed"
fi
echo

echo "3. NetworkManager Metadata (DHCP-provided, may not be used):"
NM_DNS=$(nmcli dev show 2>/dev/null | grep "IP4.DNS" | head -2)
if [ -n "$NM_DNS" ]; then
    echo "$NM_DNS" | sed 's/^/   /'
    echo "   ℹ️  These are stored by NetworkManager but NOT used for resolution"
else
    echo "   (No DHCP DNS metadata)"
fi
echo

echo "4. NetworkManager DNS Management:"
if grep -q "dns=none" /etc/NetworkManager/conf.d/90-dns-hardening.conf 2>/dev/null; then
    echo "   ✅ DISABLED (correct - NetworkManager will not modify DNS)"
else
    echo "   ⚠️  ENABLED (NetworkManager may modify DNS)"
fi
echo

echo "5. File Immutability:"
if lsattr /etc/resolv.conf 2>/dev/null | grep -q "i"; then
    echo "   ✅ ACTIVE (file cannot be modified)"
else
    echo "   ❌ INACTIVE (file can be modified - SECURITY RISK)"
fi
echo

echo "6. Unbound Status:"
if systemctl is-active --quiet unbound; then
    echo "   ✅ RUNNING"
    if ss -tlnp 2>/dev/null | grep -q ":53.*unbound"; then
        echo "   ✅ Listening on port 53"
    else
        echo "   ❌ Not listening on port 53"
    fi
else
    echo "   ❌ NOT RUNNING"
fi
echo

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "VERDICT:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

ACTUAL_SERVER=""
if [[ -n "$RESOLV_NS" ]]; then
    ACTUAL_SERVER=$(dig example.com "@$RESOLV_NS" 2>/dev/null | awk '/SERVER:/ {sub(/^.*SERVER: /, ""); sub(/#.*/, ""); print; exit}' || true)
fi

if [[ "$RESOLV_NS" == "127.0.0.1" ]] && [[ "$ACTUAL_SERVER" == "127.0.0.1" ]]; then
    echo "✅ DNS is correctly using localhost (Unbound)"
    echo "✅ System is secure"
elif [[ "$RESOLV_NS" == "127.0.0.1" ]] && [[ -z "$ACTUAL_SERVER" ]]; then
    echo "⚠️  DNS configured for localhost but resolution failed"
    echo "   Check: systemctl status unbound"
else
    echo "❌ WARNING: DNS is NOT using localhost"
    echo "   Expected: 127.0.0.1"
    echo "   Actual: $ACTUAL_SERVER"
    echo "   ACTION REQUIRED: Run dns-restore"
fi
echo
REALITY

chmod 0755 "$STAGE_DIR/dns-reality-check"
install -m 0755 "$STAGE_DIR/dns-reality-check" /usr/local/bin/dns-reality-check
echo "   ✅ Installed: dns-reality-check"

# 2. DNS Monitoring Status Command
echo "2. Installing dns-monitoring-status command..."
tee "$STAGE_DIR/dns-monitoring-status" > /dev/null << 'STATUS'
#!/bin/bash
# DNS Monitoring Status Dashboard

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "DNS MONITORING STATUS"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo

echo "1. Periodic DNS Monitor (cron):"
if crontab -l 2>/dev/null | grep -q dns_monitor.sh; then
    echo "   ✅ SCHEDULED"
    LAST_RUN=$(grep dns_monitor /var/log/syslog 2>/dev/null | tail -1 | awk '{print $1, $2, $3}')
    echo "   Last run: ${LAST_RUN:-Unknown}"
else
    echo "   ❌ NOT SCHEDULED"
fi
echo

echo "2. Periodic TLS Monitor (cron):"
if crontab -l 2>/dev/null | grep -q dns_tls_monitor.sh; then
    echo "   ✅ SCHEDULED"
    LAST_RUN=$(grep dns_tls_monitor /var/log/syslog 2>/dev/null | tail -1 | awk '{print $1, $2, $3}')
    echo "   Last run: ${LAST_RUN:-Unknown}"
else
    echo "   ❌ NOT SCHEDULED"
fi
echo

echo "3. File Immutability:"
if lsattr /etc/resolv.conf 2>/dev/null | grep -q "i"; then
    echo "   ✅ ACTIVE"
else
    echo "   ❌ INACTIVE - CRITICAL SECURITY ISSUE"
fi
echo

echo "4. NetworkManager DNS Control:"
if grep -q "dns=none" /etc/NetworkManager/conf.d/90-dns-hardening.conf 2>/dev/null; then
    echo "   ✅ DISABLED (correct)"
else
    echo "   ❌ ENABLED - SECURITY RISK"
fi
echo

echo "5. Unbound Service:"
if systemctl is-active --quiet unbound; then
    echo "   ✅ RUNNING"
else
    echo "   ❌ NOT RUNNING - DNS BROKEN"
fi
echo

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
STATUS

chmod 0755 "$STAGE_DIR/dns-monitoring-status"
install -m 0755 "$STAGE_DIR/dns-monitoring-status" /usr/local/bin/dns-monitoring-status
echo "   ✅ Installed: dns-monitoring-status"

# 3. DNS Restore Command
echo "3. Installing dns-restore command..."
tee "$STAGE_DIR/dns-restore" > /dev/null << 'RESTORE'
#!/bin/bash
# DNS Configuration Restoration Script

set -euo pipefail

if (( EUID != 0 )); then
    echo "This command must be run as root" >&2
    exit 1
fi

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "DNS CONFIGURATION RESTORATION"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo

# Back up the current state before changing it.
BACKUP_DIR="/var/lib/pbp/backups/dns-hardening/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP_DIR"
if [[ -f /etc/resolv.conf ]]; then
    cp -a /etc/resolv.conf "$BACKUP_DIR/resolv.conf"
fi
if [[ -f /etc/NetworkManager/conf.d/90-dns-hardening.conf ]]; then
    cp -a /etc/NetworkManager/conf.d/90-dns-hardening.conf "$BACKUP_DIR/90-dns-hardening.conf"
fi

rollback_dns() {
    chattr -i /etc/resolv.conf 2>/dev/null || true
    if [[ -f "$BACKUP_DIR/resolv.conf" ]]; then
        cp -a "$BACKUP_DIR/resolv.conf" /etc/resolv.conf
    fi
    if [[ -f "$BACKUP_DIR/90-dns-hardening.conf" ]]; then
        cp -a "$BACKUP_DIR/90-dns-hardening.conf" /etc/NetworkManager/conf.d/90-dns-hardening.conf
    else
        rm -f /etc/NetworkManager/conf.d/90-dns-hardening.conf
    fi
    systemctl reload NetworkManager 2>/dev/null || true
    systemctl restart unbound 2>/dev/null || true
}

# Validate Unbound before changing DNS configuration.
if command -v unbound-checkconf >/dev/null 2>&1; then
    if ! unbound-checkconf; then
        echo "   ❌ Unbound configuration is invalid; DNS changes aborted"
        exit 1
    fi
fi

# 1. Restore resolv.conf atomically
echo "1. Restoring /etc/resolv.conf..."
chattr -i /etc/resolv.conf 2>/dev/null || true
RESOLV_TMP=$(mktemp /etc/.resolv.conf.XXXXXX)
cat > "$RESOLV_TMP" << 'RESOLV'
# Hardened DNS Configuration - Managed by dns-hardening script
# This file is immutable. To make changes, first run 'sudo chattr -i /etc/resolv.conf'
nameserver 127.0.0.1
options edns0 trust-ad
RESOLV
chmod 0644 "$RESOLV_TMP"
mv -f "$RESOLV_TMP" /etc/resolv.conf
chattr +i /etc/resolv.conf 2>/dev/null || true
echo "   ✅ resolv.conf restored and locked"

# 2. Ensure NetworkManager DNS disabled
echo "2. Configuring NetworkManager..."
mkdir -p /etc/NetworkManager/conf.d
NM_TMP=$(mktemp /etc/NetworkManager/conf.d/.90-dns-hardening.conf.XXXXXX)
cat > "$NM_TMP" << 'NM'
[main]
dns=none
NM
chmod 0644 "$NM_TMP"
mv -f "$NM_TMP" /etc/NetworkManager/conf.d/90-dns-hardening.conf
systemctl reload NetworkManager 2>/dev/null || true
echo "   ✅ NetworkManager DNS disabled"

# 3. Restart Unbound
echo "3. Restarting Unbound..."
if ! systemctl restart unbound; then
    echo "   ❌ Unbound failed to start"
    rollback_dns
    exit 1
fi
sleep 2
echo "   ✅ Unbound restarted"

# 4. Verify
echo "4. Verifying configuration..."
if dig +short +time=2 @127.0.0.1 example.com >/dev/null 2>&1; then
    echo "   ✅ DNS resolution working"
else
    echo "   ❌ DNS resolution failed"
    rollback_dns
    echo "   Previous DNS configuration restored"
    exit 1
fi

echo
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ DNS configuration restored successfully"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
RESTORE

chmod 0755 "$STAGE_DIR/dns-restore"
install -m 0755 "$STAGE_DIR/dns-restore" /usr/local/bin/dns-restore
echo "   ✅ Installed: dns-restore"

echo
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ DNS HARDENING ENHANCEMENTS INSTALLED"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo
echo "Available commands:"
echo "  dns-reality-check      - Check actual DNS behavior vs metadata"
echo "  dns-monitoring-status  - View monitoring status"
echo "  dns-restore            - Restore DNS configuration"
echo
echo "Try them now:"
echo "  dns-reality-check"
echo
