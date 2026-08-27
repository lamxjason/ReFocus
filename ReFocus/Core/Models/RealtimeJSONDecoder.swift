import Foundation

/// Decoder for Supabase Realtime / PostgREST payloads.
///
/// Postgres timestamps arrive as ISO-8601 strings (`2026-08-17T12:00:00.123456+00:00`).
/// A plain `JSONDecoder()` expects numeric `Date` and silently drops every
/// Date-bearing realtime event when wrapped in `try?`.
public enum RealtimeJSONDecoder {
    public static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            try decodeDate(from: decoder)
        }
        return decoder
    }()

    public static func decodeDate(from decoder: Decoder) throws -> Date {
        let container = try decoder.singleValueContainer()
        if let seconds = try? container.decode(Double.self) {
            return Date(timeIntervalSince1970: seconds)
        }
        if let seconds = try? container.decode(Int.self) {
            return Date(timeIntervalSince1970: TimeInterval(seconds))
        }
        let string = try container.decode(String.self)
        if let date = date(from: string) {
            return date
        }
        throw DecodingError.dataCorruptedError(
            in: container,
            debugDescription: "Unrecognized realtime timestamp: \(string)"
        )
    }

    public static func date(from string: String) -> Date? {
        FormatterCache.shared.date(from: string)
    }
}

private final class FormatterCache: @unchecked Sendable {
    static let shared = FormatterCache()
    private let lock = NSLock()

    private let fractionalISO: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private let standardISO: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    private let postgresFractional: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSSSSXXXXX"
        return formatter
    }()

    private let postgresPlain: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ssXXXXX"
        return formatter
    }()

    func date(from string: String) -> Date? {
        lock.lock()
        defer { lock.unlock() }
        if let date = fractionalISO.date(from: string) {
            return date
        }
        if let date = standardISO.date(from: string) {
            return date
        }
        if let date = postgresFractional.date(from: string) {
            return date
        }
        if let date = postgresPlain.date(from: string) {
            return date
        }
        return nil
    }
}
