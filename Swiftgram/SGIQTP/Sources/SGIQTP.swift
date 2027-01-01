import Foundation
import SwiftSignalKit
import Postbox

public struct SGIQTPResponse {
    public let status: Int
    public let value: String
}

public func makeIqtpQuery(_ method: String, _ args: [String] = []) -> String {
    return ""
}

// K2: these questions went to Swiftgram's bot. Nothing is asked.
public func sgIqtpQuery(engine: TelegramEngine, query: String, incompleteResults: Bool = false, staleCachedResults: Bool = false) -> Signal<SGIQTPResponse?, NoError> {
    return .single(nil)
}
