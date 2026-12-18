// 资源生成脚本：用于可追溯地生成页签位图图标与开屏 GIF。
// 运行：swift Verification/tools/generate-assets.swift
import AppKit
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let resources = root.appendingPathComponent("Sources/Resources")
let assets = resources.appendingPathComponent("Assets.xcassets/TabIcons")

let symbols = [
    "location.north.circle.fill",
    "circle.circle.fill",
    "timer",
    "map.fill",
    "camera.fill"
]

func pngData(size: Int, draw: (CGRect) -> Void) -> Data? {
    guard let context = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }
    context.clear(CGRect(x: 0, y: 0, width: size, height: size))
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
    draw(CGRect(x: 0, y: 0, width: size, height: size))
    NSGraphicsContext.restoreGraphicsState()
    guard let image = context.makeImage() else { return nil }
    let rep = NSBitmapImageRep(cgImage: image)
    return rep.representation(using: .png, properties: [:])
}

func write(_ data: Data?, to url: URL) throws {
    guard let data else { throw NSError(domain: "assets", code: 1) }
    try FileManager.default.createDirectory(
        at: url.deletingLastPathComponent(),
        withIntermediateDirectories: true
    )
    try data.write(to: url)
}

func symbolImage(named: String, tint: NSColor) -> NSImage? {
    guard let base = NSImage(systemSymbolName: named, accessibilityDescription: nil) else { return nil }
    let configuration = NSImage.SymbolConfiguration(paletteColors: [tint])
    let configured = base.withSymbolConfiguration(configuration) ?? base
    configured.isTemplate = false
    return configured
}

for (index, symbol) in symbols.enumerated() {
    for selected in 0...1 {
        let tint: NSColor = selected == 1 ? .white : .systemGray
        guard let image = symbolImage(named: symbol, tint: tint) else {
            fatalError("missing symbol \(symbol)")
        }
        for scale in 1...3 {
            let pixels = 25 * scale
            let data = pngData(size: pixels) { rect in
                let inset = rect.insetBy(dx: CGFloat(pixels) * 0.06, dy: CGFloat(pixels) * 0.06)
                image.draw(in: inset)
            }
            let name = "bar_\(index)_\(selected)" + (scale == 1 ? "" : "@\(scale)x") + ".png"
            try write(data, to: assets.appendingPathComponent("bar_\(index)_\(selected).imageset/\(name)"))
        }
    }
}

// GIF：白底 220×220，3 帧，每帧 0.04 秒，无限循环。
let gifURL = resources.appendingPathComponent("openGIF.gif")
let frameCount = 3
let width = 220
let height = 220
guard let destination = CGImageDestinationCreateWithURL(
    gifURL as CFURL,
    UTType.gif.identifier as CFString,
    frameCount,
    nil
) else { fatalError("cannot create gif") }
let gifProperties: [String: Any] = [
    kCGImagePropertyGIFDictionary as String: [
        kCGImagePropertyGIFLoopCount as String: 0
    ]
]
CGImageDestinationSetProperties(destination, gifProperties as CFDictionary)

for frame in 0..<frameCount {
    guard let context = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { fatalError("no context") }
    context.setFillColor(NSColor.white.cgColor)
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    context.setStrokeColor(NSColor.black.withAlphaComponent(0.82).cgColor)
    context.setLineWidth(2)
    context.strokeEllipse(in: CGRect(x: 20, y: 20, width: 180, height: 180))
    context.setLineWidth(1)
    context.setStrokeColor(NSColor.black.withAlphaComponent(0.3).cgColor)
    context.strokeEllipse(in: CGRect(x: 38, y: 38, width: 144, height: 144))

    for tick in 0..<12 {
        let angle = CGFloat(tick) * .pi / 6 - .pi / 2
        let inner = CGPoint(x: 110 + cos(angle) * 76, y: 110 + sin(angle) * 76)
        let outer = CGPoint(x: 110 + cos(angle) * 88, y: 110 + sin(angle) * 88)
        context.setLineWidth(tick % 3 == 0 ? 3 : 1.5)
        context.setStrokeColor(NSColor.black.cgColor)
        context.move(to: inner)
        context.addLine(to: outer)
        context.strokePath()
    }

    let needleAngle = CGFloat(frame) * 2 * .pi / CGFloat(frameCount) - .pi / 2
    let tip = CGPoint(x: 110 + cos(needleAngle) * 68, y: 110 + sin(needleAngle) * 68)
    let tail = CGPoint(x: 110 - cos(needleAngle) * 40, y: 110 - sin(needleAngle) * 40)
    let left = CGPoint(
        x: 110 - cos(needleAngle + .pi / 2) * 9,
        y: 110 - sin(needleAngle + .pi / 2) * 9
    )
    let right = CGPoint(
        x: 110 + cos(needleAngle + .pi / 2) * 9,
        y: 110 + sin(needleAngle + .pi / 2) * 9
    )
    context.setFillColor(NSColor(red: 0.31, green: 0.57, blue: 0.33, alpha: 1).cgColor)
    context.move(to: tip)
    context.addLine(to: left)
    context.addLine(to: tail)
    context.addLine(to: right)
    context.closePath()
    context.fillPath()
    context.setFillColor(NSColor.black.cgColor)
    context.fillEllipse(in: CGRect(x: 103, y: 103, width: 14, height: 14))

    guard let image = context.makeImage() else { fatalError("no image") }
    let frameProperties: [String: Any] = [
        kCGImagePropertyGIFDictionary as String: [
            kCGImagePropertyGIFDelayTime as String: 0.04,
            kCGImagePropertyGIFUnclampedDelayTime as String: 0.04
        ]
    ]
    CGImageDestinationAddImage(destination, image, frameProperties as CFDictionary)
}
guard CGImageDestinationFinalize(destination) else { fatalError("cannot finalize gif") }
print("assets generated")
