#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
# Integrity Watcher - Monitor protected files

set -euo pipefail

WATCH_DIR="/var/lib/pbp/integrity"
ALERT_LOG="/var/log/pbp/integrity-alerts.log"
POLICY_FILE="/opt/pbp/config/policy.yaml"

mkdir -p "$WATCH_DIR"
mkdir -p "$(dirname "$ALERT_LOG")"

# Get protected files from policy
get_protected_files() {
    if [[ ! -f "$POLICY_FILE" ]]; then
        return 1
    fi

    awk '
        /^protected_files:[[:space:]]*$/ { in_list=1; next }
        in_list && /^[^[:space:]#]/ { exit }
        in_list && /^[[:space:]]+-[[:space:]]+/ {
            sub(/^[[:space:]]+-[[:space:]]*/, "")
            sub(/[[:space:]]+$/, "")
            gsub(/[\042\047]/, "")
            print
        }
    ' "$POLICY_FILE"
}

# Create baseline checksums
create_baseline() {
    local file="$1"
    local hash_file="$WATCH_DIR/$(echo "$file" | tr '/' '_').sha256"

    if [[ ! -f "$file" || -L "$file" ]]; then
        echo "Cannot baseline missing or symbolic-link file: $file" >&2
        return 1
    fi

    local hash_tmp
    hash_tmp=$(mktemp "$WATCH_DIR/.baseline.XXXXXX")
    sha256sum "$file" > "$hash_tmp"
    chmod 0600 "$hash_tmp"
    mv -f "$hash_tmp" "$hash_file"
}

# Check file integrity
check_integrity() {
    local file="$1"
    local hash_file="$WATCH_DIR/$(echo "$file" | tr '/' '_').sha256"
    
    if [[ ! -f "$hash_file" || -L "$hash_file" ]]; then
        echo "MISSING_BASELINE"
        return 1
    fi
    
    if [[ ! -f "$file" || -L "$file" ]]; then
        echo "DELETED_OR_SYMLINK"
        return 1
    fi
    
    if ! sha256sum -c "$hash_file" &>/dev/null; then
        echo "MODIFIED"
        return 1
    fi
    
    echo "OK"
    return 0
}

# Generate alert
generate_alert() {
    local file="$1"
    local status="$2"
    local timestamp=$(date -Iseconds)
    
    cat >> "$ALERT_LOG" << EOF
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
[PBP INTEGRITY ALERT]
Timestamp: $timestamp
File: $file
Status: $status
    Action: No automatic configuration change was made
    Review the change and restore it only after operator approval
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

EOF

    # Terminal alert if interactive
    if [[ -t 1 ]]; then
        echo "⚠️  INTEGRITY ALERT: $file - $status"
    fi
}

# Restore from backup
restore_file() {
    local file="$1"
    local backup="/var/lib/pbp/state/backups/$(basename "$file").backup"
    local hash_file="$WATCH_DIR/$(echo "$file" | tr '/' '_').sha256"

    if [[ ! -f "$backup" || -L "$backup" ]]; then
        echo "NO_BACKUP"
        return 1
    fi
    if [[ ! -f "$hash_file" || -L "$hash_file" ]]; then
        echo "MISSING_BASELINE"
        return 1
    fi

    local expected_hash
    expected_hash=$(awk '{print $1; exit}' "$hash_file")
    local backup_hash
    backup_hash=$(sha256sum "$backup" | awk '{print $1}')
    if [[ -z "$expected_hash" || "$backup_hash" != "$expected_hash" ]]; then
        echo "BACKUP_CHECKSUM_MISMATCH"
        return 1
    fi

    if [[ -e "$file" && -L "$file" ]]; then
        echo "REFUSED_SYMBOLIC_LINK"
        return 1
    fi

    local restore_tmp
    restore_tmp=$(mktemp "$(dirname "$file")/.pbp-restore.XXXXXX")
    cp -a "$backup" "$restore_tmp"
    if [[ $(sha256sum "$restore_tmp" | awk '{print $1}') != "$expected_hash" ]]; then
        rm -f "$restore_tmp"
        echo "RESTORE_CHECKSUM_MISMATCH"
        return 1
    fi

    mv -f "$restore_tmp" "$file"
    echo "RESTORED"
    return 0
}

# Main watch loop
watch_integrity() {
    echo "Starting integrity watcher..."
    
    while true; do
        for file in $(get_protected_files); do
            if status=$(check_integrity "$file"); then
                continue
            else
                generate_alert "$file" "$status"
                # Monitoring must not overwrite operator changes. Restoration is manual.
            fi
        done
        
        sleep 60
    done
}

# Initialize baselines
init_baselines() {
    echo "Creating integrity baselines..."
    for file in $(get_protected_files); do
        if [[ ! -f "$file" || -L "$file" ]]; then
            echo "Cannot initialize missing or symbolic-link protected file: $file" >&2
            generate_alert "$file" "MISSING_AT_INITIALIZATION"
            return 1
        fi

        local backup="/var/lib/pbp/state/backups/$(basename "$file").backup"
        mkdir -p "$(dirname "$backup")"
        if [[ -e "$backup" || -L "$backup" ]]; then
            if [[ ! -f "$backup" || -L "$backup" ]]; then
                echo "Existing backup is not a regular file: $backup" >&2
                generate_alert "$file" "UNSAFE_BACKUP_AT_INITIALIZATION"
                return 1
            fi
            if [[ $(sha256sum "$backup" | awk '{print $1}') != $(sha256sum "$file" | awk '{print $1}') ]]; then
                echo "Existing backup differs from the protected file; refusing to establish baseline: $file" >&2
                generate_alert "$file" "BACKUP_MISMATCH_AT_INITIALIZATION"
                return 1
            fi
        else
            cp -a "$file" "$backup"
        fi

        if ! create_baseline "$file"; then
            generate_alert "$file" "BASELINE_CREATION_FAILED"
            return 1
        fi
    done
    echo "✅ Baselines created"
}

# Command handling
case "${1:-}" in
    init)
        init_baselines
        ;;
    watch)
        watch_integrity
        ;;
    check)
        for file in $(get_protected_files); do
            if status=$(check_integrity "$file"); then
                echo "$file: $status"
            else
                echo "$file: $status"
            fi
        done
        ;;
    *)
        echo "Usage: $0 {init|watch|check}"
        exit 1
        ;;
esac
