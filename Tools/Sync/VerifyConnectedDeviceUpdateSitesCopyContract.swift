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
    print("Connected Devices update-sites copy verified: saved-site update language stays Opal/Calm plain.")
} catch {
    FileHandle.standardError.write(Data("Connected Devices update-sites copy verification failed: \(error)\n".utf8))
    exit(1)
}
