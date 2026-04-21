# Architectural Decisions

## Decision 1: tmpfs Mounting Strategy
**Date**: 2026-04-20
**Decision**: Use manual tmpfs mounting instead of KernelSU's native overlayFS
**Rationale**: User explicitly requested this approach despite official recommendation for overlayFS
**Trade-offs**: 
- Pros: Simpler concept, user preference
- Cons: Race condition risk, less robust than overlayFS

## Decision 2: WebUI Implementation via KernelSU WebView
**Date**: 2026-04-20
**Decision**: Use KernelSU Manager's built-in WebView instead of self-hosted HTTP server
**Rationale**: Official KernelSU documentation supports webroot/ with JS API
**Trade-offs**:
- Pros: No network overhead, integrated into manager, simpler architecture
- Cons: Limited to KernelSU environment, no standalone access

## Decision 3: Configuration Storage Location
**Date**: 2026-04-20
**Decision**: Store config.json in /data/adb/debloater/ (not in module directory)
**Rationale**: /data partition survives module uninstall, ensuring config persistence
**Trade-offs**:
- Pros: Config survives reinstall, easy migration between versions
- Cons: Manual cleanup needed if user wants complete reset

## Decision 4: CLI Tool Design
**Date**: 2026-04-20
**Decision**: Single debloater binary with subcommands (--list, --disable, --enable, etc.)
**Rationale**: Familiar Unix-style interface, easy scripting
**Trade-offs**:
- Pros: Intuitive, scriptable, consistent with other tools
- Cons: Requires parsing logic in shell script

## Decision 5: Logging Strategy
**Date**: 2026-04-20
**Decision**: Log to /data/adb/debloater/logs/ with file rotation
**Rationale**: Centralized logging, easy debugging, doesn't clutter stdout
**Trade-offs**:
- Pros: Persistent logs, can be reviewed later
- Cons: Disk space usage, log management complexity
