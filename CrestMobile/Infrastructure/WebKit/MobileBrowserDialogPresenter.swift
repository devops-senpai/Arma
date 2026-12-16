import Dispatch
import Observation
import UIKit
import UniformTypeIdentifiers
import WebKit

@MainActor
enum MobileBrowserDialogPresenter {
    // Each dialog appears in `window`, the one showing the page that asks,
    // so a page in one iPad window never presents over another; nil, as for a
    // page no window shows, presents over the key window. A `dismissal`
    // closes the alert once its question no longer waits.

    static func presentAlert(
        message: String,
        request: URLRequest,
        in window: UIWindow?,
        display: PromptDisplay? = nil,
        dismissal: BrowserPromptDismissal? = nil,
        completion: @escaping @MainActor @Sendable () -> Void
    ) {
        let alert = UIAlertController(
            title: display?.title ?? PromptLabel.scriptSource.formatted(sourceLabel(for: request)),
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(
            UIAlertAction(
                title: display?.actions.first(where: \.isDefault)?.title ?? String(localized: PromptLabel.okay.text),
                style: .default
            ) { _ in completion() })
        present(alert, in: window, dismissal: dismissal, fallback: completion)
    }

    static func presentConfirmation(
        message: String,
        request: URLRequest,
        in window: UIWindow?,
        display: PromptDisplay? = nil,
        dismissal: BrowserPromptDismissal? = nil,
        completion: @escaping @MainActor @Sendable (Bool) -> Void
    ) {
        let alert = UIAlertController(
            title: display?.title ?? PromptLabel.scriptSource.formatted(sourceLabel(for: request)),
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(
            UIAlertAction(
                title: display?.actions.first(where: \.answersEscape)?.title
                    ?? String(localized: PromptLabel.cancel.text), style: .cancel
            ) { _ in completion(false) })
        alert.addAction(
            UIAlertAction(
                title: display?.actions.first(where: \.isDefault)?.title ?? String(localized: PromptLabel.okay.text),
                style: .default
            ) { _ in completion(true) })
        present(alert, in: window, dismissal: dismissal) { completion(false) }
    }

    static func presentPrompt(
        message: String,
        defaultText: String?,
        request: URLRequest,
        in window: UIWindow?,
        display: PromptDisplay? = nil,
        dismissal: BrowserPromptDismissal? = nil,
        completion: @escaping @MainActor @Sendable (String?) -> Void
    ) {
        let alert = UIAlertController(
            title: display?.title ?? PromptLabel.scriptSource.formatted(sourceLabel(for: request)),
            message: message,
            preferredStyle: .alert
        )
        alert.addTextField { $0.text = defaultText }
        alert.addAction(
            UIAlertAction(
                title: display?.actions.first(where: \.answersEscape)?.title
                    ?? String(localized: PromptLabel.cancel.text), style: .cancel
            ) { _ in completion(nil) })
        alert.addAction(
            UIAlertAction(
                title: display?.actions.first(where: \.isDefault)?.title ?? String(localized: PromptLabel.okay.text),
                style: .default
            ) { [weak alert] _ in
                completion(alert?.textFields?.first?.text)
            })
        present(alert, in: window, dismissal: dismissal) { completion(nil) }
    }

    /// Keeps the originating web request alive while the person repairs the
    /// app-level permission in Settings, then lets the coordinator recheck it.
    static func recoverGeolocationSystemAuthorization(in window: UIWindow?) async {
        guard
            let settingsURL = URL(
                string: UIApplication.openSettingsURLString
            )
        else { return }
        let shouldOpen = await withCheckedContinuation { continuation in
            let alert = UIAlertController(
                title: String(localized: "Location Access Is Off for Crest"),
                message: String(
                    localized:
                        "iOS is blocking Crest from receiving a location, even when this site is allowed. Turn on Location for Crest in Settings. This request will continue when you return."
                ),
                preferredStyle: .alert
            )
            alert.addAction(
                UIAlertAction(title: String(localized: "Not Now"), style: .cancel) { _ in
                    continuation.resume(returning: false)
                })
            alert.addAction(
                UIAlertAction(title: String(localized: "Open Settings"), style: .default) { _ in
                    continuation.resume(returning: true)
                })
            present(alert, in: window) {
                continuation.resume(returning: false)
            }
        }
        // Registered before Settings opens, so a resignation during the open
        // waits in the sequence until it is read.
        let resignations = NotificationCenter.default.notifications(
            named: UIApplication.willResignActiveNotification)
        guard shouldOpen,
            await UIApplication.shared.open(settingsURL),
            await resignsActive(resignations, within: .seconds(60))
        else { return }
        // Registered once Crest has resigned and checked against its state
        // now, so a return that already happened is not waited for again.
        let activations = NotificationCenter.default.notifications(
            named: UIApplication.didBecomeActiveNotification)
        guard UIApplication.shared.applicationState != .active else { return }
        for await _ in activations { break }
    }

    /// Whether Crest resigns active within `timeout`, as it does when
    /// Settings opens over it. On iPad, Settings can open beside Crest with
    /// Crest staying active, so the wait ends after `timeout` and the request
    /// goes on from whatever the person had set by then instead of hanging.
    private static func resignsActive(
        _ resignations: NotificationCenter.Notifications,
        within timeout: Duration
    ) async -> Bool {
        if UIApplication.shared.applicationState != .active { return true }
        return await withTaskGroup(of: Bool.self) { group in
            group.addTask {
                for await _ in resignations { return true }
                return false
            }
            group.addTask {
                try? await Task.sleep(for: timeout)
                return false
            }
            let resigned = await group.next() ?? false
            group.cancelAll()
            return resigned
        }
    }

    /// Asks before Crest leaves the browser for another application. Cancelling
    /// is not offered as a saved block, so declining refuses this one hand-off
    /// rather than silently muting the site for good.
    static func presentExternalApplicationPermission(
        origin: SiteOrigin,
        destinationURL: URL,
        spaceName: String,
        in window: UIWindow?
    ) async -> BrowserExternalSchemePromptResponse {
        let scheme = destinationURL.scheme?.lowercased() ?? "link"
        return await withCheckedContinuation { continuation in
            let alert = UIAlertController(
                title: String(localized: "Open this “\(scheme)” link in another app?"),
                message: String(
                    localized:
                        "\(origin.host) wants to leave Crest and open \(externalDestinationLabel(for: destinationURL)). The choice belongs only to the \(spaceName) Space."
                ),
                preferredStyle: .alert
            )
            alert.addAction(
                UIAlertAction(title: String(localized: "Cancel"), style: .cancel) { _ in
                    continuation.resume(returning: .cancel)
                })
            alert.addAction(
                UIAlertAction(title: String(localized: "Open"), style: .default) { _ in
                    continuation.resume(returning: .open)
                })
            alert.addAction(
                UIAlertAction(title: String(localized: "Always Allow"), style: .default) { _ in
                    continuation.resume(returning: .openAndRemember)
                })
            present(alert, in: window) {
                continuation.resume(returning: .cancel)
            }
        }
    }

    /// Shows enough of an external URL to judge it without pasting a whole
    /// tracker-laden query string into an alert.
    static func externalDestinationLabel(for url: URL) -> String {
        let scheme = url.scheme?.lowercased() ?? ""
        if let host = url.host(), !host.isEmpty {
            return "\(scheme)://\(host)"
        }
        let remainder = url.absoluteString.dropFirst(scheme.count + 1)
        let trimmed = remainder.prefix(while: { $0 != "?" })
        return trimmed.isEmpty ? url.absoluteString : "\(scheme):\(trimmed)"
    }

    static func presentHTTPAuthentication(
        prompt: BrowserHTTPAuthenticationPrompt,
        spaceName: String,
        in window: UIWindow?,
        dismissal: BrowserPromptDismissal? = nil
    ) async -> BrowserHTTPAuthenticationPromptResponse? {
        let descriptor = prompt.descriptor
        var paragraphs: [String] = []
        if let realm = descriptor.realm, !realm.isEmpty {
            paragraphs.append(PromptLabel.realm.formatted(realm))
        }
        if prompt.allowsSaving {
            paragraphs.append(
                String(
                    localized:
                        "This sign-in belongs only to the \(spaceName) Space. Crest saves it only after the site accepts it."
                ))
        } else {
            paragraphs.append(
                String(
                    localized:
                        "This sign-in belongs only to the \(spaceName) Space and cannot be saved because the connection is not protected by HTTPS."
                ))
        }
        if descriptor.previousFailureCount > 0 {
            paragraphs.append(String(localized: PromptLabel.credentialsRejected.text))
        }
        if !descriptor.isSecureTransport {
            paragraphs.append(String(localized: PromptLabel.insecureSignIn.text))
        }

        let alert = UIAlertController(
            title: PromptLabel.signInSource.formatted(descriptor.source),
            message: paragraphs.joined(separator: "\n\n"),
            preferredStyle: .alert
        )
        alert.addTextField { field in
            field.placeholder = String(localized: PromptLabel.username.text)
            field.text = prompt.suggestedUsername
            field.textContentType = .username
            field.autocapitalizationType = .none
            field.autocorrectionType = .no
        }
        alert.addTextField { field in
            field.placeholder = String(localized: PromptLabel.password.text)
            field.isSecureTextEntry = true
            field.textContentType = .password
        }
        return await withCheckedContinuation { continuation in
            // An action or the question's dismissal answers, whichever comes first.
            let answer = AlertAnswer(continuation)
            alert.addAction(
                UIAlertAction(title: String(localized: PromptLabel.cancel.text), style: .cancel) { _ in
                    answer.resume(nil)
                })
            alert.addAction(
                UIAlertAction(title: String(localized: "Sign In Once"), style: .default) { [weak alert] _ in
                    answer.resume(
                        authenticationResponse(
                            from: alert,
                            shouldSave: false
                        ))
                })
            if prompt.allowsSaving {
                alert.addAction(
                    UIAlertAction(title: String(localized: "Sign In & Save"), style: .default) { [weak alert] _ in
                        answer.resume(
                            authenticationResponse(
                                from: alert,
                                shouldSave: true
                            ))
                    })
            }
            dismissal?.attach { answer.resume(nil) }
            present(alert, in: window, dismissal: dismissal) { answer.resume(nil) }
        }
    }

    private static func authenticationResponse(
        from alert: UIAlertController?,
        shouldSave: Bool
    ) -> BrowserHTTPAuthenticationPromptResponse {
        let fields = alert?.textFields ?? []
        return BrowserHTTPAuthenticationPromptResponse(
            username: fields.first?.text ?? "",
            password: fields.dropFirst().first?.text ?? "",
            shouldSave: shouldSave
        )
    }

    /// Hands the finished download at `url` to `destination`, or says the
    /// file is gone when it is no longer there.
    static func openDownloadedFile(
        at url: URL, in destination: BrowserUtilityDownloadDestination, window: UIWindow? = nil
    ) {
        guard FileManager.default.fileExists(atPath: url.path) else {
            BrowserNoticeCenter.shared.post(
                .failure(String(localized: "Crest can’t find this file. It may have been moved or deleted.")))
            return
        }
        destination.send(url, to: MobileBrowserFilePresenter(temporaryDirectoryURL: nil, window: window))
    }

    static func exportDocument(
        _ data: Data,
        filename: String,
        to destination: MobileBrowserFileExportDestination,
        in window: UIWindow?
    ) async throws {
        let directoryURL = try await Task.detached(priority: .userInitiated) {
            let directoryURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("CrestPageExports", isDirectory: true)
                .appendingPathComponent(UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(
                at: directoryURL,
                withIntermediateDirectories: true
            )
            try data.write(
                to: directoryURL.appendingPathComponent(filename),
                options: .atomic
            )
            return directoryURL
        }.value
        let fileURL = directoryURL.appendingPathComponent(filename)
        presentFile(
            at: fileURL,
            temporaryDirectoryURL: directoryURL,
            to: destination,
            in: window
        )
    }

    static func presentError(title: String, message: String, in window: UIWindow?) {
        let alert = UIAlertController(
            title: title,
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: "OK"), style: .default))
        present(alert, in: window, fallback: {})
    }

    private static func present(
        _ alert: UIAlertController,
        in window: UIWindow?,
        dismissal: BrowserPromptDismissal? = nil,
        fallback: @escaping @MainActor @Sendable () -> Void
    ) {
        guard let presenter = topViewController(in: window) else {
            fallback()
            return
        }
        dismissal?.attach { [weak alert] in
            alert?.presentingViewController?.dismiss(animated: true)
        }
        presenter.present(alert, animated: true)
    }

    /// Presents `viewController` over the top view controller of `window`,
    /// or of the key window when it is nil, or calls `fallback` when there
    /// is none to present it over.
    static func present(
        _ viewController: UIViewController,
        in window: UIWindow? = nil,
        fallback: @escaping @MainActor @Sendable () -> Void
    ) {
        present(viewController, in: window, from: nil, fallback: fallback)
    }

    /// Presents `viewController` over the top view controller of `window`,
    /// or of the key window when it is nil, or calls `fallback` when there
    /// is none to present it over. Where it shows as a popover, it points at
    /// `source`, a frame in the window, or floats at the bottom of the window
    /// without one.
    static func present(
        _ viewController: UIViewController,
        in window: UIWindow?,
        from source: CGRect?,
        fallback: @escaping @MainActor @Sendable () -> Void
    ) {
        guard let presenter = topViewController(in: window) else {
            fallback()
            return
        }
        if let popover = viewController.popoverPresentationController {
            popover.sourceView = presenter.view
            if let source {
                popover.sourceRect = presenter.view.convert(source, from: nil)
                popover.permittedArrowDirections = .any
            } else {
                popover.sourceRect = CGRect(
                    x: presenter.view.bounds.midX,
                    y: presenter.view.bounds.maxY,
                    width: 1,
                    height: 1
                )
                popover.permittedArrowDirections = []
            }
        }
        presenter.present(viewController, animated: true)
    }

    private static func presentFile(
        at fileURL: URL,
        temporaryDirectoryURL: URL?,
        to destination: MobileBrowserFileExportDestination,
        in window: UIWindow?
    ) {
        destination.download.send(
            fileURL,
            to: MobileBrowserFilePresenter(temporaryDirectoryURL: temporaryDirectoryURL, window: window))
    }

    /// The page's server as a dialog names it, which the core formats: its
    /// host, with the port only when it is not the scheme's default.
    private static func sourceLabel(for request: URLRequest) -> String {
        guard let url = request.url, let host = url.host(), !host.isEmpty else {
            return ProductIdentity.name
        }
        guard let port = url.port else { return host }
        return AuthenticationSource.label(
            host: host, port: port, scheme: url.scheme, emptyHostLabel: ProductIdentity.name)
    }

    /// The top of `window`'s presentation stack, or of the key window's when
    /// `window` is nil. Every scene has a key window, so the key-window scan
    /// may land in another iPad window; `window` is what keeps a page's
    /// dialog in the window that shows the page.
    private static func topViewController(in window: UIWindow?) -> UIViewController? {
        let root = (window ?? keyWindow())?.rootViewController
        var current = root
        while let presented = current?.presentedViewController {
            current = presented
        }
        return current
    }

    private static func keyWindow() -> UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { scene in scene.windows }
            .first { window in window.isKeyWindow }
    }
}

/// Resumes an alert's continuation once, with whichever answer comes first:
/// one of its actions, or its question's dismissal.
@MainActor
private final class AlertAnswer<Value: Sendable> {
    private var continuation: CheckedContinuation<Value, Never>?

    init(_ continuation: CheckedContinuation<Value, Never>) {
        self.continuation = continuation
    }

    func resume(_ value: Value) {
        continuation?.resume(returning: value)
        continuation = nil
    }
}
