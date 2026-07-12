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
    print("Connected Devices choose-one-list regression guard verified: old list-choice copy stays removed under the Opal/Calm account-row model.")
} catch {
    FileHandle.standardError.write(Data("Connected Devices choose-one-list regression guard failed: \(error)\n".utf8))
    exit(1)
}
