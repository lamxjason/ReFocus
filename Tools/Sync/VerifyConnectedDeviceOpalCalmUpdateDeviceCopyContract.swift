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
    print("Connected Devices Opal/Calm update-device copy verified: update states stay plain and no choose-list copy returns.")
} catch {
    FileHandle.standardError.write(Data("Connected Devices Opal/Calm update-device copy verification failed: \(error)\n".utf8))
    exit(1)
}
