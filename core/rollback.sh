#!/bin/bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
# PBP Rollback System

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PBP_ROOT="${PBP_ROOT:-$(cd "$SCRIPT_DIR/../.." && pwd)}"

source "${PBP_ROOT}/core/lib/logging.sh"
source "${PBP_ROOT}/core/lib/backup.sh"
source "${PBP_ROOT}/core/state.sh"
source "${PBP_ROOT}/core/policy.sh"

rollback_module() {
    local module="$1"
    local backup_id="${2:-}"

    if [[ ! "$module" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ ]]; then
        log_error "Invalid module name"
        return 1
    fi
    
    if [[ $EUID -ne 0 ]]; then
        log_error "Rollback requires root privileges"
        return 1
    fi
    
    if [[ -z "$backup_id" ]]; then
        backup_id=$(list_backups "$module" | head -n1)
        if [[ -z "$backup_id" ]]; then
            log_error "No backups available for: ${module}"
            return 1
        fi
        log_info "Using most recent backup: ${backup_id}"
    fi

    if [[ ! "$backup_id" =~ ^[0-9]{8}_[0-9]{6}$ ]]; then
        log_error "Invalid backup identifier"
        return 1
    fi

    request_approval "${module}_rollback" "Restore backup ${backup_id} for module ${module}" || return 1
    
    log_info "Rolling back ${module} to ${backup_id}"
    
    if ! verify_backup "$module" "$backup_id"; then
        log_error "Backup integrity check failed"
        return 1
    fi
    
    if ! restore_backup "$module" "$backup_id"; then
        log_error "Restore operation failed"
        return 1
    fi
    
    set_module_state "$module" "installed" "{}"
    log_action "rollback" "$module" "success" "backup_id=${backup_id}"
    
    echo "Rollback complete. Module disabled. Re-enable with: pbp enable ${module}"
    return 0
}

list_module_backups() {
    local module="$1"
    
    echo "Available backups for ${module}:"
    for backup_id in $(list_backups "$module"); do
        echo "  ${backup_id}"
    done
}
