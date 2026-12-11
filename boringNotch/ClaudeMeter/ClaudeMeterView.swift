//
//  ClaudeMeterView.swift
//  Claude Meter tab
//
//  The Claude tab in the open notch. Clawdmeter's menu bar panel, laid out
//  for the notch's wide, short space the way the music player is: Clawd in
//  the artwork spot on the left, then a header line, the session and weekly
//  meters side by side, and an activity line.
//
//  Plain SwiftUI with no Boring Notch types, so an extension can host it later.
//

import SwiftUI

struct ClaudeMeterView: View {
    @ObservedObject private var model = ClaudeMeterModel.shared

    var body: some View {
        HStack(alignment: .center, spacing: 18) {
            ClawdTile(state: model.state)
            content
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { model.start() }
    }

    @ViewBuilder private var content: some View {
        switch model.state {
        case .live(let status):
            ClaudeMeterLive(status: status, now: model.now, model: model)
        case .notRunning(let lastSeen):
            ClaudeMeterMessage(
                title: "Clawdmeter isn't running",
                detail: "Last update \(ClaudeMeterFormat.ago(lastSeen, now: model.now)).",
                button: "Open Clawdmeter",
                action: { model.openClawdmeter() }
            )
        case .notInstalled:
            ClaudeMeterMessage(
                title: "No Claude usage yet",
                detail: "This tab shows what Clawdmeter reads. Install and open Clawdmeter to fill it in.",
                button: "Get Clawdmeter",
                action: { model.openClawdmeter() }
            )
        }
    }
}

// MARK: - Clawd tile (the artwork spot)

private struct ClawdTile: View {
    let state: ClaudeMeterModel.State
    @State private var bounce = false

    private var attention: Bool {
        if case .live(let s) = state { return s.attention }
        return false
    }

    private var live: Bool {
        if case .live = state { return true }
        return false
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(Color.white.opacity(0.06))
            ClawdPixelView(color: live ? ClaudeMeterPalette.claude : ClaudeMeterPalette.dim,
                           sleeping: !live)
                .padding(16)
                .offset(y: bounce ? -3 : 0)
            if attention {
                Image(systemName: "bell.badge.fill")
                    .symbolRenderingMode(.multicolor)
                    .font(.system(size: 14))
                    .padding(7)
            }
        }
        .frame(width: 90, height: 90)
        .onChange(of: attention) { _, on in
            withAnimation(on ? .easeInOut(duration: 0.4).repeatForever() : .default) { bounce = on }
        }
    }
}

// MARK: - Live

private struct ClaudeMeterLive: View {
    let status: ClaudeMeterStatus
    let now: Date
    let model: ClaudeMeterModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            meters
            footer
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
            Text(subtitle)
                .font(.system(size: 11))
                .foregroundStyle(ClaudeMeterPalette.dim)
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer(minLength: 8)
            ClaudeMeterIconButton(symbol: "arrow.clockwise", help: "Refresh usage") { model.refresh() }
                .disabled(status.polling)
                .opacity(status.polling ? 0.4 : 1)
            ClaudeMeterIconButton(symbol: "arrow.up.forward.app", help: "Open Clawdmeter") {
                model.openClawdmeter()
            }
        }
    }

    @ViewBuilder private var meters: some View {
        if status.loggedOut {
            Text("Claude Code is logged out. Run claude in a terminal and sign in.")
                .font(.system(size: 12))
                .foregroundStyle(ClaudeMeterPalette.dim)
        } else if status.spend {
            ClaudeMeterColumn(title: "Spend", percent: status.sessionPct, pace: nil,
                              detail: status.spendResetsAt.map { "Resets in \(ClaudeMeterFormat.countdown(to: $0, now: now))" } ?? " ")
        } else {
            HStack(alignment: .top, spacing: 24) {
                if !status.noSessionLimit {
                    ClaudeMeterColumn(
                        title: "Session",
                        percent: status.windowStarted ? status.sessionPct : 0,
                        pace: status.sessionPace,
                        detail: sessionDetail
                    )
                }
                ClaudeMeterColumn(
                    title: "Weekly",
                    percent: status.weekPct,
                    pace: status.weekPace,
                    detail: weekDetail
                )
            }
        }
    }

    @ViewBuilder private var footer: some View {
        if let problem {
            Label(problem, systemImage: "exclamationmark.triangle.fill")
                .font(.system(size: 11))
                .foregroundStyle(.orange)
                .lineLimit(1)
        } else if status.attention {
            Label("A Claude Code session is waiting for you", systemImage: "bell.fill")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(ClaudeMeterPalette.claude)
        } else if status.hooks {
            HStack(spacing: 6) {
                ClaudeMeterActivityDots(level: status.activity)
                Text(sessionsText)
                    .font(.system(size: 11))
                    .foregroundStyle(ClaudeMeterPalette.dim)
            }
        }
    }

    // MARK: Text

    private var title: String {
        if status.codex { return "Codex" }
        if status.polling { return "Updating…" }
        return "Claude"
    }

    private var subtitle: String {
        let updated = status.readAt.map {
            "updated \(ClaudeMeterFormat.ago(Date(timeIntervalSince1970: TimeInterval($0)), now: now))"
        } ?? "not read yet"
        return [ClaudeMeterFormat.accountName(status.account), updated]
            .compactMap { $0 }
            .joined(separator: " · ")
    }

    private var sessionDetail: String {
        guard status.windowStarted, let reset = status.sessionResetsAt else { return "Not started" }
        return "Resets in \(ClaudeMeterFormat.countdown(to: reset, now: now))"
    }

    private var weekDetail: String {
        var parts: [String] = []
        if let reset = status.weekResetsAt {
            parts.append("Resets in \(ClaudeMeterFormat.countdown(to: reset, now: now))")
        }
        if let fable = status.fablePct, fable > 0 { parts.append("Fable \(fable)%") }
        return parts.isEmpty ? " " : parts.joined(separator: " · ")
    }

    private var sessionsText: String {
        switch status.sessions {
        case 0: return "No active sessions"
        case 1: return "1 active session"
        default: return "\(status.sessions) active sessions"
        }
    }

    private var problem: String? {
        if let until = status.pausedUntil, until > Int64(now.timeIntervalSince1970) {
            return "Rate limited, retrying in \(ClaudeMeterFormat.countdown(to: until, now: now))"
        }
        if let error = status.errors.first { return error.message }
        if status.stale { return "Usage may be out of date" }
        return nil
    }
}

/// One meter as the panel draws it: big % with the label on the right,
/// the bar with its pace marker, then the reset line.
private struct ClaudeMeterColumn: View {
    let title: String
    let percent: Int?
    let pace: ClaudeMeterPace?
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text(percent.map { "\($0)%" } ?? "--%")
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                Spacer()
                Text(title)
                    .font(.system(size: 11))
                    .foregroundStyle(ClaudeMeterPalette.dim)
            }
            ClaudeMeterTrack(percent: percent, pace: pace)
            Text(detail)
                .font(.system(size: 10))
                .foregroundStyle(ClaudeMeterPalette.dim)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .animation(.smooth, value: percent)
    }
}

private struct ClaudeMeterTrack: View {
    let percent: Int?
    let pace: ClaudeMeterPace?
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { geo in
            let fraction = CGFloat(min(max(percent ?? 0, 0), 100)) / 100
            ZStack(alignment: .leading) {
                Capsule().fill(ClaudeMeterPalette.track)
                Capsule()
                    .fill(ClaudeMeterPalette.fill(percent: percent, pace: pace))
                    .frame(width: max(fraction > 0 ? height : 0, geo.size.width * fraction))
                if let pace {
                    RoundedRectangle(cornerRadius: 1)
                        .fill(Color.white.opacity(0.85))
                        .frame(width: 2, height: height + 8)
                        .offset(x: min(max(0, geo.size.width * pace.marker - 1), geo.size.width - 2))
                }
            }
            .frame(height: geo.size.height)
        }
        .frame(height: height + 8)
    }
}

// MARK: - Small parts

private struct ClaudeMeterActivityDots: View {
    let level: Int

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(i < level ? ClaudeMeterPalette.claude : Color.white.opacity(0.15))
                    .frame(width: 5, height: 5)
            }
        }
        .accessibilityLabel("Activity \(level) of 3")
    }
}

private struct ClaudeMeterIconButton: View {
    let symbol: String
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Circle().fill(Color.white.opacity(0.1)))
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }
}

private struct ClaudeMeterMessage: View {
    let title: String
    let detail: String
    let button: String
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
            Text(detail)
                .font(.system(size: 11))
                .foregroundStyle(ClaudeMeterPalette.dim)
                .fixedSize(horizontal: false, vertical: true)
            Button(button, action: action)
                .buttonStyle(.bordered)
                .controlSize(.small)
                .padding(.top, 2)
        }
    }
}

#Preview {
    ClaudeMeterView()
        .frame(width: 620, height: 140)
        .background(.black)
}
