import Foundation

enum DurationPickerCalmLabelContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingContract(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingContract(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw DurationPickerCalmLabelContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw DurationPickerCalmLabelContractError.missingContract(message)
    }
}

do {
    let durationPicker = try source("ReFocus/Features/Timer/DurationPickerView.swift")
    let references = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for label in [
        #"Text("Hours")"#,
        #"Text("Minutes")"#,
        #"Text("Presets")"#
    ] {
        try require(
            durationPicker.contains(label),
            "Duration picker must use calm sentence-case setup labels. Missing: \(label)"
        )
    }

    for label in [
        #"Text("HOURS")"#,
        #"Text("MINUTES")"#,
        #"Text("PRESETS")"#
    ] {
        try require(
            !durationPicker.contains(label),
            "Duration picker must not use all-caps setup labels. Unexpected: \(label)"
        )
    }

    try require(
        durationPicker.contains(#"Text("Set Duration")"#) &&
            durationPicker.contains(#"Text("Duration")"#) &&
            durationPicker.contains(#"PresetButton(label: "25m""#),
        "Duration picker must keep the same title, primary action, and useful presets."
    )

    try require(
        references.contains("Duration Picker Calm Labels") &&
            references.contains("Opal completed-session result") &&
            references.contains("Calm weekly progress") &&
            references.contains("Mobbin MCP auth blocked"),
        "MOBBIN_REFERENCES.md must record the Opal/Calm reference boundary and current Mobbin MCP auth status."
    )

    try require(
        designQA.contains("Duration Picker Calm Labels") &&
            designQA.contains("VerifyDurationPickerCalmLabelContract.swift") &&
            developmentStatus.contains("Duration Picker Calm Labels") &&
            developmentStatus.contains("VerifyDurationPickerCalmLabelContract.swift") &&
            physicalQA.contains("Duration Picker Calm Labels"),
        "Design, development, and physical QA ledgers must record the duration-picker label pass."
    )

    print("Duration picker calm labels verified: the timer sheet uses sentence-case Hours, Minutes, and Presets while keeping the same action and presets.")
} catch {
    let message = "Duration picker calm label verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
