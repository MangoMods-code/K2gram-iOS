import Foundation
import SwiftSignalKit

import SGWebSettingsScheme
import SGRegDateScheme

// K2: Swiftgram's server is not used. Every request fails right away, nothing is sent.
public enum SGAPIError {
    case generic(String? = nil)
}

public func getSGSettings(token: String) -> Signal<SGWebSettings, SGAPIError> {
    return .fail(.generic(nil))
}

public func postSGSettings(token: String, data: [String: Any]) -> Signal<Void, SGAPIError> {
    return .fail(.generic(nil))
}

public func getSGAPIRegDate(token: String, deviceToken: String, userId: Int64) -> Signal<RegDate, SGAPIError> {
    return .fail(.generic(nil))
}

public func postSGReceipt(token: String, deviceToken: String, encodedReceiptData: Data) -> Signal<Void, SGAPIError> {
    return .fail(.generic(nil))
}
