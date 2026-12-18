// Architecture: MVIStateMachine
// Layer: Presentation

import SwiftUI

enum OGCTheme {
    static let ogcBackground = Color.black
    static let ogcPanel = Color(red: 42.0 / 255.0, green: 42.0 / 255.0, blue: 42.0 / 255.0)
    static let ogcPanelDeep = Color(red: 40.0 / 255.0, green: 40.0 / 255.0, blue: 40.0 / 255.0)
    static let ogcPanelOverlay = Color(red: 42.0 / 255.0, green: 42.0 / 255.0, blue: 42.0 / 255.0)
        .opacity(0.45)
    static let ogcMuted = Color(red: 188.0 / 255.0, green: 188.0 / 255.0, blue: 188.0 / 255.0)
    static let ogcGreen = Color(red: 79.0 / 255.0, green: 146.0 / 255.0, blue: 84.0 / 255.0)
    static let ogcRatingPanel = Color(red: 19.0 / 255.0, green: 20.0 / 255.0, blue: 21.0 / 255.0)
    static let ogcCardRadius: CGFloat = 6
    static let ogcAccent = Color.white
}

extension View {
    @ViewBuilder
    func ogcHiddenNavigationBar() -> some View {
        self
            .toolbar(.hidden, for: .navigationBar)
            .navigationBarBackButtonHidden(true)
    }
}
