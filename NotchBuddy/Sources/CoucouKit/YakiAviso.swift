import Foundation

// MARK: - YakiAviso
// A short notice ("aviso") that the yAkI control tower writes to a local file
// (~/.yaki/torre/aviso.json). The app only reads and validates it: the file is
// untrusted text. Anything missing, broken, too big, from another version, or
// older than 30 minutes is rejected, and the card then shows `fallbackText`.
//
// Foundation only: this is the core, the view lives apart (YakiBearView.swift).
//
// File format, version 1 (buttons may come in a later version):
//   { "version": 1, "title": "…", "subtitle": "…", "headline": "…",
//     "ts": "2026-12-05T14:30:00Z" }

struct YakiAviso: Equatable, Sendable {
    let version: Int
    let title: String
    let subtitle: String
    let headline: String
    let ts: Date

    /// Exactly what the card says when there is no usable notice.
    static let fallbackText = "Hoy no tengo noticias"

    static let supportedVersion = 1
    static let maxBytes = 4096
    static let maxFieldLength = 80
    /// A notice older than this is stale and is not shown.
    static let maxAge: TimeInterval = 30 * 60
    /// A notice dated further than this in the future is not trusted either.
    static let maxClockSkew: TimeInterval = 5 * 60

    // MARK: Decode

    /// Decodes and validates a notice. Returns nil for anything not exactly right.
    static func decode(_ data: Data) -> YakiAviso? {
        guard !data.isEmpty, data.count <= maxBytes else { return nil }
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }

        // `version` must be the integer 1 (not a string, not a bool, not 1.5).
        guard let num = obj["version"] as? NSNumber,
              CFGetTypeID(num) != CFBooleanGetTypeID(),
              num.doubleValue == Double(supportedVersion) else { return nil }

        guard let title = cleanField(obj["title"]),
              let subtitle = cleanField(obj["subtitle"]),
              let headline = cleanField(obj["headline"]),
              let tsText = obj["ts"] as? String,
              let ts = parseDate(tsText) else { return nil }

        return YakiAviso(version: supportedVersion, title: title, subtitle: subtitle,
                         headline: headline, ts: ts)
    }

    /// True when the notice is older than 30 minutes, or dated too far ahead.
    func isStale(now: Date) -> Bool {
        let age = now.timeIntervalSince(ts)
        return age > Self.maxAge || age < -Self.maxClockSkew
    }

    // MARK: Load from disk

    /// Reads the notice file and returns it only if it is valid and fresh.
    /// Refuses links (symlinks), folders, files over 4096 bytes and files that
    /// other users could write to, before reading a single byte.
    static func load(from url: URL, now: Date) -> YakiAviso? {
        let fm = FileManager.default
        guard let attrs = try? fm.attributesOfItem(atPath: url.path),
              (attrs[.type] as? FileAttributeType) == .typeRegular,
              let size = (attrs[.size] as? NSNumber)?.intValue,
              size > 0, size <= maxBytes else { return nil }
        if let perms = (attrs[.posixPermissions] as? NSNumber)?.intValue, perms & 0o022 != 0 {
            return nil
        }
        guard let data = try? Data(contentsOf: url),
              let aviso = decode(data),
              !aviso.isStale(now: now) else { return nil }
        return aviso
    }

    // MARK: Helpers

    /// A field must be plain text: 1…80 characters, one line, no links and no
    /// Markdown link brackets.
    static func cleanField(_ raw: Any?) -> String? {
        guard let s = raw as? String else { return nil }
        let text = s.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty, text.count <= maxFieldLength else { return nil }
        let lower = text.lowercased()
        if lower.contains("http") || lower.contains("://") || lower.contains("www.") { return nil }
        if text.contains(where: { "[]()<>".contains($0) }) { return nil }
        if text.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }) { return nil }
        return text
    }

    static func parseDate(_ text: String) -> Date? {
        let plain = ISO8601DateFormatter()
        if let d = plain.date(from: text) { return d }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return fractional.date(from: text)
    }

    /// What VoiceOver reads for the card.
    static func accessibilityText(for aviso: YakiAviso?) -> String {
        guard let a = aviso else { return "Aviso de la torre. \(fallbackText)." }
        return "Aviso de la torre. \(a.title). \(a.subtitle). \(a.headline)"
    }
}
