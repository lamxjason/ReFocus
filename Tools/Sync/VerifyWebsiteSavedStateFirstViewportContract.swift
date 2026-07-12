import Foundation
do {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    process.arguments = ["swift", "Tools/Sync/WebsiteOpalCalmCurrentGuard.swift"]
    process.currentDirectoryURL = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    try process.run()
    process.waitUntilExit()
    guard process.terminationStatus == 0 else { exit(process.terminationStatus) }
    print("Website saved-state first viewport verified through the current Opal/Calm Website guard.")
} catch {
    FileHandle.standardError.write(Data("Website saved-state first viewport verification failed: \(error)\n".utf8))
    exit(1)
}
