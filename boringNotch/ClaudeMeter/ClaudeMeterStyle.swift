//
//  ClaudeMeterStyle.swift
//  Claude Meter tab
//
//  Colours, the pace maths and text formatting, matching Clawdmeter's
//  macOS panel (desktop/crates/clawdmeter-app/src/tray/pace.rs and
//  src/ui/theme.rs) so the notch reads the same as the menu bar.
//

import SwiftUI

enum ClaudeMeterPalette {
    /// Clawd's terracotta (`--accent`).
    static let claude = Color(red: 0xD9 / 255, green: 0x77 / 255, blue: 0x57 / 255)
    /// On pace (`--ok`).
    static let ok = Color(red: 0x78 / 255, green: 0x8C / 255, blue: 0x5D / 255)
    /// At the limit.
    static let bad = Color(red: 0xC0 / 255, green: 0x39 / 255, blue: 0x2B / 255)
    static let track = Color.white.opacity(0.12)
    static let dim = Color(white: 0.55)

    /// The bar colour: by pace when the reset time is known (as the panel
    /// does with its pace marker on), else by Clawdmeter's thresholds.
    static func fill(percent: Int?, pace: ClaudeMeterPace?) -> Color {
        if let pace {
            switch pace.level {
            case .on: return ok
            case .ahead: return claude
            case .limit: return bad
            }
        }
        switch percent ?? 0 {
        case ..<50: return ok
        case 50..<80: return claude
        default: return bad
        }
    }
}

/// Where usage would sit if spread evenly over the window, and how the
/// reading compares (Clawdmeter's `tray::pace::pace`).
struct ClaudeMeterPace: Equatable {
    enum Level { case on, ahead, limit }

    static let sessionWindow: Int64 = 5 * 3600
    static let weekWindow: Int64 = 7 * 24 * 3600
    /// Within a point of the marker still counts as on pace.
    private static let grace = 1.0

    /// The marker's position, 0...1.
    let marker: Double
    let level: Level

    init?(used: Int?, resetsAt: Int64?, window: Int64, now: Date) {
        guard let used, let resetsAt else { return nil }
        let left = min(max(resetsAt - Int64(now.timeIntervalSince1970), 0), window)
        let elapsed = 100 * Double(window - left) / Double(window)
        marker = elapsed / 100
        let u = Double(used)
        level = u >= 100 ? .limit : (u > elapsed + Self.grace ? .ahead : .on)
    }
}

enum ClaudeMeterFormat {
    /// "4h 36m", "14m", "2d 17h".
    static func countdown(to unix: Int64, now: Date) -> String {
        let secs = max(0, Int(TimeInterval(unix) - now.timeIntervalSince1970))
        let days = secs / 86_400, hours = (secs % 86_400) / 3_600, mins = (secs % 3_600) / 60
        if days > 0 { return "\(days)d \(hours)h" }
        if hours > 0 { return "\(hours)h \(mins)m" }
        return "\(max(mins, secs > 0 ? 1 : 0))m"
    }

    /// "just now", "40 sec ago", "14 min ago".
    static func ago(_ date: Date, now: Date) -> String {
        let secs = Int(now.timeIntervalSince(date))
        if secs < 5 { return "just now" }
        if secs < 60 { return "\(secs) sec ago" }
        if secs < 3_600 { return "\(secs / 60) min ago" }
        return date.formatted(.relative(presentation: .numeric))
    }

    /// The account is a Claude config dir; show it the way the panel does,
    /// with the home folder as `~` ("~/.claude").
    static func accountName(_ account: String?) -> String? {
        guard let account, !account.isEmpty else { return nil }
        let home = ClaudeMeterModel.stateDir
            .deletingLastPathComponent().deletingLastPathComponent().path
        if account.hasPrefix(home) { return "~" + String(account.dropFirst(home.count)) }
        return account
    }
}

extension ClaudeMeterStatus {
    var sessionPace: ClaudeMeterPace? {
        guard windowStarted else { return nil }
        return ClaudeMeterPace(used: sessionPct, resetsAt: sessionResetsAt,
                               window: ClaudeMeterPace.sessionWindow, now: Date())
    }

    var weekPace: ClaudeMeterPace? {
        ClaudeMeterPace(used: weekPct, resetsAt: weekResetsAt,
                        window: ClaudeMeterPace.weekWindow, now: Date())
    }

    /// The one number for the closed notch. Guess: the fuller of session and
    /// weekly, since that's the limit you'd hit first (the menu bar showed
    /// weekly 26% while the session was at 1%).
    var headline: (percent: Int, pace: ClaudeMeterPace?)? {
        if spend { return sessionPct.map { ($0, nil) } }
        let session = (noSessionLimit || !windowStarted) ? nil : sessionPct
        switch (session, weekPct) {
        case let (s?, w?): return s >= w ? (s, sessionPace) : (w, weekPace)
        case let (s?, nil): return (s, sessionPace)
        case let (nil, w?): return (w, weekPace)
        default: return nil
        }
    }
}
