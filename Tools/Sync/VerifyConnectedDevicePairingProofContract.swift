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
    print("Connected Devices pairing proof verified: visible proof rows stay removed while support summary remains behind More.")
} catch {
    FileHandle.standardError.write(Data("Connected Devices pairing proof verification failed: \(error)\n".utf8))
    exit(1)
}
