import Foundation
import Combine

class FeishuService: ObservableObject {
    @Published var isAuthenticated = false
    @Published var lastSyncError: String?
    
    // 飞书签名同步 API 端点
    private let apiURL = "https://cloudapi.bytedance.net/faas/services/ttb3oa/invoke/update_sign"
    private let userDefaults = UserDefaults.standard
    private var accessToken: String? {
        get { userDefaults.string(forKey: "FeishuAccessToken") }
        set { userDefaults.set(newValue, forKey: "FeishuAccessToken") }
    }
    
    private var refreshToken: String? {
        get { userDefaults.string(forKey: "FeishuRefreshToken") }
        set { userDefaults.set(newValue, forKey: "FeishuRefreshToken") }
    }
    
    // 更新飞书用户签名
    func updateSignature(with musicInfo: MusicInfo) async throws {
        let signature = FeishuSignature(from: musicInfo)
        let signatureText = "\(signature.emoji) \(signature.text)"
        
        let url = URL(string: apiURL)!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // 构建请求数据
        // 从 UserDefaults 获取 session 值
        guard let session = userDefaults.string(forKey: "FeishuSession"),
              !session.isEmpty && session != "手动填写" else {
            throw MusicMonitorError.authenticationError
        }
        
        let body: [String: Any] = [
            "sign": signatureText,
            "session": session
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                switch httpResponse.statusCode {
                case 200...299:
                    // 成功
                    DispatchQueue.main.async {
                        self.lastSyncError = nil
                    }
                case 429:
                    // 频率限制
                    throw MusicMonitorError.networkError(NSError(domain: "RateLimit", code: 429, userInfo: [NSLocalizedDescriptionKey: "API 调用过于频繁，请稍后重试"]))
                default:
                    throw MusicMonitorError.networkError(NSError(domain: "HTTP", code: httpResponse.statusCode))
                }
            }
            
            // 解析响应
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let result = json["result"] as? String,
               result == "success" {
                // 成功更新签名
                print("✅ 飞书签名更新成功: \(signatureText)")
                return
            } else {
                throw MusicMonitorError.invalidResponse
            }
        } catch {
            DispatchQueue.main.async {
                self.lastSyncError = error.localizedDescription
            }
            throw error
        }
    }
    
    // 认证状态检查 - 对于新的 API，session 值手动填写后即认为已认证
    func checkAuthentication() {
        // 检查 session 是否已手动填写
        if let session = userDefaults.string(forKey: "FeishuSession"), 
           !session.isEmpty && session != "手动填写" {
            DispatchQueue.main.async {
                self.isAuthenticated = true
            }
        } else {
            DispatchQueue.main.async {
                self.isAuthenticated = false
            }
        }
    }
    
    // 设置认证信息 - 现在使用 session 认证
    func setSession(_ session: String) {
        userDefaults.set(session, forKey: "FeishuSession")
        checkAuthentication()
        DispatchQueue.main.async {
            self.lastSyncError = nil
        }
    }
    
    // 清除认证信息
    func clearAuth() {
        userDefaults.removeObject(forKey: "FeishuSession")
        DispatchQueue.main.async {
            self.isAuthenticated = false
        }
    }
    
    // 验证当前认证是否有效
    func validateAuth() async throws {
        // 对于新的 API，认证有效性的检查基于 session 是否已正确设置
        checkAuthentication()
        
        if !isAuthenticated {
            throw MusicMonitorError.authenticationError
        }
        
        // 如果有 session 值，认为认证有效
        DispatchQueue.main.async {
            self.lastSyncError = nil
        }
    }
    
    // 清空飞书签名
    func clearSignature() async throws {
        guard isAuthenticated else {
            print("⚠️  未认证，无法清空飞书签名")
            return
        }
        
        let url = URL(string: apiURL)!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // 构建清空签名的请求数据
        guard let session = userDefaults.string(forKey: "FeishuSession"),
              !session.isEmpty && session != "手动填写" else {
            throw MusicMonitorError.authenticationError
        }
        
        let body: [String: Any] = [
            "sign": "", // 空字符串表示清空签名
            "session": session
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                switch httpResponse.statusCode {
                case 200...299:
                    print("✅ 飞书签名已清空")
                    DispatchQueue.main.async {
                        self.lastSyncError = nil
                    }
                case 429:
                    // 频率限制
                    print("⚠️  API 调用过于频繁，清空签名可能失败")
                    throw MusicMonitorError.networkError(NSError(domain: "RateLimit", code: 429, userInfo: [NSLocalizedDescriptionKey: "API 调用过于频繁，请稍后重试"]))
                default:
                    print("❌ 清空飞书签名失败: HTTP \(httpResponse.statusCode)")
                    throw MusicMonitorError.networkError(NSError(domain: "HTTP", code: httpResponse.statusCode))
                }
            }
            
            // 解析响应
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let result = json["result"] as? String,
               result == "success" {
                // 成功清空签名
                print("✅ 飞书签名清空成功")
                return
            } else {
                print("❌ 清空飞书签名失败: 服务器响应异常")
                throw MusicMonitorError.invalidResponse
            }
        } catch {
            print("❌ 清空飞书签名时发生错误: \(error.localizedDescription)")
            DispatchQueue.main.async {
                self.lastSyncError = error.localizedDescription
            }
            throw error
        }
    }
}