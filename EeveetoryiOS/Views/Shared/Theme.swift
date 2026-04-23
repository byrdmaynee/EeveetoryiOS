// Views/Shared/Theme.swift
// Eeveetory — Design System Colors & Styles

import SwiftUI

extension Color {
    static let evBg        = Color(hex: "#0f0f1a")
    static let evCard      = Color(hex: "#1a1a2e")
    static let evBorder    = Color(hex: "#2a2a4a")
    static let evPurple    = Color(hex: "#c77dff")
    static let evSubtext   = Color(hex: "#9988bb")
    static let evMuted     = Color(hex: "#44334d")
    static let evGreen     = Color(hex: "#06d6a0")
    static let evRed       = Color(hex: "#ff6b6b")
    static let evYellow    = Color(hex: "#ffd166")
    static let evBlue      = Color(hex: "#4cc9f0")
    static let evOrange    = Color(hex: "#f8961e")

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:(a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(.sRGB,
                  red:     Double(r) / 255,
                  green:   Double(g) / 255,
                  blue:    Double(b) / 255,
                  opacity: Double(a) / 255)
    }
}

// ── Reusable UI components ────────────────────────────────────────────────────

struct EVTextField: View {
    let placeholder: String
    @Binding var text: String
    var isSecure = false
    var keyboardType: UIKeyboardType = .default
    var autocapitalization: TextInputAutocapitalization = .never

    var body: some View {
        Group {
            if isSecure {
                SecureField(placeholder, text: $text)
            } else {
                TextField(placeholder, text: $text)
                    .keyboardType(keyboardType)
            }
        }
        .textInputAutocapitalization(autocapitalization)
        .autocorrectionDisabled()
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color.evCard)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.evBorder, lineWidth: 1.5))
        .cornerRadius(12)
    }
}

struct EVButton: View {
    let title: String
    var loading = false
    var style: Style = .primary
    let action: () -> Void

    enum Style { case primary, secondary, destructive }

    var body: some View {
        Button(action: action) {
            ZStack {
                if loading {
                    ProgressView().tint(style == .secondary ? Color.evPurple : .white)
                } else {
                    Text(title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(style == .secondary ? Color.evPurple : .white)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(bgColor)
            .overlay(RoundedRectangle(cornerRadius: 14)
                .stroke(borderColor, lineWidth: style == .secondary ? 1.5 : 0))
            .cornerRadius(14)
        }
        .disabled(loading)
        .opacity(loading ? 0.6 : 1)
    }

    var bgColor: Color {
        switch style {
        case .primary:     return .evPurple
        case .secondary:   return .clear
        case .destructive: return Color.evRed.opacity(0.12)
        }
    }

    var borderColor: Color {
        switch style {
        case .primary:     return .clear
        case .secondary:   return Color.evPurple.opacity(0.4)
        case .destructive: return Color.evRed.opacity(0.4)
        }
    }
}

struct ErrorBanner: View {
    let message: String
    var body: some View {
        if !message.isEmpty {
            Text(message)
                .font(.system(size: 13))
                .foregroundStyle(Color.evRed)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.evRed.opacity(0.1))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.evRed.opacity(0.3), lineWidth: 1))
                .cornerRadius(8)
        }
    }
}

struct SectionLabel: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Color.evSubtext)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// ── Async image with cache ────────────────────────────────────────────────────

struct CachedAsyncImage: View {
    let url: String
    var body: some View {
        AsyncImage(url: URL(string: url)) { phase in
            switch phase {
            case .success(let img): img.resizable().aspectRatio(contentMode: .fit)
            case .failure:          Color.evCard.overlay(Text("🃏").font(.title))
            default:                Color.evCard.overlay(ProgressView().tint(.evPurple))
            }
        }
    }
}

struct RarityBadge: View {
    let rarity: String
    var body: some View {
        let color = rarityColor(rarity)
        Text(rarity)
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(color)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(color.opacity(0.15))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(color.opacity(0.4), lineWidth: 1))
            .cornerRadius(4)
    }

    func rarityColor(_ rarity: String) -> Color {
        switch rarity {
        case "Common":        return .evSubtext
        case "Uncommon":      return .evGreen
        case "Rare":          return .evBlue
        case "Rare Holo":     return .evPurple
        case "Rare Ultra":    return .evYellow
        case "Rare Secret":   return .evRed
        case "Amazing Rare":  return .evRed
        case "Rare Rainbow":  return Color(hex: "#ff9ef5")
        case "Promo":         return .evOrange
        default:              return .evSubtext
        }
    }
}
