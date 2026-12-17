//
// Copyright (c) 2020 Eureka, Inc.
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Trellis is the design system of the demo's fictional plant-care app.
///
/// Content sits on bordered cards over a soft green-gray background. Green
/// marks actions; blue, amber, and clay describe water, light, and problems.
enum Trellis {

  /// The 4-point spacing scale.
  enum Spacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let s: CGFloat = 12
    static let m: CGFloat = 16
    static let l: CGFloat = 20
    static let xl: CGFloat = 24
  }

  /// Continuous corner radii.
  enum Radius {
    static let small: CGFloat = 8
    static let control: CGFloat = 12
    static let card: CGFloat = 16
  }
}

// MARK: - Color

/// A Trellis color token with a light and a dark value.
///
/// It resolves from SwiftUI's color scheme, so a page-level appearance
/// override applies without relaunching. UIKit views use ``uiColor``.
struct TrellisColor: ShapeStyle {

  let name: String
  let light: UInt32
  let dark: UInt32

  func resolve(in environment: EnvironmentValues) -> Color {
    Color(trellisHex: environment.colorScheme == .dark ? dark : light)
  }

  #if canImport(UIKit)
  var uiColor: UIColor {
    UIColor { traits in
      UIColor(Color(trellisHex: traits.userInterfaceStyle == .dark ? dark : light))
    }
  }
  #endif
}

extension ShapeStyle where Self == TrellisColor {

  static var trellisBackground: TrellisColor {
    .init(name: "Background", light: 0xF3F6F2, dark: 0x0F1411)
  }

  /// Cards and fields.
  static var trellisSurface: TrellisColor {
    .init(name: "Surface", light: 0xFFFFFF, dark: 0x1A211C)
  }

  static var trellisSeparator: TrellisColor {
    .init(name: "Separator", light: 0xD8E0D7, dark: 0x344038)
  }

  static var trellisLabel: TrellisColor {
    .init(name: "Label", light: 0x16211A, dark: 0xEEF3EE)
  }

  static var trellisSecondaryLabel: TrellisColor {
    .init(name: "Secondary Label", light: 0x5E6B61, dark: 0x9DAAA0)
  }

  /// Actions and selection.
  static var trellisAccent: TrellisColor {
    .init(name: "Accent", light: 0x1F7A4D, dark: 0x5CC48D)
  }

  static var trellisOnAccent: TrellisColor {
    .init(name: "On Accent", light: 0xFFFFFF, dark: 0x0B1F14)
  }

  static var trellisWater: TrellisColor {
    .init(name: "Water", light: 0x20709F, dark: 0x6DB8E8)
  }

  static var trellisSun: TrellisColor {
    .init(name: "Sun", light: 0x9A5F00, dark: 0xF2B84B)
  }

  /// Overdue care and errors.
  static var trellisClay: TrellisColor {
    .init(name: "Clay", light: 0xB5402A, dark: 0xF08A72)
  }
}

extension Color {

  init(trellisHex hex: UInt32) {
    self.init(
      .sRGB,
      red: Double((hex >> 16) & 0xFF) / 255,
      green: Double((hex >> 8) & 0xFF) / 255,
      blue: Double(hex & 0xFF) / 255
    )
  }
}

// MARK: - Typography

extension Font {

  static let trellisDisplay = Font.system(.largeTitle, design: .rounded).bold()
  static let trellisTitle = Font.system(.title3, design: .rounded).bold()
  static let trellisHeadline = Font.headline
  static let trellisBody = Font.body
  static let trellisDetail = Font.subheadline
  static let trellisCaption = Font.caption.weight(.medium)
}

// MARK: - Surfaces

extension View {

  /// A bordered card. Trellis separates layers with lines, not shadows.
  func trellisCard(padding: CGFloat = Trellis.Spacing.m) -> some View {
    let shape = RoundedRectangle(cornerRadius: Trellis.Radius.card, style: .continuous)
    return self
      .padding(padding)
      .background(.trellisSurface, in: shape)
      .overlay { shape.strokeBorder(.trellisSeparator) }
  }

  /// Gives component previews the Trellis background and margins.
  func trellisCanvas(maxWidth: CGFloat = 420) -> some View {
    frame(maxWidth: maxWidth)
      .padding(Trellis.Spacing.l)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
      .background(.trellisBackground)
  }
}

// MARK: - Token previews

private struct ColorTokensPreview: View {

  private let tokens: [TrellisColor] = [
    .trellisBackground, .trellisSurface, .trellisSeparator,
    .trellisLabel, .trellisSecondaryLabel,
    .trellisAccent, .trellisOnAccent,
    .trellisWater, .trellisSun, .trellisClay,
  ]

  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    VStack(spacing: 0) {
      ForEach(tokens, id: \.name) { token in
        HStack(spacing: Trellis.Spacing.s) {
          RoundedRectangle(cornerRadius: Trellis.Radius.small, style: .continuous)
            .fill(token)
            .frame(width: 56, height: 32)
            .overlay {
              RoundedRectangle(cornerRadius: Trellis.Radius.small, style: .continuous)
                .strokeBorder(.trellisSeparator)
            }
          Text(token.name)
            .font(.trellisBody)
            .foregroundStyle(.trellisLabel)
          Spacer()
          Text(String(format: "#%06X", colorScheme == .dark ? token.dark : token.light))
            .font(.footnote.monospaced())
            .foregroundStyle(.trellisSecondaryLabel)
        }
        .padding(.vertical, Trellis.Spacing.xs)
      }
    }
    .trellisCard()
  }
}

private struct TypographyTokensPreview: View {

  private let styles: [(name: String, font: Font, sample: String)] = [
    ("Display", .trellisDisplay, "Good morning"),
    ("Title", .trellisTitle, "Needs water today"),
    ("Headline", .trellisHeadline, "Monstera"),
    ("Body", .trellisBody, "Water when the top of the soil feels dry."),
    ("Detail", .trellisDetail, "Living room, bright indirect light"),
    ("Caption", .trellisCaption, "Every 7 days"),
  ]

  var body: some View {
    VStack(alignment: .leading, spacing: Trellis.Spacing.m) {
      ForEach(styles, id: \.name) { style in
        VStack(alignment: .leading, spacing: Trellis.Spacing.xxs) {
          Text(style.name)
            .font(.trellisCaption)
            .foregroundStyle(.trellisAccent)
          Text(style.sample)
            .font(style.font)
            .foregroundStyle(.trellisLabel)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
    }
    .trellisCard()
  }
}

#Preview("Tokens - Color") {
  ScrollView {
    ColorTokensPreview()
      .trellisCanvas()
  }
  .background(.trellisBackground)
}

#Preview("Tokens - Typography") {
  TypographyTokensPreview()
    .trellisCanvas()
}
