import Foundation
import Photos

enum DLError: LocalizedError {
    case invalidURL, notFound, noPermission, failed

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Ø§ÙØ±Ø§Ø¨Ø· ØºÙØ± ØµØ­ÙØ­"
        case .notFound: return "ÙØ§ ÙØ¯Ø±Øª Ø£ÙÙÙ Ø§ÙÙÙØ·Ø¹. ØªØ£ÙØ¯ Ø£Ù Ø§ÙØ­Ø³Ø§Ø¨ Ø¹Ø§Ù ÙØ§ÙØ±Ø§Ø¨Ø· ØµØ­ÙØ­"
        case .noPermission: return "ÙØ¹ÙÙ ØµÙØ§Ø­ÙØ© Ø§ÙØµÙØ± ÙÙØªØ·Ø¨ÙÙ ÙÙ Ø§ÙØ¥Ø¹Ø¯Ø§Ø¯Ø§Øª"
        case .failed: return "ÙØ´Ù Ø§ÙØªØ­ÙÙÙØ Ø­Ø§ÙÙ ÙØ±Ø© Ø«Ø§ÙÙØ©"
        }
    }
}

enum Downloader {
    static let ua = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

    static func resolve(_ input: String) async throws -> URL {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: text), let host = url.host?.lowercased() else { throw DLError.invalidURL }
        if host.contains("tiktok.com") { return try await tiktok(url) }
        return try await generic(url)
    }

    private static func tiktok(_ url: URL) async throws -> URL {
        var c = URLComponents(string: "https://www.tikwm.com/api/")!
        c.queryItems = [URLQueryItem(name: "url", value: url.absoluteString),
                        URLQueryItem(name: "hd", value: "1")]
        var req = URLRequest(url: c.url!)
        req.setValue(ua, forHTTPHeaderField: "User-Agent")
        let (data, _) = try await URLSession.shared.data(for: req)
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let d = json["data"] as? [String: Any] else { throw DLError.notFound }
        let s = (d["hdplay"] as? String) ?? (d["play"] as? String)
        guard let s, !s.isEmpty else { throw DLError.notFound }
        let full = s.hasPrefix("http") ? s : "https://www.tikwm.com" + s
        guard let u = URL(string: full) else { throw DLError.notFound }
        return u
    }

    // Ø§ÙØ³ØªØ§ / Ø³ÙØ§Ø¨: ÙÙØ±Ø£ Ø§ÙØµÙØ­Ø© Ø§ÙØ¹Ø§ÙØ© ÙÙØ³ØªØ®Ø±Ø¬ Ø±Ø§Ø¨Ø· Ø§ÙÙÙØ¯ÙÙ
    private static func generic(_ url: URL) async throws -> URL {
        var req = URLRequest(url: url)
        req.setValue(ua, forHTTPHeaderField: "User-Agent")
        req.setValue("ar,en;q=0.8", forHTTPHeaderField: "Accept-Language")
        let (data, _) = try await URLSession.shared.data(for: req)
        let html = String(decoding: data, as: UTF8.self)
        let patterns = [
            "property=\"og:video:secure_url\" content=\"([^\"]+)\"",
            "property=\"og:video\" content=\"([^\"]+)\"",
            "\"video_url\":\"([^\"]+)\"",
            "\"contentUrl\":\"([^\"]+)\"",
            "\"mediaUrl\":\"([^\"]+)\""
        ]
        for p in patterns {
            if let r = html.range(of: p, options: .regularExpression) {
                let match = String(html[r])
                if let q1 = match.range(of: "content=\""), p.contains("content") {
                    let tail = match[q1.upperBound...]
                    let v = String(tail.dropLast())
                    if let u = clean(v) { return u }
                } else if let colon = match.range(of: "\":\"") {
                    let tail = match[colon.upperBound...]
                    let v = String(tail.dropLast())
                    if let u = clean(v) { return u }
                }
            }
        }
        throw DLError.notFound
    }

    private static func clean(_ s: String) -> URL? {
        let t = s.replacingOccurrences(of: "\\u0026", with: "&")
            .replacingOccurrences(of: "\\/", with: "/")
            .replacingOccurrences(of: "&amp;", with: "&")
        return URL(string: t)
    }

    static func downloadAndSave(_ remote: URL) async throws {
        var req = URLRequest(url: remote)
        req.setValue(ua, forHTTPHeaderField: "User-Agent")
        let (tmp, resp) = try await URLSession.shared.download(for: req)
        if let http = resp as? HTTPURLResponse, !(200..<300).contains(http.statusCode) { throw DLError.failed }
        let dest = FileManager.default.temporaryDirectory
            .appendingPathComponent("JZ-\(Int(Date().timeIntervalSince1970)).mp4")
        try? FileManager.default.removeItem(at: dest)
        try FileManager.default.moveItem(at: tmp, to: dest)

        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else { throw DLError.noPermission }
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: dest)
        }
        try? FileManager.default.removeItem(at: dest)
    }
}
