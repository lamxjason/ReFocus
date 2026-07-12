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
    print("Connected Devices next-step icon truth verified: unfinished setup stays action-led and no longer uses old proof-section icon states.")
} catch {
    FileHandle.standardError.write(Data("Connected Devices next-step icon truth verification failed: \(error)\n".utf8))
    exit(1)
}
