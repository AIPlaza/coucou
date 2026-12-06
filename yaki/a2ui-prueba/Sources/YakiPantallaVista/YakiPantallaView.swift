// yAkI: draws the screen YakiPantalla checked, with A2UI's SwiftUI pieces.
import A2UICore
import A2UISwiftUI
import BasicCatalogSwiftUI
import SwiftUI
import YakiPantalla

public enum YakiPantallaVista {
    /// The same closed list as YakiPantalla, with A2UI's SwiftUI drawing for each piece.
    @MainActor
    public static func makeCatalog() throws -> Catalog<ComponentImplementation> {
        try BasicCatalogImplementation.makeCatalog(version: .v10).derive(
            id: YakiPantalla.catalogID,
            components: YakiPantalla.allowedComponents.keys.sorted().map { .keep($0) },
            functions: []
        )
    }
}

/// The screen as the island would show it: the tower's screen, or only the fallback text.
public struct YakiPantallaView: View {
    let resultado: YakiPantallaResultado

    public init(resultado: YakiPantallaResultado) {
        self.resultado = resultado
    }

    public var body: some View {
        Group {
            switch resultado {
            case .screen(let model, _):
                if let catalog = try? YakiPantallaVista.makeCatalog() {
                    Surface(viewModel: model, catalog: catalog)
                } else {
                    Text(YakiPantalla.fallbackText)
                }
            case .fallback:
                Text(YakiPantalla.fallbackText)
            }
        }
        .font(.system(size: 15))
        .foregroundStyle(.white)
        .padding(18)
        .frame(width: 360, alignment: .leading)
        .background(Color.black)
        .environment(\.colorScheme, .dark)
    }
}
