import Foundation
import Combine

class MusicMonitorCLI {
    private var cancellables = Set<AnyCancellable>()
    private let viewModel = MusicMonitorViewModel()
    private let accessToken: String?
    private let refreshToken: String?
    private let session: String?
    
    init(accessToken: String?, refreshToken: String?, session: String?) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.session = session
    }
    
    deinit {
        // 清理资源
    }
    
    func run() throws {
        print("🎵 Music Monitor CLI Mode")
        print("==========================")
        
        // 检查是否在正确的目录
        if !FileManager.default.fileExists(atPath: "Package.swift") {
            print("❌ Please run this script from MusicMonitor directory")
            exit(1)
        }
        
        // 设置认证信息
        if let session = session, !session.isEmpty {
            viewModel.setFeishuSession(session)
            print("✅ Feishu authentication configured")
            print("   Music monitoring + Feishu sync enabled")
            print("   Sync interval: 10 minutes (to avoid rate limiting)")
        } else if let accessToken = accessToken,
                  let refreshToken = refreshToken {
            viewModel.setFeishuAuth(accessToken: accessToken, refreshToken: refreshToken)
            print("✅ Feishu authentication configured (legacy mode)")
            print("   Music monitoring + Feishu sync enabled")
            print("   Sync interval: 10 minutes (to avoid rate limiting)")
        } else {
            print("⚠️  No Feishu authentication provided")
            print("   Music monitoring will work without Feishu sync")
            print("   Run with --session flag to enable Feishu sync")
            print("   Example: MusicMonitor --session YOUR_SESSION_VALUE")
            print("   Or use legacy flags: --access-token TOKEN --refresh-token TOKEN")
        }
        
        // 开始监控
        print("🎧 Starting music monitoring...")
        print("📊 Current music status will be displayed below:")
        print("   - Press Ctrl+C to exit")
        print("   - Status updates every 1 minute")
        print("   - Feishu sync every 10 minutes (if authentication is configured)")
        print("")
        
        // 订阅音乐信息更新
        viewModel.$currentMusicInfo
            .sink { [weak self] musicInfo in
                self?.displayMusicInfo(musicInfo)
            }
            .store(in: &cancellables)
        
        viewModel.startMonitoring()
        
        // 设置信号处理
        setupSignalHandling()
        
        // 主运行循环 - 保持程序运行
        RunLoop.main.run()
    }
    
    // 显示音乐信息
    private func displayMusicInfo(_ musicInfo: MusicInfo) {
        // 清除当前行（为了实时更新）
        print("\u{001B}[2K\u{001B}[0G", terminator: "")
        
        if musicInfo.title.isEmpty && musicInfo.artist.isEmpty {
            print("🎵 没有音乐在播放", terminator: "\n")
            return
        }
        
        // 构建播放状态图标
        let statusIcon: String
        switch musicInfo.playbackState {
        case .playing:
            statusIcon = "▶️"
        case .paused:
            statusIcon = "⏸️"
        case .stopped:
            statusIcon = "⏹️"
        case .unknown:
            statusIcon = "❓"
        }
        
        // 构建时长显示
        let currentTime = formatTime(musicInfo.elapsedTime ?? 0)
        let totalTime = formatTime(musicInfo.duration ?? 0)
        let timeDisplay = "\(currentTime) / \(totalTime)"
        
        // 显示音乐信息
        print("\(statusIcon) \(musicInfo.title)", terminator: "\n")
        if !musicInfo.artist.isEmpty {
            print("   🎤 \(musicInfo.artist)", terminator: "\n")
        }
        if !musicInfo.album.isEmpty {
            print("   💿 \(musicInfo.album)", terminator: "\n")
        }
        print("   ⏱️  \(timeDisplay)", terminator: "\n")
        
        if !musicInfo.bundleIdentifier.isEmpty {
            let playerName = getPlayerName(from: musicInfo.bundleIdentifier)
            print("   📱 \(playerName)", terminator: "\n")
        }
        
        print("") // 空行分隔
    }
    
    // 格式化时间显示
    private func formatTime(_ time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    // 从Bundle ID获取播放器名称
    private func getPlayerName(from bundleIdentifier: String) -> String {
        switch bundleIdentifier {
        case "com.apple.Music":
            return "Apple Music"
        case "com.spotify.client":
            return "Spotify"
        case "com.netease.163music":
            return "网易云音乐"
        case "com.tencent.qqmusic":
            return "QQ音乐"
        case "com.kugou.kugouMac":
            return "酷狗音乐"
        case "com.kuwo.KuwoMusic":
            return "酷我音乐"
        case "org.videolan.vlc":
            return "VLC Media Player"
        case "com.apple.quicktime.player":
            return "QuickTime Player"
        default:
            return bundleIdentifier
        }
    }
    
    private func setupSignalHandling() {
        let source = DispatchSource.makeSignalSource(signal: SIGINT, queue: .main)
        source.setEventHandler {
            self.handleSIGINT()
        }
        source.resume()
    }
    
    private func handleSIGINT() {
        print("\n👋 收到退出信号，正在优雅关闭...")
        
        // 停止监控
        viewModel.stopMonitoring()
        
        // 检查是否需要清空飞书签名
        if viewModel.isAuthenticated {
            print("📝 正在清空飞书签名...")
            
            // 创建信号量来等待异步操作完成
            let semaphore = DispatchSemaphore(value: 0)
            var signatureCleared = false
            
            // 启动异步任务
            Task {
                do {
                    try await viewModel.clearFeishuSignature()
                    signatureCleared = true
                    print("✅ 飞书签名清空成功")
                } catch {
                    print("❌ 清空飞书签名失败: \(error)")
                    signatureCleared = false
                }
                semaphore.signal()
            }
            
            // 等待操作完成，最多等待 10 秒
            let result = semaphore.wait(timeout: .now() + 10)
            
            if result == .timedOut {
                print("⚠️  清空签名操作超时，强制退出")
            } else if signatureCleared {
                print("✅ 飞书签名已清空，现在退出")
            } else {
                print("❌ 飞书签名清空失败，现在退出")
            }
        } else {
            print("ℹ️  未配置飞书认证，直接退出")
        }
        
        // 无论结果如何，都退出程序
        exit(0)
    }
}