//
//  ProgressScreen.swift
//  TimesTableRacer
//
//  Kid-friendly progress: "you're getting faster!" line chart of weekly
//  best times, the 12×12 speed heatmap that exposes the slow zones
//  (everyone's 7×8), and the streak calendar.
//

import Charts
import SwiftUI

struct ProgressScreen: View {
    let profile: PlayerProfile

    @State private var selectedModeKey: String?

    private var modeKeys: [String] { StatsQueries.racedModeKeys(for: profile) }

    private var activeModeKey: String? { selectedModeKey ?? modeKeys.first }

    private func displayName(for modeKey: String) -> String {
        profile.runs.first { $0.modeKey == modeKey }?.displayName ?? modeKey
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if profile.runs.isEmpty {
                    emptyState
                } else {
                    speedChartCard
                    heatmapCard
                    streakCard
                }
            }
            .padding(18)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(SunnyBackground())
        .navigationTitle("My Progress")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Text("📈").font(.system(size: 60))
            Text("Race once and your progress\nwill show up here!")
                .font(AppFont.fredoka(18, weight: 600))
                .foregroundStyle(Palette.inkSoft)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 80)
    }

    // MARK: - Weekly best chart

    private var speedChartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("🏎️ Getting faster!")
                    .font(AppFont.fredoka(19, weight: 700))
                    .foregroundStyle(Palette.ink)
                Spacer()
                if modeKeys.count > 1 {
                    Menu {
                        ForEach(modeKeys, id: \.self) { key in
                            Button(displayName(for: key)) { selectedModeKey = key }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(activeModeKey.map(displayName(for:)) ?? "")
                            Image(systemName: "chevron.down")
                        }
                        .font(AppFont.nunito(13, weight: 800))
                        .foregroundStyle(Palette.punch)
                    }
                } else if let key = activeModeKey {
                    Text(displayName(for: key))
                        .font(AppFont.nunito(13, weight: 800))
                        .foregroundStyle(Palette.inkSoft)
                }
            }

            if let key = activeModeKey {
                let weekly = StatsQueries.weeklyBests(for: profile, modeKey: key)
                headline(for: weekly)

                Chart(weekly) { point in
                    LineMark(
                        x: .value("Week", point.weekStart, unit: .weekOfYear),
                        y: .value("Best time", point.bestSeconds)
                    )
                    .foregroundStyle(Palette.punch)
                    .lineStyle(StrokeStyle(lineWidth: 3.5, lineCap: .round))
                    .interpolationMethod(.catmullRom)

                    PointMark(
                        x: .value("Week", point.weekStart, unit: .weekOfYear),
                        y: .value("Best time", point.bestSeconds)
                    )
                    .foregroundStyle(Palette.sun)
                    .symbolSize(140)

                    PointMark(
                        x: .value("Week", point.weekStart, unit: .weekOfYear),
                        y: .value("Best time", point.bestSeconds)
                    )
                    .foregroundStyle(Palette.ink)
                    .symbolSize(40)
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisGridLine()
                        AxisValueLabel {
                            if let seconds = value.as(TimeInterval.self) {
                                Text(seconds.raceClock)
                                    .font(AppFont.nunito(10, weight: 700))
                            }
                        }
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .weekOfYear)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.day().month(), centered: false)
                            .font(AppFont.nunito(10, weight: 700))
                    }
                }
                .frame(height: 190)
            }
        }
        .padding(18)
        .inkCard()
    }

    @ViewBuilder
    private func headline(for weekly: [WeeklyBest]) -> some View {
        if let first = weekly.first, let last = weekly.last,
           weekly.count >= 2, first.bestSeconds > last.bestSeconds {
            let gain = first.bestSeconds - last.bestSeconds
            Label("You're \(gain.raceClock) faster than when you started!",
                  systemImage: "hare.fill")
                .font(AppFont.nunito(14, weight: 800))
                .foregroundStyle(Color(hex: 0x2C8A5A))
        } else {
            Label("Keep racing — every week makes you faster!", systemImage: "flag.checkered")
                .font(AppFont.nunito(14, weight: 800))
                .foregroundStyle(Palette.inkSoft)
        }
    }

    // MARK: - Heatmap

    private var heatmapCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("🗺️ Your times table map")
                .font(AppFont.fredoka(19, weight: 700))
                .foregroundStyle(Palette.ink)
            Text("Green = speedy, pink = still tricky. The ✓ means mastered!")
                .font(AppFont.nunito(13, weight: 800))
                .foregroundStyle(Palette.inkSoft)

            FactHeatmapView(stats: StatsQueries.factStats(for: profile))

            HStack(spacing: 14) {
                legendSwatch(Palette.mint, "under 3s")
                legendSwatch(Palette.sun, "3–6s")
                legendSwatch(Palette.bubblegum, "over 6s")
                legendSwatch(Color(hex: 0xEDE9F5), "not yet raced")
            }
            .frame(maxWidth: .infinity)
        }
        .padding(18)
        .inkCard()
    }

    private func legendSwatch(_ color: Color, _ label: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 3)
                .fill(color)
                .frame(width: 13, height: 13)
                .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Palette.ink.opacity(0.4), lineWidth: 1))
            Text(label)
                .font(AppFont.nunito(10.5, weight: 700))
                .foregroundStyle(Palette.inkSoft)
        }
    }

    // MARK: - Streak calendar

    private var streakCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("🔥 Streak calendar")
                    .font(AppFont.fredoka(19, weight: 700))
                    .foregroundStyle(Palette.ink)
                Spacer()
                let streak = GameResultRecorder.streakLength(
                    playedDayKeys: profile.playedDayKeys, endingAt: .now)
                Text("\(streak) day\(streak == 1 ? "" : "s") in a row")
                    .font(AppFont.nunito(13, weight: 800))
                    .foregroundStyle(Palette.punch)
            }
            StreakCalendarView(playedDayKeys: Set(profile.playedDayKeys))
        }
        .padding(18)
        .inkCard()
    }
}

// MARK: - 12×12 heatmap

struct FactHeatmapView: View {
    let stats: [Fact: FactStats]
    var maxTable = 12

    var body: some View {
        GeometryReader { geo in
            let cell = geo.size.width / CGFloat(maxTable + 1)
            VStack(spacing: 1) {
                HStack(spacing: 1) {
                    labelCell("×", size: cell)
                    ForEach(1...maxTable, id: \.self) { c in
                        labelCell("\(c)", size: cell)
                    }
                }
                ForEach(1...maxTable, id: \.self) { r in
                    HStack(spacing: 1) {
                        labelCell("\(r)", size: cell)
                        ForEach(1...maxTable, id: \.self) { c in
                            factCell(Fact(a: r, b: c), size: cell)
                        }
                    }
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Times table speed map")
    }

    private func labelCell(_ text: String, size: CGFloat) -> some View {
        Text(text)
            .font(AppFont.fredoka(max(8, size * 0.42), weight: 600))
            .minimumScaleFactor(0.5)
            .foregroundStyle(Palette.ink)
            .frame(width: size - 1, height: size - 1)
            .background(Palette.headerFill)
            .clipShape(RoundedRectangle(cornerRadius: 3))
    }

    private func factCell(_ fact: Fact, size: CGFloat) -> some View {
        let stat = stats[fact]
        return ZStack {
            RoundedRectangle(cornerRadius: 3)
                .fill(color(for: stat))
            if stat?.mastered == true {
                Image(systemName: "checkmark")
                    .font(.system(size: max(6, size * 0.34), weight: .heavy))
                    .foregroundStyle(Color(hex: 0x1E5C3C))
            }
        }
        .frame(width: size - 1, height: size - 1)
    }

    private func color(for stat: FactStats?) -> Color {
        guard let stat, let median = stat.medianSeconds else {
            return Color(hex: 0xEDE9F5)
        }
        switch median {
        case ..<3: return Palette.mint
        case ..<4.5: return Color(hex: 0xC9E8A8)   // mint→sun blend
        case ..<6: return Palette.sun
        case ..<8: return Color(hex: 0xFFB183)     // sun→pink blend
        default: return Palette.bubblegum
        }
    }
}

// MARK: - Streak calendar (current month)

struct StreakCalendarView: View {
    let playedDayKeys: Set<String>

    private var calendar: Calendar { Calendar.current }

    var body: some View {
        let today = Date()
        let monthInterval = calendar.dateInterval(of: .month, for: today)!
        let days = calendar.range(of: .day, in: .month, for: today)!
        let firstWeekday = calendar.component(.weekday, from: monthInterval.start)
        let leading = (firstWeekday - calendar.firstWeekday + 7) % 7
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let orderedSymbols = Array(symbols[(calendar.firstWeekday - 1)...] + symbols[..<(calendar.firstWeekday - 1)])

        VStack(spacing: 6) {
            Text(today.formatted(.dateTime.month(.wide).year()))
                .font(AppFont.fredoka(15, weight: 600))
                .foregroundStyle(Palette.inkSoft)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                ForEach(0..<7, id: \.self) { i in
                    Text(orderedSymbols[i])
                        .font(AppFont.nunito(11, weight: 800))
                        .foregroundStyle(Palette.inkSoft)
                }
                ForEach(0..<leading, id: \.self) { i in
                    Color.clear.frame(height: 34).id("lead-\(i)")
                }
                ForEach(Array(days), id: \.self) { day in
                    dayCell(day: day, monthStart: monthInterval.start, today: today)
                }
            }
        }
    }

    private func dayCell(day: Int, monthStart: Date, today: Date) -> some View {
        let date = calendar.date(byAdding: .day, value: day - 1, to: monthStart)!
        let played = playedDayKeys.contains(DayKey.from(date))
        let isToday = calendar.isDate(date, inSameDayAs: today)
        return ZStack {
            Circle()
                .fill(played ? Palette.sun : Color(hex: 0xF3EEE4))
                .overlay {
                    if isToday {
                        Circle().strokeBorder(Palette.punch, lineWidth: 2.5)
                    }
                }
            if played {
                Text("🔥").font(.system(size: 13)).offset(y: 9)
            }
            Text("\(day)")
                .font(AppFont.nunito(12, weight: 800))
                .foregroundStyle(Palette.ink)
                .offset(y: played ? -4 : 0)
        }
        .frame(height: 34)
        .accessibilityLabel("Day \(day)\(played ? ", played" : "")")
    }
}
