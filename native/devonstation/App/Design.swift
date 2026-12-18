import SwiftUI

struct StationPalette {
    let scheme: ColorScheme

    var canvas: Color { color(dark: 0x090E17, light: 0xF4F6FA) }
    var navigation: Color { color(dark: 0x0C1320, light: 0xE9EEF5) }
    var surface: Color { color(dark: 0x111A28, light: 0xFFFFFF) }
    var raised: Color { color(dark: 0x162131, light: 0xEDF3FA) }
    var text: Color { color(dark: 0xEFF4FB, light: 0x142235) }
    var secondary: Color { color(dark: 0xA0ADBD, light: 0x54667A) }
    var accent: Color { color(dark: 0x92CAFF, light: 0x1459A4) }
    var accentLabel: Color { color(dark: 0x090E17, light: 0xFFFFFF) }

    private func color(dark: UInt32, light: UInt32) -> Color {
        let value = scheme == .dark ? dark : light
        return Color(red: Double((value >> 16) & 255) / 255,
                     green: Double((value >> 8) & 255) / 255,
                     blue: Double(value & 255) / 255)
    }
}

struct StationPage<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var size
    let title: String
    let subtitle: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        let palette = StationPalette(scheme: scheme)
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(title)
                        .font(.largeTitle.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    Text(subtitle).font(.subheadline).foregroundStyle(palette.secondary)
                }
                content()
            }
            .frame(maxWidth: 1080, alignment: .leading)
            .padding(size.isAccessibilitySize ? 16 : 22)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(palette.text)
        .background(palette.canvas)
        #if os(macOS)
        .navigationTitle(title)
        #else
        .navigationTitle("DevonStation")
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

struct StationCard<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    var elevated = false
    @ViewBuilder let content: () -> Content

    var body: some View {
        let palette = StationPalette(scheme: scheme)
        let shape = RoundedRectangle(cornerRadius: 18)
        VStack(alignment: .leading, spacing: 12, content: content)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(elevated ? palette.raised : palette.surface, in: shape)
            .overlay { shape.strokeBorder(palette.secondary.opacity(0.18)).allowsHitTesting(false) }
    }
}

struct SectionTitle: View {
    let title: String
    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title).font(.title3.weight(.semibold)).accessibilityAddTraits(.isHeader)
    }
}

struct StationRow: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    let subtitle: String
    let symbol: String

    var body: some View {
        let palette = StationPalette(scheme: scheme)
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.body.weight(.medium))
                .foregroundStyle(palette.accent)
                .frame(width: 36, height: 36)
                .background(palette.raised, in: RoundedRectangle(cornerRadius: 10))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).foregroundStyle(palette.text)
                Text(subtitle).font(.subheadline).foregroundStyle(palette.secondary)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                .foregroundStyle(palette.secondary)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

struct SourceLabel: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    var symbol = "info.circle"

    var body: some View {
        Label(title, systemImage: symbol)
            .font(.subheadline)
            .foregroundStyle(StationPalette(scheme: scheme).secondary)
    }
}

struct StationEmpty: View {
    let title: String
    let symbol: String
    let message: String

    var body: some View {
        ContentUnavailableView(title, systemImage: symbol, description: Text(message))
    }
}
