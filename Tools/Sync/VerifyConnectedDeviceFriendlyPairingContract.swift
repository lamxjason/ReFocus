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
    print("Connected Devices friendly pairing verified: the screen stays a sparse Opal/Calm account-row setup surface.")
} catch {
    FileHandle.standardError.write(Data("Connected Devices friendly pairing verification failed: \(error)\n".utf8))
    exit(1)
}
