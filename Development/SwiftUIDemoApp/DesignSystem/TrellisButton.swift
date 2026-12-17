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

/// Trellis's rounded-rectangle buttons.
///
/// Buttons hug their label. Use `isWide` for the one action that closes a
/// form or a detail screen.
struct TrellisButtonStyle: ButtonStyle {

  enum Kind: CaseIterable {
    /// The most important action on a screen.
    case primary
    case tinted
    case destructive
  }

  let kind: Kind
  var isWide = false

  @Environment(\.isEnabled) private var isEnabled
  @Environment(\.controlSize) private var controlSize

  func makeBody(configuration: Configuration) -> some View {
    let shape = RoundedRectangle(cornerRadius: Trellis.Radius.control, style: .continuous)
    configuration.label
      .font(controlSize == .small ? .subheadline.weight(.semibold) : .trellisHeadline)
      .lineLimit(1)
      .foregroundStyle(foreground)
      .padding(.horizontal, controlSize == .small ? Trellis.Spacing.s : Trellis.Spacing.l)
      .frame(maxWidth: isWide ? .infinity : nil)
      .frame(minHeight: minHeight)
      .background {
        if kind == .primary {
          shape.fill(.trellisAccent)
        } else {
          shape.fill(foreground.opacity(0.14))
        }
      }
      .contentShape(shape)
      .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.4)
      .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
  }

  private var minHeight: CGFloat {
    switch controlSize {
    case .mini, .small:
      return 34
    case .large, .extraLarge:
      return 52
    default:
      return 44
    }
  }

  private var foreground: TrellisColor {
    switch kind {
    case .primary:
      return .trellisOnAccent
    case .tinted:
      return .trellisAccent
    case .destructive:
      return .trellisClay
    }
  }
}

extension ButtonStyle where Self == TrellisButtonStyle {

  static func trellis(_ kind: TrellisButtonStyle.Kind, isWide: Bool = false) -> Self {
    TrellisButtonStyle(kind: kind, isWide: isWide)
  }
}

#Preview("Button - Styles") {
  VStack(alignment: .leading, spacing: Trellis.Spacing.s) {
    Button("Mark as watered", systemImage: "drop.fill") {}
      .buttonStyle(.trellis(.primary))
    Button("Reschedule", systemImage: "calendar") {}
      .buttonStyle(.trellis(.tinted))
    Button("Remove plant", systemImage: "trash") {}
      .buttonStyle(.trellis(.destructive))
    Button("Save plant") {}
      .buttonStyle(.trellis(.primary, isWide: true))
  }
  .frame(maxWidth: .infinity, alignment: .leading)
  .trellisCanvas()
}

#Preview("Button - Sizes") {
  VStack(alignment: .leading, spacing: Trellis.Spacing.l) {
    ForEach(TrellisButtonStyle.Kind.allCases, id: \.self) { kind in
      HStack(spacing: Trellis.Spacing.s) {
        Button("Small") {}
          .controlSize(.small)
        Button("Regular") {}
        Button("Large") {}
          .controlSize(.large)
      }
      .buttonStyle(.trellis(kind))
    }
  }
  .frame(maxWidth: .infinity, alignment: .leading)
  .trellisCanvas()
}

#Preview("Button - Disabled") {
  HStack(spacing: Trellis.Spacing.s) {
    Button("Save") {}
      .buttonStyle(.trellis(.primary))
    Button("Skip") {}
      .buttonStyle(.trellis(.tinted))
    Button("Remove") {}
      .buttonStyle(.trellis(.destructive))
  }
  .disabled(true)
  .frame(maxWidth: .infinity, alignment: .leading)
  .trellisCanvas()
}
