import Foundation
import Testing
@testable import YakiPantalla

@MainActor
@Suite struct YakiPantallaTests {
    func fixture(_ name: String) throws -> Data {
        let url = try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
        return try Data(contentsOf: url)
    }

    func expectFallback(_ data: Data?, _ expected: YakiPantallaRechazo, label: String) {
        let result = YakiPantalla.load(data: data)
        #expect(result.rechazo == expected, "\(label): got \(String(describing: result.rechazo))")
        print("PASS \(label) -> «\(YakiPantalla.fallbackText)» (\(expected))")
    }

    @Test func a_validScreenIsShown() throws {
        let result = YakiPantalla.load(data: try fixture("a_valida"))
        guard case .screen(let model, _) = result else {
            Issue.record("a_valida: expected a screen, got \(String(describing: result.rechazo))")
            return
        }
        #expect(model.rootNode != nil)
        print("PASS a_valida -> screen shown (root \(model.rootNode?.id ?? "?"))")
    }

    @Test func b_brokenFileFallsBack() throws {
        expectFallback(try fixture("b_rota"), .notJSON, label: "b_rota")
    }

    @Test func c_emptyFileFallsBack() throws {
        expectFallback(try fixture("c_vacia"), .empty, label: "c_vacia")
    }

    @Test func d_tooBigFileFallsBack() throws {
        // A valid screen padded with spaces past the limit: rejected before reading it.
        var data = try fixture("a_valida")
        data.append(Data(repeating: 0x20, count: YakiPantalla.maxBytes + 1 - data.count))
        #expect(data.count == YakiPantalla.maxBytes + 1)
        expectFallback(data, .tooBig(YakiPantalla.maxBytes + 1), label: "d_demasiado_grande")
    }

    @Test func e_componentOutsideListFallsBack() throws {
        expectFallback(try fixture("e_pieza_fuera_de_lista"), .componentNotAllowed("Image"), label: "e_pieza_fuera_de_lista")
    }

    @Test func f_textWithLinkFallsBack() throws {
        expectFallback(try fixture("f_texto_con_enlace"), .link, label: "f_texto_con_enlace")
    }

    @Test func g_componentWithActionFallsBack() throws {
        expectFallback(try fixture("g_pieza_con_accion"), .action, label: "g_pieza_con_accion")
    }

    // Extra checks, beyond the seven asked for.
    @Test func x_missingFileFallsBack() {
        let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("no-existe-\(UUID().uuidString).json")
        #expect(YakiPantalla.load(url: url).rechazo == .missing)
        print("PASS x_falta_archivo -> «\(YakiPantalla.fallbackText)»")
    }

    @Test func x_a2uiStrictCheckAlsoRuns() {
        // Passes our checks, but "root" points to a piece that does not exist: A2UI itself says no.
        let json = """
        [{"version": "1.0", "createSurface": {"surfaceId": "torre", "catalogId": "yaki-torre-pantalla-v1"}},
         {"version": "1.0", "updateComponents": {"surfaceId": "torre", "components": [
           {"id": "root", "component": "Column", "children": ["falta"]}]}}]
        """
        let result = YakiPantalla.load(data: Data(json.utf8))
        guard case .fallback(.a2ui) = result else {
            Issue.record("expected A2UI to reject a missing child, got \(String(describing: result.rechazo))")
            return
        }
        print("PASS x_a2ui_estricto -> «\(YakiPantalla.fallbackText)»")
    }

    @Test func x_closedListIsExactlyTwoPieces() throws {
        #expect(Set(YakiPantalla.allowedComponents.keys) == ["Column", "Text"])
        let catalog = try YakiPantalla.makeCatalog()
        #expect(Set(catalog.components.keys) == ["Column", "Text"])
        #expect(catalog.id == YakiPantalla.catalogID)
        print("PASS x_lista_cerrada -> Column, Text")
    }

    @Test func x_scrollingListIsNotAllowed() throws {
        let raw = String(decoding: try fixture("a_valida"), as: UTF8.self).replacingOccurrences(
            of: #""id": "pasos", "component": "Column""#, with: #""id": "pasos", "component": "List""#)
        #expect(raw.contains(#""component": "List""#))
        let result = YakiPantalla.load(data: Data(raw.utf8))
        #expect(result.rechazo == .componentNotAllowed("List"))
        print("PASS x_lista_con_desplazamiento -> «\(YakiPantalla.fallbackText)» (List)")
    }
}
