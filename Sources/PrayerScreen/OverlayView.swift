import SwiftUI

// MARK: - Models

struct DuePrayer: Identifiable, Equatable {
    let prayer: Prayer
    let time: Date

    var id: String { "\(prayer.rawValue)-\(Int(time.timeIntervalSince1970))" }
}

final class ChecklistModel: ObservableObject {
    let entries: [DuePrayer]
    @Published var checked: Set<String> = []

    init(entries: [DuePrayer]) {
        self.entries = entries
    }

    func isChecked(_ entry: DuePrayer) -> Bool {
        checked.contains(entry.id)
    }

    func toggle(_ entry: DuePrayer) {
        if checked.contains(entry.id) {
            checked.remove(entry.id)
        } else {
            checked.insert(entry.id)
        }
    }

    var allChecked: Bool {
        entries.allSatisfy { checked.contains($0.id) }
    }
}

// MARK: - Shapes

struct CrescentShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addEllipse(in: rect)
        let innerRadius = rect.width * 0.54
        let innerCenter = CGPoint(x: rect.minX + rect.width * 0.80,
                                  y: rect.minY + rect.height * 0.32)
        path.addEllipse(in: CGRect(x: innerCenter.x - innerRadius,
                                   y: innerCenter.y - innerRadius,
                                   width: innerRadius * 2,
                                   height: innerRadius * 2))
        return path
    }
}

// MARK: - Palette

private enum Palette {
    static let goldBright = Color(red: 1.0, green: 0.93, blue: 0.78)
    static let gold = Color(red: 0.94, green: 0.79, blue: 0.52)
    static let goldDeep = Color(red: 0.72, green: 0.51, blue: 0.22)
    static let ink = Color(red: 0.16, green: 0.11, blue: 0.04)
    static let midnight = Color(red: 0.025, green: 0.035, blue: 0.06)

    static let headline = LinearGradient(colors: [goldBright, gold, goldDeep],
                                         startPoint: .top, endPoint: .bottom)
    static let motif = LinearGradient(colors: [goldBright, gold, goldDeep],
                                      startPoint: .topLeading, endPoint: .bottomTrailing)
    static let button = LinearGradient(colors: [Color(red: 0.99, green: 0.87, blue: 0.63),
                                               Color(red: 0.90, green: 0.68, blue: 0.32)],
                                      startPoint: .topLeading, endPoint: .bottomTrailing)
}

// MARK: - Motif

struct CrescentStarMotif: View {
    var twinkle = false

    var body: some View {
        Image(systemName: "moon.stars.fill")
            .font(.system(size: 58, weight: .regular))
            .foregroundStyle(Palette.motif)
            .shadow(color: Palette.gold.opacity(0.55), radius: 18)
            .opacity(twinkle ? 1.0 : 0.86)
            .scaleEffect(twinkle ? 1.0 : 0.97)
            .frame(width: 92, height: 92)
    }
}

// MARK: - Ornament

struct OrnamentDivider: View {
    var width: CGFloat = 280

    var body: some View {
        HStack(spacing: 14) {
            line
            Rectangle()
                .fill(Palette.gold)
                .frame(width: 7, height: 7)
                .rotationEffect(.degrees(45))
                .opacity(0.9)
            line
        }
        .frame(width: width)
    }

    private var line: some View {
        LinearGradient(colors: [.clear, Palette.gold.opacity(0.7)], startPoint: .leading, endPoint: .trailing)
            .frame(height: 1)
    }
}

// MARK: - Button style

struct PrayerButtonStyle: ButtonStyle {
    var active = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Palette.ink)
            .background {
                Capsule(style: .continuous)
                    .fill(Palette.button)
                    .overlay {
                        Capsule(style: .continuous)
                            .fill(LinearGradient(colors: [.white.opacity(0.35), .clear],
                                                 startPoint: .top, endPoint: .center))
                    }
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(Color.white.opacity(0.45), lineWidth: 1)
                    }
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(Palette.goldDeep.opacity(0.35), lineWidth: 1)
                            .padding(3)
                    }
                    .shadow(color: Palette.gold.opacity(active ? (configuration.isPressed ? 0.25 : 0.55) : 0),
                            radius: configuration.isPressed ? 10 : 30,
                            x: 0, y: configuration.isPressed ? 4 : 10)
            }
            .scaleEffect(configuration.isPressed ? 0.965 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.62), value: configuration.isPressed)
    }
}

// MARK: - Checklist row

struct ChecklistRow: View {
    let entry: DuePrayer
    let timeZone: TimeZone
    let isChecked: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Text(entry.prayer.arabicName)
                    .font(.custom("Amiri", size: 30))
                    .foregroundStyle(Palette.goldBright)
                Text(OverlayView.timeString(entry.time, in: timeZone))
                    .font(.custom("Amiri", size: 24))
                    .foregroundStyle(Palette.gold.opacity(0.7))
                Spacer(minLength: 20)
                checkControl
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .environment(\.layoutDirection, .rightToLeft)
        .accessibilityLabel("\(entry.prayer.englishName) \(isChecked ? "marked as prayed" : "not prayed")")
    }

    private var checkControl: some View {
        HStack(spacing: 9) {
            ZStack {
                Circle()
                    .strokeBorder(Palette.gold.opacity(0.55), lineWidth: 1.2)
                    .frame(width: 24, height: 24)
                    .opacity(isChecked ? 0 : 1)
                if isChecked {
                    Circle()
                        .fill(Palette.motif)
                        .frame(width: 24, height: 24)
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Palette.ink)
                }
            }
            Text("صليت")
                .font(.custom("Reem Kufi", size: 16))
                .foregroundStyle(isChecked ? Palette.goldBright : Palette.gold.opacity(0.8))
        }
        .padding(.horizontal, 14)
        .frame(height: 40)
        .background {
            Capsule().fill(isChecked ? Palette.gold.opacity(0.16) : Color.white.opacity(0.03))
        }
        .overlay {
            Capsule().strokeBorder(isChecked ? Palette.gold.opacity(0.6) : Palette.gold.opacity(0.25), lineWidth: 1)
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isChecked)
    }
}

// MARK: - Overlay

final class OverlayAnimator: ObservableObject {
    @Published var appeared = false
    @Published var twinkle = false
}

struct OverlayView: View {
    let entries: [DuePrayer]
    let timeZone: TimeZone
    let isPreview: Bool
    @ObservedObject var model: ChecklistModel
    let onComplete: () -> Void

    @StateObject private var animator = OverlayAnimator()

    private var single: DuePrayer? {
        entries.count == 1 ? entries[0] : nil
    }

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            ZStack {
                // Tint over the real backdrop blur.
                Palette.midnight.opacity(0.55)
                LinearGradient(colors: [Color.black.opacity(0.55), Palette.midnight.opacity(0.78)],
                               startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [Palette.gold.opacity(0.13), .clear],
                               center: .center,
                               startRadius: 10,
                               endRadius: min(size.width, size.height) * 0.72)
                RadialGradient(colors: [.clear, .black.opacity(0.6)],
                               center: .center,
                               startRadius: min(size.width, size.height) * 0.28,
                               endRadius: max(size.width, size.height) * 0.78)

                // Watermark crescent.
                CrescentShape()
                    .fill(Palette.motif, style: FillStyle(eoFill: true))
                    .frame(width: size.height * 0.9, height: size.height * 0.9)
                    .opacity(0.035)
                    .offset(x: -size.width * 0.3, y: -size.height * 0.18)

                // Hairline frame.
                Rectangle()
                    .strokeBorder(Palette.gold.opacity(0.14), lineWidth: 1)
                    .padding(30)

                content
                    .padding(40)
                    .frame(maxWidth: 1100)
                    .opacity(animator.appeared ? 1 : 0)
                    .scaleEffect(animator.appeared ? 1 : 0.975)
                    .offset(y: animator.appeared ? 0 : 14)
            }
            .frame(width: size.width, height: size.height)
            .ignoresSafeArea()
            .onAppear {
                withAnimation(.easeOut(duration: 0.9)) { animator.appeared = true }
                withAnimation(.easeInOut(duration: 3.4).repeatForever(autoreverses: true)) { animator.twinkle = true }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let single {
            singleContent(single)
        } else {
            checklistContent
        }
    }

    // MARK: Single prayer

    private func singleContent(_ entry: DuePrayer) -> some View {
        VStack(spacing: 0) {
            CrescentStarMotif(twinkle: animator.twinkle)
                .padding(.bottom, 30)

            Text("حان وقت الصلاة")
                .font(.custom("Amiri", size: 96))
                .foregroundStyle(Palette.headline)
                .shadow(color: Palette.gold.opacity(0.35), radius: 26, x: 0, y: 6)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.bottom, 16)

            OrnamentDivider()
                .padding(.bottom, 30)

            HStack(alignment: .firstTextBaseline, spacing: 24) {
                Text(entry.prayer.arabicName)
                    .font(.custom("Amiri", size: 48))
                    .foregroundStyle(Palette.goldBright)
                Text(Self.timeString(entry.time, in: timeZone))
                    .font(.custom("Amiri", size: 40))
                    .foregroundStyle(Palette.gold.opacity(0.85))
            }
            .shadow(color: Palette.gold.opacity(0.25), radius: 14)
            .padding(.bottom, 6)

            Text("It’s time for \(entry.prayer.englishName)")
                .font(.system(size: 15, weight: .regular, design: .serif))
                .italic()
                .kerning(1.1)
                .foregroundStyle(.white.opacity(0.6))
                .padding(.bottom, 50)

            Button(action: onComplete) {
                VStack(spacing: 2) {
                    Text("صليت")
                        .font(.custom("Reem Kufi", size: 40))
                    Text("I prayed")
                        .font(.system(size: 12, weight: .semibold))
                        .kerning(2.4)
                        .opacity(0.62)
                }
                .frame(width: 340, height: 100)
                .contentShape(Capsule())
            }
            .buttonStyle(PrayerButtonStyle())
        }
    }

    // MARK: Catch-up checklist

    private var checklistContent: some View {
        VStack(spacing: 0) {
            CrescentStarMotif(twinkle: animator.twinkle)
                .padding(.bottom, 18)

            Text("حان وقت الصلاة")
                .font(.custom("Amiri", size: 76))
                .foregroundStyle(Palette.headline)
                .shadow(color: Palette.gold.opacity(0.35), radius: 22, x: 0, y: 5)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.bottom, 12)

            Text("صلوات اليوم")
                .font(.custom("Amiri", size: 24))
                .foregroundStyle(Palette.gold.opacity(0.75))
                .padding(.bottom, 16)

            OrnamentDivider(width: 240)
                .padding(.bottom, 22)

            VStack(spacing: 0) {
                ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                    ChecklistRow(entry: entry,
                                 timeZone: timeZone,
                                 isChecked: model.isChecked(entry)) {
                        model.toggle(entry)
                    }
                    if index < entries.count - 1 {
                        Rectangle()
                            .fill(Palette.gold.opacity(0.12))
                            .frame(height: 1)
                            .padding(.horizontal, 22)
                    }
                }
            }
            .frame(width: 540)
            .background {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(Color.black.opacity(0.28))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(Palette.gold.opacity(0.18), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.35), radius: 24, y: 12)
            .padding(.bottom, 22)

            Text("Check each prayer once you have prayed it")
                .font(.system(size: 13, weight: .regular, design: .serif))
                .italic()
                .kerning(0.8)
                .foregroundStyle(.white.opacity(0.55))
                .padding(.bottom, 24)

            Button {
                guard model.allChecked else { return }
                onComplete()
            } label: {
                VStack(spacing: 2) {
                    Text("صليت")
                        .font(.custom("Reem Kufi", size: 36))
                    Text("I prayed")
                        .font(.system(size: 12, weight: .semibold))
                        .kerning(2.4)
                        .opacity(0.62)
                }
                .frame(width: 320, height: 92)
                .contentShape(Capsule())
            }
            .buttonStyle(PrayerButtonStyle(active: model.allChecked))
            .disabled(!model.allChecked)
            .opacity(model.allChecked ? 1 : 0.38)
            .animation(.easeInOut(duration: 0.3), value: model.allChecked)
        }
    }

    static func timeString(_ date: Date, in timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}
