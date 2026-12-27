import SwiftUI

struct BrowserWindowAtmosphere: View {
    // MARK: - Variables

    /// The Space the window shows, or nil for none.
    let space: SpaceModel?

    @Environment(\.colorScheme) private var colorScheme
    var body: some View {
        ZStack {
            CrestColor.windowBackground
            if let space {
                // The field shows through to the window background by its
                // intensity, and that color is dark in a dark window, so a
                // light look went grey there. Drawn in the scheme the look
                // reads in, the base under it is light under a light look
                // and dark under a dark one, whatever the window is.
                BrowserSpaceBackdropLayer(spaceID: space.id, look: space.shown)
                    .environment(\.colorScheme, space.shown.paint.colorScheme(over: colorScheme))
            }
        }
        .accessibilityHidden(true)
    }
}
