import Foundation
import SwiftSignalKit
import SGRegDateScheme
import AccountContext

public enum RegDateError {
    case generic
}

// K2: registration dates came from Swiftgram's server, so only what Telegram itself tells is shown.
public func getRegDate(context: AccountContext, peerId: Int64) -> Signal<RegDate?, NoError> {
    return .single(nil)
}
