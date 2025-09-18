import Foundation
import Combine

class MusicMonitorViewModel: ObservableObject {
    @Published var currentMusicInfo: MusicInfo = MusicInfo()
    @Published var isAuthenticated = false
    @Published var lastSyncError: String?
    @Published var isSyncing = false
    @Published var autoSyncEnabled = true
    
    private let mediaRemoteService = MediaRemoteService()
    private let feishuService = FeishuService()
    private var cancellables = Set<AnyCancellable>()
    private var syncTimer: Timer?
    
    init() {
        setupBindings()
        setupAutoSync()
        feishuService.checkAuthentication()
    }
    
    deinit {
        stopMonitoring()
    }
    
    // 开始监控
    func startMonitoring() {
        mediaRemoteService.startMonitoring()
    }
    
    // 停止监控
    func stopMonitoring() {
        mediaRemoteService.stopMonitoring()
        syncTimer?.invalidate()
    }
    
    // 设置绑定
    private func setupBindings() {
        // 监听音乐信息变化
        mediaRemoteService.$currentMusicInfo
            .sink { [weak self] musicInfo in
                self?.currentMusicInfo = musicInfo
                if self?.autoSyncEnabled == true {
                    self?.syncToFeishu(musicInfo)
                }
            }
            .store(in: &cancellables)
        
        // 监听认证状态
        feishuService.$isAuthenticated
            .sink { [weak self] isAuthenticated in
                self?.isAuthenticated = isAuthenticated
            }
            .store(in: &cancellables)
        
        // 监听同步错误
        feishuService.$lastSyncError
            .sink { [weak self] error in
                self?.lastSyncError = error
            }
            .store(in: &cancellables)
    }
    
    // 设置自动同步 - 10分钟更新一次以避免频率限制
    private func setupAutoSync() {
        syncTimer = Timer.scheduledTimer(withTimeInterval: 600.0, repeats: true) { [weak self] _ in
            if self?.autoSyncEnabled == true {
                self?.syncToFeishu(self?.currentMusicInfo ?? MusicInfo())
            }
        }
    }
    
    // 同步到飞书
    func syncToFeishu(_ musicInfo: MusicInfo) {
        guard isAuthenticated else {
            print("Not authenticated with Feishu")
            return
        }
        
        Task {
            do {
                await MainActor.run {
                    isSyncing = true
                }
                
                try await feishuService.updateSignature(with: musicInfo)
                
                await MainActor.run {
                    isSyncing = false
                    lastSyncError = nil
                    print("Successfully synced to Feishu")
                }
            } catch {
                await MainActor.run {
                    isSyncing = false
                    print("Failed to sync to Feishu: \(error)")
                }
            }
        }
    }
    
    // 手动同步
    func manualSync() {
        syncToFeishu(currentMusicInfo)
    }
    
    // 设置飞书认证
    func setFeishuAuth(accessToken: String, refreshToken: String) {
        // 为了向后兼容，仍保留此方法，但建议使用 setFeishuSession
        feishuService.setSession(refreshToken) // 使用 refreshToken 作为 session
    }
    
    // 设置飞书 session 认证
    func setFeishuSession(_ session: String) {
        feishuService.setSession(session)
    }
    
    // 清除飞书认证
    func clearFeishuAuth() {
        feishuService.clearAuth()
    }
    
    // 清空飞书签名（退出时调用）
    func clearFeishuSignature() async {
        do {
            try await feishuService.clearSignature()
        } catch {
            print("清空飞书签名失败: \(error)")
        }
    }
    
    // 清空飞书签名（返回是否成功）
    func clearFeishuSignatureWithResult() async -> Bool {
        do {
            try await feishuService.clearSignature()
            return true
        } catch {
            print("清空飞书签名失败: \(error)")
            return false
        }
    }
    
    // 停止监控并清空签名
    func stopMonitoringAndClearSignature() async {
        stopMonitoring()
        await clearFeishuSignature()
    }
    
    // 验证认证
    func validateAuth() {
        Task {
            do {
                try await feishuService.validateAuth()
            } catch {
                print("Auth validation failed: \(error)")
            }
        }
    }
    
    // 切换自动同步
    func toggleAutoSync() {
        autoSyncEnabled.toggle()
        if autoSyncEnabled {
            setupAutoSync()
        } else {
            syncTimer?.invalidate()
        }
    }
}