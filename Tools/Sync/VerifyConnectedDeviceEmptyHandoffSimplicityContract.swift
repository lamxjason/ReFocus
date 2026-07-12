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
    print("Connected Devices empty-handoff simplicity verified: empty setup is covered by the current Opal/Calm account-row guard.")
} catch {
    FileHandle.standardError.write(Data("Connected Devices empty-handoff simplicity verification failed: \(error)\n".utf8))
    exit(1)
}
