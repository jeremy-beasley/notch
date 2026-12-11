//
//  ClawdPixelView.swift
//  Claude Meter tab
//
//  Clawd as whole pixel cells, like the menu bar icon and the panel header.
//  A hand-drawn approximation, not Clawdmeter's generated sprite.
//

import SwiftUI

struct ClawdPixelView: View {
    var color: Color = ClaudeMeterPalette.claude
    /// Eyes closed (a line) while Clawdmeter isn't live.
    var sleeping = false

    // X body, E eye, . empty. 11 × 7 cells.
    private static let rows = [
        "..XXXXXXX..",
        "..XEXXXEX..",
        "XXXXXXXXXXX",
        "XXXXXXXXXXX",
        "..XXXXXXX..",
        "..X.X.X.X..",
        "..X.X.X.X..",
    ]

    var body: some View {
        Canvas { context, size in
            let cols = Self.rows[0].count, rowCount = Self.rows.count
            // Whole points when there's room; at notch size (about 20 pt wide)
            // a whole-point floor would shrink Clawd to half the space.
            let fit = min(size.width / CGFloat(cols), size.height / CGFloat(rowCount))
            let cell = fit >= 3 ? floor(fit) : fit
            guard cell > 0 else { return }
            let originX = (size.width - cell * CGFloat(cols)) / 2
            let originY = (size.height - cell * CGFloat(rowCount)) / 2
            for (r, row) in Self.rows.enumerated() {
                for (c, ch) in row.enumerated() where ch != "." {
                    var rect = CGRect(x: originX + CGFloat(c) * cell, y: originY + CGFloat(r) * cell,
                                      width: cell, height: cell)
                    if ch == "E" {
                        context.fill(Path(rect), with: .color(color))
                        if sleeping {
                            rect = CGRect(x: rect.minX, y: rect.midY, width: cell, height: max(1, cell / 3))
                        }
                        context.fill(Path(rect), with: .color(.black))
                    } else {
                        context.fill(Path(rect), with: .color(color))
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }
}
