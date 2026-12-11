// RenderYakiCard.swift — draws the yAkI notice card to a PNG (scale 2).
// Compile + run via: bash scripts/render-yaki-card.sh [output.png]
// Top: the card with a neutral sample notice. Middle: the card with no notice
// ("Hoy no tengo noticias"). Bottom: the notice at the island's real width. Also writes yaki-card-fallback.png on its own.
// Sample text only: the real tower notice never goes into the repo.

import Foundation
import SwiftUI
import AppKit

struct YakiCardSheet: View {
    let sample: YakiAviso
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            YakiAvisoCard(aviso: sample, bearSize: 44)
            YakiAvisoCard(aviso: nil, bearSize: 44)
            // Same size as in the island's home view (OverviewView): 204 pt wide,
            // so long lines show how they get cut there.
            YakiAvisoCard(aviso: sample, bearSize: 30).frame(width: 204)
        }
        .padding(18)
        .frame(width: 360)
        .background(Color.black)
    }
}

@main
struct RenderYakiCard {
    @MainActor
    static func writePNG<V: View>(_ view: V, to path: String) -> Bool {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        guard let cg = renderer.cgImage else { return false }
        let rep = NSBitmapImageRep(cgImage: cg)
        guard let png = rep.representation(using: .png, properties: [:]) else { return false }
        do { try png.write(to: URL(fileURLWithPath: path)) } catch { return false }
        print("Wrote \(path) (\(cg.width)x\(cg.height))")
        return true
    }

    @MainActor
    static func main() {
        let args = CommandLine.arguments
        let out = args.count > 1 ? args[1] : "yaki-card.png"
        let fallbackOut = out.replacingOccurrences(of: ".png", with: "-fallback.png")

        let sampleJSON = """
        {"version": 1, "title": "Plan de resguardo",
         "subtitle": "Le pedí a la torre guardar todo a salvo",
         "headline": "Copias revisadas. Todo en orden.",
         "ts": "\(ISO8601DateFormatter().string(from: Date()))"}
        """
        guard let sample = YakiAviso.decode(Data(sampleJSON.utf8)) else {
            print("Sample notice did not decode"); exit(1)
        }
        let ok1 = writePNG(YakiCardSheet(sample: sample), to: out)
        let ok2 = writePNG(
            YakiAvisoCard(aviso: nil, bearSize: 44).padding(18).frame(width: 360).background(Color.black),
            to: fallbackOut)
        exit(ok1 && ok2 ? 0 : 1)
    }
}
