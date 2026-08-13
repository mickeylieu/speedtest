//
//  NumberPadView.swift
//  TimesTableRacer
//
//  The big friendly on-screen pad — the system keyboard is never shown
//  during play. Answers auto-submit when the typed digits reach the
//  expected answer's length, so there is no "enter" key to slow kids down.
//

import SwiftUI

struct NumberPadView: View {
    let engine: GameEngine

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(1...9, id: \.self) { digit in
                digitKey(digit)
            }
            backspaceKey
            digitKey(0)
            Color.clear
                .frame(height: keyHeight)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: 440)
        .frame(maxWidth: .infinity)
    }

    private let keyHeight: CGFloat = 62

    private func digitKey(_ digit: Int) -> some View {
        Button {
            Haptics.tap()
            engine.tap(digit: digit)
        } label: {
            Text("\(digit)")
                .font(AppFont.fredoka(28, weight: 600))
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity)
                .frame(height: keyHeight)
        }
        .buttonStyle(PadKeyStyle(fill: .white))
        .accessibilityLabel("\(digit)")
    }

    private var backspaceKey: some View {
        Button {
            Haptics.tap()
            engine.backspace()
        } label: {
            Image(systemName: "delete.left.fill")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity)
                .frame(height: keyHeight)
        }
        .buttonStyle(PadKeyStyle(fill: Palette.bubblegum.opacity(0.55)))
        .accessibilityLabel("Delete digit")
    }
}

private struct PadKeyStyle: ButtonStyle {
    var fill: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(configuration.isPressed ? Palette.sun : fill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Palette.ink, lineWidth: 2.5)
                    )
            )
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Palette.ink.opacity(0.85))
                    .offset(y: configuration.isPressed ? 1 : 4)
            )
            .offset(y: configuration.isPressed ? 3 : 0)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}
