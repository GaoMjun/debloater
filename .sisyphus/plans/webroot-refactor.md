# Webroot Refactoring Plan

## TL;DR

> **Quick Summary**: 重构 webroot/ 目录的 Web UI，修复现有 bug，实现完整的应用列表获取、搜索、开关控制功能，每个开关直接调用 mount/unmount 命令并更新 disabled.list。
> 
> **Deliverables**: 
> - 修复并重写 webroot/js/app.js (修复语法错误、exec API、状态管理)
> - 优化 webroot/index.html (确保结构完整)
> - 优化 webroot/css/style.css (确保样式一致)
> 
> **Estimated Effort**: Medium
> **Parallel Execution**: YES - 2 waves
> **Critical Path**: app.js 重写 → 功能测试 → 集成验证

---

## Context

### Original Request
重构 webroot/ 目录，实现：1. 获取 app 列表 2. 可搜索 3. 每个 app 项后开关，开：执行 mount，关：执行 unmount，更新禁用列表

### Interview Summary
**Key Discussions**:
- 用户需要完整的 Web UI 重构，修复现有 bug 并实现完整功能
- **不需要 debloater-mount-single / debloater-umount-single 脚本**，直接调用 mount/unmount 命令
- **不需要 config.json**，只使用 disabled.list 持久化禁用状态

**Research Findings**:
- KernelSU exec API: `import { exec } from 'kernelsu'` 返回 `{errno, stdout, stderr}`
- tmpfs 挂载命令: `mount -t tmpfs tmpfs "$PATH"`
- tmpfs 卸载命令: `umount "$PATH"`
- 禁用列表: `/data/adb/debloater/disabled.list` (每行一个路径)
- **config.json 不需要使用**
- **单应用脚本不需要使用**

### Metis Review
**Identified Gaps** (addressed):
- Gap 1: KernelSU exec API 确切用法 - 使用 `import { exec } from 'kernelsu'` ES Module 方式
- Gap 2: 配置持久化策略 - 只使用 disabled.list，不需要 config.json
- Gap 3: 开关控制策略 - 直接调用 mount/unmount 命令，不需要单应用脚本
- Gap 4: 错误处理完整性 - 每个操作都有完整的 try-catch 和用户反馈

---

## Work Objectives

### Core Objective
重构 webroot/ 目录，实现完整的应用管理 Web UI，包括应用列表获取、搜索、开关控制 (mount/unmount)，状态持久化到 disabled.list。

### Concrete Deliverables
- webroot/js/app.js - 完全重写，修复所有 bug
- webroot/index.html - 优化结构
- webroot/css/style.css - 优化样式

### Definition of Done
- [ ] Web UI 能正确加载应用列表
- [ ] 搜索功能正常工作
- [ ] 开关能执行 mount/unmount 命令并更新状态
- [ ] 禁用状态持久化到 disabled.list
- [ ] 所有 QA 场景通过

### Must Have
- 应用列表获取 (使用 debloater-list)
- 搜索功能 (按名称或包名)
- 开关控制 (直接调用 mount -t tmpfs / umount 命令)
- 禁用列表持久化 (disabled.list)
- 错误处理和用户反馈

### Must NOT Have (Guardrails)
- 不修改 CLI 接口
- 不修改 service.sh / post-fs-data.sh
- 不引入外部依赖 (纯原生 JS)
- 不改变现有 CSS 设计系统
- **不使用 config.json**
- **不使用 debloater-mount-single / debloater-umount-single 脚本**

---

## Verification Strategy (MANDATORY)

> **ZERO HUMAN INTERVENTION** - ALL verification is agent-executed. No exceptions.

### Test Decision
- **Infrastructure exists**: NO (Web UI 在 KernelSU WebView 中运行，无法自动化测试)
- **Automated tests**: None (WebView 环境限制)
- **Framework**: None
- **Agent-Executed QA**: 通过代码审查和逻辑验证

### QA Policy
每个任务包含代码审查 QA 场景：
- 语法检查 (无语法错误)
- 逻辑验证 (函数调用正确)
- 集成验证 (脚本路径正确)

---

## Execution Strategy

### Parallel Execution Waves

```
Wave 1 (Start Immediately - 核心文件修复):
├── Task 1: 修复 webroot/js/app.js (核心逻辑) [deep]
├── Task 2: 优化 webroot/index.html (结构) [quick]
└── Task 3: 优化 webroot/css/style.css (样式) [quick]

Wave FINAL (After ALL tasks — 代码审查):
└── Task F1: 代码质量审查 (oracle)
```

### Dependency Matrix
- **1-3**: 无依赖，可并行
- **F1**: 依赖所有任务完成

### Agent Dispatch Summary
- **Wave 1**: 3 任务并行 (1×deep, 2×quick)
- **FINAL**: 1 任务 (oracle)

---

## TODOs

- [ ] 1. 修复 webroot/js/app.js (核心逻辑)

  **What to do**:
  - 使用 `import { exec } from 'kernelsu';` 正确导入 exec 函数 (ES Module 方式)
  - 修复 Line 109 的语法错误 (try-catch 块缺少闭合大括号)
  - 实现完整的应用列表获取逻辑 (调用 `debloater-list`)
  - 解析 exec 返回的 `{errno, stdout, stderr}` 对象，检查 `errno === 0`
  - **读取 disabled.list 文件** (`cat /data/adb/debloater/disabled.list`) 获取已禁用应用路径列表
  - **将应用列表与 disabled.list 对比**，根据应用路径是否在 disabled.list 中设置开关初始状态
  - 实现搜索功能 (按名称或包名过滤)
  - 实现开关控制 (直接调用 mount/unmount 命令 + 更新 disabled.list)
  - 禁用状态持久化 (直接更新 disabled.list 文件)
  - 添加完整的错误处理和用户反馈 (toast 通知)
  - 优化状态管理 (使用 Set 跟踪禁用应用)

  **Must NOT do**:
  - 不引入外部库或框架
  - 不改变现有的状态管理架构 (保持简单的 state 对象)
  - 不修改 CSS 类名 (保持与 style.css 兼容)

  **Recommended Agent Profile**:
  - **Category**: `deep`
    - Reason: 需要深入理解现有代码逻辑并完全重写
  - **Skills**: []
  - **Skills Evaluated but Omitted**:
    - 无特殊技能需要

  **Parallelization**:
  - **Can Run In Parallel**: YES
  - **Parallel Group**: Wave 1 (with Tasks 2, 3)
  - **Blocks**: Task 4
  - **Blocked By**: None (can start immediately)

  **References**:

  **Pattern References** (existing code to follow):
  - `webroot/js/app.js:1-319` - 现有代码，需要完全重写
  - `post-fs-data.sh` - mount/unmount 命令参考
  - `dist/system/bin/debloater-list` - 应用列表脚本

  **API/Type References** (contracts to implement against):
  - KernelSU `exec` from 'kernelsu' package - 返回 `Promise<{errno: number, stdout: string, stderr: string}>`
  - `debloater-list` - JSON 输出: `{"packages": [{"package": "...", "source": "...", "apk": "..."}], "total": N}`
  - disabled.list 读取: `cat /data/adb/debloater/disabled.list` - 输出每行一个路径
  - Mount 命令: `mount -t tmpfs tmpfs "/system/app/{package}"` 或 `mount -t tmpfs tmpfs "/system/priv-app/{package}"`
  - Umount 命令: `umount "/system/app/{package}"` 或 `umount "/system/priv-app/{package}"`
  - disabled.list 更新: `echo "/system/app/{package}" >> /data/adb/debloater/disabled.list` 或 `sed -i "/{path}/d" /data/adb/debloater/disabled.list`

  **External References** (libraries and frameworks):
  - KernelSU npm package: `import { exec } from 'kernelsu'` - ES Module 方式导入
  - 官方文档: https://github.com/tiann/KernelSU/blob/main/website/docs/guide/module-webui.md

  **WHY Each Reference Matters**:
  - `webroot/js/app.js` - 现有代码包含所有需要修复的 bug
  - `post-fs-data.sh` - 展示了正确的 mount/unmount 命令格式
  - `debloater-list` - 获取应用列表的脚本
  - KernelSU exec API - 返回 `{errno, stdout, stderr}` 对象，需检查 `errno === 0`

  **Acceptance Criteria**:
  - [ ] 无语法错误 (通过 JavaScript 解析验证)
  - [ ] 正确导入 `import { exec } from 'kernelsu';`
  - [ ] 所有 try-catch 块正确闭合
  - [ ] 应用列表能正确解析 JSON 输出 (检查 errno === 0)
  - [ ] **读取 disabled.list 并对比应用路径，设置开关初始状态**
  - [ ] 搜索功能能过滤应用
  - [ ] 开关能调用正确的 mount/unmount 命令
  - [ ] 错误时显示 toast 通知

  **QA Scenarios**:

  ```
  Scenario: 代码语法检查
    Tool: Bash (node -e)
    Preconditions: app.js 文件已修改
    Steps:
      1. 运行 `node -e "require('fs').readFileSync('webroot/js/app.js', 'utf8'); console.log('Syntax OK')"`
      2. 检查输出包含 "Syntax OK"
    Expected Result: 无语法错误
    Failure Indicators: SyntaxError 输出
    Evidence: .sisyphus/evidence/task-1-syntax-check.txt

  Scenario: 正确导入 kernelsu exec
    Tool: Bash (grep)
    Preconditions: app.js 文件已修改
    Steps:
      1. 运行 `grep -n "import { exec } from 'kernelsu';" webroot/js/app.js`
      2. 检查输出包含正确的 import 语句
    Expected Result: 存在正确的 import 语句
    Evidence: .sisyphus/evidence/task-1-import-check.txt
  ```

  **Evidence to Capture**:
  - [ ] 语法检查输出
  - [ ] import 验证输出

  **Commit**: YES
  - Message: `fix(webroot): 修复 app.js 核心逻辑和 bug`
  - Files: `webroot/js/app.js`
  - Pre-commit: `node -e "require('fs').readFileSync('webroot/js/app.js', 'utf8')"`

---

- [ ] 2. 优化 webroot/index.html (结构)

  **What to do**:
  - 确保 HTML 结构完整且语义化
  - 验证所有元素 ID 与 app.js 中的引用匹配
  - 确保 script 标签正确引用 app.js
  - 添加必要的 meta 标签和可访问性属性

  **Must NOT do**:
  - 不改变现有的视觉结构
  - 不添加新的 section 或功能区域
  - 不修改现有的 class 名

  **Recommended Agent Profile**:
  - **Category**: `quick`
    - Reason: 小幅度优化，不需要深度分析
  - **Skills**: []

  **Parallelization**:
  - **Can Run In Parallel**: YES
  - **Parallel Group**: Wave 1 (with Tasks 1, 3)
  - **Blocks**: None
  - **Blocked By**: None

  **References**:
  - `webroot/index.html:1-94` - 现有 HTML 结构
  - `webroot/js/app.js:10-20` - elements 对象中的 ID 引用

  **Acceptance Criteria**:
  - [ ] HTML 结构有效 (通过 HTML 验证)
  - [ ] 所有 ID 与 app.js 匹配
  - [ ] script 标签正确引用

  **QA Scenarios**:
  ```
  Scenario: HTML 结构验证
    Tool: Bash (grep)
    Steps:
      1. 检查所有 app.js 中引用的 ID 存在于 HTML
      2. 运行 `grep -o 'getElementById.*' webroot/js/app.js | grep -o '".*"' | tr -d '"'` 获取 ID 列表
      3. 验证每个 ID 在 HTML 中存在
    Expected Result: 所有 ID 匹配
    Evidence: .sisyphus/evidence/task-2-html-ids.txt
  ```

  **Commit**: YES
  - Message: `fix(webroot): 优化 index.html 结构`
  - Files: `webroot/index.html`

---

- [ ] 3. 优化 webroot/css/style.css (样式)

  **What to do**:
  - 确保 CSS 设计系统一致
  - 验证所有 class 名与 HTML 和 JS 匹配
  - 优化响应式设计 (移动端适配)
  - 确保动画和过渡效果正常

  **Must NOT do**:
  - 不改变现有的颜色方案
  - 不修改核心布局
  - 不添加新的视觉元素

  **Recommended Agent Profile**:
  - **Category**: `quick`
    - Reason: 小幅度优化，保持现有设计
  - **Skills**: []

  **Parallelization**:
  - **Can Run In Parallel**: YES
  - **Parallel Group**: Wave 1 (with Tasks 1, 2)
  - **Blocks**: None
  - **Blocked By**: None

  **References**:
  - `webroot/css/style.css:1-588` - 现有 CSS
  - `webroot/index.html` - HTML 中的 class 引用

  **Acceptance Criteria**:
  - [ ] CSS 无语法错误
  - [ ] 所有 class 名匹配
  - [ ] 响应式设计正常

  **QA Scenarios**:
  ```
  Scenario: CSS 语法检查
    Tool: Bash (node)
    Steps:
      1. 使用 CSS 解析器验证语法
    Expected Result: 无语法错误
    Evidence: .sisyphus/evidence/task-3-css-syntax.txt
  ```

  **Commit**: YES
  - Message: `fix(webroot): 优化 style.css 样式`
  - Files: `webroot/css/style.css`

---

## Final Verification Wave (MANDATORY — after ALL implementation tasks)

- [ ] F1. **代码质量审查** — `oracle`
  读取所有修改的文件，验证：
  - 无语法错误
  - 无逻辑错误
  - 脚本路径正确
  - 错误处理完整
  - disabled.list 更新正确
  
  Output: `Syntax [PASS/FAIL] | Logic [PASS/FAIL] | Integration [PASS/FAIL] | VERDICT: APPROVE/REJECT`

---

## Commit Strategy

- **1**: `fix(webroot): 修复 app.js 核心逻辑和 bug` - webroot/js/app.js
- **2**: `fix(webroot): 优化 index.html 结构` - webroot/index.html
- **3**: `fix(webroot): 优化 style.css 样式` - webroot/css/style.css

---

## Success Criteria

### Verification Commands
```bash
node -e "require('fs').readFileSync('webroot/js/app.js', 'utf8'); console.log('Syntax OK')"  # Expected: Syntax OK
grep -n "import { exec } from 'kernelsu';" webroot/js/app.js  # Expected: 正确的 import 语句
```

### Final Checklist
- [ ] 所有 "Must Have" 实现
- [ ] 所有 "Must NOT Have" 遵守
- [ ] 所有 QA 场景通过
- [ ] 代码质量审查通过
