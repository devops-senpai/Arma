import SwiftUI

/// How long Arma's password prompts pause on the tab, as the items of a menu:
/// until resumed, or for a time. The Save Password prompt lists them under
/// its More menu and a fill popup under the pause button at its foot, so the
/// pause is in the same place whichever prompt is up.
struct BrowserCredentialPauseMenuItems: View {
    let pause: (BrowserCredentialPauseLength) -> Void

    var body: some View {
        Group {
            ForEach(BrowserCredentialPauseLength.all) { length in
                Button(length.title, systemImage: length.systemImage) { pause(length) }
            }
        }
        .crestMenuActionLabelStyle()
    }
}
