import AppKit
let args = CommandLine.arguments
guard args.count >= 2, let image = NSImage(contentsOfFile: args[1]), let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else { exit(1) }
print("size", rep.pixelsWide, rep.pixelsHigh)
for pair in args.dropFirst(2) {
    let parts = pair.split(separator: ",")
    guard parts.count == 2, let x = Int(parts[0]), let y = Int(parts[1]), let c = rep.colorAt(x: x, y: y) else { continue }
    print("\(x),\(y):", Int((c.redComponent*255).rounded()), Int((c.greenComponent*255).rounded()), Int((c.blueComponent*255).rounded()), Int((c.alphaComponent*255).rounded()))
}
