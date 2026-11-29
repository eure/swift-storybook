#if canImport(UIKit) && !targetEnvironment(macCatalyst)
import SwiftUI
import UIKit

@MainActor
final class FullscreenControlOverlayViewController: UIViewController {

  private static let diameter: CGFloat = 56
  private static let margin: CGFloat = 12

  private let onReturnToCatalog: @MainActor () -> Void
  private let control = UIView()
  private lazy var animator = FloatingViewAnimator(view: control)
  private var dragOffset = CGPoint.zero
  private var isDragging = false
  private var hasPosition = false
  private var lastBounds: CGRect?
  private var lastSafeAreaInsets = FullscreenControlMotion.Insets(
    top: 0,
    left: 0,
    bottom: 0,
    right: 0
  )
  private var lastKeyboardTop: CGFloat?

  init(onReturnToCatalog: @escaping @MainActor () -> Void) {
    self.onReturnToCatalog = onReturnToCatalog
    super.init(nibName: nil, bundle: nil)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func loadView() {
    let container = FullscreenControlPassthroughView()
    view = container

    control.bounds.size = CGSize(width: Self.diameter, height: Self.diameter)
    container.addSubview(control)
    container.controlView = control

    let hosting = UIHostingController(
      rootView: FullscreenControlMenu(
        diameter: Self.diameter,
        onReturnToCatalog: onReturnToCatalog
      )
    )
    hosting.safeAreaRegions = []
    let hostedView = hosting.view!
    hostedView.backgroundColor = .clear
    hostedView.translatesAutoresizingMaskIntoConstraints = false
    addChild(hosting)
    control.addSubview(hostedView)

    NSLayoutConstraint.activate([
      hostedView.leadingAnchor.constraint(equalTo: control.leadingAnchor),
      hostedView.trailingAnchor.constraint(equalTo: control.trailingAnchor),
      hostedView.topAnchor.constraint(equalTo: control.topAnchor),
      hostedView.bottomAnchor.constraint(equalTo: control.bottomAnchor),
    ])
    hosting.didMove(toParent: self)

    let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
    pan.maximumNumberOfTouches = 1
    pan.cancelsTouchesInView = true
    control.addGestureRecognizer(pan)
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .clear
    view.isOpaque = false
    view.keyboardLayoutGuide.followsUndockedKeyboard = false
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()

    let safeAreaInsets = resolvedSafeAreaInsets
    let keyboardTop = visibleKeyboardTop
    guard lastBounds != view.bounds ||
      lastSafeAreaInsets != safeAreaInsets ||
      lastKeyboardTop != keyboardTop
    else {
      return
    }

    lastBounds = view.bounds
    lastSafeAreaInsets = safeAreaInsets
    lastKeyboardTop = keyboardTop

    let bounds = centerBounds(safeAreaInsets: safeAreaInsets, keyboardTop: keyboardTop)
    if hasPosition == false {
      control.center = CGPoint(x: bounds.maxX, y: bounds.maxY)
      hasPosition = true
    } else {
      animator.stop()
      if isDragging {
        control.center = FullscreenControlMotion.clamp(control.center, to: bounds)
      } else {
        let target = FullscreenControlMotion.snapTarget(
          projectedPosition: control.center,
          centerBounds: bounds
        )
        animator.relayout(to: target)
      }
    }
  }

  override func viewSafeAreaInsetsDidChange() {
    super.viewSafeAreaInsetsDidChange()
    view.setNeedsLayout()
  }

  @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
    switch gesture.state {
    case .began:
      animator.stop()
      let location = gesture.location(in: view)
      dragOffset = CGPoint(
        x: control.center.x - location.x,
        y: control.center.y - location.y
      )
      isDragging = true
    case .changed:
      let location = gesture.location(in: view)
      let proposed = CGPoint(
        x: location.x + dragOffset.x,
        y: location.y + dragOffset.y
      )
      control.center = FullscreenControlMotion.clamp(
        proposed,
        to: centerBounds(safeAreaInsets: resolvedSafeAreaInsets, keyboardTop: visibleKeyboardTop)
      )
    case .ended:
      isDragging = false
      settle(velocity: gesture.velocity(in: view))
    case .cancelled:
      isDragging = false
      settle(velocity: .zero)
    case .failed, .possible:
      break
    @unknown default:
      break
    }
  }

  private var resolvedSafeAreaInsets: FullscreenControlMotion.Insets {
    let insets = view.safeAreaInsets
    return .init(
      top: insets.top,
      left: insets.left,
      bottom: insets.bottom,
      right: insets.right
    )
  }

  private var visibleKeyboardTop: CGFloat? {
    let frame = view.keyboardLayoutGuide.layoutFrame
    guard frame.height > 0,
      frame.minY < view.bounds.maxY
    else {
      return nil
    }
    return frame.minY
  }

  private func centerBounds(
    safeAreaInsets: FullscreenControlMotion.Insets,
    keyboardTop: CGFloat?
  ) -> CGRect {
    FullscreenControlMotion.centerBounds(
      in: view.bounds,
      safeAreaInsets: safeAreaInsets,
      controlSize: control.bounds.size,
      margin: Self.margin,
      keyboardTop: keyboardTop
    )
  }

  private func settle(velocity: CGPoint) {
    let bounds = centerBounds(safeAreaInsets: resolvedSafeAreaInsets, keyboardTop: visibleKeyboardTop)
    let target = FullscreenControlMotion.snapTarget(
      projectedPosition: FloatingViewAnimator.projectedPosition(from: control.center, velocity: velocity),
      centerBounds: bounds
    )
    animator.settle(at: target, velocity: velocity)
  }
}

private struct FullscreenControlMenu: View {

  let diameter: CGFloat
  let onReturnToCatalog: @MainActor () -> Void

  var body: some View {
    let menu = Menu {
      Button("Return to Catalog", action: onReturnToCatalog)
    } label: {
      Image(systemName: "ellipsis")
        .font(.system(size: 18, weight: .semibold))
        .frame(width: diameter, height: diameter)
        .background(.thinMaterial, in: Circle())
    }
    .accessibilityLabel("Fullscreen actions")
    .accessibilityHint("Drag to move or tap to open fullscreen actions.")
    .accessibilityIdentifier("storybook.fullscreen.menu")    
    .foregroundStyle(.primary)
    
    if #available(iOS 26, *) {
      menu.glassEffect()
    } else {
      menu
    }
  }
}

@MainActor
final class FullscreenControlPassthroughView: UIView {

  weak var controlView: UIView?

  override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
    guard let controlView else { return nil }

    let visibleFrame = controlView.layer.presentation()?.frame ?? controlView.frame
    guard visibleFrame.contains(point),
      visibleFrame.width > 0,
      visibleFrame.height > 0
    else {
      return nil
    }

    let normalizedX = (point.x - visibleFrame.midX) / (visibleFrame.width / 2)
    let normalizedY = (point.y - visibleFrame.midY) / (visibleFrame.height / 2)
    guard normalizedX * normalizedX + normalizedY * normalizedY <= 1 else { return nil }

    let controlPoint = CGPoint(
      x: point.x - visibleFrame.minX,
      y: point.y - visibleFrame.minY
    )
    return controlView.hitTest(controlPoint, with: event)
  }
}
#endif
