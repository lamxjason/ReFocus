import Foundation

do {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    process.arguments = ["swift", "Tools/Sync/ConnectedDeviceOpalCalmCurrentGuard.swift"]
    process.currentDirectoryURL = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    try process.run()
    process.waitUntilExit()
    guard process.terminationStatus == 0 else {
        exit(process.terminationStatus)
    }
    print("Connected Devices linked snapshot verified: pair/proof wording stays replaced by Sites, Mac, and iPhone rows.")
} catch {
    FileHandle.standardError.write(Data("Connected Devices linked snapshot verification failed: \(error)\n".utf8))
    exit(1)
}
