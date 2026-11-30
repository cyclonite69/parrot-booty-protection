<!-- Changes made by hyperi0n & CODEX -->
# PBP Architecture v2.0 - Security Control Platform

## System Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                         OPERATOR (YOU)                              │
│                    Authority & Sovereignty                          │
└────────────────────────────┬────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────┐
│                      POLICY ENGINE                                  │
│                  /etc/pbp/policy.yaml                               │
│  ┌──────────────────────────────────────────────────────────────┐  │
│  │ • DNS Authority: unbound                                     │  │
│  │ • Auto Changes: FORBIDDEN                                    │  │
│  │ • Operator Approval: REQUIRED                                │  │
│  │ • Integrity Monitoring: ENABLED                              │  │
│  │ • Alert on Change: ENABLED                                   │  │
│  └──────────────────────────────────────────────────────────────┘  │
└────────────────────────────┬────────────────────────────────────────┘
                             │
        ┌────────────────────┼────────────────────┐
        │                    │                    │
        ▼                    ▼                    ▼
┌──────────────┐    ┌──────────────┐    ┌──────────────┐
│  DNS GUARD   │    │NETWORK GUARD │    │ROOTKIT GUARD │
│              │    │              │    │              │
│  Unbound     │    │  nftables    │    │  rkhunter    │
│  DoH/DoT     │    │  Default     │    │  chkrootkit  │
│  127.0.0.1   │    │  Deny        │    │  Scanning    │
│  Immutable   │    │  Stateful    │    │  Detection   │
└──────┬───────┘    └──────┬───────┘    └──────┬───────┘
       │                   │                   │
       └───────────────────┼───────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────────────┐
│                    INTEGRITY WATCHER                                │
│                  /opt/pbp/core/integrity.sh                         │
│  ┌──────────────────────────────────────────────────────────────┐  │
│  │ Protected Files:                                             │  │
│  │   • /etc/resolv.conf                                         │  │
│  │   • /etc/unbound/unbound.conf                                │  │
│  │   • /etc/NetworkManager/NetworkManager.conf                  │  │
│  │   • /etc/systemd/resolved.conf                               │  │
│  │                                                              │  │
│  │ Actions:                                                     │  │
│  │   1. Monitor (60s interval)                                  │  │
│  │   2. Detect violations                                       │  │
│  │   3. Generate alerts                                         │  │
│  │   4. Auto-restore from backup                                │  │
│  │   5. Update baseline                                         │  │
│  └──────────────────────────────────────────────────────────────┘  │
└────────────────────────────┬────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────┐
│                      ALERT FRAMEWORK                                │
│                  /opt/pbp/core/alerts.sh                            │
│  ┌──────────────────────────────────────────────────────────────┐  │
│  │ Methods:                                                     │  │
│  │   ✅ Terminal    - Console output                            │  │
│  │   ✅ Log         - /var/log/pbp/alerts.log                   │  │
│  │   ✅ Report      - Timestamped reports                       │  │
│  │   🔜 Email       - SMTP notifications                        │  │
│  │   🔜 Webhook     - HTTP callbacks                            │  │
│  │                                                              │  │
│  │ Severity: CRITICAL | HIGH | MEDIUM | LOW                     │  │
│  └──────────────────────────────────────────────────────────────┘  │
└────────────────────────────┬────────────────────────────────────────┘
                             │
        ┌────────────────────┼────────────────────┐
        │                    │                    │
        ▼                    ▼                    ▼
┌──────────────┐    ┌──────────────┐    ┌──────────────┐
│  CONTROL     │    │   REPORTING  │    │     CLI      │
│  PLANE UI    │    │   ENGINE     │    │   INTERFACE  │
│              │    │              │    │              │
│  localhost   │    │  PDF/HTML    │    │  pbp enable  │
│  :7777       │    │  JSON        │    │  pbp scan    │
│  HTML/JS     │    │  Parsers     │    │  pbp status  │
│  No Cloud    │    │  Bug Hunt    │    │  pbp control │
└──────────────┘    └──────────────┘    └──────────────┘
```

## Data Flow

### 1. Operator Action
```
Operator → pbp enable dns → Policy Engine
                              ↓
                         Check Policy
                              ↓
                    Require Approval? YES
                              ↓
                    ┌─────────────────┐
                    │ Approve? [y/N]  │
                    └─────────────────┘
                         ↓ YES
                    Execute Action
                         ↓
                    DNS Guard Enable
                         ↓
                    Create Backup
                         ↓
                    Configure Unbound
                         ↓
                    Lock resolv.conf
                         ↓
                    Update Baseline
                         ↓
                    Log Action
```

### 2. Integrity Violation
```
External Change → /etc/resolv.conf modified
                         ↓
                  Integrity Watcher
                         ↓
                  Detect Change (SHA256)
                         ↓
                  Generate Alert
                         ↓
            ┌────────────┼────────────┐
            ▼            ▼            ▼
        Terminal      Log File     Report
            │            │            │
            └────────────┼────────────┘
                         ↓
                  Restore from Backup
                         ↓
                  Update Baseline
                         ↓
                  Notify Operator
```

### 3. Control Plane Access
```
Browser → http://localhost:7777
              ↓
         Control Plane UI
              ↓
    ┌─────────┼─────────┐
    ▼         ▼         ▼
 Status    Modules   Reports
    │         │         │
    └─────────┼─────────┘
              ↓
         Backend API
              ↓
         PBP Engine
              ↓
         Execute
```

## Component Interaction

```
┌─────────────────────────────────────────────────────────────────────┐
│                         PBP CORE ENGINE                             │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐             │
│  │    State     │  │   Registry   │  │    Health    │             │
│  │  Management  │  │  & Discovery │  │    Checks    │             │
│  └──────────────┘  └──────────────┘  └──────────────┘             │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐             │
│  │   Backup &   │  │   Rollback   │  │   Logging    │             │
│  │   Restore    │  │    System    │  │   & Audit    │             │
│  └──────────────┘  └──────────────┘  └──────────────┘             │
└─────────────────────────────────────────────────────────────────────┘
                             ▲
                             │
        ┌────────────────────┼────────────────────┐
        │                    │                    │
        ▼                    ▼                    ▼
┌──────────────┐    ┌──────────────┐    ┌──────────────┐
│   POLICY     │    │  INTEGRITY   │    │    ALERTS    │
│   ENGINE     │    │   WATCHER    │    │  FRAMEWORK   │
│              │    │              │    │              │
│  Approval    │    │  Monitor     │    │  Notify      │
│  Validation  │    │  Detect      │    │  Report      │
│  Authority   │    │  Restore     │    │  Log         │
└──────────────┘    └──────────────┘    └──────────────┘
```

## Security Layers

```
┌─────────────────────────────────────────────────────────────────────┐
│ Layer 1: OPERATOR APPROVAL                                          │
│   • All security changes require confirmation                       │
│   • No autonomous modifications                                     │
│   • Complete audit trail                                            │
└─────────────────────────────────────────────────────────────────────┘
                             ↓
┌─────────────────────────────────────────────────────────────────────┐
│ Layer 2: POLICY ENFORCEMENT                                         │
│   • Single source of truth                                          │
│   • DNS authority validation                                        │
│   • Protected file definitions                                      │
└─────────────────────────────────────────────────────────────────────┘
                             ↓
┌─────────────────────────────────────────────────────────────────────┐
│ Layer 3: INTEGRITY MONITORING                                       │
│   • Continuous file watching                                        │
│   • SHA256 baseline verification                                    │
│   • Auto-restore on violation                                       │
└─────────────────────────────────────────────────────────────────────┘
                             ↓
┌─────────────────────────────────────────────────────────────────────┐
│ Layer 4: ALERT GENERATION                                           │
│   • Instant violation notification                                  │
│   • Multiple alert channels                                         │
│   • Timestamped reports                                             │
└─────────────────────────────────────────────────────────────────────┘
                             ↓
┌─────────────────────────────────────────────────────────────────────┐
│ Layer 5: SECURITY MODULES                                           │
│   • DNS Guard (Unbound)                                             │
│   • Network Guard (nftables)                                        │
│   • Rootkit Guard (scanners)                                        │
└─────────────────────────────────────────────────────────────────────┘
```

## File System Layout

```
/
├── etc/
│   └── pbp/
│       └── policy.yaml                    # Operator policy
│
├── opt/
│   └── pbp/
│       ├── bin/
│       │   ├── pbp                        # Main CLI
│       │   ├── pbp-control                # Control plane
│       │   ├── pbp-dashboard              # TUI dashboard
│       │   └── pbp-report                 # Report generator
│       ├── core/
│       │   ├── engine.sh                  # Orchestration
│       │   ├── policy.sh                  # Policy engine
│       │   ├── integrity.sh               # Integrity watcher
│       │   ├── alerts.sh                  # Alert framework
│       │   ├── state.sh                   # State management
│       │   ├── registry.sh                # Module discovery
│       │   ├── health.sh                  # Health checks
│       │   └── rollback.sh                # Rollback system
│       ├── modules/
│       │   ├── dns/                       # DNS Guard
│       │   ├── network/                   # Network Guard
│       │   ├── rootkit/                   # Rootkit Guard
│       │   ├── container/                 # Container security
│       │   ├── audit/                     # Audit logging
│       │   ├── time/                      # NTS time sync
│       │   └── recon/                     # Network scanning
│       ├── ui/
│       │   └── index.html                 # Control plane UI
│       ├── reporting/
│       │   ├── engine.sh                  # Report engine
│       │   ├── parsers/                   # Scanner parsers
│       │   └── templates/                 # HTML templates
│       └── config/
│           └── pbp.conf                   # Global config
│
└── var/
    ├── lib/
    │   └── pbp/
    │       ├── state/
    │       │   ├── modules.state          # Module status
    │       │   └── backups/               # Config snapshots
    │       └── integrity/
    │           └── *.sha256               # File baselines
    └── log/
        └── pbp/
            ├── audit.log                  # Action trail
            ├── actions.jsonl              # Structured logs
            ├── alerts.log                 # Alert log
            ├── integrity-alerts.log       # Integrity violations
            └── reports/
                ├── json/                  # JSON reports
                ├── html/                  # HTML reports
                ├── pdf/                   # PDF reports
                ├── alerts/                # Alert reports
                └── checksums/             # SHA256 hashes
```

## Network Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                         EXTERNAL NETWORK                            │
└────────────────────────────┬────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────┐
│                      NETWORK GUARD (nftables)                       │
│                      Default Deny Policy                            │
└────────────────────────────┬────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────┐
│                         DNS GUARD (Unbound)                         │
│                         127.0.0.1:53                                │
│  ┌──────────────────────────────────────────────────────────────┐  │
│  │ Encrypted Upstream:                                          │  │
│  │   • 1.1.1.1@853 (DoT)                                        │  │
│  │   • 1.0.0.1@853 (DoT)                                        │  │
│  │   • DNSSEC validation                                        │  │
│  └──────────────────────────────────────────────────────────────┘  │
└────────────────────────────┬────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────┐
│                         LOCAL SERVICES                              │
│  ┌──────────────────────────────────────────────────────────────┐  │
│  │ Control Plane: 127.0.0.1:7777                                │  │
│  │ DNS Resolver:  127.0.0.1:53                                  │  │
│  │ No external exposure                                         │  │
│  └──────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────┘
```

## Operator Workflow

```
┌─────────────┐
│   START     │
└──────┬──────┘
       │
       ▼
┌─────────────────────┐
│ Review Policy       │
│ /etc/pbp/policy.yaml│
└──────┬──────────────┘
       │
       ▼
┌─────────────────────┐
│ Start Control Plane │
│ pbp control start   │
└──────┬──────────────┘
       │
       ▼
┌─────────────────────┐
│ Enable Modules      │
│ pbp enable dns      │
│ pbp enable network  │
└──────┬──────────────┘
       │
       ▼
┌─────────────────────┐
│ Approve Changes     │
│ [Y/N] prompts       │
└──────┬──────────────┘
       │
       ▼
┌─────────────────────┐
│ Enable Monitoring   │
│ systemctl enable    │
│ pbp-integrity       │
└──────┬──────────────┘
       │
       ▼
┌─────────────────────┐
│ Monitor Dashboard   │
│ localhost:7777      │
└──────┬──────────────┘
       │
       ▼
┌─────────────────────┐
│ Review Alerts       │
│ pbp alerts          │
└──────┬──────────────┘
       │
       ▼
┌─────────────┐
│  SECURE     │
└─────────────┘
```

---

**PBP v2.0 - Security Control Platform**  
**Operator Sovereignty Enforced**
