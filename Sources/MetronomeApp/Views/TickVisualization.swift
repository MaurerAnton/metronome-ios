// SPDX-License-Identifier: GPL-3.0-only
//
// TickVisualization.swift
// Metronome
//
// Port of upstream com.bobek.metronome.ui.metronome.TickVisualization.kt.

import SwiftUI
import UIKit
import Combine
import MetronomeCore

struct TickVisualizationView: View {
    @ObservedObject var viewModel: MetronomeViewModel
    let beatsValue: Int
    let colorScheme: AppColorScheme
    var animationDuration: Double = 0.2

    @State private var blinking = false
    @State private var isPressed = false

    private var isGap: Bool {
        viewModel.gaps.contains(beatsValue)
    }

    private var isVisible: Bool {
        beatsValue <= viewModel.beats.value
    }

    private var backgroundColor: Color {
        switch (blinking, isGap) {
        case (true, true):
            return colorScheme.onSurfaceVariant
        case (true, false):
            return colorScheme.onTertiaryContainer
        case (false, true):
            return colorScheme.surfaceVariant
        case (false, false):
            return colorScheme.tertiaryContainer
        }
    }

    private var cornerFraction: CGFloat {
        (isPressed ? 25.0 : 50.0) / 100.0
    }

    var body: some View {
        Group {
            if isVisible {
                GeometryReader { geometry in
                    let side = min(geometry.size.width, geometry.size.height)
                    let rect = CGRect(x: 0, y: 0, width: side, height: side)
                    let shape = RoundedRectangle(cornerRadius: side * cornerFraction, style: .continuous)

                    ZStack {
                        if isGap {
                            let strokeWidth = side * 0.1
                            shape
                                .strokeBorder(backgroundColor, lineWidth: strokeWidth)
                                .padding(strokeWidth / 2)
                        } else {
                            shape.fill(backgroundColor)
                        }
                    }
                    .frame(width: side, height: side)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    .contentShape(Circle())
                    .scaleEffect(isPressed ? 0.92 : 1.0)
                    .animation(.easeOut(duration: 0.12), value: isPressed)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Tick visualization")
                    .accessibilityIdentifier("tick_visualization_\(beatsValue)")
                    .onTapGesture {
                        let generator = UIImpactFeedbackGenerator(style: .medium)
                        generator.impactOccurred()
                        viewModel.setGaps(viewModel.gaps.toggle(beatsValue))
                    }
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { _ in
                                if !isPressed { isPressed = true }
                            }
                            .onEnded { _ in
                                isPressed = false
                            }
                    )
                }
                .aspectRatio(1, contentMode: .fit)
            }
        }
        .onAppear {
            isPressed = false
        }
        .onReceive(viewModel.tickPublisher) { tick in
            guard tick.beat == beatsValue && tick.type != .sub else { return }
            blinking = true
            DispatchQueue.main.asyncAfter(deadline: .now() + animationDuration) {
                blinking = false
            }
        }
        .animation(.easeOut(duration: blinking ? 0.0 : animationDuration), value: blinking)
    }
}
