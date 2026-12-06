// swift-tools-version: 6.1
// yAkI: isolated test of A2UI (screens the tower sends as JSON). Not part of the app yet.
import PackageDescription

let package = Package(
    name: "YakiA2UIPrueba",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "YakiPantalla", targets: ["YakiPantalla", "YakiPantallaVista"]),
    ],
    dependencies: [
        // A2UI (Apache-2.0), pinned to the exact commit of tag v0.13.0+swift. Never a branch.
        .package(url: "https://github.com/a2ui-project/a2ui", revision: "f30d0c1bf36cdb69e6ed3ed412c17737b7b8575f"),
    ],
    targets: [
        // Reads and checks the screen file. No drawing, so it builds and tests without Xcode.
        .target(
            name: "YakiPantalla",
            dependencies: [
                .product(name: "A2UISwiftCore", package: "a2ui"),
                .product(name: "BasicCatalog", package: "a2ui"),
            ]
        ),
        // Draws the checked screen with A2UI's SwiftUI pieces (needs Xcode's SwiftUI macros).
        .target(
            name: "YakiPantallaVista",
            dependencies: [
                "YakiPantalla",
                .product(name: "A2UISwiftUI", package: "a2ui"),
                .product(name: "BasicCatalogSwiftUI", package: "a2ui"),
            ]
        ),
        // Draws a screen file to PNG (scale 2). Used by scripts/render-yaki-a2ui.sh.
        .executableTarget(name: "YakiPantallaRender", dependencies: ["YakiPantallaVista"]),
        // Same kind of tool without A2UI, only to measure how much A2UI adds.
        .executableTarget(name: "YakiPesoSin"),
        .testTarget(
            name: "YakiPantallaTests",
            dependencies: ["YakiPantalla"],
            resources: [.copy("Fixtures")]
        ),
    ]
)
