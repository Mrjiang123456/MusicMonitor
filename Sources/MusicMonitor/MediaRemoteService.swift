import Foundation
import Combine

class MediaRemoteService: ObservableObject {
    @Published var currentMusicInfo: MusicInfo = MusicInfo()
    private var timer: Timer?
    private let process = Process()
    private var frameworkPath: String {
        return findFrameworkPath()
    }
    
    init() {
        setupTimer()
    }
    
    deinit {
        stopMonitoring()
    }
    
    // 开始监控音乐播放状态 - 每分钟监测一次
    func startMonitoring() {
        timer = Timer.scheduledTimer(withTimeInterval: 60.0, repeats: true) { [weak self] _ in
            self?.fetchNowPlaying()
        }
        fetchNowPlaying() // 立即获取一次状态
    }
    
    // 停止监控
    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }
    
    // 获取当前播放信息
    private func fetchNowPlaying() {
        guard let scriptPath = findScriptPath() else {
            print("MediaRemote adapter script not found")
            return
        }
        
        let process = Process()
        process.standardOutput = Pipe()
        process.standardError = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/perl")
        process.arguments = [scriptPath, frameworkPath, "get", "--now"]
        
        do {
            try process.run()
            let data = (process.standardOutput as? Pipe)?.fileHandleForReading.readDataToEndOfFile()
            let errorData = (process.standardError as? Pipe)?.fileHandleForReading.readDataToEndOfFile()
            
            process.waitUntilExit()
            
            if let errorData = errorData, !errorData.isEmpty {
                if let errorMessage = String(data: errorData, encoding: .utf8) {
                    print("Error: \(errorMessage)")
                }
            }
            
            if let data = data, !data.isEmpty,
               let jsonString = String(data: data, encoding: .utf8) {
                parseMusicInfo(from: jsonString)
            }
        } catch {
            print("Failed to run MediaRemote adapter: \(error)")
        }
    }
    
    // 解析音乐信息
    private func parseMusicInfo(from jsonString: String) {
        let cleanedString = jsonString.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if cleanedString.lowercased() == "null" {
            // 没有音乐在播放
            let emptyInfo = MusicInfo()
            DispatchQueue.main.async {
                if self.currentMusicInfo != emptyInfo {
                    self.currentMusicInfo = emptyInfo
                }
            }
            return
        }
        
        guard let data = cleanedString.data(using: .utf8),
              let dictionary = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            print("Failed to parse JSON response")
            return
        }
        
        let newMusicInfo = MusicInfo(from: dictionary)
        DispatchQueue.main.async {
            if self.currentMusicInfo != newMusicInfo {
                self.currentMusicInfo = newMusicInfo
            }
        }
    }
    
    // 查找 mediaremote-adapter.pl 脚本路径
    private func findScriptPath() -> String? {
        // 先检查应用包内的路径
        if let resourcePath = Bundle.main.path(forResource: "mediaremote-adapter", ofType: "pl"),
           FileManager.default.fileExists(atPath: resourcePath) {
            print("Found mediaremote-adapter.pl in resources: \(resourcePath)")
            return resourcePath
        }
        
        // 获取实际的工作目录
        let currentWorkingDir = FileManager.default.currentDirectoryPath
        
        // 检查多个可能的位置
        let possiblePaths = [
            // 当前工作目录下的 Sources/MusicMonitor/
            currentWorkingDir + "/Sources/MusicMonitor/mediaremote-adapter.pl",
            // 当前工作目录下的 mediaremote-adapter/bin/
            currentWorkingDir + "/mediaremote-adapter/bin/mediaremote-adapter.pl",
            // 当前工作目录
            currentWorkingDir + "/mediaremote-adapter.pl",
            // 相对路径
            currentWorkingDir + "/../mediaremote-adapter.pl",
            // 上级目录
            currentWorkingDir + "/../../mediaremote-adapter.pl",
            // 应用包路径
            Bundle.main.bundlePath + "/mediaremote-adapter.pl",
        ]
        
        print("Current working directory: \(currentWorkingDir)")
        print("Bundle path: \(Bundle.main.bundlePath)")
        print("Searching for mediaremote-adapter.pl...")
        
        for path in possiblePaths {
            print("Checking path: \(path)")
            if FileManager.default.fileExists(atPath: path) {
                print("Found mediaremote-adapter.pl at: \(path)")
                return path
            }
        }
        
        print("Warning: mediaremote-adapter.pl not found in expected locations")
        print("Searched paths:")
        for path in possiblePaths {
            print("  - \(path) (\(FileManager.default.fileExists(atPath: path) ? "exists" : "missing")")
        }
        
        return nil
    }
    
    // 查找 MediaRemoteAdapter.framework 路径
    private func findFrameworkPath() -> String {
        // 获取实际的工作目录
        let currentWorkingDir = FileManager.default.currentDirectoryPath
        
        // 检查多个可能的位置
        let possiblePaths = [
            // 应用包内的 Frameworks 目录
            Bundle.main.bundlePath + "/Frameworks/MediaRemoteAdapter.framework",
            // 当前目录下的 mediaremote-adapter 构建目录
            currentWorkingDir + "/mediaremote-adapter/build/MediaRemoteAdapter.framework",
            // 相对目录 - mediaremote-adapter 构建目录
            Bundle.main.bundlePath + "/../mediaremote-adapter/build/MediaRemoteAdapter.framework",
            // 上级目录下的 mediaremote-adapter 构建目录
            currentWorkingDir + "/../mediaremote-adapter/build/MediaRemoteAdapter.framework",
            // 上上级目录下的 mediaremote-adapter 构建目录
            currentWorkingDir + "/../../mediaremote-adapter/build/MediaRemoteAdapter.framework",
            // 当前目录
            currentWorkingDir + "/MediaRemoteAdapter.framework",
            // 上级目录
            currentWorkingDir + "/../MediaRemoteAdapter.framework",
            // 上上级目录
            currentWorkingDir + "/../../MediaRemoteAdapter.framework"
        ]
        
        for path in possiblePaths {
            print("Checking framework path: \(path)")
            let exists = FileManager.default.fileExists(atPath: path)
            print("Framework exists: \(exists)")
            if exists {
                print("Found MediaRemoteAdapter.framework at: \(path)")
                return path
            }
        }
        
        print("Warning: MediaRemoteAdapter.framework not found in expected locations")
        print("Please build the mediaremote-adapter project first")
        return "MediaRemoteAdapter.framework" // 默认路径
    }
    
    // 设置定时器
    private func setupTimer() {
        // 在应用启动时自动开始监控
        startMonitoring()
    }
}