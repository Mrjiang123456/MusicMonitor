# 🎵 Music Monitor - 运行指南

## ✅ 项目状态
**项目已成功构建并测试通过！** 所有功能正常工作。

## 🚀 快速开始

### 1. 环境检查
```bash
cd /Users/bytedance/music_live/MusicMonitor
swift --version  # 应该显示 Swift 5.9+
```

### 2. 运行应用

#### GUI 模式（推荐）
```bash
swift run MusicMonitor --gui
```
这将在 macOS 中启动一个图形界面应用，提供以下功能：
- 实时音乐播放器状态显示
- 飞书认证配置界面
- 自动/手动同步控制
- 播放进度条

#### CLI 模式
```bash
swift run MusicMonitor
```
这将在命令行中运行监控，显示日志输出。

#### 带认证的 CLI 模式
```bash
swift run MusicMonitor --access-token <你的ACCESS_TOKEN> --refresh-token <你的REFRESH_TOKEN>
```

### 3. 直接运行可执行文件
```bash
./.build/arm64-apple-macosx/debug/MusicMonitor --gui
```

## 🔧 飞书 API 配置

### 步骤 1: 创建飞书应用
1. 访问 [飞书开放平台](https://open.feishu.cn/)
2. 创建新应用
3. 申请权限：`user.signature:write`（用户签名写入）
4. 获取 App ID 和 App Secret

### 步骤 2: 获取 Access Token
```bash
curl -X POST "https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal" \
     -H "Content-Type: application/json" \
     -d '{"app_id": "YOUR_APP_ID", "app_secret": "YOUR_APP_SECRET"}'
```

### 步骤 3: 获取用户 Token
使用 tenant_access_token 调用用户授权接口，获取包含 `user.signature:write` 权限的用户 token。

### 步骤 4: 配置应用
在 GUI 应用中：
1. 点击"设置认证"按钮
2. 输入 Access Token 和 Refresh Token
3. 保存配置

或使用命令行参数：
```bash
swift run MusicMonitor --access-token <TOKEN> --refresh-token <TOKEN>
```

## 🎯 功能特性

### 实时音乐监控
- ✅ 支持所有主流 macOS 音乐播放器
- ✅ 实时获取歌曲信息：标题、艺术家、专辑
- ✅ 播放状态：播放、暂停、停止
- ✅ 播放进度显示

### 飞书签名同步
- ✅ 自动同步：每 30 秒自动更新
- ✅ 手动同步：点击按钮立即同步
- ✅ 智能签名格式：
  - 🎵 正在播放 - 歌曲名 - 艺术家
  - ⏸️ 已暂停 - 歌曲名 - 艺术家  
  - ⏹️ 已停止 - 暂无播放

### 用户界面
- ✅ 现代化 SwiftUI 设计
- ✅ 实时状态显示
- ✅ 认证配置界面
- ✅ 错误提示和状态反馈

## 📋 测试命令

```bash
# 测试帮助信息
swift run MusicMonitor --help

# 测试版本信息
swift run MusicMonitor --version

# 测试项目构建
swift build

# 运行完整测试
./test.sh
```

## 🐛 故障排除

### 常见问题

**1. GUI 窗口没有显示**
- 确保 macOS 允许应用运行
- 检查是否有其他 GUI 应用正在运行

**2. 音乐监控无反应**
- 确保有音乐播放器在运行
- 检查音乐播放器是否支持 MediaRemote 框架
- 尝试播放不同的音乐播放器

**3. 飞书同步失败**
- 验证 Access Token 和 Refresh Token
- 检查网络连接
- 确认飞书应用权限设置

**4. 构建错误**
- 确保 Swift 版本 >= 5.9
- 运行 `swift package update` 更新依赖
- 清理构建：`rm -rf .build`

### 调试模式
```bash
# 启用详细日志
export LOG_LEVEL=debug
swift run MusicMonitor --gui
```

## 📁 项目结构

```
/Users/bytedance/music_live/MusicMonitor/
├── Sources/MusicMonitor/          # 源代码
│   ├── MusicMonitor.swift           # 主程序
│   ├── MusicMonitorViewModel.swift   # 视图模型
│   ├── MediaRemoteService.swift     # 音乐监控
│   ├── FeishuService.swift         # 飞书 API
│   ├── ContentView.swift           # GUI 界面
│   ├── Models.swift                # 数据模型
│   ├── MusicMonitorCLI.swift       # CLI 模式
│   └── mediaremote-adapter.pl     # 监控脚本
├── .build/                        # 构建输出
│   └── arm64-apple-macosx/debug/
│       └── MusicMonitor            # 可执行文件
├── Package.swift                  # 项目配置
├── README.md                     # 项目文档
├── build.sh                      # 构建脚本
├── demo.sh                       # 演示脚本
└── test.sh                       # 测试脚本
```

## 🎉 开始使用！

### 推荐流程：
1. **首次使用**：先运行 GUI 模式熟悉界面
2. **配置认证**：在界面中设置飞书 API Token
3. **开始监控**：播放音乐，观察状态和同步
4. **日常使用**：可以最小化 GUI 应用，后台运行

### 命令提示符：
```bash
# 进入项目目录
cd /Users/bytedance/music_live/MusicMonitor

# 启动 GUI（推荐）
swift run MusicMonitor --gui

# 或者直接运行
./.build/arm64-apple-macosx/debug/MusicMonitor --gui
```

🎊 **现在就开始享受音乐监控体验吧！**