import AppKit
import Foundation

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var collectedPaths: [String] = []
    private var seenPaths = Set<String>()
    private var hasLaunched = false

    func applicationWillFinishLaunching(_ notification: Notification) {
        let initialDir = FileManager.default.currentDirectoryPath
        for arg in CommandLine.arguments.dropFirst() {
            if arg.hasPrefix("-psn_") || arg == "--" {
                continue
            }
            if let url = URL(string: arg), let scheme = url.scheme, !scheme.isEmpty {
                if url.isFileURL {
                    addPath(url.path)
                } else {
                    addPath(arg)
                }
            } else if arg.hasPrefix("/") {
                addPath(arg)
            } else {
                let resolved = URL(fileURLWithPath: arg, relativeTo: URL(fileURLWithPath: initialDir, isDirectory: true)).standardizedFileURL.path
                addPath(resolved)
            }
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            if url.isFileURL {
                addPath(url.path)
            } else {
                addPath(url.absoluteString)
            }
        }
    }

    func application(_ sender: NSApplication, openFiles filenames: [String]) {
        for filename in filenames {
            addPath(filename)
        }
        sender.reply(toOpenOrPrint: .success)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Wait 150ms so Finder's initial open event arrives before spawning mpv.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            self?.spawnMpvAndTerminate()
        }
    }

    private func addPath(_ path: String) {
        let trimmed = path.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if seenPaths.insert(trimmed).inserted {
            collectedPaths.append(trimmed)
        }
    }

    private func spawnMpvAndTerminate() {
        guard !hasLaunched else { return }
        hasLaunched = true

        let fileManager = FileManager.default
        let bundleURL = Bundle.main.bundleURL
        let mpvURL = bundleURL
            .appendingPathComponent("Contents/MacOS/mpv")
        let configDirURL = bundleURL
            .appendingPathComponent("Contents/Resources/config")

        let homeURL = fileManager.homeDirectoryForCurrentUser
        let watchLaterURL = homeURL
            .appendingPathComponent(".local/state/master-player/watch_later", isDirectory: true)
        let userOverrideURL = homeURL
            .appendingPathComponent(".config/master-player/mpv.conf")

        try? fileManager.createDirectory(at: watchLaterURL, withIntermediateDirectories: true)

        var arguments: [String] = [
            "--player-operation-mode=pseudo-gui",
            "--config-dir=\(configDirURL.path)",
            "--watch-later-directory=\(watchLaterURL.path)",
        ]

        if fileManager.fileExists(atPath: userOverrideURL.path) {
            arguments.append("--include=\(userOverrideURL.path)")
        }

        if collectedPaths.isEmpty {
            arguments.append("--idle=yes")
            arguments.append("--force-window=yes")
        } else {
            arguments.append("--")
            arguments.append(contentsOf: collectedPaths)
        }

        let process = Process()
        process.executableURL = mpvURL
        process.arguments = arguments
        process.currentDirectoryURL = homeURL
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice

        do {
            try process.run()
        } catch {
            let alert = NSAlert()
            alert.messageText = "Unable to Launch Master Player"
            alert.informativeText = error.localizedDescription
            alert.alertStyle = .critical
            alert.runModal()
        }

        NSApp.terminate(nil)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
