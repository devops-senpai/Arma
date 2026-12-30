import Foundation

// What the helper and the Crest it ships inside say over the commands
// socket, one JSON object per line: the commands a person runs from their own
// terminal with `arma <section> <action>`. The socket is open whenever Crest
// runs and admits only this Crest's own helper running as the same user; it
// never carries an agent's work, which goes over the agent socket and its
// consent.

// MARK: - Types

/// What the helper asks Crest to do for the person at the terminal.
enum CommandLinkRequest: Codable, Sendable {
    /// Run `command` from `arma <section> <action>`.
    case terminal(version: Int, command: TerminalCommand)
}

/// What Crest answers.
enum CommandLinkResponse: Codable, Sendable {
    /// What the command answered.
    case output(TerminalOutput)
    /// Crest did not run the command, for the reason `message` gives.
    case refused(message: String)
}

extension CommandLinkRequest {
    /// The link's revision; a helper and a Crest of different revisions never
    /// talk.
    static let version = 2
    /// The longest line either side sends over this socket: a theme file
    /// travels whole in both directions, and one edited in Settings carries
    /// its picture as a PNG of the whole screen, tens of megabytes once
    /// written as text.
    static let maximumBytes = 64 << 20
}
