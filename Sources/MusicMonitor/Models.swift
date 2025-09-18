import Foundation

// 音乐播放状态枚举
enum PlaybackState: String, Codable {
    case playing = "playing"
    case paused = "paused"
    case stopped = "stopped"
    case unknown = "unknown"
}

// 音乐信息结构体
struct MusicInfo: Codable, Equatable {
    let title: String
    let artist: String
    let album: String
    let duration: TimeInterval?
    let elapsedTime: TimeInterval?
    let artworkURL: URL?
    let playbackState: PlaybackState
    let bundleIdentifier: String
    let timestamp: Date
    
    init() {
        self.title = ""
        self.artist = ""
        self.album = ""
        self.duration = nil
        self.elapsedTime = nil
        self.artworkURL = nil
        self.playbackState = .unknown
        self.bundleIdentifier = ""
        self.timestamp = Date()
    }
    
    init(from dictionary: [String: Any]) {
        self.title = dictionary["title"] as? String ?? ""
        self.artist = dictionary["artist"] as? String ?? ""
        self.album = dictionary["album"] as? String ?? ""
        self.duration = dictionary["duration"] as? Double // Already in seconds
        self.elapsedTime = dictionary["elapsedTimeNow"] as? Double // Real-time elapsed time in seconds
        self.artworkURL = nil // Will be set if artwork data is available
        self.playbackState = PlaybackState(from: dictionary["playing"] as? Bool ?? false)
        self.bundleIdentifier = dictionary["bundleIdentifier"] as? String ?? ""
        self.timestamp = Date()
    }
    
    private init(from isPlaying: Bool) {
        self.title = ""
        self.artist = ""
        self.album = ""
        self.duration = nil
        self.elapsedTime = nil
        self.artworkURL = nil
        self.playbackState = isPlaying ? .playing : .stopped
        self.bundleIdentifier = ""
        self.timestamp = Date()
    }
}

extension PlaybackState {
    init(from isPlaying: Bool) {
        self = isPlaying ? .playing : .paused
    }
}

// 音乐播放器类型枚举
enum MusicPlayerType: String, CaseIterable {
    case netease = "com.netease.163music"
    case sodaMusic = "com.soda.music"
    case spotify = "com.spotify.client"
    case appleMusic = "com.apple.Music"
    case qqMusic = "com.tencent.QQMusicMac"
    case unknown = ""
    
    var displayName: String {
        switch self {
        case .netease:
            return "网易云音乐"
        case .sodaMusic:
            return "汽水音乐"
        case .spotify:
            return "Spotify"
        case .appleMusic:
            return "Apple Music"
        case .qqMusic:
            return "QQ音乐"
        case .unknown:
            return "未知播放器"
        }
    }
    
    var emoji: String {
        switch self {
        case .netease:
            return "☁️"
        case .sodaMusic:
            return "🥤"
        case .spotify:
            return "🎵"
        case .appleMusic:
            return "🍎"
        case .qqMusic:
            return "🐧"
        case .unknown:
            return "❓"
        }
    }
    
    init(bundleIdentifier: String) {
        self = MusicPlayerType.allCases.first { $0.rawValue == bundleIdentifier } ?? .unknown
    }
}

// 飞书签名格式
struct FeishuSignature: Codable {
    let status: String
    let emoji: String
    let text: String
    
    init(from musicInfo: MusicInfo) {
        let playerType = MusicPlayerType(bundleIdentifier: musicInfo.bundleIdentifier)
        
        switch musicInfo.playbackState {
        case .playing:
            self.status = "\(playerType.emoji) 正在播放"
            self.emoji = playerType.emoji
            if musicInfo.title.isEmpty && musicInfo.artist.isEmpty {
                self.text = "暂无播放信息"
            } else {
                self.text = "\(musicInfo.title) - \(musicInfo.artist)"
            }
        case .paused:
            self.status = "⏸️ 已暂停"
            self.emoji = "⏸️"
            if musicInfo.title.isEmpty && musicInfo.artist.isEmpty {
                self.text = "暂无播放信息"
            } else {
                self.text = "\(musicInfo.title) - \(musicInfo.artist)"
            }
        case .stopped:
            self.status = "⏹️ 已停止"
            self.emoji = "⏹️"
            self.text = "暂无播放"
        case .unknown:
            self.status = "❓ 未知状态"
            self.emoji = "❓"
            self.text = "未知状态"
        }
    }
}

// 配置结构体
struct AppConfiguration: Codable {
    var feishuAccessToken: String?
    var feishuRefreshToken: String?
    var enableAutoSync: Bool = true
    var syncInterval: TimeInterval = 30.0 // 30 seconds
    var lastSyncTimestamp: Date?
    
    static let `default` = AppConfiguration()
}

// 错误类型
enum MusicMonitorError: Error, LocalizedError {
    case mediaRemoteAdapterNotFound
    case invalidResponse
    case networkError(Error)
    case authenticationError
    case configurationError
    
    var errorDescription: String? {
        switch self {
        case .mediaRemoteAdapterNotFound:
            return "MediaRemote adapter not found"
        case .invalidResponse:
            return "Invalid response from MediaRemote adapter"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .authenticationError:
            return "Authentication failed"
        case .configurationError:
            return "Configuration error"
        }
    }
}