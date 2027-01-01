import Foundation
import SwiftSignalKit
import AccountContext
import SGConfig

// K2: no sign in to Swiftgram through its bot, so there is never a token or a settings page.
public enum SGAPITokenError {
    case generic(String? = nil)
}

public func getSGApiToken(context: AccountContext, botUsername: String = SG_CONFIG.botUsername) -> Signal<String, SGAPITokenError> {
    return .fail(.generic(nil))
}

public func getSGSettingsURL(context: AccountContext, botUsername: String = SG_CONFIG.botUsername, url: String = SG_CONFIG.webappUrl, themeParams: [String: Any]? = nil) -> Signal<String, SGAPITokenError> {
    return .fail(.generic(nil))
}
