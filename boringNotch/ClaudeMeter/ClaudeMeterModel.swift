//
//  ClaudeMeterModel.swift
//  Claude Meter tab
//
//  Reads Clawdmeter's status file and sends it
//  commands. Clawdmeter does all the usage polling (and its care about rate
//  limits and never starting a 5-hour window); this only reads the result.
//

import AppKit
import Combine
import Foundation

@MainActor
final class ClaudeMeterModel: ObservableObject {
    static let shared = ClaudeMeterModel()

    enum State: Equatable {
        /// No status file yet: Clawdmeter was never run, or the tab can't read it.
        case notInstalled
        /// The file exists but hasn't been rewritten lately: Clawdmeter isn't running.
        case notRunning(lastSeen: Date)
        case live(ClaudeMeterStatus)
    }

    @Published private(set) var state: State = .notInstalled
    /// Ticks with every read so countdowns stay current.
    @Published private(set) var now = Date()

    /// Clawdmeter's `STATUS_ALIVE_SECS`: an older file means its tray process is gone.
    static let aliveSeconds: TimeInterval = 12
    static let pollInterval: TimeInterval = 3

    private var timer: Timer?

    /// `~/.config/clawdmeter`, using the real home folder: inside the app
    /// sandbox `homeDirectoryForCurrentUser` points at the container instead.
    /// Boring Notch's entitlements grant this folder (home-relative-path).
    nonisolated static let stateDir: URL = {
        var home = FileManager.default.homeDirectoryForCurrentUser
        if let pw = getpwuid(getuid()), let dir = pw.pointee.pw_dir {
            home = URL(fileURLWithPath: String(cString: dir), isDirectory: true)
        }
        return home.appendingPathComponent(".config/clawdmeter", isDirectory: true)
    }()

    static var statusFile: URL { stateDir.appendingPathComponent("app-status.json") }
    static var commandsFile: URL { stateDir.appendingPathComponent("app-commands") }

    private init() {}

    // MARK: Polling

    /// Start reading the status file. The closed notch shows the meter at
    /// rest, so this runs for the app's life; one small file read every few
    /// seconds. Safe to call more than once.
    func start() {
        guard timer == nil else { return }
        read()
        let t = Timer(timeInterval: Self.pollInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.read() }
        }
        t.tolerance = 1
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    /// The live status, if Clawdmeter is running.
    var live: ClaudeMeterStatus? {
        if case .live(let status) = state { return status }
        return nil
    }

    func read() {
        now = Date()
        guard let data = try? Data(contentsOf: Self.statusFile),
              let status = try? JSONDecoder().decode(ClaudeMeterStatus.self, from: data)
        else {
            if state != .notInstalled { state = .notInstalled }
            return
        }
        let written = Date(timeIntervalSince1970: TimeInterval(status.updatedAt))
        let next: State = now.timeIntervalSince(written) > Self.aliveSeconds
            ? .notRunning(lastSeen: written)
            : .live(status)
        if next != state { state = next }
    }

    // MARK: Commands (Clawdmeter's `app-commands` file, one per line)

    /// Ask Clawdmeter to poll usage now. It still honours its own backoff.
    func refresh() { send("refresh") }

    /// Open Clawdmeter's window on a page ("overview", "accounts", "hooks", …).
    func openClawdmeter(page: String = "overview") {
        if case .live = state {
            send("open \(page)")
        } else {
            launchClawdmeter()
        }
    }

    private func send(_ line: String) {
        let url = Self.commandsFile
        let bytes = Data((line + "\n").utf8)
        if let handle = try? FileHandle(forWritingTo: url) {
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: bytes)
        } else {
            try? bytes.write(to: url)
        }
        // Pick the result up sooner than the next tick.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.read() }
    }

    private func launchClawdmeter() {
        // Guess: the release .dmg installs "Clawdmeter.app" in /Applications.
        let candidates = [
            URL(fileURLWithPath: "/Applications/Clawdmeter.app"),
            FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications/Clawdmeter.app"),
        ]
        guard let app = candidates.first(where: { FileManager.default.fileExists(atPath: $0.path) }) else {
            if let url = URL(string: "https://github.com/HermannBjorgvin/Clawdmeter/releases/latest") {
                NSWorkspace.shared.open(url)
            }
            return
        }
        NSWorkspace.shared.openApplication(at: app, configuration: NSWorkspace.OpenConfiguration())
    }
}
