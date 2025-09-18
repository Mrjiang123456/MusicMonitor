# 🎵 Music Monitor

一个 macOS 音乐播放器监控应用，实时监控音乐播放状态并同步到飞书签名。

## 📖 项目简介

Music Monitor 是一个基于 Swift 和 SwiftUI 开发的 macOS 原生应用，它能够：

- 🎧 **实时监控音乐播放状态** - 使用 MediaRemote 框架监控系统中的音乐播放器（如 Apple Music、Spotify、汽水音乐等）
- 🔄 **自动同步飞书签名** - 将当前播放的音乐信息实时同步到飞书用户签名
- 🎨 **现代化用户界面** - 基于 SwiftUI 构建的原生 macOS 应用界面
- ⚡ **多种运行模式** - 支持 GUI 图形界面和 CLI 命令行两种运行方式
- 🔧 **智能管理脚本** - 提供一键安装、运行、监控的管理工具
- 🔐 **安全认证机制** - 支持飞书 OAuth2 和会话令牌认证

## ✨ 功能特性

### 🎵 音乐监控
- 支持多种音乐播放器（Apple Music、Spotify、汽水音乐、网易云音乐等）
- 实时获取播放状态、歌曲信息、艺术家、专辑等
- 自动检测播放器切换和状态变化

### 📱 飞书集成
- 自动将音乐信息同步到飞书个人签名
- 支持自定义签名格式（仅显示图标和歌曲信息，不显示播放器名称）
- 智能状态管理（播放/暂停/停止状态）
- 程序退出时自动清空签名

### 🖥️ 用户界面
- **GUI 模式**：直观的图形界面，实时显示播放状态和同步控制
- **CLI 模式**：命令行运行，适合后台服务和自动化场景
- **监控模式**：自动重启和健康检查，确保服务稳定运行

## 🛠️ 系统要求

- **操作系统**: macOS 13.0 或更高版本
- **开发环境**: Swift 5.9 或更高版本
- **依赖工具**: CMake、Perl（用于 MediaRemote Adapter）
- **权限要求**: 飞书开放平台应用权限

## 🚀 快速开始

### 方法一：使用管理脚本（推荐）

```bash
# 1. 进入项目目录
cd /Users/bytedance/music_live/MusicMonitor

# 2. 一键安装依赖和构建项目
./music_monitor_manager.sh install

# 3. 创建配置文件
./music_monitor_manager.sh config

# 4. 编辑配置文件，设置飞书认证信息
# 编辑 music_monitor.conf 文件，取消注释并填入你的认证信息

# 5. 运行应用
./music_monitor_manager.sh run --gui  # GUI 模式
# 或
./music_monitor_manager.sh run        # CLI 模式
```

### 方法二：手动安装

#### 1. 安装依赖

```bash
# 安装 Homebrew（如果未安装）
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# 安装必要工具
brew install cmake
```

#### 2. 构建 MediaRemote Adapter

```bash
cd /Users/bytedance/music_live/MusicMonitor/mediaremote-adapter
mkdir -p build && cd build
cmake ..
cmake --build .
```

#### 3. 构建 Swift 项目

```bash
cd /Users/bytedance/music_live/MusicMonitor
swift build
```

#### 4. 运行应用

```bash
# GUI 模式
swift run MusicMonitor --gui

# CLI 模式（需要提供认证信息）
swift run MusicMonitor --session "your_session_token"
# 或使用旧的令牌模式
swift run MusicMonitor --access-token "your_access_token" --refresh-token "your_refresh_token"
```

## ⚙️ 配置说明

### 飞书 API 配置

#### 方式一：会话令牌（推荐）
1. 登录飞书网页版
2. 打开开发者工具，在网络请求中找到包含 `session` 的请求头
3. 复制 `session` 值到配置文件

#### 方式二：OAuth2 令牌
1. 访问 [飞书开放平台](https://open.feishu.cn/)
2. 创建应用并获取 App ID 和 App Secret
3. 申请 `user.signature:write` 权限
4. 获取 Access Token 和 Refresh Token

### 配置文件

编辑 `music_monitor.conf` 文件：

```bash
# 飞书认证配置（选择一种方式）
# 方式1：会话令牌（推荐）
FEISHU_SESSION="your_session_token"

# 方式2：访问令牌和刷新令牌（旧模式）
# FEISHU_ACCESS_TOKEN="your_access_token"
# FEISHU_REFRESH_TOKEN="your_refresh_token"

# 运行模式配置
GUI_MODE=false  # 设置为 true 启用 GUI 模式

# 监控配置
HEALTH_CHECK_INTERVAL=60  # 健康检查间隔（秒）
```

## 📋 管理脚本命令

```bash
# 查看帮助
./music_monitor_manager.sh help

# 安装依赖和构建项目
./music_monitor_manager.sh install

# 创建配置文件
./music_monitor_manager.sh config

# 运行应用
./music_monitor_manager.sh run [options]

# 查看运行状态
./music_monitor_manager.sh status

# 停止应用
./music_monitor_manager.sh stop

# 重启应用
./music_monitor_manager.sh restart

# 启动监控守护进程（自动重启）
./music_monitor_manager.sh monitor

# 清理构建文件
./music_monitor_manager.sh clean
```

## 📁 项目结构

```
MusicMonitor/
├── Sources/MusicMonitor/
│   ├── MusicMonitor.swift          # 主程序入口
│   ├── MusicMonitorViewModel.swift # 视图模型和业务逻辑
│   ├── MediaRemoteService.swift    # 音乐播放器监控服务
│   ├── FeishuService.swift         # 飞书 API 服务
│   ├── ContentView.swift           # SwiftUI 用户界面
│   ├── Models.swift                # 数据模型定义
│   ├── MusicMonitorCLI.swift       # 命令行模式实现
│   └── mediaremote-adapter.pl      # MediaRemote 适配器脚本
├── Tests/                          # 测试文件
├── Package.swift                   # Swift 包管理配置
├── music_monitor_manager.sh        # 项目管理脚本
├── music_monitor.conf              # 配置文件
├── README.md                       # 项目文档
└── RUNNING.md                      # 运行指南
```

## 🔧 高级功能

### 监控守护进程
启用监控模式可以确保应用持续运行：

```bash
# 启动监控守护进程
./music_monitor_manager.sh monitor

# 或在运行时启用监控
./music_monitor_manager.sh run --monitor --session "your_session"
```

监控功能包括：
- 每 60 秒检查主进程健康状态
- 进程异常退出时自动重启
- 保存启动参数，重启时使用相同配置
- 最多尝试重启 3 次

### 日志管理
- 自动日志轮转（日志文件超过 10MB 时轮转）
- 保留最近 5 个日志文件
- 日志文件位置：`music_monitor.log`

## 🐛 故障排除

### 常见问题

1. **MediaRemote Adapter 未找到**
   ```bash
   # 重新构建适配器
   ./music_monitor_manager.sh install
   ```

2. **飞书认证失败**
   - 检查配置文件中的认证信息
   - 确认飞书应用权限设置
   - 验证网络连接

3. **音乐播放器检测失败**
   - 确保音乐播放器正在运行
   - 检查系统权限设置
   - 重启应用尝试重新连接

4. **GUI 模式无法启动**
   ```bash
   # 检查系统版本和 Swift 环境
   swift --version
   ./music_monitor_manager.sh clean
   ./music_monitor_manager.sh install
   ```

### 调试模式

```bash
# 查看详细日志
tail -f music_monitor.log

# 检查进程状态
./music_monitor_manager.sh status

# 重新构建项目
./music_monitor_manager.sh clean
./music_monitor_manager.sh install
```

## 🤝 贡献指南

欢迎提交 Issue 和 Pull Request！

### 开发环境设置
1. Fork 本项目
2. 创建功能分支
3. 提交更改
4. 创建 Pull Request

### 代码规范
- 遵循 Swift 官方代码规范
- 添加适当的注释和文档
- 确保所有测试通过

## 📄 许可证

本项目基于 MIT 许可证开源。详见 [LICENSE](LICENSE) 文件。

## 🙏 致谢

- [mediaremote-adapter](https://github.com/ungive/mediaremote-adapter) - 提供 macOS 音乐监控核心功能
- [Swift Argument Parser](https://github.com/apple/swift-argument-parser) - 命令行参数解析
- [飞书开放平台](https://open.feishu.cn/) - API 服务支持

## 📞 支持

如果您在使用过程中遇到问题，请：

1. 查看本文档的故障排除部分
2. 检查 [Issues](../../issues) 中是否有类似问题
3. 创建新的 Issue 描述您的问题

---

**享受音乐，让飞书签名与您的音乐品味同步！** 🎵✨