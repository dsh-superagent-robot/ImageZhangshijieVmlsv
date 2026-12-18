import Foundation
import ImageIO
let url = URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL
guard let src = CGImageSourceCreateWithURL(url, nil) else { exit(1) }
let count = CGImageSourceGetCount(src)
print("frames", count)
if let props = CGImageSourceCopyProperties(src, nil) as? [String: Any] {
    print("gif", props[kCGImagePropertyGIFDictionary as String] ?? "none")
}
for i in 0..<count {
    if let p = CGImageSourceCopyPropertiesAtIndex(src, i, nil) as? [String: Any] {
        print(i, p[kCGImagePropertyGIFDictionary as String] ?? "none", p[kCGImagePropertyPixelWidth as String] ?? "", p[kCGImagePropertyPixelHeight as String] ?? "")
    }
}
