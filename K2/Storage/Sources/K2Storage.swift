import Foundation

/// Where the app keeps its data. Telegram needs a folder shared with its extensions, and stops when the
/// certificate it was signed with does not allow one. K2gram uses a folder of its own then.
public struct K2StorageChoice: Equatable {
    public let url: URL
    public let isShared: Bool

    public static func choose(group: URL?, own: URL) -> K2StorageChoice {
        if let group {
            return K2StorageChoice(url: group, isShared: true)
        }
        return K2StorageChoice(url: own.appendingPathComponent("K2Shared", isDirectory: true), isShared: false)
    }

    public static func current(groupIdentifier: String) -> K2StorageChoice? {
        let manager = FileManager.default
        guard let own = manager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        let group = manager.containerURL(forSecurityApplicationGroupIdentifier: groupIdentifier)
        let choice = K2StorageChoice.choose(group: group, own: own)
        return choice.prepare() ? choice : nil
    }

    public func prepare() -> Bool {
        if self.isShared {
            return true
        }
        do {
            try FileManager.default.createDirectory(at: self.url, withIntermediateDirectories: true)
            return true
        } catch {
            return false
        }
    }
}
