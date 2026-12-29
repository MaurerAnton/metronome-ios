// SPDX-License-Identifier: GPL-3.0-only
//
// MetronomeContent.swift
// Metronome
//
// Port of upstream com.bobek.metronome.ui.metronome.MetronomeContent.kt and MetronomeScreen.kt.

import SwiftUI
import UIKit
import MetronomeCore

enum TestConstants {
    static let content = "content"
    static let beatsSlider = "beats_slider"
    static let beatsEdit = "beats_edit"
    static let subdivisionsSlider = "subdivisions_slider"
    static let subdivisionsEdit = "subdivisions_edit"
    static let tempoSlider = "tempo_slider"
    static let tempoEdit = "tempo_edit"
    static let tempoMarkingText = "tempo_marking_text"
    static let startStopButton = "start_stop_button"
    static let tapTempoButton = "tap_tempo_button"
    static let incrementTempoButton = "increment_tempo_button"
    static let decrementTempoButton = "decrement_tempo_button"
    static let settingsButton = "settings_button"
}

struct MetronomeScreen: View {
    @ObservedObject var viewModel: MetronomeViewModel
    let colorScheme: AppColorScheme

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        let theme = AppThemeProperties(
            horizontalSizeClassIsRegular: horizontalSizeClass == .regular,
            colorScheme: colorScheme
        )

        ZStack {
            colorScheme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                if !viewModel.connected {
                    ProgressView()
                        .controlSize(.large)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .accessibilityLabel("Connecting")
                } else {
                    MetronomeContentView(viewModel: viewModel, theme: theme)
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier(TestConstants.content)
                }
            }
        }
        .navigationTitle("Metronome")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                NavigationLink(value: AppRoute.settings) {
                    Image(systemName: "gearshape")
                        .font(.system(size: 20))
                }
                .accessibilityLabel("Settings")
                .accessibilityIdentifier(TestConstants.settingsButton)
            }
        }
    }
}

struct MetronomeContentView: View {
    @ObservedObject var viewModel: MetronomeViewModel
    let theme: AppThemeProperties

    var body: some View {
        GeometryReader { geometry in
            let isLandscape = geometry.size.width > geometry.size.height
            if isLandscape {
                landscapeContent
            } else {
                portraitContent
            }
        }
        .onTapGesture {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
    }

    // MARK: - Landscape Layout

    private var landscapeContent: some View {
        HStack(spacing: theme.generalSpacing * 2) {
            adaptiveControlSections
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(theme.rootLayoutPadding)

            VStack(spacing: theme.generalSpacing) {
                tickVisualizationArea(rows: 2)
                    .padding(.top, theme.generalSpacing)

                VStack(spacing: theme.generalSpacing) {
                    HStack(spacing: theme.generalSpacing) {
                        HStack {
                            Spacer()
                            DecrementTempoButton(viewModel: viewModel, theme: theme)
                        }
                        .frame(maxWidth: .infinity)

                        HStack {
                            IncrementTempoButton(viewModel: viewModel, theme: theme)
                            Spacer()
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .frame(maxHeight: .infinity, alignment: .bottom)

                    HStack(spacing: theme.generalSpacing) {
                        HStack {
                            Spacer()
                            TapTempoButton(viewModel: viewModel, theme: theme)
                        }
                        .frame(maxWidth: .infinity)

                        HStack {
                            StartStopButton(viewModel: viewModel, theme: theme)
                            Spacer()
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .frame(maxHeight: .infinity, alignment: .top)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(theme.rootLayoutPadding)
        }
    }

    // MARK: - Portrait Layout

    private var portraitContent: some View {
        VStack(spacing: theme.generalSpacing) {
            tickVisualizationArea(rows: 1)
                .padding(.top, theme.generalSpacing)

            adaptiveControlSections
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack(spacing: theme.generalSpacing) {
                DecrementTempoButton(viewModel: viewModel, theme: theme)
                    .frame(maxWidth: .infinity)
                TapTempoButton(viewModel: viewModel, theme: theme)
                    .frame(maxWidth: .infinity)
                IncrementTempoButton(viewModel: viewModel, theme: theme)
                    .frame(maxWidth: .infinity)
            }
            .padding(.top, theme.generalSpacing)

            HStack {
                StartStopButton(viewModel: viewModel, theme: theme)
                    .frame(maxWidth: .infinity)
            }
            .padding(.top, theme.generalSpacing)
        }
        .padding(theme.rootLayoutPadding)
    }

    // MARK: - Tick Visualization Area

    private func tickVisualizationArea(rows: Int) -> some View {
        let maxItemsInEachRow = Int(ceil(Double(Beats.MAX_VALUE) / Double(rows)))

        return VStack(spacing: theme.generalSpacing) {
            ForEach(0..<rows, id: \.self) { rowIndex in
                HStack(spacing: 4) {
                    ForEach(1...maxItemsInEachRow, id: \.self) { position in
                        let beatValue = position + rowIndex * maxItemsInEachRow
                        if beatValue <= Beats.MAX_VALUE {
                            TickVisualizationView(
                                viewModel: viewModel,
                                beatsValue: beatValue,
                                colorScheme: theme.colorScheme
                            )
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
                .frame(height: theme.tickVisualizationSize)
            }
        }
    }

    // MARK: - Adaptive Control Sections

    private var adaptiveControlSections: some View {
        ViewThatFits(in: .vertical) {
            VStack(spacing: 0) {
                Spacer(minLength: theme.generalSpacing)
                BeatsControlSection(viewModel: viewModel, theme: theme)
                Spacer(minLength: theme.generalSpacing)
                SubdivisionsControlSection(viewModel: viewModel, theme: theme)
                Spacer(minLength: theme.generalSpacing)
                TempoControlSection(viewModel: viewModel, theme: theme)
                Spacer(minLength: theme.generalSpacing)
            }

            ScrollView(.vertical, showsIndicators: true) {
                VStack(spacing: theme.generalSpacing) {
                    BeatsControlSection(viewModel: viewModel, theme: theme)
                    SubdivisionsControlSection(viewModel: viewModel, theme: theme)
                    TempoControlSection(viewModel: viewModel, theme: theme)
                }
                .padding(.vertical, theme.generalSpacing)
            }
        }
    }
}

// MARK: - Control Sections

private struct BeatsControlSection: View {
    @ObservedObject var viewModel: MetronomeViewModel
    let theme: AppThemeProperties

    var body: some View {
        ControlSectionView(
            label: "Beats",
            marking: "",
            value: viewModel.beats.value,
            range: Beats.valueRange,
            onValueChange: { newValue in
                if let valid = try? Beats.parse(newValue) {
                    viewModel.setBeats(valid)
                }
            },
            sliderTestId: TestConstants.beatsSlider,
            editTestId: TestConstants.beatsEdit,
            markingTestId: ""
        )
    }
}

private struct SubdivisionsControlSection: View {
    @ObservedObject var viewModel: MetronomeViewModel
    let theme: AppThemeProperties

    var body: some View {
        ControlSectionView(
            label: "Subdivisions",
            marking: "",
            value: viewModel.subdivisions.value,
            range: Subdivisions.valueRange,
            onValueChange: { newValue in
                if let valid = try? Subdivisions.parse(newValue) {
                    viewModel.setSubdivisions(valid)
                }
            },
            sliderTestId: TestConstants.subdivisionsSlider,
            editTestId: TestConstants.subdivisionsEdit,
            markingTestId: ""
        )
    }
}

private struct TempoControlSection: View {
    @ObservedObject var viewModel: MetronomeViewModel
    let theme: AppThemeProperties

    var body: some View {
        ControlSectionView(
            label: "Tempo in BPM",
            marking: viewModel.tempo.marking.label,
            value: viewModel.tempo.value,
            range: Tempo.valueRange,
            onValueChange: { newValue in
                if let valid = try? Tempo.parse(newValue) {
                    viewModel.setTempo(valid)
                }
            },
            sliderTestId: TestConstants.tempoSlider,
            editTestId: TestConstants.tempoEdit,
            markingTestId: TestConstants.tempoMarkingText
        )
    }
}

private struct ControlSectionView: View {
    let label: String
    let marking: String
    let value: Int
    let range: ClosedRange<Int>
    let onValueChange: (Int) -> Void
    let sliderTestId: String
    let editTestId: String
    let markingTestId: String

    @State private var text: String = ""
    @State private var previousValue: Int?

    private var isTextValid: Bool {
        guard let parsed = Int(text) else { return false }
        return range.contains(parsed)
    }

    private var sliderBinding: Binding<Double> {
        Binding<Double>(
            get: { Double(value) },
            set: { newDouble in
                let rounded = Int(newDouble.rounded())
                let clamped = min(max(rounded, range.lowerBound), range.upperBound)
                onValueChange(clamped)
            }
        )
    }

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(label)
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(ThemeColors.text(for: marking.isEmpty ? "" : marking, label: true))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)

                    if !marking.isEmpty {
                        Text(marking)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(ThemeColors.text(for: marking, label: false))
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .lineLimit(2)
                            .accessibilityIdentifier(markingTestId)
                    }
                }

                Slider(value: sliderBinding, in: Double(range.lowerBound)...Double(range.upperBound), step: 1.0)
                    .accessibilityIdentifier(sliderTestId)
                    .accessibilityLabel(label)
                    .accessibilityValue("\(value)")
            }

            TextField("", text: Binding(
                get: { text },
                set: { newRaw in
                    var sanitized = newRaw
                    while sanitized.hasPrefix("0") && sanitized.count > 1 {
                        sanitized.removeFirst()
                    }
                    if sanitized.count > 3 {
                        sanitized = String(sanitized.prefix(3))
                    }
                    text = sanitized
                    if let parsed = Int(sanitized), range.contains(parsed) {
                        onValueChange(parsed)
                    }
                }
            ))
            .keyboardType(.numberPad)
            .multilineTextAlignment(.center)
            .font(.body)
            .frame(width: 68)
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(
                        isTextValid ? Color.gray.opacity(0.5) : Color.red,
                        lineWidth: isTextValid ? 1 : 2
                    )
            )
            .overlay(alignment: .topTrailing) {
                if !isTextValid {
                    Image(systemName: "exclamationmark.circle.fill")
                        .font(.caption)
                        .foregroundColor(.red)
                        .padding(4)
                        .accessibilityLabel("Invalid value")
                }
            }
            .accessibilityLabel(label)
            .accessibilityValue(text)
            .accessibilityIdentifier(editTestId)
        }
        .onAppear {
            if previousValue == nil {
                text = String(value)
                previousValue = value
            }
        }
        .onChange(of: value) { newValue in
            if newValue != previousValue {
                text = String(newValue)
                previousValue = newValue
            }
        }
    }
}

private enum ThemeColors {
    static func text(for marking: String, label: Bool) -> Color {
        label ? .secondary : .primary
    }
}

// MARK: - Action Buttons

private struct StartStopButton: View {
    @ObservedObject var viewModel: MetronomeViewModel
    let theme: AppThemeProperties

    var body: some View {
        Button(action: { viewModel.startStop() }) {
            Image(systemName: viewModel.playing ? "pause.fill" : "play.fill")
                .font(.system(size: theme.buttonIconSize, weight: .medium))
                .foregroundColor(theme.colorScheme.onPrimary)
                .frame(
                    minWidth: theme.buttonWidth * 0.65,
                    minHeight: min(theme.buttonHeight, 72)
                )
                .frame(maxWidth: theme.buttonWidth, maxHeight: theme.buttonHeight)
                .background(
                    RoundedRectangle(cornerRadius: theme.buttonCornerRadius, style: .continuous)
                        .fill(theme.colorScheme.primary)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Starts or stops the metronome")
        .accessibilityIdentifier(TestConstants.startStopButton)
    }
}

private struct TapTempoButton: View {
    @ObservedObject var viewModel: MetronomeViewModel
    let theme: AppThemeProperties

    var body: some View {
        Button(action: {
            let generator = UIImpactFeedbackGenerator(style: .medium)
            generator.impactOccurred()
            viewModel.tapTempo()
        }) {
            MetronomeGlyphIcon(color: theme.colorScheme.onSecondaryContainer)
                .frame(width: theme.buttonIconSize * 0.95, height: theme.buttonIconSize * 0.95)
                .frame(
                    minWidth: theme.buttonWidth * 0.65,
                    minHeight: min(theme.buttonHeight, 72)
                )
                .frame(maxWidth: theme.buttonWidth, maxHeight: theme.buttonHeight)
                .background(
                    RoundedRectangle(cornerRadius: theme.buttonCornerRadius, style: .continuous)
                        .fill(theme.colorScheme.secondaryContainer)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Tap multiple times to set the tempo")
        .accessibilityIdentifier(TestConstants.tapTempoButton)
    }
}

/// Vector metronome glyph matching upstream `ic_metronome.xml` / `ic_launcher_foreground.xml`.
struct MetronomeGlyphIcon: View {
    let color: Color

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                // Body trapezoid
                Path { path in
                    path.move(to: CGPoint(x: w * 0.50, y: h * 0.08))
                    path.addLine(to: CGPoint(x: w * 0.78, y: h * 0.88))
                    path.addLine(to: CGPoint(x: w * 0.22, y: h * 0.88))
                    path.closeSubpath()
                }
                .fill(color)

                // Inner scale cutout
                Path { path in
                    path.move(to: CGPoint(x: w * 0.50, y: h * 0.24))
                    path.addLine(to: CGPoint(x: w * 0.69, y: h * 0.82))
                    path.addLine(to: CGPoint(x: w * 0.31, y: h * 0.82))
                    path.closeSubpath()
                }
                .fill(Color.black.opacity(0.22))

                // Pendulum arm
                Path { path in
                    path.move(to: CGPoint(x: w * 0.50, y: h * 0.80))
                    path.addLine(to: CGPoint(x: w * 0.78, y: h * 0.24))
                }
                .stroke(color, style: StrokeStyle(lineWidth: max(2, w * 0.06), lineCap: .round))
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

private struct IncrementTempoButton: View {
    @ObservedObject var viewModel: MetronomeViewModel
    let theme: AppThemeProperties

    var body: some View {
        TempoActionButton(
            systemImage: "plus",
            label: "Increments the tempo",
            identifier: TestConstants.incrementTempoButton,
            theme: theme,
            onClick: { viewModel.changeTempo(delta: 1) },
            onLongClick: { viewModel.changeTempo(delta: 10) }
        )
    }
}

private struct DecrementTempoButton: View {
    @ObservedObject var viewModel: MetronomeViewModel
    let theme: AppThemeProperties

    var body: some View {
        TempoActionButton(
            systemImage: "minus",
            label: "Decrements the tempo",
            identifier: TestConstants.decrementTempoButton,
            theme: theme,
            onClick: { viewModel.changeTempo(delta: -1) },
            onLongClick: { viewModel.changeTempo(delta: -10) }
        )
    }
}

private struct TempoActionButton: View {
    let systemImage: String
    let label: String
    let identifier: String
    let theme: AppThemeProperties
    let onClick: () -> Void
    let onLongClick: () -> Void

    @State private var longPressTriggered = false

    var body: some View {
        Button(action: {
            if !longPressTriggered {
                onClick()
            }
            longPressTriggered = false
        }) {
            Image(systemName: systemImage)
                .font(.system(size: theme.buttonIconSize, weight: .medium))
                .foregroundColor(theme.colorScheme.onSecondaryContainer)
                .frame(
                    minWidth: theme.buttonWidth * 0.65,
                    minHeight: min(theme.buttonHeight, 72)
                )
                .frame(maxWidth: theme.buttonWidth, maxHeight: theme.buttonHeight)
                .background(
                    RoundedRectangle(cornerRadius: theme.buttonCornerRadius, style: .continuous)
                        .fill(theme.colorScheme.secondaryContainer)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.5)
                .onEnded { _ in
                    longPressTriggered = true
                    let generator = UIImpactFeedbackGenerator(style: .heavy)
                    generator.impactOccurred()
                    onLongClick()
                }
        )
    }
}
