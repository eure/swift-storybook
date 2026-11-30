import SwiftUI

#if canImport(UIKit)
  import UIKit
#elseif os(macOS)
  import AppKit
#endif

/// Lays out live content in a fixed canvas and scales it to the proposed width.
///
/// The content always sees the canvas size, so narrow and wide cells show the same composition.
struct StorybookScaledPreview<Content: View>: View {

  let canvasSize: CGSize
  let content: Content

  init(canvasSize: CGSize, @ViewBuilder content: () -> Content) {
    self.canvasSize = canvasSize
    self.content = content()
  }

  var body: some View {
    Color.clear
      .aspectRatio(canvasSize.width / canvasSize.height, contentMode: .fit)
      .overlay {
        GeometryReader { proxy in
          content
            .frame(width: canvasSize.width, height: canvasSize.height)
            .clipped()
            .scaleEffect(proxy.size.width / canvasSize.width, anchor: .topLeading)
        }
      }
      .clipped()
  }
}

/// Shows a page's live preview inside a catalog card without letting it receive input.
struct StorybookThumbnailPreview: View {

  static let canvasSize = CGSize(width: 480, height: 360)

  let page: BookPage

  var body: some View {
    switch page.viewPortPreview() {
    case .viewport(let makeView):
      scaled(makeView())
    #if canImport(UIKit)
      case .uiView(let makeView):
        scaled(ThumbnailNativeView(makeView: makeView))
    #elseif os(macOS)
      case .nsView(let makeView):
        scaled(ThumbnailNativeView(makeView: makeView))
    #endif
    case .presentedViewController:
      // The catalog must never present controllers over the user's UI.
      placeholder
    case .unsupported:
      placeholder
    }
  }

  private func scaled(_ content: some View) -> some View {
    StorybookScaledPreview(canvasSize: Self.canvasSize) {
      content.background(.background)
    }
    .allowsHitTesting(false)
  }

  private var placeholder: some View {
    Color.clear
      .aspectRatio(Self.canvasSize.width / Self.canvasSize.height, contentMode: .fit)
      .overlay {
        VStack(spacing: 8) {
          Image(systemName: "photo")
          Text("Open to Preview").font(.caption)
        }
        .foregroundStyle(.secondary)
      }
  }
}

#if canImport(UIKit)
  private struct ThumbnailNativeView: UIViewRepresentable {
    let makeView: @MainActor () -> UIView

    func makeUIView(context: Context) -> UIView {
      let view = makeView()
      view.isUserInteractionEnabled = false
      return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIView, context: Context) -> CGSize? {
      let limit = proposal.replacingUnspecifiedDimensions(by: StorybookThumbnailPreview.canvasSize)
      if containsScrollView(uiView) {
        return limit
      }
      let fitted = uiView.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
      let natural = uiView.sizeThatFits(limit)
      func dimension(_ values: CGFloat..., limit: CGFloat) -> CGFloat {
        min(values.first { $0.isFinite && $0 > 0 } ?? limit, limit)
      }
      return CGSize(
        width: dimension(fitted.width, natural.width, uiView.bounds.width, limit: limit.width),
        height: dimension(fitted.height, natural.height, uiView.bounds.height, limit: limit.height)
      )
    }

    private func containsScrollView(_ view: UIView) -> Bool {
      view is UIScrollView || view.subviews.contains(where: containsScrollView)
    }
  }
#elseif os(macOS)
  private struct ThumbnailNativeView: NSViewRepresentable {
    let makeView: @MainActor () -> NSView

    func makeNSView(context: Context) -> NonInteractiveContainer {
      NonInteractiveContainer(contentView: makeView())
    }

    func updateNSView(_ nsView: NonInteractiveContainer, context: Context) {}
  }

  private final class NonInteractiveContainer: NSView {
    init(contentView: NSView) {
      super.init(frame: .zero)
      contentView.frame = bounds
      contentView.autoresizingMask = [.width, .height]
      addSubview(contentView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }
  }
#endif
