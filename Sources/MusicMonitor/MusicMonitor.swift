import SwiftUI
import ArgumentParser

@main
struct MusicMonitor: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "A macOS music player monitor that syncs to Feishu signature",
        version: "1.0.0"
    )
    
    @Option(name: .shortAndLong, help: "Feishu access token")
    var accessToken: String?
    
    @Option(name: .shortAndLong, help: "Feishu refresh token")
    var refreshToken: String?
    
    @Option(name: .long, help: "Feishu session token (recommended for new API)")
    var session: String?
    
    @Flag(name: .shortAndLong, help: "Run in GUI mode")
    var gui = false
    
    mutating func run() throws {
        if gui {
            // 启动 GUI 应用
            let app = NSApplication.shared
            let delegate = AppDelegate()
            delegate.accessToken = accessToken
            delegate.refreshToken = refreshToken
            delegate.session = session
            app.delegate = delegate
            app.run()
        } else {
            // 命令行模式
            let monitor = MusicMonitorCLI(
                accessToken: accessToken,
                refreshToken: refreshToken,
                session: session
            )
            try monitor.run()
        }
    }
}

// GUI 模式的应用代理
class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow?
    var viewModel: MusicMonitorViewModel?
    var accessToken: String?
    var refreshToken: String?
    var session: String?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // 创建主窗口
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 500),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        
        window.title = "Music Monitor"
        window.center()
        
        let viewModel = MusicMonitorViewModel()
        let contentView = ContentView(viewModel: viewModel)
        window.contentView = NSHostingView(rootView: contentView)
        
        self.viewModel = viewModel
        self.window = window
        
        window.makeKeyAndOrderFront(nil)
        
        // 如果有命令行参数，设置认证信息
        if let session = self.session, !session.isEmpty {
            viewModel.setFeishuSession(session)
        } else if let accessToken = self.accessToken,
                  let refreshToken = self.refreshToken {
            viewModel.setFeishuAuth(accessToken: accessToken, refreshToken: refreshToken)
        }
        
        // 开始监控
        viewModel.startMonitoring()
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        print("👋 GUI 应用即将退出...")
        
        guard let viewModel = viewModel else {
            return
        }
        
        // 检查是否需要清空飞书签名
        if viewModel.isAuthenticated {
            print("📝 正在清空飞书签名...")
            
            // 使用同步方式处理清空签名
            _ = Task {
                do {
                    try await viewModel.clearFeishuSignature()
                    print("✅ 飞书签名已清空")
                } catch {
                    print("❌ 清空飞书签名失败: \(error)")
                }
            }
            
            // 给清空操作一点时间，但不阻塞退出
            DispatchQueue.global().asyncAfter(deadline: .now() + 2.0) {
                // 确保应用能正常退出
                exit(0)
            }
        } else {
            // 未认证，直接停止监控
            viewModel.stopMonitoring()
        }
    }
}