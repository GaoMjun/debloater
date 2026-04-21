# Debloater

基于 KernelSU 的系统应用禁用工具，通过 WebUI 界面管理设备上的系统应用。

## 功能特点

- 📱 **系统应用管理**：列出所有 `/product/app/`、`/system/app/`、`/system_ext/app/` 等目录下的系统应用
- 🔍 **实时搜索**：支持按应用名称或包名快速筛选
- 🔄 **动态挂载**：使用 tmpfs 临时挂载实现应用启用/禁用的切换
- 🎨 **暗黑模式 UI**：现代化深色主题设计
- 🚀 **KernelSU 集成**：原生 Root 权限执行系统命令

## 工作原理

Debloater 利用 Linux 的 `tmpfs` 文件系统特性来实现应用的动态启用/禁用：

1. **禁用应用**：执行 `umount` 卸载应用的 APK 目录
2. **启用应用**：使用 `mount -t tmpfs tmpfs <path>` 创建空 tmpfs 覆盖原目录
3. 由于 tmpfs 是空的，Android 无法找到 APK，应用即被禁用
4. 重启后恢复原状（临时生效）

## 安装

### 前提条件

- 设备已 Root 并安装 [KernelSU](https://github.com/tiann/KernelSU)
- KernelSU 版本 >= 0.6.1（支持 WebUI）

### 构建模块

```bash
chmod +x build.sh
./build.sh
```

构建完成后，在 `dist/` 目录下会生成 `debloater.zip` 文件。

### 安装到设备

1. 将 `dist/debloater.zip` 复制到 Android 设备
2. 打开 KernelSU Manager → Modules → Install Module
3. 选择 ZIP 文件并确认安装
4. 重启设备

## 使用方法

1. 打开 KernelSU Manager
2. 进入当前模块的 WebUI 页面
3. 浏览系统应用列表
4. 点击开关即可启用/禁用应用

## 技术栈

- **前端**：原生 HTML/CSS/JavaScript (ES Modules)
- **样式**：CSS Variables + Flexbox 布局
- **后端**：Shell 脚本 + Android pm 命令
- **API**：KernelSU Web API (`ksu.exec`, `ksu.spawn`)

## 项目结构

```
debloater/
├── build.sh           # 构建脚本
├── customize.sh       # Magisk/KernelSU 安装脚本入口
├── module.prop        # 模块配置文件
├── post-fs-data.sh    # 开机初始化脚本
├── webroot/           # WebUI 静态资源
│   ├── index.html     # 主页面
│   ├── css/
│   │   └── style.css  # 样式文件
│   └── js/
│       ├── app.js     # 应用逻辑
│       └── kernelsu.js # KernelSU API 封装
└── dist/              # 构建输出目录
    └── debloater.zip  # 最终模块包
```

## 开发

### 本地测试

修改 `webroot/` 下的文件后，直接重新构建即可：

```bash
./build.sh
```

## 注意事项

⚠️ **谨慎操作**：禁用错误的系统应用可能导致系统不稳定或功能异常

- 不确定用途的应用建议保持启用状态
- 某些依赖关系复杂的应用不要随意禁用
- 建议先备份重要数据

## License

MIT License
