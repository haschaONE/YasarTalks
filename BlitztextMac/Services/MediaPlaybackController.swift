import AppKit

/// Pausiert laufende Musik (Apple Music, Spotify) waehrend einer Diktat-Aufnahme
/// und setzt sie danach fort. Nutzt AppleScript, da MediaRemote ab macOS 15.4+
/// fuer Drittanbieter gesperrt ist. Steuert nur Apps, die gerade laufen UND
/// abspielen, und setzt nur genau die fort, die wir selbst pausiert haben.
///
/// Beim ersten Mal fragt macOS nach Automations-Erlaubnis. Wird sie verweigert,
/// schlagen die Skripte fehl und alles wird stillschweigend zum No-Op.
final class MediaPlaybackController {
    private static let controllableApps = ["Music", "Spotify"]

    /// Nur auf dem Main-Thread anfassen.
    private var pausedApps: [String] = []

    func pauseIfPlaying() {
        var lines = "set pausedApps to {}\n"
        for app in Self.controllableApps {
            lines += """
            if application "\(app)" is running then
                tell application "\(app)"
                    if player state is playing then
                        pause
                        set end of pausedApps to "\(app)"
                    end if
                end tell
            end if

            """
        }
        lines += "set AppleScript's text item delimiters to \",\"\nreturn pausedApps as text"

        runScript(lines) { [weak self] result in
            self?.pausedApps = result
                .split(separator: ",")
                .map(String.init)
                .filter { !$0.isEmpty }
        }
    }

    func resumeIfPaused() {
        guard !pausedApps.isEmpty else { return }
        let apps = pausedApps
        pausedApps = []

        var lines = ""
        for app in apps {
            lines += "if application \"\(app)\" is running then tell application \"\(app)\" to play\n"
        }
        runScript(lines) { _ in }
    }

    /// Fuehrt AppleScript abseits des Main-Threads aus (kann blockieren) und
    /// liefert das Ergebnis zurueck auf den Main-Thread.
    private func runScript(_ source: String, completion: @escaping (String) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            var error: NSDictionary?
            let value = NSAppleScript(source: source)?
                .executeAndReturnError(&error)
                .stringValue ?? ""
            DispatchQueue.main.async {
                completion(value)
            }
        }
    }
}
