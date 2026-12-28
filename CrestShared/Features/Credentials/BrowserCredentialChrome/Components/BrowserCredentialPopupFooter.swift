import SwiftUI

/// The foot of a fill popup: the way into the Space's passwords in Settings,
/// the keys that work the popup on a shell with a keyboard, the pause button
/// where the shell can pause Arma's prompts on the tab, and the popup's close
/// button where no header carries one. With neither a way in nor a close
/// button, it draws nothing.
struct BrowserCredentialPopupFooter: View {
    // MARK: - Variables

    let title: LocalizedStringResource
    let metrics: BrowserCredentialPromptMetrics
    /// Whether the popup has a row the keys can choose, so the hints apply.
    var hasRows = true
    /// Opens Settings at what the popup lists, where the shell can.
    let open: (() -> Void)?
    /// Closes the popup without filling anything.
    let dismiss: () -> Void
    /// Pauses Arma's password prompts on the tab, where the shell can.
    var pause: ((BrowserCredentialPauseLength) -> Void)? = nil

    var body: some View {
        if open != nil || metrics.showsFooterClose {
            VStack(alignment: .leading, spacing: BrowserCredentialPromptMetrics.contentSpacing) {
                Divider()
                HStack(spacing: BrowserCredentialPromptMetrics.contentSpacing) {
                    if let open {
                        settingsButton(open)
                    } else {
                        Spacer(minLength: 0)
                    }
                    if metrics.showsFooterClose {
                        if let pause { pauseButton(pause) }
                        closeButton
                    }
                }
                // Both ends reach as far as the rows' highlight above them.
                .padding(.horizontal, -metrics.suggestionRowHighlightBleed)
            }
        }
    }

    // MARK: - Actions - Drawing

    private func settingsButton(_ open: @escaping () -> Void) -> some View {
        Button(action: open) {
            HStack(spacing: BrowserCredentialPromptMetrics.suggestionRowSpacing) {
                Image(systemName: "key")
                    .foregroundStyle(.secondary)
                Text(title)
                    .foregroundStyle(.secondary)
                Spacer(minLength: BrowserCredentialPromptMetrics.suggestionRowSpacerLength)
                if metrics.showsKeyHints, hasRows {
                    Text(verbatim: "↑↓  ⏎")
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
            }
            .font(.caption)
            .padding(.horizontal, metrics.suggestionRowHighlightBleed)
            .padding(.vertical, metrics.suggestionRowVerticalPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(
            BrowserCredentialPopupRowStyle(
                isSelected: false,
                highlightCornerRadius: metrics.suggestionRowHighlightCornerRadius
            )
        )
    }

    /// Pausing sits with Close: the person who closes a popup they didn't
    /// want is the one who may want it to stay away.
    private func pauseButton(_ pause: @escaping (BrowserCredentialPauseLength) -> Void) -> some View {
        Menu {
            BrowserCredentialPauseMenuItems(pause: pause)
        } label: {
            Image(systemName: "pause.circle")
                .frame(width: metrics.closeControlSize, height: metrics.closeControlSize)
                .contentShape(.rect)
        }
        .menuStyle(.button)
        .font(.caption.weight(.semibold))
        .buttonStyle(
            CrestChromeButtonStyle(
                controlSize: CGSize(width: metrics.closeControlSize, height: metrics.closeControlSize),
                tint: .secondary
            )
        )
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Pause Passwords on This Tab")
        .accessibilityLabel("Pause Passwords on This Tab")
        .accessibilityIdentifier("crest-password-pause-tab")
    }

    private var closeButton: some View {
        Button("Close", systemImage: "xmark", action: dismiss)
            .labelStyle(.iconOnly)
            .font(.caption.weight(.semibold))
            .buttonStyle(
                CrestChromeButtonStyle(
                    controlSize: CGSize(width: metrics.closeControlSize, height: metrics.closeControlSize),
                    tint: .secondary
                )
            )
            .help("Close")
    }
}
