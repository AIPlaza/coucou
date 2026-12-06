// yAkI: the same drawing tool as YakiPantallaRender (same input file, same texts, same look),
// with A2UI removed. It reads the texts with Foundation and draws them with plain SwiftUI.
// Only used to measure fairly how much A2UI adds to the size.
// Usage: YakiPesoSin <screen.json> <out.png>
import AppKit
import Foundation
import SwiftUI

let fallbackText = "Hoy no tengo noticias"

/// The Text pieces of the screen, in file order. Nil when the file cannot be read.
func texts(in path: String) -> [String]? {
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)), data.count <= 16_384,
        let messages = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]]
    else { return nil }
    var out: [String] = []
    for message in messages {
        guard let body = message["updateComponents"] as? [String: Any],
            let components = body["components"] as? [[String: Any]]
        else { continue }
        for component in components where component["component"] as? String == "Text" {
            if let text = component["text"] as? String { out.append(text) }
        }
    }
    return out.isEmpty ? nil : out
}

struct PlainScreen: View {
    let lines: [String]?

    var body: some View {
        Group {
            if let lines {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                        Text(LocalizedStringKey(line))
                    }
                }
            } else {
                Text(fallbackText)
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

@MainActor
func draw(input: String, output: String) -> Int32 {
    let lines = texts(in: input)
    let renderer = ImageRenderer(content: PlainScreen(lines: lines))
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
    print("drew \(output): \(image.width)x\(image.height) px, \(lines == nil ? "fallback" : "screen") (no A2UI)")
    return 0
}

let args = CommandLine.arguments
guard args.count == 3 else {
    FileHandle.standardError.write(Data("usage: YakiPesoSin <screen.json> <out.png>\n".utf8))
    exit(2)
}
let code = MainActor.assumeIsolated { draw(input: args[1], output: args[2]) }
exit(code)
