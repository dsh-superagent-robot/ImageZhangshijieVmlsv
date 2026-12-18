// Architecture: MVIStateMachine
// Layer: Networking

import Foundation

/// 可注入的远端读取。网络是可选数据来源：调用方必须处理失败并保留本地状态。
struct OGCRemoteRecords: Sendable {
    let ogcSession: URLSession

    init(ogcSession: URLSession = .shared) {
        self.ogcSession = ogcSession
    }

    func ogcFetchData(ogcFrom ogcEndpoint: URL, ogcMaxBytes: Int = 2 * 1_024 * 1_024) async throws -> Data {
        guard let ogcScheme = ogcEndpoint.scheme?.lowercased(),
              ogcScheme == "https" || ogcScheme == "http" else {
            throw URLError(.unsupportedURL)
        }
        var ogcRequest = URLRequest(url: ogcEndpoint)
        ogcRequest.timeoutInterval = 12
        ogcRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        ogcRequest.setValue("OutdoorCompass/1.0", forHTTPHeaderField: "X-OGC-App")
        let (ogcData, ogcResponse) = try await ogcSession.data(for: ogcRequest)
        guard let ogcHTTP = ogcResponse as? HTTPURLResponse, ogcHTTP.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        guard ogcData.count <= ogcMaxBytes else {
            throw URLError(.dataLengthExceedsMaximum)
        }
        return ogcData
    }

    func ogcFetchJSON(ogcFrom ogcEndpoint: URL) async throws -> Any {
        let ogcData = try await ogcFetchData(ogcFrom: ogcEndpoint)
        let ogcUnwrapped = Self.ogcUnwrapJSONP(ogcData)
        return try JSONSerialization.jsonObject(with: ogcUnwrapped, options: [.fragmentsAllowed])
    }

    /// 公开天气端点返回 JSONP（webgisDot(...)）或带前缀变量的脚本，这里提取第一个 JSON 片段。
    static func ogcUnwrapJSONP(_ ogcData: Data) -> Data {
        guard let ogcText = String(data: ogcData, encoding: .utf8) else { return ogcData }
        guard let ogcStart = ogcText.firstIndex(where: { $0 == "{" || $0 == "[" }) else {
            return ogcData
        }
        let ogcTail = ogcText[ogcStart...]
        guard let ogcEnd = ogcTail.lastIndex(where: { $0 == "}" || $0 == "]" }) else {
            return ogcData
        }
        guard let ogcFragment = String(ogcTail[...ogcEnd]).data(using: .utf8) else {
            return ogcData
        }
        return ogcFragment
    }
}
