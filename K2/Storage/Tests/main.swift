import Foundation

var failures = 0

func check(_ passed: Bool, _ name: String) {
    print((passed ? "ok      " : "FAILED  ") + name)
    if !passed {
        failures += 1
    }
}

let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
let group = folder.appendingPathComponent("group", isDirectory: true)
let own = folder.appendingPathComponent("own", isDirectory: true)

let shared = K2StorageChoice.choose(group: group, own: own)
check(shared.url == group && shared.isShared, "the shared folder is used when there is one")

let alone = K2StorageChoice.choose(group: nil, own: own)
check(alone.url.path == own.path + "/K2Shared" && !alone.isShared, "without one the app uses its own folder")

check(alone.prepare(), "its own folder can be made")
var isFolder: ObjCBool = false
check(FileManager.default.fileExists(atPath: alone.url.path, isDirectory: &isFolder) && isFolder.boolValue, "the folder is there")

let note = alone.url.appendingPathComponent("note")
try! Data("kept".utf8).write(to: note)
check(alone.prepare() && (try? Data(contentsOf: note)) == Data("kept".utf8), "the next launch keeps what is in it")

let file = folder.appendingPathComponent("file")
try! Data().write(to: file)
check(!K2StorageChoice.choose(group: nil, own: file).prepare(), "a folder that cannot be made is reported")

try? FileManager.default.removeItem(at: folder)
exit(failures == 0 ? 0 : 1)
