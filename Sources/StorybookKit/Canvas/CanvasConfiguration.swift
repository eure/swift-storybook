import SwiftUI

extension StorybookCanvas {
  /// Artboard dimensions in points and the pixel multiplier used for export.
  public struct Format: Sendable {
    let name: String
    let width: CGFloat
    let height: CGFloat
    let scale: CGFloat

    public init(_ name: String, width: CGFloat, height: CGFloat, scale: CGFloat = 1) {
      precondition([width, height, scale].allSatisfy { $0.isFinite && $0 > 0 })
      precondition(width * scale >= 1 && height * scale >= 1)
      precondition(ceil(width * scale) * ceil(height * scale) <= 32_000_000)
      self.name = name
      self.width = width
      self.height = height
      self.scale = scale
    }

    var dimensions: String {
      "\(Int((width * scale).rounded())) × \(Int((height * scale).rounded()))"
    }
  }

  /// A named SwiftUI surface shared by the editor and its image export.
  public struct Background {
    let name: String
    let content: AnyView

    @MainActor public init(_ name: String, @ViewBuilder content: () -> some View) {
      self.name = name
      self.content = AnyView(content())
    }
  }
}
