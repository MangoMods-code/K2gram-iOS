import Foundation

public struct K2StorageChoice: Equatable {
    public let url: URL
    public let isShared: Bool

    public static func choose(group: URL?, own: URL) -> K2StorageChoice {
        return K2StorageChoice(url: own, isShared: false)
    }

    public func prepare() -> Bool {
        return false
    }
}
