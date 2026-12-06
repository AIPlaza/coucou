// yAkI: the same kind of small tool as YakiPantallaRender, but without A2UI.
// Only used to measure how much A2UI adds to the size.
import AppKit
import SwiftUI

@MainActor
func draw(to path: String) {
    let view = Text("Hoy no tengo noticias")
        .font(.system(size: 15))
        .foregroundStyle(.white)
        .padding(18)
        .frame(width: 360, alignment: .leading)
        .background(Color.black)
    let renderer = ImageRenderer(content: view)
    renderer.scale = 2
    guard let image = renderer.cgImage,
        let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
    else { exit(1) }
    try? png.write(to: URL(fileURLWithPath: path))
}

MainActor.assumeIsolated {
    draw(to: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "sin.png")
}
