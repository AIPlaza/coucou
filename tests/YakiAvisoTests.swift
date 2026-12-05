import Foundation

// Tests for YakiAviso (the yAkI tower notice reader).
// Run: bash scripts/test-yaki-aviso.sh
// Sample texts are neutral on purpose: no real notice ever goes into the repo.

@main @MainActor
enum YakiAvisoTests {

    static var failures = 0

    static func check(_ label: String, _ got: Bool) {
        if got { print("  ✓ \(label)") }
        else   { print("  ✗ \(label)"); failures += 1 }
    }

    static let now = ISO8601DateFormatter().date(from: "2026-12-05T15:00:00Z")!

    static func iso(_ d: Date) -> String { ISO8601DateFormatter().string(from: d) }

    static func json(version: Any = 1,
                     title: Any? = "Plan de resguardo",
                     subtitle: Any? = "Le pedí a la torre guardar todo a salvo",
                     headline: Any? = "Copias revisadas. Todo en orden.",
                     ts: Any? = nil) -> Data {
        var obj: [String: Any] = ["version": version]
        if let title { obj["title"] = title }
        if let subtitle { obj["subtitle"] = subtitle }
        if let headline { obj["headline"] = headline }
        obj["ts"] = ts ?? iso(now.addingTimeInterval(-60))
        return try! JSONSerialization.data(withJSONObject: obj)
    }

    static func decodes(_ d: Data) -> Bool { YakiAviso.decode(d) != nil }

    static func main() {
        print("decode — valid notice")
        let ok = YakiAviso.decode(json())
        check("valid → decodes", ok != nil)
        check("valid → title kept", ok?.title == "Plan de resguardo")
        check("valid → headline kept", ok?.headline == "Copias revisadas. Todo en orden.")
        check("valid, 1 min old → fresh", ok?.isStale(now: now) == false)
        check("fractional seconds ts → decodes",
              decodes(json(ts: "2026-12-05T14:59:00.250Z")))

        print("decode — broken input")
        check("broken JSON → nil", !decodes(Data("{\"version\": 1, \"title\": ".utf8)))
        check("empty data → nil", !decodes(Data()))
        check("JSON array → nil", !decodes(Data("[1,2,3]".utf8)))
        check("missing title → nil", !decodes(json(title: nil)))
        check("missing subtitle → nil", !decodes(json(subtitle: nil)))
        check("missing headline → nil", !decodes(json(headline: nil)))
        check("blank title → nil", !decodes(json(title: "   ")))
        check("number as title → nil", !decodes(json(title: 42)))
        check("bad ts → nil", !decodes(json(ts: "ayer por la tarde")))

        print("decode — version")
        check("version 2 → nil", !decodes(json(version: 2)))
        check("version \"1\" (string) → nil", !decodes(json(version: "1")))
        check("version true → nil", !decodes(json(version: true)))
        check("version 1.5 → nil", !decodes(json(version: 1.5)))

        print("decode — size and length")
        let big = String(repeating: "a", count: 5000)
        var bigData = json()
        bigData.append(Data(String(repeating: " ", count: 4100).utf8))
        check("more than 4096 bytes → nil", !decodes(bigData))
        check("field of 5000 chars → nil", !decodes(json(title: big)))
        check("field of 80 chars → ok", decodes(json(title: String(repeating: "b", count: 80))))
        check("field of 81 chars → nil", !decodes(json(title: String(repeating: "b", count: 81))))

        print("decode — no links, plain text only")
        check("http link → nil", !decodes(json(headline: "Vea http.example")))
        check("HTTPS upper case → nil", !decodes(json(headline: "Vea HTTPS algo")))
        check("scheme :// → nil", !decodes(json(headline: "ftp://algo")))
        check("Markdown link → nil", !decodes(json(headline: "[toque aquí](algo)")))
        check("square brackets → nil", !decodes(json(title: "Hola [x]")))
        check("newline → nil", !decodes(json(subtitle: "una\nlínea")))
        check("tildes and ñ → ok", decodes(json(title: "Señal añadida, acción lista")))

        print("isStale — 30 minutes")
        let at = { (secondsAgo: Double) in
            YakiAviso.decode(json(ts: iso(now.addingTimeInterval(-secondsAgo))))!
        }
        check("29 min old → fresh", at(29 * 60).isStale(now: now) == false)
        check("30 min old → fresh (limit)", at(30 * 60).isStale(now: now) == false)
        check("31 min old → stale", at(31 * 60).isStale(now: now) == true)
        check("2 days old → stale", at(2 * 86400).isStale(now: now) == true)
        check("1 hour in the future → stale", at(-3600).isStale(now: now) == true)
        check("1 min in the future → fresh (clock skew)", at(-60).isStale(now: now) == false)

        print("load — from disk")
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("yaki-aviso-tests-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appendingPathComponent("aviso.json")
        check("missing file → nil", YakiAviso.load(from: file, now: now) == nil)
        try! json().write(to: file)
        try! FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
        check("valid file (600) → aviso", YakiAviso.load(from: file, now: now) != nil)
        check("valid file, read 1 h later → nil (stale)",
              YakiAviso.load(from: file, now: now.addingTimeInterval(3600)) == nil)
        try! FileManager.default.setAttributes([.posixPermissions: 0o666], ofItemAtPath: file.path)
        check("world-writable file → nil", YakiAviso.load(from: file, now: now) == nil)
        try! FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: file.path)
        check("file 644 → aviso", YakiAviso.load(from: file, now: now) != nil)
        let link = dir.appendingPathComponent("link.json")
        try! FileManager.default.createSymbolicLink(at: link, withDestinationURL: file)
        check("symlink → nil", YakiAviso.load(from: link, now: now) == nil)
        let huge = dir.appendingPathComponent("huge.json")
        try! bigData.write(to: huge)
        check("file over 4096 bytes → nil", YakiAviso.load(from: huge, now: now) == nil)
        check("folder → nil", YakiAviso.load(from: dir, now: now) == nil)

        print("texts")
        check("fallback text is exact", YakiAviso.fallbackText == "Hoy no tengo noticias")
        check("VoiceOver reads three lines",
              YakiAviso.accessibilityText(for: ok)
                == "Aviso de la torre. Plan de resguardo. Le pedí a la torre guardar todo a salvo. Copias revisadas. Todo en orden.")
        check("VoiceOver fallback",
              YakiAviso.accessibilityText(for: nil) == "Aviso de la torre. Hoy no tengo noticias.")

        print("")
        if failures == 0 {
            print("ALL PASS")
        } else {
            print("\(failures) FAILED")
            exit(1)
        }
    }
}
