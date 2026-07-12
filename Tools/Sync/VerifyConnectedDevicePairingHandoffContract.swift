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
    print("Connected Devices pairing handoff verified: the obsolete handoff dashboard remains removed and the current account-row guard owns setup clarity.")
} catch {
    FileHandle.standardError.write(Data("Connected Devices pairing handoff verification failed: \(error)\n".utf8))
    exit(1)
}
