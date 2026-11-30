#!/usr/bin/env bash
# Changes made by hyperi0n & CODEX
# Install the PBP operator policy, integrity monitor, and local control UI.

set -euo pipefail

PBP_ROOT="/opt/pbp"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
PROJECT_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"

if (( EUID != 0 )); then
    echo "Error: This script must be run as root" >&2
    exit 1
fi

for required in config/policy.yaml core/policy.sh core/integrity.sh core/alerts.sh ui/index.html bin/pbp-control systemd/pbp-integrity.service; do
    [[ -f "$PROJECT_ROOT/$required" ]] || { echo "Error: Missing source file: $required" >&2; exit 1; }
done
[[ -d "$PBP_ROOT/core" && -d "$PBP_ROOT/bin" ]] || { echo "Error: Install PBP before installing control components" >&2; exit 1; }

install -d -o root -g root -m 0755 /etc/pbp /var/lib/pbp/integrity /var/log/pbp/reports/alerts "$PBP_ROOT/ui"
install -o root -g root -m 0600 "$PROJECT_ROOT/config/policy.yaml" /etc/pbp/policy.yaml
install -o root -g root -m 0755 "$PROJECT_ROOT/core/policy.sh" "$PBP_ROOT/core/policy.sh"
install -o root -g root -m 0755 "$PROJECT_ROOT/core/integrity.sh" "$PBP_ROOT/core/integrity.sh"
install -o root -g root -m 0755 "$PROJECT_ROOT/core/alerts.sh" "$PBP_ROOT/core/alerts.sh"
install -o root -g root -m 0644 "$PROJECT_ROOT/ui/index.html" "$PBP_ROOT/ui/index.html"
install -o root -g root -m 0755 "$PROJECT_ROOT/bin/pbp-control" "$PBP_ROOT/bin/pbp-control"
install -o root -g root -m 0644 "$PROJECT_ROOT/systemd/pbp-integrity.service" /etc/systemd/system/pbp-integrity.service

systemctl daemon-reload
"$PBP_ROOT/core/integrity.sh" init

echo "Control components installed. Review /etc/pbp/policy.yaml, then enable monitoring with:"
echo "  systemctl enable --now pbp-integrity.service"
