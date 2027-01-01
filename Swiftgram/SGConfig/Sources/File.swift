import Foundation
import BuildConfig

// K2: Swiftgram's own servers and bot are not used. ".invalid" never leads anywhere (RFC 2606).
private let k2NoServer = "https://k2gram.invalid"

public struct SGConfig: Codable {
    public var apiUrl: String = k2NoServer
    public var webappUrl: String = k2NoServer
    public var botUsername: String = ""
    public var publicKey: String?
    public var iaps: [String] = []
}

private func parseSGConfig(_ jsonString: String) -> SGConfig {
    let jsonData = Data(jsonString.utf8)
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    return (try? decoder.decode(SGConfig.self, from: jsonData)) ?? SGConfig()
}

private let baseAppBundleId = Bundle.main.bundleIdentifier!
private let buildConfig = BuildConfig(baseAppBundleId: baseAppBundleId)
public let SG_CONFIG: SGConfig = parseSGConfig(buildConfig.sgConfig)
public let SG_API_WEBAPP_URL_PARSED = URL(string: SG_CONFIG.webappUrl)!