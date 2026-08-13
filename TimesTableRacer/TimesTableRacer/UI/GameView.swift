//
//  GameView.swift
//  TimesTableRacer
//
//  The race itself: count-up clock, worksheet-style shuffled grid that
//  fills in as you answer, big friendly prompt, and the custom number pad
//  (never the system keyboard). Wrong answers wobble gently and cost +2s;
//  two misses reveal the answer and move on — losing never feels bad.
//

import SwiftData
import SwiftUI

struct GameSessionView: View {
    let config: GameConfig
    let profile: PlayerProfile
    let onExit: () -> Void

    @Environment(\.modelContext) private var context
    @State private var engine: GameEngine
    @State private var summary: RunSummary?
    @State private var countdown: Int?
    @State private var confirmingQuit = false

    init(config: GameConfig, profile: PlayerProfile, onExit: @escaping () -> Void) {
        self.config = config
        self.profile = profile
        self.onExit = onExit
        _engine = State(initialValue: Self.makeEngine(config: config, profile: profile))
    }

    private static func makeEngine(config: GameConfig, profile: PlayerProfile) -> GameEngine {
        let tricky = config.mode == .trickyTwelve
            ? MasteryCalculator.trickyTwelve(attempts: profile.attempts.map(\.asSample))
            : []
        return GameEngine(config: config, trickyFacts: tricky)
    }

    private var theme: GridTheme {
        GridThemeCatalog.theme(id: profile.selectedThemeID)
    }

    var body: some View {
        ZStack {
            SunnyBackground()
            if let summary {
                FinishView(
                    summary: summary,
                    profile: profile,
                    onRaceAgain: raceAgain,
                    onHome: onExit
                )
            } else {
                RaceView(engine: engine, theme: theme) {
                    confirmingQuit = true
                }
                .overlay { countdownOverlay }
            }
        }
        .onAppear { wireEngineAndCount() }
        .confirmationDialog("Stop racing?", isPresented: $confirmingQuit, titleVisibility: .visible) {
            Button("Keep racing", role: .cancel) {}
            Button("Stop — this time won't count", role: .destructive) {
                engine.cancel()
                onExit()
            }
        }
        .statusBarHidden()
    }

    private func wireEngineAndCount() {
        engine.onEvent = handle(event:)
        countdown = 3
        Task {
            for n in stride(from: 3, through: 1, by: -1) {
                countdown = n
                SoundPlayer.shared.play(.pop)
                try? await Task.sleep(nanoseconds: 700_000_000)
            }
            countdown = nil
            engine.start()
        }
    }

    private func handle(event: GameEvent) {
        switch event {
        case .correct:
            Haptics.tick()
            SoundPlayer.shared.play(.pop)
        case .wrong:
            Haptics.wobble()
            SoundPlayer.shared.play(.wobble)
        case .reveal:
            Haptics.wobble()
            SoundPlayer.shared.play(.reveal)
        case .fireStarted:
            Haptics.celebrate()
            SoundPlayer.shared.play(.fire)
        case .finished:
            SoundPlayer.shared.play(.fanfare)
            let runSummary = GameResultRecorder.record(engine.result(), for: profile, in: context)
            if runSummary.isPersonalBest {
                Haptics.celebrate()
            }
            withAnimation(.spring(duration: 0.4)) {
                summary = runSummary
            }
        }
    }

    private func raceAgain() {
        summary = nil
        engine = Self.makeEngine(config: config, profile: profile)
        wireEngineAndCount()
    }

    @ViewBuilder
    private var countdownOverlay: some View {
        if let countdown {
            ZStack {
                Palette.ink.opacity(0.35).ignoresSafeArea()
                Text("\(countdown)")
                    .font(AppFont.fredoka(120, weight: 700))
                    .foregroundStyle(.white)
                    .shadow(color: Palette.ink, radius: 0, x: 5, y: 5)
                    .id(countdown)
                    .transition(.scale.combined(with: .opacity))
            }
            .animation(.spring(duration: 0.3), value: countdown)
        }
    }
}

// MARK: - The running race

private struct RaceView: View {
    let engine: GameEngine
    let theme: GridTheme
    let onQuit: () -> Void

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > 720 && geo.size.width > geo.size.height
            if wide {
                HStack(spacing: 18) {
                    VStack(spacing: 14) {
                        topBar
                        BoardView(engine: engine, theme: theme)
                            .frame(maxHeight: .infinity)
                    }
                    VStack(spacing: 14) {
                        PromptCard(engine: engine)
                        NumberPadView(engine: engine)
                    }
                    .frame(width: 340)
                }
                .padding(18)
            } else {
                VStack(spacing: 10) {
                    topBar
                    PromptCard(engine: engine)
                    BoardView(engine: engine, theme: theme)
                        .frame(maxHeight: .infinity)
                    NumberPadView(engine: engine)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Button(action: onQuit) {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(Palette.ink)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(.white).overlay(Circle().strokeBorder(Palette.ink, lineWidth: 2)))
            }
            .accessibilityLabel("Stop racing")

            Spacer()

            TimelineView(.periodic(from: .now, by: 0.1)) { timelineContext in
                Text(engine.elapsed(at: timelineContext.date).raceClock)
                    .font(AppFont.fredoka(30, weight: 700))
                    .foregroundStyle(Palette.ink)
                    .monospacedDigit()
                    .accessibilityLabel("Clock")
            }

            Spacer()

            HStack(spacing: 6) {
                if engine.onFire {
                    Text("🔥")
                        .font(.system(size: 20))
                        .transition(.scale)
                        .accessibilityLabel("On fire! Double tokens")
                }
                Text("\(engine.solvedCount)/\(engine.cells.count)")
                    .font(AppFont.fredoka(15, weight: 600))
                    .foregroundStyle(Palette.ink)
                    .monospacedDigit()
                    .padding(.horizontal, 10)
                    .frame(height: 40)
                    .background(Capsule().fill(.white).overlay(Capsule().strokeBorder(Palette.ink, lineWidth: 2)))
            }
        }
        .animation(.spring(duration: 0.3), value: engine.onFire)
    }
}

// MARK: - Prompt

private struct PromptCard: View {
    let engine: GameEngine

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 14) {
                Text(engine.activeCell?.fact.display ?? "")
                    .font(AppFont.fredoka(42, weight: 700))
                    .foregroundStyle(Palette.ink)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Text("=")
                    .font(AppFont.fredoka(36, weight: 600))
                    .foregroundStyle(Palette.inkSoft)
                typedSlots
            }
            feedbackLine
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 18)
        .frame(maxWidth: .infinity)
        .inkCard(cornerRadius: 22)
        .modifier(ShakeEffect(shakes: CGFloat(engine.wobbleCount)))
        .animation(.easeInOut(duration: 0.45), value: engine.wobbleCount)
    }

    private var typedSlots: some View {
        let expectedCount = engine.activeCell?.fact.answerDigits ?? 1
        let revealing = engine.phase == .revealing
        return HStack(spacing: 6) {
            ForEach(0..<expectedCount, id: \.self) { i in
                let char: String = i < engine.typed.count
                    ? String(Array(engine.typed)[i])
                    : ""
                Text(char.isEmpty ? " " : char)
                    .font(AppFont.fredoka(38, weight: 700))
                    .foregroundStyle(revealing ? Palette.punch : Palette.ink)
                    .frame(width: 42, height: 54)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(revealing ? Palette.grape.opacity(0.3) : Color(hex: 0xFBF7FF))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(revealing ? Palette.punch : Palette.ink, lineWidth: 2.5)
                            )
                    )
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(revealing ? "The answer is \(engine.typed)" : "Your answer so far: \(engine.typed)")
    }

    @ViewBuilder
    private var feedbackLine: some View {
        Group {
            switch engine.phase {
            case .revealing:
                Label("The answer! We'll practise this one again 💪", systemImage: "lightbulb.fill")
                    .foregroundStyle(Palette.punch)
            case .running where (engine.activeCell?.misses ?? 0) > 0:
                Label("Almost! +2s — try again", systemImage: "arrow.counterclockwise")
                    .foregroundStyle(Palette.bubblegum)
            case .running where engine.onFire:
                Label("On fire! Double tokens!", systemImage: "flame.fill")
                    .foregroundStyle(Color(hex: 0xE8890C))
            default:
                Text(streakDots)
                    .foregroundStyle(Palette.inkSoft)
            }
        }
        .font(AppFont.nunito(14, weight: 800))
        .frame(height: 20)
    }

    private var streakDots: String {
        let filled = min(engine.streak, RewardRules.fireStreak)
        guard filled > 0 else { return "Speedy answers light the fire → 🔥" }
        return String(repeating: "●", count: filled)
            + String(repeating: "○", count: RewardRules.fireStreak - filled)
    }
}

/// Gentle horizontal wobble, driven by the engine's wobble counter.
struct ShakeEffect: GeometryEffect {
    var amplitude: CGFloat = 7
    var shakesPerUnit: CGFloat = 3
    var shakes: CGFloat

    var animatableData: CGFloat {
        get { shakes }
        set { shakes = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(
            translationX: amplitude * sin(shakes * .pi * shakesPerUnit * 2), y: 0
        ))
    }
}

// MARK: - Boards

private struct BoardView: View {
    let engine: GameEngine
    let theme: GridTheme

    var body: some View {
        switch engine.plan.layout {
        case .matrix(let rows, let cols):
            MatrixBoardView(engine: engine, theme: theme, rows: rows, cols: cols)
        case .strip:
            StripBoardView(engine: engine, theme: theme)
        }
    }
}

/// The worksheet grid come alive: shuffled factor headers, cells filling
/// with answers as the racer clears them.
private struct MatrixBoardView: View {
    let engine: GameEngine
    let theme: GridTheme
    let rows: [Int]
    let cols: [Int]

    var body: some View {
        GeometryReader { geo in
            let spacing: CGFloat = 1.5
            let cell = min(
                (geo.size.width - spacing * CGFloat(cols.count)) / CGFloat(cols.count + 1),
                (geo.size.height - spacing * CGFloat(rows.count)) / CGFloat(rows.count + 1),
                46
            )
            let boardWidth = cell * CGFloat(cols.count + 1) + spacing * CGFloat(cols.count)

            VStack(spacing: spacing) {
                HStack(spacing: spacing) {
                    headerCell("×", size: cell, corner: true)
                    ForEach(cols.indices, id: \.self) { c in
                        headerCell("\(cols[c])", size: cell)
                    }
                }
                ForEach(rows.indices, id: \.self) { r in
                    HStack(spacing: spacing) {
                        headerCell("\(rows[r])", size: cell)
                        ForEach(cols.indices, id: \.self) { c in
                            factCell(row: r, col: c, size: cell)
                        }
                    }
                }
            }
            .padding(6)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(theme.board)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Palette.ink, lineWidth: 2.5)
                    )
            )
            .frame(width: boardWidth + 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Race grid, \(engine.solvedCount) of \(engine.cells.count) solved")
    }

    private func headerCell(_ label: String, size: CGFloat, corner: Bool = false) -> some View {
        Text(label)
            .font(AppFont.fredoka(max(9, size * 0.42), weight: 600))
            .minimumScaleFactor(0.5)
            .foregroundStyle(theme.ink)
            .frame(width: size, height: size)
            .background(corner ? Palette.sun : theme.headerFill)
            .clipShape(RoundedRectangle(cornerRadius: max(3, size * 0.14)))
    }

    private func factCell(row: Int, col: Int, size: CGFloat) -> some View {
        let index = row * cols.count + col
        let cell = engine.cells[index]
        let isActive = index == engine.activeIndex && engine.phase != .finished

        let fill: Color = {
            switch cell.fill {
            case .correct: return theme.cellCorrect
            case .revealed: return theme.cellRevealed
            case .pending:
                if isActive { return Palette.sun }
                return theme.rainbowCells
                    ? GridThemeCatalog.rainbowCycle[col % GridThemeCatalog.rainbowCycle.count]
                    : theme.cellPending
            }
        }()

        return ZStack {
            RoundedRectangle(cornerRadius: max(3, size * 0.14))
                .fill(fill)
            if cell.fill != .pending, size >= 16 {
                Text("\(cell.fact.answer)")
                    .font(AppFont.nunito(size * 0.42, weight: 800))
                    .minimumScaleFactor(0.4)
                    .foregroundStyle(cell.fill == .correct ? theme.inkCorrect : theme.ink)
            } else if isActive {
                Text("?")
                    .font(AppFont.fredoka(size * 0.5, weight: 700))
                    .foregroundStyle(Palette.ink)
            }
        }
        .frame(width: size, height: size)
        .overlay {
            if isActive {
                RoundedRectangle(cornerRadius: max(3, size * 0.14))
                    .strokeBorder(Palette.ink, lineWidth: 2.5)
            }
        }
        .scaleEffect(isActive ? 1.14 : 1.0)
        .zIndex(isActive ? 1 : 0)
        .animation(.spring(duration: 0.25), value: isActive)
        .animation(.easeOut(duration: 0.2), value: cell.fill)
    }
}

/// Tricky Twelve: a strip of 12 boss cards instead of a grid.
private struct StripBoardView: View {
    let engine: GameEngine
    let theme: GridTheme

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
            ForEach(engine.cells) { cell in
                let isActive = cell.id == engine.activeIndex && engine.phase != .finished
                VStack(spacing: 2) {
                    Text(cell.fact.display)
                        .font(AppFont.fredoka(15, weight: 600))
                        .minimumScaleFactor(0.6)
                    Text(cell.fill == .pending ? (isActive ? "?" : "· ·") : "\(cell.fact.answer)")
                        .font(AppFont.nunito(15, weight: 800))
                }
                .foregroundStyle(cell.fill == .pending ? theme.ink : (cell.fill == .correct ? theme.inkCorrect : theme.ink))
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(fillColor(cell: cell, isActive: isActive))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(isActive ? Palette.ink : theme.line, lineWidth: isActive ? 2.5 : 1.5)
                        )
                )
                .scaleEffect(isActive ? 1.08 : 1.0)
                .animation(.spring(duration: 0.25), value: isActive)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(theme.board)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Palette.ink, lineWidth: 2.5)
                )
        )
        .frame(maxWidth: 480)
        .frame(maxWidth: .infinity)
    }

    private func fillColor(cell: GameEngine.Cell, isActive: Bool) -> Color {
        switch cell.fill {
        case .correct: return theme.cellCorrect
        case .revealed: return theme.cellRevealed
        case .pending: return isActive ? Palette.sun : theme.cellPending
        }
    }
}
