// Architecture: MVIStateMachine
// Layer: Presentation

import SwiftUI

struct OGCSplashScreen: View {
    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            OGCGIFView(ogcResource: "openGIF")
                .frame(width: 220, height: 220)
                .accessibilityHidden(true)
        }
    }
}

private struct OGCGIFView: UIViewRepresentable {
    let ogcResource: String

    func makeUIView(context: Context) -> UIImageView {
        let ogcImageView = UIImageView()
        ogcImageView.contentMode = .scaleAspectFit
        ogcImageView.backgroundColor = .clear
        if let ogcURL = Bundle.main.url(forResource: ogcResource, withExtension: "gif"),
           let ogcData = try? Data(contentsOf: ogcURL),
           let ogcImage = UIImage(data: ogcData) {
            ogcImageView.image = ogcImage
            ogcImageView.startAnimating()
        }
        return ogcImageView
    }

    func updateUIView(_ uiView: UIImageView, context: Context) {
        if !uiView.isAnimating {
            uiView.startAnimating()
        }
    }
}
