import AppKit
import Vision

let args = CommandLine.arguments.dropFirst()
for path in args {
    guard let image = NSImage(contentsOfFile: path),
          let tiff = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let cgImage = bitmap.cgImage else {
        print("FAILED \(path)")
        continue
    }
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.recognitionLanguages = ["zh-Hans", "en-US"]
    let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
    do {
        try handler.perform([request])
        print("=== \(path)")
        for observation in request.results ?? [] {
            if let candidate = observation.topCandidates(1).first {
                let box = observation.boundingBox
                let text = candidate.string.replacingOccurrences(of: "\n", with: " / ")
                print(String(format: "%.3f %.3f %.3f %.3f\t%@", box.minX, box.minY, box.width, box.height, text))
            }
        }
    } catch {
        print("ERROR \(path): \(error)")
    }
}
