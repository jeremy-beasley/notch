//
//  ClaudeMeterCompactView.swift
//  Claude Meter tab
//
//  The closed notch at rest, like the menu bar item: Clawd on the left of
//  the camera, the fuller of session and weekly % on the right. The host
//  draws the black middle and decides when this shows.
//

import SwiftUI

/// Clawd, for the left wing.
struct ClaudeMeterCompactLeading: View {
    @ObservedObject private var model = ClaudeMeterModel.shared

    var body: some View {
        ClawdPixelView(color: model.live == nil ? ClaudeMeterPalette.dim : ClaudeMeterPalette.claude,
                       sleeping: model.live == nil)
            .overlay(alignment: .topTrailing) {
                if model.live?.attention == true {
                    Circle().fill(ClaudeMeterPalette.claude)
                        .frame(width: 6, height: 6)
                        .offset(x: 3, y: -3)
                }
            }
    }
}

/// The headline %, for the right wing.
struct ClaudeMeterCompactTrailing: View {
    @ObservedObject private var model = ClaudeMeterModel.shared

    var body: some View {
        let headline = model.live?.headline
        Text(headline.map { "\($0.percent)%" } ?? "--%")
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(headline.map { ClaudeMeterPalette.fill(percent: $0.percent, pace: $0.pace) }
                             ?? ClaudeMeterPalette.dim)
            .lineLimit(1)
            .fixedSize()
            .contentTransition(.numericText())
            .animation(.smooth, value: headline?.percent)
    }
}
