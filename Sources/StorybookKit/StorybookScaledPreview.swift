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

/// Shows a page's live preview inside a catalog card without letting it receive input
/// or contribute toolbar, title, and color scheme preferences to the catalog.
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
        scaled(_ViewHost(instantiate: makeView))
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
      IsolatedPreviewHost(content: content.background(.background))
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

    func makeUIView(context: Context) -> UIView { makeView() }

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
#endif

#if canImport(UIKit)
  /// The host is not a child view controller, so UIKit never reads its navigation items or style.
  private struct IsolatedPreviewHost<Content: View>: UIViewRepresentable {
    let content: Content

    func makeUIView(context: Context) -> NonInteractiveContainer {
      let host = UIHostingController(rootView: rootView(context))
      host.safeAreaRegions = []
      return NonInteractiveContainer(host: host)
    }

    func updateUIView(_ uiView: NonInteractiveContainer, context: Context) {
      uiView.host.rootView = rootView(context)
    }

    private func rootView(_ context: Context) -> AnyView {
      AnyView(content.environment(\.colorScheme, context.environment.colorScheme))
    }
  }

  private final class NonInteractiveContainer: UIView {
    let host: UIHostingController<AnyView>

    init(host: UIHostingController<AnyView>) {
      self.host = host
      super.init(frame: .zero)
      isUserInteractionEnabled = false
      host.view.backgroundColor = .clear
      host.view.frame = bounds
      host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      addSubview(host.view)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }
  }
#elseif os(macOS)
  private struct IsolatedPreviewHost<Content: View>: NSViewRepresentable {
    let content: Content

    func makeNSView(context: Context) -> NonInteractiveContainer {
      let host = NSHostingView(rootView: rootView(context))
      host.sceneBridgingOptions = []
      host.safeAreaRegions = []
      host.sizingOptions = []
      return NonInteractiveContainer(host: host)
    }

    func updateNSView(_ nsView: NonInteractiveContainer, context: Context) {
      nsView.host.rootView = rootView(context)
    }

    private func rootView(_ context: Context) -> AnyView {
      AnyView(content.environment(\.colorScheme, context.environment.colorScheme))
    }
  }

  private final class NonInteractiveContainer: NSView {
    let host: NSHostingView<AnyView>

    init(host: NSHostingView<AnyView>) {
      self.host = host
      super.init(frame: .zero)
      host.frame = bounds
      host.autoresizingMask = [.width, .height]
      addSubview(host)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }
  }
#endif
