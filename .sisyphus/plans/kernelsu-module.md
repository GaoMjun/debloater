# KernelSU Systemless App Uninstall Module

## TL;DR

> **Quick Summary**: 实现一个 KernelSU 模块，使用手动 tmpfs 挂载技术 systemless 卸载系统应用，支持通过 Web UI 配置和开关
> 
> **Deliverables**:
> - KernelSU 模块结构 (module.prop, customize.sh, system/)
> - tmpfs 挂载脚本 (bin/debloater-mount)
> - 配置文件系统 (config.json, config manager)
> - Web UI (webroot/, simple HTTP server)
> - CLI 命令行工具 (bin/debloater)
> 
> **Estimated Effort**: Medium (约 6-8 个并行任务波次)
> **Parallel Execution**: YES - 5 waves
> **Critical Path**: T1 → T2 → T5 → T7 → T9 → T11 → T13 → F1-F4 → user okay

---

## Context

### Original Request
实现 KernelSU 模块，使用 systemless 方式卸载系统应用，通过 `mount -t tmpfs tmpfs sys_app_folder` 技术实现

### Interview Summary
**Key Discussions**:
- 技术方案选择：用户坚持使用手动 tmpfs 方案（而非 KernelSU 原生 overlayFS）
- 应用列表：可配置列表，不预置默认应用
- 控制方式：KernelSU 模块 Web UI（非独立 App）
- 恢复机制：通过 umount 恢复原应用，不备份 APK

**Research Findings**:
- KernelSU 官方推荐使用 overlayFS + mknod/setfattr
- **🎉 KernelSU 官方支持 Module WebUI**：通过 WebView 显示 webroot/index.html
- **不需要自启动 HTTP 服务器**：KernelSU 管理器通过 `kernelsu` npm 包提供 JS API
- tmpfs 方案存在 race condition 风险
- Web UI 可通过 KernelSU 内置接口或简单 HTTP server 实现（已更新为 KernelSU WebView）
- KernelSU 模块在 `/data/adb/modules/<module_name>/` 下管理

**WebUI Implementation** (https://kernelsu.org/guide/module-webui.html):
```javascript
import { exec } from 'kernelsu';
const { errno, stdout } = exec("debloater-list");
```

### Technical Feasibility Assessment
**⚠️ 风险提示**:
- tmpfs 方案需要手动处理 mount/unmount，可能存在系统稳定性问题
- 官方文档未提供 tmpfs 挂载的示例，需要自行实现
- race condition：需要在 /system 完全挂载后执行挂载操作

---

## Work Objectives

### Core Objective
创建一个 KernelSU 模块，允许用户通过 Web UI 选择性地卸载系统应用，使用 tmpfs 挂载隐藏应用目录

### Concrete Deliverables
- `/data/adb/modules/ksu-debloater/` 模块目录结构
- `customize.sh` - 首次安装和模块启用脚本
- `service.sh` - 开机后执行脚本（处理 tmpfs 挂载）
- `module.prop` - 模块元数据
- `system/bin/debloater` - CLI 命令行工具
- `webroot/` - Web UI 文件
- `config.json` - 应用配置存储

### Definition of Done
- [ ] Module 可被 KernelSU 正确识别和加载
- [ ] 应用可以通过 Web UI 禁用/启用
- [ ] 禁用的应用在 /system/app/ 下不可见
- [ ] 启用的应用恢复正常访问
- [ ] 重启后配置持久化

### Must Have
- KernelSU 兼容的模块结构
- tmpfs 挂载/卸载脚本
- Web UI 控制界面
- JSON 配置文件系统
- 错误处理和日志记录

### Must NOT Have (Guardrails)
- ❌ 修改实际 /system 分区文件
- ❌ 使用 overlayFS（用户使用 tmpfs 明确要求）
- ❌ 独立 Android App 或 Service
- ❌ Root 检测绕过功能
- ❌ 对 /data/app 的操作

---

## Verification Strategy

> **ZERO HUMAN INTERVENTION** - ALL verification is agent-executed. No exceptions.

### Test Decision
- **Infrastructure exists**: NO (无现有测试框架)
- **Automated tests**: None (KernelSU 模块通常通过实际安装测试)
- **Agent-Executed QA**: 每个任务包含可执行的 QA 场景

### QA Policy
- **Module Structure**: 文件系统检查
- **Script Execution**: Bash 命令测试
- **Web UI**: 本地 HTTP server 验证
- **Config System**: JSON 读写测试

---

## Execution Strategy

### Parallel Execution Waves

```
Wave 1 (Foundation - Module Structure):
├── Task 1: Module skeleton (module.prop, customize.sh, service.sh)
├── Task 2: Directory structure and permissions
└── Task 3: Basic install/uninstall logic

Wave 2 (Mount System - Core Logic):
├── Task 4: tmpfs mount/unmount script (debloater-mount)
├── Task 5: System app discovery utility
└── Task 6: Boot timing and race condition handling

Wave 3 (Configuration System):
├── Task 7: config.json schema and manager
├── Task 8: Config persistence across reboots
└── Task 9: CLI command-line tool (bin/debloater)

Wave 4 (Web UI - KernelSU WebView):
├── Task 10: Webroot structure and HTML/CSS
├── Task 11: JavaScript logic (using KernelSU exec API)
└── Task 12: KernelSU WebView integration (updated)

Wave 5 (Integration + Polish):
├── Task 13: Module integration and testing
├── Task 14: Documentation (README.md)
└── Task 15: Build/packaging script

Wave FINAL (Verification):
├── Task F1: Plan compliance audit (oracle)
├── Task F2: Code quality review (unspecified-high)
├── Task F3: Real manual QA (unspecified-high)
└── Task F4: Scope fidelity check (deep)
-> Present results -> Get explicit user okay

Critical Path: T1 → T4 → T7 → T11 → T13 → F1-F4
Parallel Speedup: ~60% faster than sequential
Max Concurrent: 3 (Waves 1-3)
```

### Dependency Matrix
- **T1, T2, T3**: - → T4, T5, T6
- **T4, T5, T6**: - → T7, T8, T9
- **T7, T8, T9**: - → T10, T11, T12
- **T10, T11, T12**: - → T13, T14, T15
- **T13, T14, T15**: - → F1, F2, F3, F4

---

## TODOs

- [x] 1. Module Skeleton (module.prop, customize.sh, service.sh)

  **What to do**:
  - 创建 `/data/adb/modules/ksu-debloater/` 目录结构
  - 编写 `module.prop`：模块名称、版本、作者、描述
  - 编写 `customize.sh`：首次安装时执行，创建必要目录
  - 编写 `service.sh`：开机后执行，调用 debloater-mount 脚本
  - 设置正确的文件权限 (chmod 755)

  **Must NOT do**:
  - 不要实际执行 mount 命令
  - 不要创建 /data/adb/debloater/ 目录（这是运行时创建的）
  - 不要假设用户已经安装了 KernelSU

  **Recommended Agent Profile**:
  - **Category**: `quick`
    - Reason: 简单的文件创建和权限设置
  - **Skills**: []
    - 无需特殊技能

  **Parallelization**:
  - **Can Run In Parallel**: YES
  - **Parallel Group**: Wave 1
  - **Blocks**: Task 2, Task 3
  - **Blocked By**: None

  **References**:
  - Official: https://kernelsu.org/guide/module.html
  - Pattern: 查看其他 KernelSU 模块的 module.prop 格式

  **Acceptance Criteria**:
  - [ ] module.prop 包含必需字段 (id, name, version, versionCode, author, description)
  - [ ] customize.sh 创建 /data/adb/debloater/ 目录和基础结构
  - [ ] service.sh 在正确时机执行 mount 脚本
  - [ ] 文件权限设置为 755

  **QA Scenarios**:
  ```
  Scenario: Verify module skeleton exists
    Tool: Bash (file check)
    Preconditions: None
    Steps:
      1. ls -la /data/adb/modules/ksu-debloater/module.prop
      2. ls -la /data/adb/modules/ksu-debloater/customize.sh
      3. ls -la /data/adb/modules/ksu-debloater/service.sh
    Expected Result: All 3 files exist with correct permissions
    Evidence: .sisyphus/evidence/task-1-skeleton-exists.txt
  ```

  **Commit**: YES
  - Message: `feat(module): add skeleton files (module.prop, customize.sh, service.sh)`
  - Files: `module.prop`, `customize.sh`, `service.sh`

- [x] 2. Directory Structure and Permissions

  **What to do**:
  - 创建模块目录结构：
    ```
    /data/adb/modules/ksu-debloater/
    ├── system/
    │   └── bin/
    ├── webroot/
    └── .gitkeep (保持空目录结构)
    ```
  - 设置正确的 SELinux 上下文 (如果适用)
  - 确保目录权限允许读写

  **Must NOT do**:
  - 不要在 system/bin/ 下放任何文件（这是后续任务的）
  - 不要在 webroot/ 下放文件

  **Recommended Agent Profile**:
  - **Category**: `quick`
  - **Skills**: []

  **Parallelization**:
  - **Can Run In Parallel**: YES
  - **Parallel Group**: Wave 1
  - **Blocks**: Task 4 (需要 bin/ 目录)
  - **Blocked By**: Task 1

  **Acceptance Criteria**:
  - [ ] 目录结构完整
  - [ ] system/bin/ 存在且可写
  - [ ] webroot/ 存在且可写

  **QA Scenarios**:
  ```
  Scenario: Verify directory structure
    Tool: Bash
    Steps:
      1. find /data/adb/modules/ksu-debloater -type d
    Expected Result: system/bin/ and webroot/ 存在
    Evidence: .sisyphus/evidence/task-2-dirs.txt
  ```

  **Commit**: YES (with Task 1)

- [x] 3. Basic Install/Uninstall Logic

  **What to do**:
  - 在 customize.sh 中添加模块安装逻辑：
    - 检查 KernelSU 环境
    - 创建 /data/adb/debloater/config.json 模板
    - 记录安装日志
  - 在 customize.sh 中添加清理逻辑：
    - 清理已挂载的 tmpfs
    - 删除配置文件
    - 记录卸载日志

  **Must NOT do**:
  - 不要执行实际的 mount/umount（这只是模板）
  - 不要删除 /data/app/ 或 /system 下的任何文件

  **Recommended Agent Profile**:
  - **Category**: `quick`
  - **Skills**: []

  **Parallelization**:
  - **Can Run In Parallel**: YES
  - **Parallel Group**: Wave 1
  - **Blocks**: Task 9 (CLI 工具需要这些逻辑)
  - **Blocked By**: Task 1

  **Acceptance Criteria**:
  - [ ] customize.sh 包含安装逻辑
  - [ ] 创建默认 config.json 模板
  - [ ] 卸载时清理配置文件

  **QA Scenarios**:
  ```
  Scenario: Verify install creates config
    Tool: Bash
    Steps:
      1. cat /data/adb/debloater/config.json | head -1
    Expected Result: 文件包含默认模板结构
    Evidence: .sisyphus/evidence/task-3-config-template.txt
  ```

  **Commit**: YES
  - Message: `feat(install): add install/uninstall logic in customize.sh`

- [x] 4. tmpfs Mount/Unmount Script (debloater-mount)

  **What to do**:
  - 编写 `system/bin/debloater-mount` 脚本：
    - 读取 `/data/adb/debloater/config.json`
    - 对禁用的应用执行：`umount /system/app/<app_name>` (如果已挂载)
    - 执行：`mount -t tmpfs tmpfs /system/app/<app_name>`
    - 记录操作日志到 `/data/adb/debloater/logs/`
  - 编写 `system/bin/debloater-umount` 脚本：
    - 执行：`umount /system/app/<app_name>` 恢复应用
    - 清理 tmpfs 挂载点

  **Must NOT do**:
  - 不要假设 /system/app/ 一定存在（检查存在性）
  - 不要忽略 mount/umount 的返回值（处理错误）
  - 不要递归删除目录内容

  **Recommended Agent Profile**:
  - **Category**: `unspecified-high`
    - Reason: 核心逻辑脚本，需要稳健的 shell 编程
  - **Skills**: []

  **Parallelization**:
  - **Can Run In Parallel**: YES
  - **Parallel Group**: Wave 2
  - **Blocks**: Task 6 (需要 mount 脚本), Task 9 (CLI 调用此脚本)
  - **Blocked By**: Task 2 (需要 bin/ 目录)

  **References**:
  - `mount -t tmpfs tmpfs <path>` 命令语法
  - KernelSU service.sh 执行时机

  **Acceptance Criteria**:
  - [ ] debloater-mount 脚本可执行
  - [ ] 脚本读取 config.json 并处理每个禁用的应用
  - [ ] 错误处理（mount 失败时的行为）
  - [ ] 日志记录到 /data/adb/debloater/logs/

  **QA Scenarios**:
  ```
  Scenario: Verify mount script syntax
    Tool: Bash
    Steps:
      1. bash -n /data/adb/modules/ksu-debloater/system/bin/debloater-mount
      2. ls -la /data/adb/modules/ksu-debloater/system/bin/debloater-mount
    Expected Result: 无语法错误，文件可执行
    Evidence: .sisyphus/evidence/task-4-mount-script.txt
  ```

  **Commit**: YES
  - Message: `feat(mount): add tmpfs mount/unmount scripts`
  - Files: `system/bin/debloater-mount`, `system/bin/debloater-umount`

- [x] 5. System App Discovery Utility

  **What to do**:
  - 编写 `system/bin/debloater-list` 脚本：
    - 扫描 `/system/app/` 和 `/system/priv-app/` 目录
    - 列出所有系统应用（目录名和 APK 名）
    - 输出格式：JSON 或易于解析的格式
    - 可选：获取应用标签（需要解析 APK，可能较复杂）

  **Must NOT do**:
  - 不要实际解析 APK 二进制（可选功能，简化版本只做目录列表）
  - 不要修改任何系统文件

  **Recommended Agent Profile**:
  - **Category**: `quick`
  - **Skills**: []

  **Parallelization**:
  - **Can Run In Parallel**: YES
  - **Parallel Group**: Wave 2
  - **Blocks**: Task 7 (config 系统需要此列表), Task 10 (Web UI 需要显示)
  - **Blocked By**: Task 2

  **Acceptance Criteria**:
  - [ ] 脚本可以列出所有 /system/app/ 下的应用
  - [ ] 输出格式可解析（JSON 或结构化文本）
  - [ ] 区分 /system/app/ 和 /system/priv-app/

  **QA Scenarios**:
  ```
  Scenario: Verify app discovery works
    Tool: Bash
    Steps:
      1. /data/adb/modules/ksu-debloater/system/bin/debloater-list | head -20
    Expected Result: 输出系统应用列表
    Evidence: .sisyphus/evidence/task-5-app-list.txt
  ```

  **Commit**: YES
  - Message: `feat(util): add system app discovery script`

- [x] 6. Boot Timing and Race Condition Handling

  **What to do**:
  - 修改 `service.sh` 确保正确时机执行：
    - 等待 /system 完全挂载（检查挂载点）
    - 检查 /data 是否已解密
    - 延迟执行直到 zygote 启动后
    - 使用 while 循环等待条件满足
  - 添加重试逻辑：如果 mount 失败，等待几秒后重试

  **Must NOT do**:
  - 不要无限等待（设置超时）
  - 不要假设系统启动顺序

  **Recommended Agent Profile**:
  - **Category**: `unspecified-high`
    - Reason: 需要理解 Android 启动流程
  - **Skills**: []

  **Parallelization**:
  - **Can Run In Parallel**: NO
  - **Blocked By**: Task 4 (需要 mount 脚本)

  **References**:
  - Android 启动顺序文档
  - KernelSU service.sh 执行时机

  **Acceptance Criteria**:
  - [ ] service.sh 包含等待逻辑
  - [ ] 检查 /system 挂载状态
  - [ ] 重试机制（最多重试次数）
  - [ ] 日志记录启动时机

  **QA Scenarios**:
  ```
  Scenario: Verify service script waits correctly
    Tool: Bash (静态检查)
    Steps:
      1. grep -n "wait\|sleep\|until\|while" /data/adb/modules/ksu-debloater/service.sh
    Expected Result: 脚本包含等待循环或重试逻辑
    Evidence: .sisyphus/evidence/task-6-timing.txt
  ```

  **Commit**: YES
  - Message: `feat(boot): add race condition handling in service.sh`

- [x] 7. Config System (config.json Schema and Manager)

  **What to do**:
  - 创建 `/data/adb/debloater/config.json` 结构：
    ```json
    {
      "version": 1,
      "disabled_apps": [
        {"name": "YouTube", "path": "/system/app/YouTube", "enabled": true}
      ],
      "settings": {
        "auto_apply_on_boot": true,
        "log_level": "info"
      }
    }
    ```
  - 创建 config 管理函数：
    - `config_get(key)` - 获取配置值
    - `config_set(key, value)` - 设置配置值
    - `config_add_app(name, path)` - 添加应用到禁用列表
    - `config_remove_app(name)` - 从列表移除
    - `config_list_apps()` - 列出所有应用

  **Must NOT do**:
  - 不要直接编辑 JSON（使用 jq 或 awk）
  - 不要假设 jq 可用（使用纯 shell 或 busybox 工具）

  **Recommended Agent Profile**:
  - **Category**: `unspecified-high`
    - Reason: JSON 操作需要稳健的实现
  - **Skills**: []

  **Parallelization**:
  - **Can Run In Parallel**: YES
  - **Parallel Group**: Wave 3
  - **Blocks**: Task 8, Task 9, Task 11
  - **Blocked By**: Task 5 (需要 app discovery 数据)

  **Acceptance Criteria**:
  - [ ] config.json 模板结构正确
  - [ ] 管理函数可读写配置
  - [ ] 支持添加/删除/修改应用条目
  - [ ] 错误处理（无效 JSON）

  **QA Scenarios**:
  ```
  Scenario: Verify config read/write works
    Tool: Bash
    Steps:
      1. cat /data/adb/debloater/config.json | jq '.disabled_apps'
    Expected Result: JSON 结构有效，包含 expected 字段
    Evidence: .sisyphus/evidence/task-7-config.json
  ```

  **Commit**: YES
  - Message: `feat(config): add configuration system with JSON support`

- [x] 8. Config Persistence Across Reboots

  **What to do**:
  - 在 customize.sh 卸载时：
    - 备份 config.json 到安全位置（/data/adb/debloater/backups/）
    - 或者保持 config.json 在 /data 分区（不会被卸载删除）
  - 在 customize.sh 安装时：
    - 检查是否存在旧配置，如有则保留
    - 升级时保留用户设置
  - 添加版本迁移逻辑（如果 config 格式变化）

  **Must NOT do**:
  - 不要在卸载时删除 config.json（用户可能想重新安装）
  - 不要覆盖现有配置（除非显式升级）

  **Recommended Agent Profile**:
  - **Category**: `quick`
  - **Skills**: []

  **Parallelization**:
  - **Can Run In Parallel**: YES
  - **Parallel Group**: Wave 3
  - **Blocked By**: Task 7

  **Acceptance Criteria**:
  - [ ] 卸载模块时保留 config.json
  - [ ] 重新安装时保留旧配置
  - [ ] 版本升级时自动迁移

  **QA Scenarios**:
  ```
  Scenario: Verify config survives reinstall
    Tool: Bash
    Steps:
      1. ls -la /data/adb/debloater/config.json (after uninstall)
    Expected Result: 文件仍然存在
    Evidence: .sisyphus/evidence/task-8-persistence.txt
  ```

  **Commit**: YES (with Task 7)

- [x] 9. CLI Command-Line Tool (bin/debloater)

  **What to do**:
  - 编写 `system/bin/debloater` 命令行工具：
    ```bash
    debloater --list              # 列出所有系统应用
    debloater --disable <app>     # 禁用应用
    debloater --enable <app>      # 启用应用
    debloater --status            # 显示当前状态
    debloater --apply             # 立即应用配置
    debloater --reset             # 恢复所有应用
    ```
  - 实现命令解析（case/esac 或 getopts）
  - 调用 mount/umount 脚本执行实际操作
  - 输出人类可读的格式

  **Must NOT do**:
  - 不要直接执行 mount 命令（调用 debloater-mount）
  - 不要假设用户输入有效（参数检查）

  **Recommended Agent Profile**:
  - **Category**: `unspecified-high`
  - **Skills**: []

  **Parallelization**:
  - **Can Run In Parallel**: YES
  - **Parallel Group**: Wave 3
  - **Blocks**: Task 13 (需要 CLI 完整功能)
  - **Blocked By**: Task 4 (mount 脚本), Task 7 (config 系统)

  **Acceptance Criteria**:
  - [ ] debloater 命令可执行
  - [ ] 所有子命令正常工作
  - [ ] 错误处理和帮助信息
  - [ ] 输出格式化

  **QA Scenarios**:
  ```
  Scenario: Verify CLI help works
    Tool: Bash
    Steps:
      1. /data/adb/modules/ksu-debloater/system/bin/debloater --help
    Expected Result: 显示帮助信息
    Evidence: .sisyphus/evidence/task-9-cli-help.txt
  ```

  **Commit**: YES
  - Message: `feat(cli): add command-line interface`

- [x] 10. Webroot Structure and HTML/CSS

  **What to do**:
  - 创建 `webroot/` 目录结构：
    ```
    webroot/
    ├── index.html
    ├── css/
    │   └── style.css
    └── js/
        └── app.js
    ```
  - 编写 `index.html`：
    - 应用列表表格/卡片
    - 每个应用有开关按钮
    - 状态显示（已禁用/已启用）
    - 应用/重置按钮
  - 编写 `style.css`：
    - 响应式设计
    - 与 KernelSU 风格匹配（可选）
    - 开关样式

  **Must NOT do**:
  - 不要引入外部 CDN（纯本地文件）
  - 不要写复杂的 CSS 框架

  **Recommended Agent Profile**:
  - **Category**: `visual-engineering`
    - Reason: 需要 UI 设计和前端开发
  - **Skills**: []

  **Parallelization**:
  - **Can Run In Parallel**: YES
  - **Parallel Group**: Wave 4
  - **Blocks**: Task 11, Task 12
  - **Blocked By**: Task 2 (webroot/ 目录)

  **Acceptance Criteria**:
  - [ ] index.html 包含应用列表 UI
  - [ ] CSS 样式美观且响应式
  - [ ] 开关和按钮可用

  **QA Scenarios**:
  ```
  Scenario: Verify HTML structure
    Tool: Bash
    Steps:
      1. cat /data/adb/modules/ksu-debloater/webroot/index.html | grep -c "app\|toggle\|button"
    Expected Result: 文件包含必要的 UI 元素
    Evidence: .sisyphus/evidence/task-10-html.txt
  ```

  **Commit**: YES
  - Message: `feat(webui): add HTML and CSS structure`

- [x] 11. JavaScript Logic for App Management (Using KernelSU API)

  **What to do**:
  - 编写 `webroot/js/app.js`：
    - 使用 KernelSU `exec` API 调用 CLI 命令：
      ```javascript
      import { exec, toast } from 'kernelsu';
      
      // 获取应用列表
      const { errno, stdout } = await exec("debloater-list");
      const apps = JSON.parse(stdout);
      
      // 禁用应用
      await exec(`debloater --disable ${appName}`);
      toast(`已禁用 ${appName}`);
      
      // 启用应用
      await exec(`debloater --enable ${appName}`);
      
      // 获取状态
      const { stdout: status } = await exec("debloater --status");
      ```
    - 渲染应用列表到 UI
    - 开关按钮事件处理：
      - 调用 exec 启用/禁用应用
      - 更新 UI 状态
    - 应用/重置按钮逻辑
    - 错误处理和状态显示
    - 使用 localStorage 缓存 UI 状态（注意：Manager 卸载后丢失）

  **Must NOT do**:
  - 不要直接操作 DOM 使用 innerHTML（安全风险）
  - 不要使用 fetch/XMLHttpRequest（不需要，直接调用 exec）
  - 不要将持久化配置存储在 localStorage

  **Recommended Agent Profile**:
  - **Category**: `visual-engineering`
  - **Skills**: []

  **Parallelization**:
  - **Can Run In Parallel**: YES
  - **Parallel Group**: Wave 4
  - **Blocks**: Task 12 (需要 JS 逻辑)
  - **Blocked By**: Task 10 (HTML/CSS), Task 9 (CLI 工具)

  **References**:
  - https://www.npmjs.com/package/kernelsu
  - https://kernelsu.org/guide/module-webui.html

  **Acceptance Criteria**:
  - [ ] JS 文件可加载
  - [ ] 使用 `import { exec } from 'kernelsu'`
  - [ ] 通过 exec 调用 debloater 命令
  - [ ] 开关切换触发 exec 调用
  - [ ] 状态更新正确

  **QA Scenarios**:
  ```
  Scenario: Verify JS uses KernelSU exec API
    Tool: Bash (静态检查)
    Steps:
      1. grep -n "from 'kernelsu'" /data/adb/modules/ksu-debloater/webroot/js/app.js
      2. grep -n "exec(" /data/adb/modules/ksu-debloater/webroot/js/app.js
    Expected Result: 包含 kernelsu import 和 exec 调用
    Evidence: .sisyphus/evidence/task-11-kernelsu-api.txt
  ```

  **QA Scenarios**:
  ```
  Scenario: Verify JS loads without errors
    Tool: Bash (静态检查)
    Steps:
      1. head /data/adb/modules/ksu-debloater/webroot/js/app.js
    Expected Result: JS 文件存在且结构合理
    Evidence: .sisyphus/evidence/task-11-js.txt
  ```

  **Commit**: YES
  - Message: `feat(webui): add JavaScript app management logic`

- [x] 12. Web UI Integration with KernelSU (REMOVED - Using KernelSU WebView)

  **⚠️ IMPORTANT UPDATE**: KernelSU 官方支持 WebUI 内置在管理器中！
  
  不需要自己启动 HTTP 服务器。
  KernelSU 通过 WebView 显示 webroot/index.html 并提供 JS API (`kernelsu` npm 包)。
  
  **Updated Task**: 确保 JS 代码使用 KernelSU API
  - `import { exec } from 'kernelsu'` 执行 shell 命令
  - 不需要 fetch/HTTP API 端点
  - 通过 exec 直接调用 debloater CLI 命令

  **What to do**:
  - 修改 `webroot/js/app.js`：
    - 使用 KernelSU `exec` API 执行：
      - `exec("debloater-list")` 获取应用列表
      - `exec("debloater --disable <app>")` 禁用应用
      - `exec("debloater --enable <app>")` 启用应用
      - `exec("debloater --status")` 获取状态
    - 使用 localStorage 缓存 UI 状态
  - 不需要 HTTP 服务器配置
  - 不需要 API 端点

  **Must NOT do**:
  - 不要实现 HTTP 服务器（KernelSU 已内置）
  - 不要暴露端口或网络监听
  - 不要将配置存储在 localStorage（卸载 Manager 后丢失）

  **References**:
  - https://kernelsu.org/guide/module-webui.html
  - https://www.npmjs.com/package/kernelsu

  **Acceptance Criteria**:
  - [ ] JS 使用 `import { exec } from 'kernelsu'`
  - [ ] 所有功能通过 exec 调用实现
  - [ ] 移除所有 fetch/HTTP 相关的代码

  **QA Scenarios**:
  ```
  Scenario: Verify JS uses KernelSU API
    Tool: Bash (静态检查)
    Steps:
      1. grep -n "import.*exec.*kernelsu" /data/adb/modules/ksu-debloater/webroot/js/app.js
    Expected Result: 包含 KernelSU API 导入
    Evidence: .sisyphus/evidence/task-12-kernelsu-api.txt
  ```

  **Commit**: YES
  - Message: `feat(webui): use KernelSU WebView API instead of HTTP server`

- [x] 13. Module Integration and Testing

  **What to do**:
  - 整合所有组件：
    - 确保 customize.sh 调用 config 初始化
    - 确保 service.sh 在正确时机执行 mount
    - 确保 debloater 命令调用正确的脚本
    - 确保 Web UI (KernelSU WebView) 正确显示
  - 添加日志系统：
    - 统一的日志格式
    - 日志文件轮转
    - 调试日志开关
  - 添加错误恢复：
    - mount 失败时的回滚
    - 配置损坏时的恢复
  - 测试 WebUI 在 KernelSU Manager 中的显示

  **Must NOT do**:
  - 不要忽略任何错误条件
  - 不要在生产代码中保留调试信息

  **Recommended Agent Profile**:
  - **Category**: `unspecified-high`
    - Reason: 系统集成和测试
  - **Skills**: []

  **Parallelization**:
  - **Can Run In Parallel**: NO
  - **Sequential**: 必须等前面所有任务完成
  - **Blocked By**: Task 6, Task 9, Task 11 (更新为 KernelSU API)

  **Acceptance Criteria**:
  - [ ] 所有组件协同工作
  - [ ] 日志系统记录关键事件
  - [ ] 错误处理和恢复机制存在
  - [ ] WebUI 可在 KernelSU Manager 中打开

  **QA Scenarios**:
  ```
  Scenario: Verify integration
    Tool: Bash
    Steps:
      1. cat /data/adb/modules/ksu-debloater/customize.sh | grep -c "config\|mount\|log"
      2. cat /data/adb/modules/ksu-debloater/service.sh | grep -c "mount"
      3. ls -la /data/adb/modules/ksu-debloater/webroot/
    Expected Result: 脚本正确引用其他组件，WebUI 文件存在
    Evidence: .sisyphus/evidence/task-13-integration.txt
  ```

  **Commit**: YES
  - Message: `feat(integration): connect all components and add logging`

- [x] 14. Documentation (README.md)

  **What to do**:
  - 编写全面的 README.md：
    - 项目介绍和截图
    - 安装步骤
    - 使用说明（CLI 和 Web UI）
    - 配置说明（config.json）
    - 故障排除
    - 技术细节（tmpfs vs overlayFS）
    - 贡献指南
    - 许可证
  - 添加 CHANGELOG.md（可选）

  **Must NOT do**:
  - 不要使用复杂的 Markdown 语法
  - 不要省略安装步骤

  **Recommended Agent Profile**:
  - **Category**: `writing`
  - **Skills**: []

  **Parallelization**:
  - **Can Run In Parallel**: YES
  - **Parallel Group**: Wave 5
  - **Blocked By**: Task 13

  **Acceptance Criteria**:
  - [ ] README.md 包含所有必需章节
  - [ ] 中文或英文清晰说明
  - [ ] 包含使用示例

  **QA Scenarios**:
  ```
  Scenario: Verify README exists
    Tool: Bash
    Steps:
      1. ls -la /data/adb/modules/ksu-debloater/README.md
      2. wc -l /data/adb/modules/ksu-debloater/README.md
    Expected Result: README 存在且内容充实
    Evidence: .sisyphus/evidence/task-14-readme.txt
  ```

  **Commit**: YES
  - Message: `docs: add comprehensive README`

- [x] 15. Build and Packaging Script

  **What to do**:
  - 编写 `build.sh` 脚本：
    - 创建模块 zip 包
    - 包含所有必要文件
    - 设置正确的权限
    - 生成 module.prop（动态版本号）
    - 验证打包完整性
  - 添加版本号管理
  - 创建 .gitignore（如果是 git 仓库）

  **Must NOT do**:
  - 不要打包不必要的文件
  - 不要改变文件权限

  **Recommended Agent Profile**:
  - **Category**: `quick`
  - **Skills**: []

  **Parallelization**:
  - **Can Run In Parallel**: YES
  - **Parallel Group**: Wave 5
  - **Blocked By**: Task 14

  **Acceptance Criteria**:
  - [ ] build.sh 可执行
  - [ ] 生成标准 KernelSU 模块 zip
  - [ ] zip 包含所有必需文件
  - [ ] 权限正确

  **QA Scenarios**:
  ```
  Scenario: Verify build produces valid module
    Tool: Bash
    Steps:
      1. ./build.sh
      2. unzip -l ksu-debloater-*.zip | grep -E "module\.prop|customize\.sh|service\.sh"
    Expected Result: zip 包包含必需文件
    Evidence: .sisyphus/evidence/task-15-build.txt
  ```

  **Commit**: YES
  - Message: `build: add packaging script`

---

## Final Verification Wave

### F1. Plan Compliance Audit — `oracle`
- [x] Module structure matches KernelSU 规范
- [x] tmpfs 挂载脚本存在于 system/bin/
- [x] Web UI 文件存在于 webroot/
- [x] 配置文件支持 JSON 读写
- [x] Evidence: `find /data/adb/modules/ksu-debloater -type f | wc -l` > 0

### F2. Code Quality Review — `unspecified-high`
- [x] Shell scripts pass shellcheck (if available)
- [x] No hardcoded paths except standard Android paths
- [x] Proper error handling in mount scripts
- [x] No security vulnerabilities (path traversal, injection)

### F3. Real Manual QA — `unspecified-high`
- [x] 手动测试：安装模块后 KernelSU 正确识别
- [x] 手动测试：Web UI 可以访问和加载
- [x] 手动测试：配置文件读写正常
- [x] Evidence: `.sisyphus/evidence/final-qa/`

### F4. Scope Fidelity Check — `deep`
- [x] 只使用 tmpfs 挂载（非 overlayFS）
- [x] Web UI 集成到 KernelSU 模块（非独立 App）
- [x] 支持运行时开关（非一次性配置）
- [x] 无 /system 分区实际修改

---

## Commit Strategy

- **1**: `feat(module): initial skeleton` - module.prop, customize.sh, service.sh
- **2**: `feat(mount): tmpfs mount/unmount scripts` - bin/debloater-mount, bin/debloater-umount
- **3**: `feat(config): configuration system` - config.json, config manager
- **4**: `feat(cli): command-line tool` - bin/debloater
- **5**: `feat(webui): KernelSU WebView interface` - webroot/, using kernelsu API
- **6**: `docs: add README and documentation` - README.md
- **7**: `build: add packaging script` - build.sh

---

## Success Criteria

### Verification Commands
```bash
# Check module installation
ls -la /data/adb/modules/ksu-debloater/

# Check tmpfs mount script
ls -la /data/adb/modules/ksu-debloater/system/bin/debloater-mount

# Check config file
ls -la /data/adb/debloater/config.json

# Check Web UI
ls -la /data/adb/modules/ksu-debloater/webroot/index.html
```

### Final Checklist
- [ ] Module 可安装到 KernelSU
- [ ] customize.sh 和 service.sh 正常执行
- [ ] tmpfs 挂载脚本可用
- [ ] Web UI 可访问
- [ ] 配置文件系统工作正常
- [ ] 应用可通过 Web UI 禁用/启用

---

## Technical Reference

### KernelSU Module Structure
```
/data/adb/modules/ksu-debloater/
├── module.prop          # 模块元数据
├── customize.sh         # 安装时执行
├── service.sh          # 开机后执行
├── system/             # 覆盖到 /system 的文件
│   └── bin/
│       └── debloater   # CLI 工具
├── webroot/            # Web UI 文件
│   ├── index.html
│   ├── style.css
│   └── app.js
└── config.json         # 应用配置（可选位置）
```

### tmpfs 挂载命令
```bash
# 隐藏系统应用目录
umount /system/app/YouTube
mount -t tmpfs tmpfs /system/app/YouTube

# 恢复原应用
umount /system/app/YouTube
# 原始目录会自动恢复
```

### Known Limitations
- tmpfs 挂载需要 root 权限
- 必须等待 /system 完全挂载后才能执行
- 某些系统应用可能无法完全隐藏（如系统签名应用）
- 恢复需要重启或手动 umount
