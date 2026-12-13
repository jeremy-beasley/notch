//
//  ClaudeMeterStatus.swift
//  Claude Meter tab
//
//  The part of Clawdmeter's `app-status.json` this tab reads. Clawdmeter's
//  tray process rewrites that file (tmp + rename) whenever its status
//  changes and at least every few seconds. Field names and meanings follow
//  `StatusSnapshot` in Clawdmeter's `desktop/crates/clawdmeter-app/src/ipc.rs`.
//  It is an internal Clawdmeter format, not a promised API: every field the
//  tab doesn't strictly need is optional so a new Clawdmeter version doesn't
//  break decoding.
//
//  This folder imports nothing from Boring Notch, so it can move into a
//  Boring Notch extension bundle later without changes.
//

import Foundation

struct ClaudeMeterStatus: Decodable, Equatable {
    /// Unix seconds this snapshot was written.
    var updatedAt: Int64
    /// Account the numbers belong to (a Claude config dir).
    var account: String?
    /// Session (5-hour) % used. For a spend-capped account, the spend %.
    var sessionPct: Int?
    /// Weekly % used.
    var weekPct: Int?
    /// Fable's own weekly % (nil when unknown or the account has none).
    var fablePct: Int?
    /// The 5-hour window is running.
    var windowStarted: Bool
    /// The account has no 5-hour limit (verified Ultra).
    var noSessionLimit: Bool
    /// Spend-capped account: `sessionPct` is spend % and there are no windows.
    var spend: Bool
    /// A Codex account (Clawdmeter trial).
    var codex: Bool
    /// Unix seconds the numbers were read.
    var readAt: Int64?
    /// Unix seconds each window resets.
    var sessionResetsAt: Int64?
    var weekResetsAt: Int64?
    var spendResetsAt: Int64?
    /// The shown account missed three polls.
    var stale: Bool
    /// Every account is logged out of Claude Code.
    var loggedOut: Bool
    /// A Claude Code session is waiting for an answer.
    var attention: Bool
    /// Hook activity, 0-3.
    var activity: Int
    /// Claude Code sessions active in the last 5 minutes.
    var sessions: Int
    /// Hook events have been seen (activity numbers mean something).
    var hooks: Bool
    /// The shown account is being polled right now.
    var polling: Bool
    /// The usage endpoint blocked the account until then (a 429).
    var pausedUntil: Int64?
    /// Per-account problems.
    var errors: [AccountError]
    /// The other accounts and tools (ChatGPT, Antigravity, Grok, more Claude
    /// accounts), listed under the shown one. Only Jeremy's `jeremy/custom`
    /// Clawdmeter build writes these; upstream leaves them out.
    var others: [OtherAccount]

    struct OtherAccount: Decodable, Equatable, Identifiable {
        var id: String { name }
        /// "ChatGPT", "Antigravity", "Antigravity+", "Grok", "Claude · .claude-work".
        var name: String
        /// A Codex account: Clawdmeter draws its bars neutral.
        var codex: Bool
        var sessionPct: Int?
        var weekPct: Int?
        /// A spend-capped account's spend % (no session or week).
        var spendPct: Int?
        var sessionResetsAt: Int64?
        var weekResetsAt: Int64?
        var readAt: Int64?
        /// "claude", "openai", "antigravity", "xai", or empty.
        var logo: String

        enum CodingKeys: String, CodingKey {
            case name, codex, logo
            case sessionPct = "session_pct"
            case weekPct = "week_pct"
            case spendPct = "spend_pct"
            case sessionResetsAt = "session_resets_at"
            case weekResetsAt = "week_resets_at"
            case readAt = "read_at"
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Other"
            codex = try c.decodeIfPresent(Bool.self, forKey: .codex) ?? false
            sessionPct = try c.decodeIfPresent(Int.self, forKey: .sessionPct)
            weekPct = try c.decodeIfPresent(Int.self, forKey: .weekPct)
            spendPct = try c.decodeIfPresent(Int.self, forKey: .spendPct)
            sessionResetsAt = try c.decodeIfPresent(Int64.self, forKey: .sessionResetsAt)
            weekResetsAt = try c.decodeIfPresent(Int64.self, forKey: .weekResetsAt)
            readAt = try c.decodeIfPresent(Int64.self, forKey: .readAt)
            logo = try c.decodeIfPresent(String.self, forKey: .logo) ?? ""
        }
    }

    struct AccountError: Decodable, Equatable {
        var dir: String
        var message: String
        var retrying: Bool

        enum CodingKeys: String, CodingKey { case dir, message, retrying }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            dir = try c.decodeIfPresent(String.self, forKey: .dir) ?? ""
            message = try c.decodeIfPresent(String.self, forKey: .message) ?? ""
            retrying = try c.decodeIfPresent(Bool.self, forKey: .retrying) ?? false
        }
    }

    enum CodingKeys: String, CodingKey {
        case updatedAt = "updated_at"
        case account
        case sessionPct = "session_pct"
        case weekPct = "week_pct"
        case fablePct = "fable_pct"
        case windowStarted = "window_started"
        case noSessionLimit = "no_session_limit"
        case spend, codex
        case readAt = "read_at"
        case sessionResetsAt = "session_resets_at"
        case weekResetsAt = "week_resets_at"
        case spendResetsAt = "spend_resets_at"
        case stale
        case loggedOut = "logged_out"
        case attention, activity, sessions, hooks, polling
        case pausedUntil = "paused_until"
        case errors, others
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        updatedAt = try c.decode(Int64.self, forKey: .updatedAt)
        account = try c.decodeIfPresent(String.self, forKey: .account)
        sessionPct = try c.decodeIfPresent(Int.self, forKey: .sessionPct)
        weekPct = try c.decodeIfPresent(Int.self, forKey: .weekPct)
        fablePct = try c.decodeIfPresent(Int.self, forKey: .fablePct)
        windowStarted = try c.decodeIfPresent(Bool.self, forKey: .windowStarted) ?? false
        noSessionLimit = try c.decodeIfPresent(Bool.self, forKey: .noSessionLimit) ?? false
        spend = try c.decodeIfPresent(Bool.self, forKey: .spend) ?? false
        codex = try c.decodeIfPresent(Bool.self, forKey: .codex) ?? false
        readAt = try c.decodeIfPresent(Int64.self, forKey: .readAt)
        sessionResetsAt = try c.decodeIfPresent(Int64.self, forKey: .sessionResetsAt)
        weekResetsAt = try c.decodeIfPresent(Int64.self, forKey: .weekResetsAt)
        spendResetsAt = try c.decodeIfPresent(Int64.self, forKey: .spendResetsAt)
        stale = try c.decodeIfPresent(Bool.self, forKey: .stale) ?? false
        loggedOut = try c.decodeIfPresent(Bool.self, forKey: .loggedOut) ?? false
        attention = try c.decodeIfPresent(Bool.self, forKey: .attention) ?? false
        activity = try c.decodeIfPresent(Int.self, forKey: .activity) ?? 0
        sessions = try c.decodeIfPresent(Int.self, forKey: .sessions) ?? 0
        hooks = try c.decodeIfPresent(Bool.self, forKey: .hooks) ?? false
        polling = try c.decodeIfPresent(Bool.self, forKey: .polling) ?? false
        pausedUntil = try c.decodeIfPresent(Int64.self, forKey: .pausedUntil)
        errors = try c.decodeIfPresent([AccountError].self, forKey: .errors) ?? []
        others = try c.decodeIfPresent([OtherAccount].self, forKey: .others) ?? []
    }
}
