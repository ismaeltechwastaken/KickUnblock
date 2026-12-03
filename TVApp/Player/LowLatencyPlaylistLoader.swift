import AVFoundation
import Foundation

final class LowLatencyPlaylistLoader: NSObject, AVAssetResourceLoaderDelegate {
    static let scheme = "kuhls"
    let queue = DispatchQueue(label: "dev.ismaeltech.kickunblocktv.playlist")

    static func wrap(_ url: URL) -> URL {
        var c = URLComponents(url: url, resolvingAgainstBaseURL: false)
        c?.scheme = scheme
        return c?.url ?? url
    }

    func resourceLoader(_ loader: AVAssetResourceLoader, shouldWaitForLoadingOfRequestedResource req: AVAssetResourceLoadingRequest) -> Bool {
        guard let url = req.request.url, var c = URLComponents(url: url, resolvingAgainstBaseURL: false), c.scheme == Self.scheme else { return false }
        c.scheme = "https"
        guard let real = c.url else { return false }
        URLSession.shared.dataTask(with: real) { data, resp, err in
            guard let data, (resp as? HTTPURLResponse)?.statusCode == 200, let text = String(data: data, encoding: .utf8) else {
                req.finishLoading(with: err ?? URLError(.badServerResponse))
                return
            }
            let out = Data(Self.rewrite(text, base: resp?.url ?? real).utf8)
            req.contentInformationRequest?.contentType = "public.m3u-playlist"
            req.contentInformationRequest?.contentLength = Int64(out.count)
            req.contentInformationRequest?.isByteRangeAccessSupported = false
            req.dataRequest?.respond(with: out)
            req.finishLoading()
        }.resume()
        return true
    }

    static func rewrite(_ text: String, base: URL) -> String {
        var lines = text.components(separatedBy: "\n").map { $0.hasSuffix("\r") ? String($0.dropLast()) : $0 }
        let durations = lines.compactMap { l -> Double? in
            guard l.hasPrefix("#EXTINF:") else { return nil }
            return Double(l.dropFirst(8).split(separator: ",").first ?? "")
        }.filter { $0.isFinite && $0 > 0 && $0 < 3600 }
        guard let longest = durations.max(), let last = durations.last else { return text }
        for i in lines.indices {
            let line = lines[i]
            if line.hasPrefix("#EXT-X-TARGETDURATION:") {
                lines[i] = "#EXT-X-TARGETDURATION:\(Int(longest.rounded(.up)))"
            } else if line.hasPrefix("#EXT-X-PREFETCH:") {
                let uri = String(line.dropFirst(16))
                lines[i] = "#EXTINF:\(String(format: "%.3f", last)),live\n" + (URL(string: uri, relativeTo: base)?.absoluteString ?? uri)
            } else if !line.isEmpty, !line.hasPrefix("#"), let u = URL(string: line, relativeTo: base)?.absoluteURL {
                lines[i] = u.absoluteString
            }
        }
        return lines.joined(separator: "\n")
    }
}
