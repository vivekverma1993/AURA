import SwiftUI
import AppIntents
import WidgetKit

// MARK: - Background
struct WidgetBackgroundView: View {
    let design: WidgetDesign
    var body: some View {
        ZStack {
            switch design.bgMode {
            case .solid:
                Color(hex: design.bgColors.first ?? "#000000")
            case .gradient:
                LinearGradient(colors: design.shownBackgroundColors.count > 1 ? design.shownBackgroundColors : [Color(hex: design.bgColors.first ?? "#000"), Color(hex: design.bgColors.first ?? "#000")],
                               startPoint: UnitPoint(angle: design.bgAngle).flipped, endPoint: UnitPoint(angle: design.bgAngle))
            case .wallpaper:
                if let spec = design.bgWallpaper {
                    Image(uiImage: WallpaperRenderer.cached(spec, pixelSize: CGSize(width: 420, height: 420))).resizable().scaledToFill()
                } else { Color.black }
            case .photo:
                if let f = design.bgPhotoFile, let img = SharedStore.loadImage(named: f) {
                    Image(uiImage: img.downscaled(maxDimension: 900)).resizable().scaledToFill()
                } else if let spec = design.bgWallpaper {
                    Image(uiImage: WallpaperRenderer.cached(spec, pixelSize: CGSize(width: 420, height: 420))).resizable().scaledToFill()
                } else {
                    LinearGradient(colors: design.shownBackgroundColors, startPoint: .topLeading, endPoint: .bottomTrailing)
                }
            }
        }
        .opacity(design.opacity)
    }
}

extension UnitPoint {
    init(angle degrees: Double) {
        let r = degrees * .pi / 180
        self.init(x: 0.5 + sin(r) * 0.5, y: 0.5 - cos(r) * 0.5)
    }
    var flipped: UnitPoint { UnitPoint(x: 1 - x, y: 1 - y) }
}

// MARK: - Canvas
struct WidgetCanvas: View {
    let design: WidgetDesign
    let family: AuraFamily
    var context: WidgetContext = WidgetContext()

    private var tc: Color { Color(hex: design.textColor) }
    private var ac: Color { Color(hex: design.accentColor) }
    private var sf: CGFloat { (family == .large ? 1.35 : family == .medium ? 1.08 : 1) * CGFloat(design.fontScale) }
    private var date: Date { context.date }

    private func f(_ size: CGFloat, _ weight: Font.Weight? = nil) -> Font {
        .system(size: size * sf, weight: weight ?? design.fontWeight.weight, design: design.fontDesign.design)
    }

    var body: some View {
        Group {
            if family.isLock { lockContent } else { homeContent }
        }
    }

    // MARK: Home
    private var homeContent: some View {
        content
            .padding(design.padding)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: design.alignment.frame)
            .background(alignment: .center) { DecorationView(kind: design.decoration, accent: ac, text: tc) }
            .overlay {
                if design.borderWidth > 0 {
                    RoundedRectangle(cornerRadius: design.cornerRadius, style: .continuous)
                        .strokeBorder(Color(hex: design.borderColor).opacity(0.9), lineWidth: design.borderWidth)
                        .padding(max(5, design.padding * 0.4))
                }
            }
            .foregroundStyle(tc)
    }

    @ViewBuilder private var content: some View {
        switch design.kind {
        case .digitalClock: digitalClock
        case .analogClock: analogClock
        case .date: dateView
        case .calendar: calendarView
        case .photo: photoView
        case .collage: collageView
        case .countdown: countdown
        case .quote: quote
        case .habits: habits
        case .progress: progress
        case .battery: battery
        case .text: textView
        case .emoji: emojiView
        case .note: note
        case .fitness: fitness
        }
    }

    private var vAlign: HorizontalAlignment { design.alignment.horizontal }
    private var tAlign: TextAlignment { design.alignment.text }

    // Digital clock
    private var digitalClock: some View {
        VStack(alignment: vAlign, spacing: 2) {
            if design.layoutVariant == 1 {
                Text(date, format: .dateTime.hour(.twoDigits(amPM: .omitted)))
                    .font(f(family == .small ? 54 : 64, .heavy)).lineSpacing(-12)
                Text(date, format: .dateTime.minute(.twoDigits))
                    .font(f(family == .small ? 54 : 64, .heavy)).foregroundStyle(ac)
            } else {
                Spacer(minLength: 0)
                Text(date, style: .time).font(f(family == .small ? 38 : 46)).minimumScaleFactor(0.5).lineLimit(1)
                Text(date, format: .dateTime.weekday(.wide).month(.abbreviated).day())
                    .font(f(13, .medium)).foregroundStyle(ac).lineLimit(1).minimumScaleFactor(0.6)
            }
        }
        .multilineTextAlignment(tAlign)
    }

    private var analogClock: some View {
        Group {
            if family == .medium || family == .large {
                HStack(spacing: 14) {
                    AnalogClockFace(date: date, tint: tc, accent: ac).aspectRatio(1, contentMode: .fit)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(date, format: .dateTime.weekday(.wide)).font(f(18)).foregroundStyle(tc)
                        Text(date, format: .dateTime.month(.wide).day()).font(f(14, .medium)).foregroundStyle(ac)
                    }
                    Spacer(minLength: 0)
                }
            } else {
                AnalogClockFace(date: date, tint: tc, accent: ac).aspectRatio(1, contentMode: .fit)
            }
        }
    }

    private var dateView: some View {
        VStack(alignment: vAlign, spacing: 0) {
            Text(date, format: .dateTime.weekday(.wide)).font(f(14, .semibold)).foregroundStyle(ac).textCase(.uppercase)
            Text(date, format: .dateTime.day()).font(f(family == .small ? 76 : 92, .heavy)).minimumScaleFactor(0.5).lineLimit(1)
            Text(date, format: .dateTime.month(.wide).year()).font(f(14, .medium)).opacity(0.8)
        }.multilineTextAlignment(tAlign)
    }

    private var calendarView: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(date, format: .dateTime.month(.wide)).font(f(family == .small ? 13 : 16, .bold)).foregroundStyle(ac)
                Spacer()
                if family != .small { Text(date, format: .dateTime.year()).font(f(12, .medium)).opacity(0.7) }
            }
            MonthGrid(date: date, text: tc, accent: ac, fontSize: (family == .large ? 15 : family == .medium ? 10.5 : 8.5) * CGFloat(design.fontScale), design: design.fontDesign.design, weight: design.fontWeight.weight)
        }
    }

    private var photoView: some View {
        VStack(alignment: vAlign) {
            Spacer()
            if !design.text.isEmpty {
                Text(design.text).font(f(15)).shadow(color: .black.opacity(0.5), radius: 4)
                if !design.subtext.isEmpty { Text(design.subtext).font(f(11, .medium)).opacity(0.85).shadow(color: .black.opacity(0.5), radius: 3) }
            }
        }.multilineTextAlignment(tAlign)
    }

    private var collageView: some View {
        let count = family == .small ? 4 : family == .medium ? 3 : 6
        let cols = family == .small ? 2 : family == .medium ? 3 : 2
        let gap: CGFloat = 4
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: gap), count: cols), spacing: gap) {
            ForEach(0..<count, id: \.self) { i in
                CollageTile(design: design, index: i).clipShape(RoundedRectangle(cornerRadius: max(4, design.cornerRadius / 3), style: .continuous))
                    .aspectRatio(family == .large ? 1.2 : 1, contentMode: .fit)
            }
        }
        .frame(maxHeight: .infinity)
        .padding(-design.padding + 6)
    }

    private var daysLeft: Int {
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: date), to: cal.startOfDay(for: design.targetDate)).day ?? 0
    }

    private var countdown: some View {
        VStack(alignment: vAlign, spacing: 2) {
            Text(design.text.isEmpty ? "Countdown" : design.text).font(f(13, .semibold)).foregroundStyle(ac).textCase(.uppercase).lineLimit(2)
            Spacer(minLength: 0)
            Text(daysLeft == 0 ? "Today" : "\(abs(daysLeft))").font(f(daysLeft == 0 ? 40 : 62, .heavy)).minimumScaleFactor(0.5).lineLimit(1)
            Text(daysLeft == 0 ? design.targetDate.formatted(date: .abbreviated, time: .omitted) : daysLeft > 0 ? (daysLeft == 1 ? "day left" : "days left") : "days ago")
                .font(f(13, .medium)).opacity(0.8)
            if family != .small { Text(design.targetDate, format: .dateTime.weekday(.wide).month().day().year()).font(f(11)).opacity(0.6) }
        }.multilineTextAlignment(tAlign)
    }

    private var quote: some View {
        VStack(alignment: vAlign, spacing: 6) {
            Image(systemName: "quote.opening").font(.system(size: 16 * sf, weight: .bold)).foregroundStyle(ac)
            Text(design.text).font(.system(size: (family == .small ? 15 : family == .medium ? 18 : 26) * CGFloat(design.fontScale), weight: design.fontWeight.weight, design: design.fontDesign.design))
                .minimumScaleFactor(0.6).multilineTextAlignment(tAlign)
            Spacer(minLength: 0)
            if !design.subtext.isEmpty { Text("— \(design.subtext)").font(f(11, .medium)).foregroundStyle(ac) }
        }
    }

    private var habits: some View {
        let limit = family == .small ? 3 : family == .medium ? 4 : 8
        let names = Array(design.habits.prefix(limit))
        let done = context.habitsDone
        let cols = family == .medium ? 2 : 1
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Today").font(f(13, .bold)).foregroundStyle(ac).textCase(.uppercase)
                Spacer()
                Text("\(design.habits.filter { done.contains($0) }.count)/\(design.habits.count)").font(f(12, .semibold)).opacity(0.7)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .leading), count: cols), alignment: .leading, spacing: family == .large ? 12 : 6) {
                ForEach(names, id: \.self) { n in
                    let isDone = done.contains(n)
                    if context.interactive {
                        Button(intent: ToggleHabitIntent(habit: n)) { habitRow(n, isDone) }.buttonStyle(.plain)
                    } else { habitRow(n, isDone) }
                }
            }
            Spacer(minLength: 0)
        }
    }

    private func habitRow(_ n: String, _ isDone: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: isDone ? "checkmark.circle.fill" : "circle").foregroundStyle(isDone ? ac : tc.opacity(0.5))
                .font(.system(size: 16 * sf))
            Text(n).font(f(13, .medium)).strikethrough(isDone).opacity(isDone ? 0.55 : 1).lineLimit(1)
        }
    }

    private var progressFractions: [(String, Double)] {
        let cal = Calendar.current
        let day = date.timeIntervalSince(cal.startOfDay(for: date)) / 86400
        let weekday = Double((cal.component(.weekday, from: date) + 5) % 7)
        let week = (weekday + day) / 7
        let dom = Double(cal.component(.day, from: date) - 1)
        let dim = Double(cal.range(of: .day, in: .month, for: date)?.count ?? 30)
        let doy = Double(cal.ordinality(of: .day, in: .year, for: date) ?? 1) - 1
        let diy = Double(cal.range(of: .day, in: .year, for: date)?.count ?? 365)
        return [("Day", day), ("Week", week), ("Month", (dom + day) / dim), ("Year", (doy + day) / diy)]
    }

    private var progress: some View {
        let items = progressFractions
        return Group {
            if family == .small {
                ZStack {
                    RingView(fraction: items[0].1, color: ac, track: tc.opacity(0.15), lineWidth: 12 * sf)
                    VStack(spacing: 0) {
                        Text("\(Int(items[0].1 * 100))%").font(f(24, .bold))
                        Text("of today").font(f(10, .medium)).opacity(0.7)
                    }
                }.padding(4)
            } else {
                VStack(alignment: .leading, spacing: family == .large ? 18 : 8) {
                    ForEach(items, id: \.0) { item in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack { Text(item.0).font(f(12, .semibold)); Spacer(); Text("\(Int(item.1 * 100))%").font(f(12, .medium)).opacity(0.7) }
                            Capsule().fill(tc.opacity(0.15)).frame(height: 6 * sf)
                                .overlay(alignment: .leading) { GeometryReader { g in Capsule().fill(ac).frame(width: g.size.width * item.1) } }
                        }
                    }
                }
            }
        }
    }

    private var battery: some View {
        let level = context.batteryLevel
        return VStack(spacing: 6) {
            ZStack {
                RingView(fraction: level ?? 0, color: (level ?? 1) < 0.2 ? .red : ac, track: tc.opacity(0.15), lineWidth: 11 * sf)
                VStack(spacing: 0) {
                    Text(level.map { "\(Int($0 * 100))%" } ?? "—").font(f(22, .bold))
                    if context.batteryCharging { Image(systemName: "bolt.fill").font(.system(size: 11)).foregroundStyle(ac) }
                }
            }
            if family != .small { Text(context.batteryCharging ? "Charging" : "iPhone battery").font(f(11, .medium)).opacity(0.7) }
        }.padding(2)
    }

    private var textView: some View {
        VStack(alignment: vAlign) {
            Spacer(minLength: 0)
            Text(design.text).font(f(family == .small ? 22 : family == .medium ? 28 : 40)).minimumScaleFactor(0.4)
                .multilineTextAlignment(tAlign)
            if !design.subtext.isEmpty { Text(design.subtext).font(f(12, .medium)).foregroundStyle(ac) }
            Spacer(minLength: 0)
        }.frame(maxWidth: .infinity, alignment: design.alignment.frame)
    }

    private var emojiView: some View {
        VStack(spacing: 4) {
            Text(design.emoji.isEmpty ? "✨" : design.emoji).font(.system(size: (family == .small ? 64 : family == .medium ? 76 : 140) * CGFloat(design.fontScale)))
                .minimumScaleFactor(0.3).lineLimit(1)
            if !design.text.isEmpty { Text(design.text).font(f(14)).foregroundStyle(ac) }
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var note: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) { Image(systemName: "note.text").foregroundStyle(ac); Text(design.subtext.isEmpty ? "Note" : design.subtext).foregroundStyle(ac) }
                .font(f(12, .bold)).textCase(.uppercase)
            Text(design.text).font(f(family == .small ? 13 : 15, .medium)).lineSpacing(3).minimumScaleFactor(0.7)
            Spacer(minLength: 0)
        }
    }

    private var fitness: some View {
        let value = context.fitnessValue ?? design.value
        let frac = design.goal > 0 ? min(1, value / design.goal) : 0
        return HStack(spacing: 12) {
            ZStack {
                RingView(fraction: frac, color: ac, track: tc.opacity(0.15), lineWidth: 11 * sf)
                VStack(spacing: 0) {
                    Text(Int(value).formatted()).font(f(22, .bold)).minimumScaleFactor(0.5).lineLimit(1)
                    Text("/ \(Int(design.goal))").font(f(10, .medium)).opacity(0.7)
                }
            }
            .aspectRatio(1, contentMode: .fit)
            if family != .small {
                VStack(alignment: .leading, spacing: 6) {
                    Text(design.text.isEmpty ? "Goal" : design.text).font(f(16, .bold))
                    Text(frac >= 1 ? "Goal reached 🎉" : "\(Int(design.goal - value)) to go").font(f(12, .medium)).opacity(0.75)
                    fitnessButton
                }
                Spacer(minLength: 0)
            }
        }
        .overlay(alignment: .bottomTrailing) { if family == .small { fitnessButton } }
    }

    @ViewBuilder private var fitnessButton: some View {
        let label = Image(systemName: "plus").font(.system(size: 12, weight: .bold)).foregroundStyle(Color.black.opacity(0.85))
            .padding(7).background(ac, in: Circle())
        if context.interactive { Button(intent: AdjustFitnessIntent(amount: 1, base: design.value)) { label }.buttonStyle(.plain) } else { label }
    }

    // MARK: Lock screen
    @ViewBuilder private var lockContent: some View {
        switch (family, design.kind) {
        case (.lockCircular, .battery):
            Gauge(value: context.batteryLevel ?? 0) { Image(systemName: "battery.100") } currentValueLabel: { Text(context.batteryLevel.map { "\(Int($0 * 100))" } ?? "—") }
                .gaugeStyle(.accessoryCircular)
        case (.lockCircular, .progress):
            Gauge(value: progressFractions[0].1) { Text("Day") } currentValueLabel: { Text("\(Int(progressFractions[0].1 * 100))") }.gaugeStyle(.accessoryCircular)
        case (.lockCircular, .fitness):
            let v = context.fitnessValue ?? design.value
            Gauge(value: min(1, v / max(1, design.goal))) { Image(systemName: "figure.run") } currentValueLabel: { Text("\(Int(v))") }.gaugeStyle(.accessoryCircular)
        case (.lockCircular, .countdown):
            ZStack { AccessoryWidgetBackground(); VStack(spacing: -2) { Text("\(max(0, daysLeft))").font(.system(size: 22, weight: .bold, design: .rounded)); Text("days").font(.system(size: 9, weight: .medium)) } }
        case (.lockCircular, .emoji):
            ZStack { AccessoryWidgetBackground(); Text(design.emoji).font(.system(size: 30)) }
        case (.lockCircular, .digitalClock), (.lockCircular, .date):
            ZStack { AccessoryWidgetBackground(); VStack(spacing: -2) { Text(date, format: .dateTime.weekday(.abbreviated)).font(.system(size: 10, weight: .semibold)).textCase(.uppercase); Text(date, format: .dateTime.day()).font(.system(size: 26, weight: .bold, design: .rounded)) } }
        case (.lockCircular, _):
            ZStack { AccessoryWidgetBackground(); AnalogClockFace(date: date, tint: .primary, accent: .primary).padding(6) }
        case (.lockRectangular, .habits):
            VStack(alignment: .leading, spacing: 1) {
                Text("Habits \(design.habits.filter { context.habitsDone.contains($0) }.count)/\(design.habits.count)").font(.headline).widgetAccentable()
                ForEach(design.habits.prefix(2), id: \.self) { Label($0, systemImage: context.habitsDone.contains($0) ? "checkmark.circle.fill" : "circle").font(.caption) }
            }.frame(maxWidth: .infinity, alignment: .leading)
        case (.lockRectangular, .countdown):
            VStack(alignment: .leading) { Text(design.text.isEmpty ? "Countdown" : design.text).font(.headline).widgetAccentable().lineLimit(1); Text("\(max(0, daysLeft)) days left").font(.title3.bold()) }.frame(maxWidth: .infinity, alignment: .leading)
        case (.lockRectangular, .digitalClock), (.lockRectangular, .date), (.lockRectangular, .calendar), (.lockRectangular, .analogClock):
            VStack(alignment: .leading) { Text(date, format: .dateTime.weekday(.wide)).font(.headline).widgetAccentable(); Text(date, format: .dateTime.month(.wide).day()).font(.title3.bold()) }.frame(maxWidth: .infinity, alignment: .leading)
        case (.lockRectangular, .progress):
            VStack(alignment: .leading, spacing: 3) { Text("Today \(Int(progressFractions[0].1 * 100))%").font(.headline).widgetAccentable(); ProgressView(value: progressFractions[0].1) }
        case (.lockRectangular, .battery):
            VStack(alignment: .leading, spacing: 3) { Text("Battery \(context.batteryLevel.map { "\(Int($0 * 100))%" } ?? "—")").font(.headline).widgetAccentable(); ProgressView(value: context.batteryLevel ?? 0) }
        case (.lockRectangular, .fitness):
            let v = context.fitnessValue ?? design.value
            VStack(alignment: .leading, spacing: 3) { Text("\(design.text.isEmpty ? "Goal" : design.text) \(Int(v))/\(Int(design.goal))").font(.headline).widgetAccentable(); ProgressView(value: min(1, v / max(1, design.goal))) }
        case (.lockRectangular, _):
            VStack(alignment: .leading) {
                if design.kind == .emoji { Text(design.emoji).font(.title) }
                Text(design.text).font(.headline).lineLimit(3).minimumScaleFactor(0.7)
                if !design.subtext.isEmpty { Text(design.subtext).font(.caption).widgetAccentable() }
            }.frame(maxWidth: .infinity, alignment: .leading)
        case (.lockInline, .countdown): Text("\(design.text.isEmpty ? "Countdown" : design.text): \(max(0, daysLeft))d")
        case (.lockInline, .battery): Text("Battery \(context.batteryLevel.map { "\(Int($0 * 100))%" } ?? "—")")
        case (.lockInline, .progress): Text("Day \(Int(progressFractions[0].1 * 100))%")
        case (.lockInline, .fitness): Text("\(design.text.isEmpty ? "Goal" : design.text) \(Int(context.fitnessValue ?? design.value))/\(Int(design.goal))")
        case (.lockInline, .digitalClock), (.lockInline, .date), (.lockInline, .calendar), (.lockInline, .analogClock):
            Text(date, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
        case (.lockInline, _): Text(design.kind == .emoji ? "\(design.emoji) \(design.text)" : design.text)
        default: EmptyView()
        }
    }
}

// MARK: - Pieces
struct RingView: View {
    let fraction: Double, color: Color, track: Color, lineWidth: CGFloat
    var body: some View {
        ZStack {
            Circle().stroke(track, lineWidth: lineWidth)
            Circle().trim(from: 0, to: max(0.001, min(1, fraction))).stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)).rotationEffect(.degrees(-90))
        }.padding(lineWidth / 2)
    }
}

struct AnalogClockFace: View {
    let date: Date, tint: Color, accent: Color
    /// Drawn for in-app previews and when a timeline entry carries second resolution.
    /// Home Screen widgets refresh about once a minute, so the second hand advances in steps there.
    var showSeconds = true
    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height)
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let r = s / 2
            let cal = Calendar.current
            let h = Double(cal.component(.hour, from: date) % 12), m = Double(cal.component(.minute, from: date)), sec = Double(cal.component(.second, from: date))
            for i in 0..<12 {
                let a = Double(i) / 12 * 2 * .pi
                let p1 = CGPoint(x: c.x + sin(a) * r * 0.88, y: c.y - cos(a) * r * 0.88)
                let p2 = CGPoint(x: c.x + sin(a) * r * (i % 3 == 0 ? 0.72 : 0.8), y: c.y - cos(a) * r * (i % 3 == 0 ? 0.72 : 0.8))
                var p = Path(); p.move(to: p1); p.addLine(to: p2)
                ctx.stroke(p, with: .color(tint.opacity(i % 3 == 0 ? 0.95 : 0.45)), style: StrokeStyle(lineWidth: max(1.2, s * (i % 3 == 0 ? 0.03 : 0.015)), lineCap: .round))
            }
            func hand(_ angle: Double, _ len: CGFloat, _ w: CGFloat, _ col: Color) {
                var p = Path(); p.move(to: c); p.addLine(to: CGPoint(x: c.x + sin(angle) * r * len, y: c.y - cos(angle) * r * len))
                ctx.stroke(p, with: .color(col), style: StrokeStyle(lineWidth: w, lineCap: .round))
            }
            hand((h + m / 60) / 12 * 2 * .pi, 0.5, max(2, s * 0.05), tint)
            hand((m + sec / 60) / 60 * 2 * .pi, 0.75, max(1.6, s * 0.035), tint)
            if showSeconds {
                hand(sec / 60 * 2 * .pi, 0.82, max(1, s * 0.015), accent)
            }
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - s * 0.035, y: c.y - s * 0.035, width: s * 0.07, height: s * 0.07)), with: .color(accent))
        }
    }
}

struct MonthGrid: View {
    let date: Date, text: Color, accent: Color, fontSize: CGFloat, design: Font.Design, weight: Font.Weight
    @ViewBuilder var body: some View {
        let cal = Calendar.current
        if let start = cal.date(from: cal.dateComponents([.year, .month], from: date)) {
            let first = cal.component(.weekday, from: start)
            let offset = (first - cal.firstWeekday + 7) % 7
            let days = cal.range(of: .day, in: .month, for: date)?.count ?? 30
            let today = cal.component(.day, from: date)
            let symbols = (0..<7).map { cal.veryShortWeekdaySymbols[($0 + cal.firstWeekday - 1) % 7] }
            let cells: [Int?] = Array(repeating: nil, count: offset) + (1...days).map { Optional($0) }
            let rows = stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<min($0 + 7, cells.count)]) }
            Grid(horizontalSpacing: 0, verticalSpacing: fontSize * 0.25) {
                GridRow { ForEach(symbols.indices, id: \.self) { Text(symbols[$0]).font(.system(size: fontSize * 0.85, weight: .semibold, design: design)).opacity(0.5).frame(maxWidth: .infinity) } }
                ForEach(rows.indices, id: \.self) { r in
                    GridRow {
                        ForEach(0..<7, id: \.self) { c in
                            let d: Int? = c < rows[r].count ? rows[r][c] : nil
                            Text(d.map(String.init) ?? "").font(.system(size: fontSize, weight: d == today ? .bold : weight, design: design))
                                .foregroundStyle(d == today ? Color.black.opacity(0.85) : text)
                                .frame(maxWidth: .infinity)
                                .background { if d == today { Circle().fill(accent).frame(width: fontSize * 1.9, height: fontSize * 1.9) } }
                        }
                    }
                }
            }
        }
    }
}

struct CollageTile: View {
    let design: WidgetDesign, index: Int
    private var tileSpec: WallpaperSpec {
        var spec = design.bgWallpaper ?? WallpaperSpec(colors: design.bgColors)
        spec.seed = spec.seed &+ index * 17
        return spec
    }
    var body: some View {
        if !design.photoFiles.isEmpty, let img = SharedStore.loadImage(named: design.photoFiles[index % design.photoFiles.count]) {
            Image(uiImage: img.downscaled(maxDimension: 500)).resizable().scaledToFill()
        } else {
            Image(uiImage: WallpaperRenderer.cached(tileSpec, pixelSize: CGSize(width: 200, height: 200))).resizable().scaledToFill()
        }
    }
}

struct DecorationView: View {
    let kind: DecorationChoice, accent: Color, text: Color
    var body: some View {
        GeometryReader { g in
            switch kind {
            case .none: EmptyView()
            case .dots:
                VStack(spacing: 5) { ForEach(0..<4, id: \.self) { _ in HStack(spacing: 5) { ForEach(0..<4, id: \.self) { _ in Circle().fill(accent.opacity(0.55)).frame(width: 3, height: 3) } } } }
                    .frame(width: g.size.width, height: g.size.height, alignment: .topTrailing).padding(12)
            case .ring:
                Circle().stroke(accent.opacity(0.28), lineWidth: 14).frame(width: g.size.height * 0.8, height: g.size.height * 0.8)
                    .position(x: g.size.width * 0.98, y: g.size.height * 1.0)
            case .line:
                Capsule().fill(accent).frame(width: 3, height: g.size.height * 0.5).position(x: 8, y: g.size.height / 2)
            case .sparkle:
                ZStack {
                    Image(systemName: "sparkle").font(.system(size: 14)).position(x: g.size.width - 18, y: 18)
                    Image(systemName: "sparkle").font(.system(size: 8)).position(x: g.size.width - 36, y: 30)
                    Image(systemName: "sparkle").font(.system(size: 10)).position(x: g.size.width - 16, y: 40)
                }.foregroundStyle(accent)
            case .glow:
                RadialGradient(colors: [accent.opacity(0.45), .clear], center: .bottomTrailing, startRadius: 0, endRadius: max(g.size.width, g.size.height) * 0.8)
            }
        }.allowsHitTesting(false)
    }
}
