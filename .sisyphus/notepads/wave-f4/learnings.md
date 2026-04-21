# Wave F4 Scope Fidelity Check - Learnings

## Verification Results (All Passed ✓)

### 1. Only uses tmpfs mounting (not overlayFS) ✓
**Evidence:**
- `system/bin/debloater-mount`: Uses `mount -t tmpfs tmpfs "$APP_PATH"`
- No references to "overlay" or "overlayfs" found in any scripts
- README explicitly documents tmpfs vs overlayFS choice

### 2. Web UI integrated into KernelSU module (not standalone App) ✓
**Evidence:**
- `webroot/js/app.js`: Imports `exec` from `'kernelsu'` (KernelSU WebView API)
- No HTTP server implementation found
- No `listen`, `port`, or `server` code in webroot
- Web UI accessed via KernelSU Manager → Module → Web UI button
- Static files served through KernelSU's built-in WebView integration

### 3. Supports runtime toggle (not one-time configuration) ✓
**Evidence:**
- CLI commands: `--disable`, `--enable`, `--apply`, `--reset`
- Runtime operations:
  - `debloater --disable <package>`: Add to disabled list
  - `debloater --enable <package>`: Remove from disabled list
  - `debloater --apply`: Execute mount script (runtime)
  - `debloater --reset`: Unmount all (runtime)
- Web UI provides same functionality with toggle switches
- Configuration persists in `/data/adb/debloater/config.json`

### 4. No actual modification of /system partition ✓
**Evidence:**
- `customize.sh`: Only operates on `/data/adb/debloater` and `/data/adb/modules/ksu-debloater`
- `service.sh`: Only waits for /system mount, does not modify it
- Mount operations only affect `/system/app/<package>` paths via tmpfs overlay
- All configuration stored in `/data` partition
- No file writes to `/system` directory

## Key Implementation Patterns

1. **tmpfs Mount Strategy**: Each disabled app gets its own tmpfs mount at the original path, effectively hiding the real app
2. **KernelSU WebView Integration**: Web UI runs inside KernelSU Manager's WebView using `import { exec } from 'kernelsu'`
3. **Runtime Toggle Pattern**: Config changes are separate from mount operations, allowing flexible apply/reset cycles
4. **Data Partition Isolation**: All persistent data lives in `/data`, leaving `/system` untouched

## Files Verified
- `service.sh`: Boot-time initialization, no /system modifications
- `customize.sh`: Installation/uninstallation, only touches /data
- `system/bin/debloater-mount`: tmpfs mount commands only
- `system/bin/debloater`: CLI command parser with runtime toggle support
- `webroot/js/app.js`: KernelSU exec API usage
- `webroot/index.html`: Static HTML, no server logic
