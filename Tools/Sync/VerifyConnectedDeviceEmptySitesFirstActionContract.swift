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
    print("Connected Devices empty-sites first action verified: Add sites remains the plain empty-state action in the current Opal/Calm model.")
} catch {
    FileHandle.standardError.write(Data("Connected Devices empty-sites first-action verification failed: \(error)\n".utf8))
    exit(1)
}
