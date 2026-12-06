// yAkI: draws a screen file to PNG at scale 2, the way the island would show it.
// Usage: YakiPantallaRender <screen.json> <out.png>
import AppKit
import Foundation
import SwiftUI
import YakiPantalla
import YakiPantallaVista

@MainActor
func draw(input: String, output: String) -> Int32 {
    let result = YakiPantalla.load(url: URL(fileURLWithPath: input))
    let renderer = ImageRenderer(content: YakiPantallaView(resultado: result))
    renderer.scale = 2
    guard let image = renderer.cgImage,
        let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
    else {
        FileHandle.standardError.write(Data("could not draw\n".utf8))
        return 1
    }
    do {
        try png.write(to: URL(fileURLWithPath: output))
    } catch {
        FileHandle.standardError.write(Data("could not write \(output)\n".utf8))
        return 1
    }
    let shown = result.rechazo.map { "fallback (\($0))" } ?? "screen"
    print("drew \(output): \(image.width)x\(image.height) px, \(shown)")
    return 0
}

let args = CommandLine.arguments
guard args.count == 3 else {
    FileHandle.standardError.write(Data("usage: YakiPantallaRender <screen.json> <out.png>\n".utf8))
    exit(2)
}
let code = MainActor.assumeIsolated { draw(input: args[1], output: args[2]) }
exit(code)
