// yAkI: reads the screen the tower writes (~/.yaki/torre/pantalla.json) and shows it with A2UI.
// The file is untrusted text. Anything odd → the screen says only `fallbackText`.
import A2UICore
import BasicCatalog
import Foundation

/// Why a screen file was turned down. Every case shows the same fallback text.
public enum YakiPantallaRechazo: Error, Equatable, Sendable {
    case missing
    case empty
    case tooBig(Int)
    case notJSON
    case badShape(String)
    case componentNotAllowed(String)
    case propertyNotAllowed(String)
    case link
    case action
    case a2ui(String)
    case noRoot
}

/// What the island shows: the tower's screen, or the fallback text.
@MainActor
public enum YakiPantallaResultado {
    /// The model to draw, and the processor that keeps it alive.
    case screen(SurfaceViewModel, MessageProcessor)
    case fallback(YakiPantallaRechazo)

    public var rechazo: YakiPantallaRechazo? {
        if case .fallback(let reason) = self { return reason }
        return nil
    }
}

public enum YakiPantalla {
    /// Largest screen file accepted, in bytes.
    public static let maxBytes = 16_384
    /// The only text shown when the screen cannot be used.
    public static let fallbackText = "Hoy no tengo noticias"
    /// Our own catalog: a small part of the A2UI basic catalog, under a plain name (no web address).
    public static let catalogID = "yaki-torre-pantalla-v1"
    public static let protocolVersion = "1.0"

    /// Closed list of pieces a screen may use, and the properties each piece may carry.
    /// Any other piece or property → fallback. `List` is left out: in A2UI it is a scrolling,
    /// lazy container, which draws blank in a still picture and is not needed for a short notice.
    public static let allowedComponents: [String: Set<String>] = [
        "Column": ["id", "component", "children", "justify", "align"],
        "Text": ["id", "component", "text", "variant"],
    ]

    /// Text variants allowed. `caption` is left out: it draws below 12 pt.
    public static let allowedTextVariants: Set<String> = ["body"]

    /// Keys that mean "do something". Not allowed anywhere in the file.
    static let actionKeys: Set<String> = ["action", "actions", "call", "functioncall", "event", "checks"]

    /// Pieces of text that look like a link. Not allowed in any key or value.
    static let linkMarkers = ["http", "://", "www.", "mailto:", "]("]

    static let maxMessages = 4
    static let maxComponents = 64

    /// Where the tower writes the screen.
    public static var defaultURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".yaki/torre/pantalla.json")
    }

    // MARK: - Loading

    @MainActor
    public static func load(url: URL = defaultURL) -> YakiPantallaResultado {
        load(data: try? Data(contentsOf: url))
    }

    @MainActor
    public static func load(data: Data?) -> YakiPantallaResultado {
        switch validate(data) {
        case .failure(let reason):
            return .fallback(reason)
        case .success(let messages):
            return render(messages: messages)
        }
    }

    // MARK: - Checks before A2UI sees the file

    /// Checks size, JSON, actions, links and the closed list. Returns the messages as raw JSON.
    public static func validate(_ data: Data?) -> Result<[Data], YakiPantallaRechazo> {
        guard let data else { return .failure(.missing) }
        if data.count > maxBytes { return .failure(.tooBig(data.count)) }
        let trimmed = String(decoding: data, as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return .failure(.empty) }
        guard let root = try? JSONSerialization.jsonObject(with: data, options: []) else {
            return .failure(.notJSON)
        }
        if containsActionKey(root) { return .failure(.action) }
        if containsLink(root) { return .failure(.link) }

        guard let messages = root as? [Any], !messages.isEmpty, messages.count <= maxMessages else {
            return .failure(.badShape("top level must be a list of 1 to \(maxMessages) messages"))
        }
        var out: [Data] = []
        var sawCreate = false
        var sawComponents = false
        for item in messages {
            guard let message = item as? [String: Any] else {
                return .failure(.badShape("message must be an object"))
            }
            guard message["version"] as? String == protocolVersion else {
                return .failure(.badShape("version must be \(protocolVersion)"))
            }
            let kinds = Set(message.keys).subtracting(["version"])
            guard kinds.count == 1, let kind = kinds.first else {
                return .failure(.badShape("one message kind per message"))
            }
            switch kind {
            case "createSurface":
                guard let body = message[kind] as? [String: Any],
                    Set(body.keys).isSubset(of: ["surfaceId", "catalogId"]),
                    isSimpleID(body["surfaceId"]),
                    body["catalogId"] as? String == catalogID
                else { return .failure(.badShape("createSurface")) }
                sawCreate = true
            case "updateComponents":
                guard let body = message[kind] as? [String: Any],
                    Set(body.keys).isSubset(of: ["surfaceId", "components"]),
                    isSimpleID(body["surfaceId"]),
                    let components = body["components"] as? [Any],
                    !components.isEmpty, components.count <= maxComponents
                else { return .failure(.badShape("updateComponents")) }
                for component in components {
                    if let reason = checkComponent(component) { return .failure(reason) }
                }
                sawComponents = true
            default:
                return .failure(.badShape("message kind \(kind) not allowed"))
            }
            guard let raw = try? JSONSerialization.data(withJSONObject: message) else {
                return .failure(.notJSON)
            }
            out.append(raw)
        }
        guard sawCreate, sawComponents else {
            return .failure(.badShape("needs createSurface and updateComponents"))
        }
        return .success(out)
    }

    static func checkComponent(_ value: Any) -> YakiPantallaRechazo? {
        guard let component = value as? [String: Any] else { return .badShape("component must be an object") }
        guard let name = component["component"] as? String else { return .badShape("component name") }
        guard let allowed = allowedComponents[name] else { return .componentNotAllowed(name) }
        for key in component.keys where !allowed.contains(key) {
            return .propertyNotAllowed("\(name).\(key)")
        }
        guard isSimpleID(component["id"]) else { return .badShape("component id") }
        if let children = component["children"] {
            guard let list = children as? [Any], list.allSatisfy({ isSimpleID($0) }) else {
                return .badShape("children must be a list of ids")
            }
        }
        if name == "Text" {
            // Plain words only: no data bindings, no function calls.
            guard let text = component["text"] as? String, !text.isEmpty, text.count <= 280 else {
                return .badShape("Text.text must be plain words")
            }
            if let variant = component["variant"] {
                guard let v = variant as? String, allowedTextVariants.contains(v) else {
                    return .propertyNotAllowed("Text.variant")
                }
            }
        }
        for key in ["justify", "align"] {
            if let v = component[key], !(v is String) { return .badShape("\(name).\(key)") }
        }
        return nil
    }

    static func isSimpleID(_ value: Any?) -> Bool {
        guard let id = value as? String, !id.isEmpty, id.count <= 40 else { return false }
        return id.unicodeScalars.allSatisfy { CharacterSet.alphanumerics.contains($0) || $0 == "-" || $0 == "_" }
    }

    static func containsActionKey(_ value: Any) -> Bool {
        if let dict = value as? [String: Any] {
            for (key, child) in dict {
                if actionKeys.contains(key.lowercased()) || containsActionKey(child) { return true }
            }
        } else if let list = value as? [Any] {
            return list.contains { containsActionKey($0) }
        }
        return false
    }

    static func containsLink(_ value: Any) -> Bool {
        if let text = value as? String { return looksLikeLink(text) }
        if let dict = value as? [String: Any] {
            return dict.contains { looksLikeLink($0.key) || containsLink($0.value) }
        }
        if let list = value as? [Any] { return list.contains { containsLink($0) } }
        return false
    }

    static func looksLikeLink(_ text: String) -> Bool {
        let lower = text.lowercased()
        return linkMarkers.contains { lower.contains($0) }
    }

    // MARK: - A2UI

    /// The basic catalog cut down to the closed list, with no functions.
    public static func makeCatalog() throws -> AnyCatalog {
        try BasicCatalog.makeCatalog(version: .v10).derive(
            id: catalogID,
            components: allowedComponents.keys.sorted().map { .keep($0) },
            functions: []
        )
    }

    @MainActor
    static func render(messages: [Data]) -> YakiPantallaResultado {
        guard let catalog = try? makeCatalog() else { return .fallback(.a2ui("catalog")) }
        let errors = ErrorCollector()
        let processor = MessageProcessor(catalog: catalog, actionHandler: errors, validationConfig: .strict)
        let parser = MessageParser()
        var surfaceID: String?
        for raw in messages {
            guard let message = try? parser.decode(jsonData: raw) else {
                return .fallback(.a2ui("message not understood"))
            }
            surfaceID = surfaceID ?? message.surfaceID
            processor.process(message: message)
            if let first = errors.first { return .fallback(.a2ui(first)) }
        }
        guard let surfaceID, let model = processor.surfaceGroupModel[surfaceID], model.rootNode != nil else {
            return .fallback(.noRoot)
        }
        return .screen(model, processor)
    }
}

/// Keeps the errors A2UI reports. Any error means fallback. Actions are ignored (there are none).
final class ErrorCollector: ActionHandling, @unchecked Sendable {
    private let lock = NSLock()
    private var messages: [String] = []

    var first: String? { lock.withLock { messages.first } }

    func handle(action: ResolvedAction, from surfaceID: String) {}

    func handle(error: RendererError, from surfaceID: String) {
        lock.withLock { messages.append(String(describing: error)) }
    }
}

