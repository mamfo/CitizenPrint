import SwiftUI
import AppKit

// MARK: - Marca mamfo.net

extension Color {
    /// Laranja da marca (#FF6A00).
    static let brandOrange = Color(red: 1.0, green: 0.416, blue: 0.0)
    /// Azul da marca (#2E6BFF).
    static let brandBlue = Color(red: 0.18, green: 0.42, blue: 1.0)
    /// Azul profundo da marca (#0B3FC0).
    static let brandDeepBlue = Color(red: 0.043, green: 0.247, blue: 0.753)
    /// Azul escuro do texto "mamfo" (#0B2E6B em fundo claro; azul-claro em fundo escuro).
    static let brandNavy = Color(nsColor: NSColor(name: nil) { appearance in
        let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        return isDark
            ? NSColor(red: 0.91, green: 0.94, blue: 1.00, alpha: 1)
            : NSColor(red: 0.043, green: 0.18, blue: 0.42, alpha: 1)
    })
}

extension LinearGradient {
    /// Gradiente azul da marca usado nos botões principais.
    static let brandButton = LinearGradient(
        colors: [Color.brandBlue, Color.brandDeepBlue],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

/// Símbolo da marca mamfo.net: quadrado arredondado com gradiente azul → laranja,
/// brilho superior e o "M" branco (o mesmo desenho de `logo-mark.svg` do site).
struct BrandMarkView: View {
    var size: CGFloat = 24

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 17 / 64, style: .continuous)
                .fill(LinearGradient(
                    stops: [
                        .init(color: .brandBlue, location: 0),
                        .init(color: .brandDeepBlue, location: 0.5),
                        .init(color: .brandOrange, location: 1)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
            RoundedRectangle(cornerRadius: size * 17 / 64, style: .continuous)
                .fill(LinearGradient(
                    colors: [.white.opacity(0.35), .white.opacity(0)],
                    startPoint: .top,
                    endPoint: UnitPoint(x: 0.5, y: 0.55)
                ))
            BrandMShape()
                .stroke(Color.white, style: StrokeStyle(lineWidth: size * 7 / 64, lineCap: .round, lineJoin: .round))
                .padding(0)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Traço do "M" nas coordenadas do viewBox 64×64 da marca (M18 45 V22 L32 37 L46 22 V45).
private struct BrandMShape: Shape {
    func path(in rect: CGRect) -> Path {
        let unit = rect.width / 64
        var path = Path()
        path.move(to: CGPoint(x: 18 * unit, y: 45 * unit))
        path.addLine(to: CGPoint(x: 18 * unit, y: 22 * unit))
        path.addLine(to: CGPoint(x: 32 * unit, y: 37 * unit))
        path.addLine(to: CGPoint(x: 46 * unit, y: 22 * unit))
        path.addLine(to: CGPoint(x: 46 * unit, y: 45 * unit))
        return path
    }
}

/// Logótipo textual da marca: símbolo + "mamfo.net" (com ".net" em laranja) + "SOFTWARE".
struct BrandLockup: View {
    var markSize: CGFloat = 26
    var showSoftware: Bool = true

    var body: some View {
        HStack(spacing: markSize * 0.36) {
            BrandMarkView(size: markSize)
            VStack(alignment: .leading, spacing: -1) {
                HStack(spacing: 0) {
                    Text("mamfo").foregroundStyle(Color.brandNavy)
                    Text(".net").foregroundStyle(Color.brandOrange)
                }
                .font(.system(size: markSize * 0.60, weight: .heavy, design: .rounded))
                .tracking(-0.2)

                if showSoftware {
                    Text("SOFTWARE")
                        .font(.system(size: markSize * 0.26, weight: .bold))
                        .tracking(markSize * 0.085)
                        .foregroundStyle(.secondary)
                        .padding(.top, 1)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("mamfo.net Software")
    }
}

/// Rodapé de marca usado em janelas e painéis: símbolo pequeno + "© 2026 mamfo.net Software".
struct BrandCredit: View {
    var body: some View {
        HStack(spacing: 6) {
            BrandMarkView(size: 14)
            Text("© 2026 mamfo.net Software")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}
