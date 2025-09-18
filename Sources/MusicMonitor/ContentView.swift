import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: MusicMonitorViewModel
    @State private var showAuthSheet = false
    
    var body: some View {
        VStack(spacing: 20) {
            // 标题
            Text("Music Monitor")
                .font(.largeTitle)
                .fontWeight(.bold)
                .padding(.top, 20)
            
            // 音乐信息显示
            MusicInfoView(musicInfo: viewModel.currentMusicInfo)
                .padding(.horizontal)
            
            Divider()
            
            // 飞书同步状态
            FeishuStatusView(
                isAuthenticated: viewModel.isAuthenticated,
                isSyncing: viewModel.isSyncing,
                lastError: viewModel.lastSyncError,
                autoSyncEnabled: viewModel.autoSyncEnabled,
                onManualSync: { viewModel.manualSync() },
                onToggleAutoSync: { viewModel.toggleAutoSync() }
            )
            .padding(.horizontal)
            
            Divider()
            
            // 控制按钮
            ControlButtonsView(
                isAuthenticated: viewModel.isAuthenticated,
                onShowAuth: { showAuthSheet = true },
                onClearAuth: { viewModel.clearFeishuAuth() },
                onValidateAuth: { viewModel.validateAuth() }
            )
            .padding(.horizontal)
            
            Spacer()
        }
        .frame(minWidth: 400, minHeight: 500)
        .sheet(isPresented: $showAuthSheet) {
            AuthSheetView(viewModel: viewModel)
        }
    }
}

// 音乐信息视图
struct MusicInfoView: View {
    let musicInfo: MusicInfo
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("当前播放")
                .font(.headline)
                .foregroundColor(.secondary)
            
            if musicInfo.title.isEmpty && musicInfo.artist.isEmpty {
                Text("没有检测到音乐播放")
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                HStack {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(musicInfo.title)
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        Text(musicInfo.artist)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        if !musicInfo.album.isEmpty {
                            Text(musicInfo.album)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Text(musicInfo.bundleIdentifier)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    // 播放状态图标
                    Image(systemName: playbackStateIcon)
                        .font(.system(size: 24))
                        .foregroundColor(playbackStateColor)
                }
                
                if let duration = musicInfo.duration,
                   let elapsedTime = musicInfo.elapsedTime {
                    ProgressView(value: elapsedTime, total: duration)
                        .progressViewStyle(LinearProgressViewStyle())
                    
                    HStack {
                        Text(formatTime(elapsedTime))
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Text(formatTime(duration))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.1))
        .cornerRadius(10)
    }
    
    private var playbackStateIcon: String {
        switch musicInfo.playbackState {
        case .playing:
            return "play.fill"
        case .paused:
            return "pause.fill"
        case .stopped:
            return "stop.fill"
        case .unknown:
            return "questionmark.circle"
        }
    }
    
    private var playbackStateColor: Color {
        switch musicInfo.playbackState {
        case .playing:
            return .green
        case .paused:
            return .orange
        case .stopped:
            return .red
        case .unknown:
            return .gray
        }
    }
    
    private func formatTime(_ time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

// 飞书状态视图
struct FeishuStatusView: View {
    let isAuthenticated: Bool
    let isSyncing: Bool
    let lastError: String?
    let autoSyncEnabled: Bool
    let onManualSync: () -> Void
    let onToggleAutoSync: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("飞书同步")
                .font(.headline)
                .foregroundColor(.secondary)
            
            HStack {
                Image(systemName: isAuthenticated ? "checkmark.circle.fill" : "xmark.circle")
                    .foregroundColor(isAuthenticated ? .green : .red)
                    .font(.title3)
                
                Text(isAuthenticated ? "已认证" : "未认证")
                    .fontWeight(.medium)
                
                Spacer()
                
                if isSyncing {
                    ProgressView()
                        .scaleEffect(0.8)
                }
            }
            
            Toggle("自动同步", isOn: Binding(
                get: { autoSyncEnabled },
                set: { _ in onToggleAutoSync() }
            ))
            
            Button("手动同步") {
                onManualSync()
            }
            .disabled(!isAuthenticated || isSyncing)
            .buttonStyle(.bordered)
            
            if let error = lastError {
                Text("同步错误: \(error)")
                    .font(.caption)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.leading)
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.1))
        .cornerRadius(10)
    }
}

// 控制按钮视图
struct ControlButtonsView: View {
    let isAuthenticated: Bool
    let onShowAuth: () -> Void
    let onClearAuth: () -> Void
    let onValidateAuth: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("控制")
                .font(.headline)
                .foregroundColor(.secondary)
            
            HStack(spacing: 10) {
                Button("设置认证") {
                    onShowAuth()
                }
                .buttonStyle(.bordered)
                
                Button("清除认证") {
                    onClearAuth()
                }
                .disabled(!isAuthenticated)
                .buttonStyle(.bordered)
                
                Button("验证认证") {
                    onValidateAuth()
                }
                .disabled(!isAuthenticated)
                .buttonStyle(.bordered)
            }
            
            Text("请先在飞书开放平台创建应用，获取 Access Token 和 Refresh Token")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.leading)
        }
        .padding()
        .background(Color.secondary.opacity(0.1))
        .cornerRadius(10)
    }
}

// 认证表单视图
struct AuthSheetView: View {
    @ObservedObject var viewModel: MusicMonitorViewModel
    @Environment(\.presentationMode) var presentationMode
    @State private var accessToken = ""
    @State private var refreshToken = ""
    
    var body: some View {
        VStack(spacing: 20) {
            Text("飞书认证设置")
                .font(.title)
                .fontWeight(.bold)
                .padding(.top)
            
            VStack(alignment: .leading, spacing: 15) {
                TextField("Access Token", text: $accessToken)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .textContentType(.password)
                
                TextField("Refresh Token", text: $refreshToken)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .textContentType(.password)
                
                Text("Access Token 和 Refresh Token 请从飞书开放平台获取")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal)
            
            HStack(spacing: 20) {
                Button("取消") {
                    presentationMode.wrappedValue.dismiss()
                }
                .buttonStyle(.bordered)
                
                Button("保存") {
                    viewModel.setFeishuAuth(accessToken: accessToken, refreshToken: refreshToken)
                    presentationMode.wrappedValue.dismiss()
                }
                .disabled(accessToken.isEmpty || refreshToken.isEmpty)
                .buttonStyle(BorderedProminentButtonStyle())
            }
            
            Spacer()
        }
        .frame(width: 400, height: 300)
        .padding()
    }
}