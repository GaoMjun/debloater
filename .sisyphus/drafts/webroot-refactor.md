# Draft: Webroot Refactoring Plan

## Requirements (confirmed)
- 重构 webroot/ 目录
- 获取应用列表（已有 debloater-list 命令）
- 可搜索功能（已有基础实现）
- 每个应用项后有开关，开：执行 mount，关：执行 unmount，更新禁用列表

## Current State Analysis

### Existing Features (already implemented):
1. **App List Fetching**: `debloater-list` command outputs JSON with package info
2. **Search Functionality**: Basic search by name or package name in app.js
3. **Toggle Switches**: UI toggles exist but mount/unmount logic needs verification
4. **Status Display**: Shows disabled count, total apps, system status

### Issues Found in Current Implementation:

#### app.js Issues:
1. **Line 1**: `import { exec } from 'kernelsu';` - This import may not work in browser context. KernelSU WebView provides `exec` globally or via different mechanism.
2. **Line 109**: Missing closing brace in try-catch block (syntax error)
3. **Line 135, 140**: Commands `debloater-mount-single` and `debloater-umount-single` are referenced but don't exist in bin/ directory
4. **Line 275**: Uses `debloater --apply` but this command may not exist (only saw `debloater-list`)
5. **State Management**: No persistence of disabled apps list between sessions
6. **Error Handling**: Incomplete error handling in several places

#### Missing Binaries:
- `debloater-mount-single` - referenced but not implemented
- `debloater-umount-single` - referenced but not implemented
- `debloater --apply` - may not exist
- `debloater --list` - may not exist

#### Architecture Issues:
1. No config file management from Web UI
2. No way to persist disabled apps list
3. Mount/unmount operations need proper scripts
4. No feedback loop after toggle (optimistic UI updates without confirmation)

## Technical Decisions Needed:
1. Should we create new bin scripts for mount/unmount operations?
2. How should disabled apps list be persisted? (config.json in /data/adb/debloater/)
3. Should Web UI directly call mount commands or update config and let service.sh handle it?
4. What's the exact KernelSU exec API available in WebView context?

## Scope Boundaries
- INCLUDE: webroot/ refactoring, bin/ scripts for mount/unmount, config persistence
- EXCLUDE: CLI interface changes (unless necessary), service.sh changes (unless necessary)

## Research Findings

### KernelSU WebView exec API
- 等待 librarian 代理结果 (bg_7a748214)

### Mount/Umount Scripts Analysis
- **tmpfs 命令**: `mount -t tmpfs tmpfs "$PATH"`
- **配置目录**: `/data/adb/debloater/`
- **配置文件**: `/data/adb/debloater/config.json` (JSON 格式，包含 disabled_apps 数组)
- **禁用列表**: `/data/adb/debloater/disabled.list` (每行一个路径，用于 post-fs-data.sh 启动时挂载)
- **备份目录**: `/data/adb/debloater/logs/backup/<package>/`
- **日志目录**: `/data/adb/debloater/logs/`
- **重试机制**: 3 次重试，间隔 2 秒
- **最大等待**: 60 秒 (等待 /system 挂载)
- **挂载点检测**: `mountpoint -q "$PATH"`
- **系统应用路径**: `/system/app/` 和 `/system/priv-app/`

### Existing Scripts (in dist/system/bin/)
- `debloater-list` - 获取系统应用列表 (JSON 输出)
- `debloater-mount` - 批量挂载所有 disabled_apps
- `debloater-umount` - 批量卸载所有 disabled_apps
- `debloater-mount-single` - 单应用挂载 (已实现!)
- `debloater-umount-single` - 单应用卸载 (已实现!)

### Current webroot/ Issues
1. **app.js Line 1**: `import { exec } from 'kernelsu';` - 可能不工作，KernelSU WebView 通常提供全局 `exec` 函数
2. **app.js Line 109**: 语法错误 - try-catch 块缺少闭合大括号
3. **app.js Line 135, 140**: 命令引用正确 (`debloater-mount-single`, `debloater-umount-single`)，这些脚本已存在于 dist/
4. **app.js Line 275**: `debloater --apply` 命令不存在，应该调用 `debloater-mount` 或更新配置后让 service.sh 处理
5. **状态管理**: 没有持久化 disabled apps 列表到 config.json
6. **错误处理**: 多处不完整的错误处理

### Architecture Decision
Web UI 应该:
- 直接调用 `debloater-mount-single` / `debloater-umount-single` 进行即时挂载/卸载
- 同时更新 config.json 以保持配置持久化
- 更新 disabled.list 以供启动时使用

## Updated Scope Boundaries
- INCLUDE: 
  - webroot/index.html 重构 (如果需要)
  - webroot/js/app.js 完全重写 (修复 bug，改进架构)
  - webroot/css/style.css 优化 (如果需要)
  - 确保 bin 脚本正确复制到 dist/system/bin/
- EXCLUDE: 
  - CLI 接口更改
  - service.sh 更改 (除非必要)
  - post-fs-data.sh 更改 (除非必要)
