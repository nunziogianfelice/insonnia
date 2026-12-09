// Genera docs/preview.png per il README: swiftc -D RENDER -parse-as-library Insonnia.swift tools/render.swift
import SwiftUI

@main
struct Render {
    @MainActor static func main() {
        let m = Model()
        m.active = true
        m.deadline = Date().addingTimeInterval(72 * 60 + 5)
        m.now = Date()
        m.battery = 64
        m.onBattery = true
        m.error = nil
        let card = Panel(m: m)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color(white: 0.17)))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.12)))
            .shadow(color: .black.opacity(0.45), radius: 24, y: 10)
        let scene = ZStack {
            LinearGradient(colors: [Color(red: 0.16, green: 0.12, blue: 0.30), Color(red: 0.55, green: 0.27, blue: 0.20)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            VStack(spacing: 18) {
                HStack(spacing: 10) {
                    Image(systemName: "cup.and.saucer.fill").font(.system(size: 30)).foregroundStyle(.orange)
                    Text("Insonnia").font(.system(size: 34, weight: .bold)).foregroundStyle(.white)
                }
                Text("Keep your Mac awake with the lid closed, for as long as you choose")
                    .font(.system(size: 15)).foregroundStyle(.white.opacity(0.8))
                card.environment(\.colorScheme, .dark).padding(.top, 6)
            }
        }
        .frame(width: 640, height: 400)
        let r = ImageRenderer(content: scene)
        r.scale = 2
        guard let img = r.nsImage, let tiff = img.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff), let png = rep.representation(using: .png, properties: [:]) else {
            print("render fallito"); exit(1)
        }
        try! png.write(to: URL(fileURLWithPath: "docs/preview.png"))
        print("docs/preview.png")
    }
}
