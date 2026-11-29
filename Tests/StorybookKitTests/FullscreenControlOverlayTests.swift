#if canImport(UIKit) && !targetEnvironment(macCatalyst)
import Testing
import UIKit

@testable import StorybookKit

@MainActor
@Suite("Fullscreen control overlay hit testing")
struct FullscreenControlOverlayTests {

  @Test("Only the control is hit; outside touches reach Preview content")
  func overlayPassesThroughOutsideControl() throws {
    let window = UIWindow(
      frame: CGRect(x: 0, y: 0, width: 200, height: 300)
    )
    let rootViewController = UIViewController()
    window.rootViewController = rootViewController
    let preview = UIView(frame: window.bounds)
    rootViewController.view.addSubview(preview)
    let overlay = FullscreenControlOverlayViewController(onReturnToCatalog: {})
    rootViewController.addChild(overlay)
    overlay.view.frame = window.bounds
    rootViewController.view.addSubview(overlay.view)
    overlay.didMove(toParent: rootViewController)
    window.isHidden = false
    window.layoutIfNeeded()

    defer {
      window.isHidden = true
      window.rootViewController = nil
    }

    let container = try #require(overlay.view as? FullscreenControlPassthroughView)
    let control = try #require(container.controlView)
    let hostingView = try #require(overlay.children.first?.view)
    let corner = CGPoint(x: control.frame.minX + 1, y: control.frame.minY + 1)
    #expect(window.hitTest(CGPoint(x: 20, y: 20), with: nil) === preview)
    #expect(window.hitTest(corner, with: nil) === preview)
    let hit = try #require(window.hitTest(control.center, with: nil))
    #expect(hit.isDescendant(of: hostingView))
  }

  @Test("The animating control is hit at its presentation position")
  func overlayHitsControlDuringSnap() throws {
    let window = UIWindow(
      frame: CGRect(x: 0, y: 0, width: 200, height: 300)
    )
    let container = FullscreenControlPassthroughView()
    container.frame = window.bounds

    let control = UIView(frame: CGRect(x: 12, y: 52, width: 56, height: 56))
    let button = UIButton(frame: control.bounds)
    control.addSubview(button)
    container.addSubview(control)
    container.controlView = control

    let rootViewController = UIViewController()
    rootViewController.view = container
    window.rootViewController = rootViewController
    window.isHidden = false
    window.layoutIfNeeded()

    let startFrame = control.frame
    let startTime = control.layer.convertTime(CACurrentMediaTime(), from: nil)
    control.layer.speed = 0
    control.layer.timeOffset = startTime

    let animator = FloatingViewAnimator(view: control)
    animator.settle(at: CGPoint(x: 148, y: 248), velocity: CGPoint(x: 400, y: 600))
    CATransaction.flush()
    control.layer.timeOffset = startTime + 0.1
    CATransaction.flush()

    defer {
      animator.stop()
      window.isHidden = true
      window.rootViewController = nil
    }

    let presentationFrame = try #require(control.layer.presentation()?.frame)
    #expect(presentationFrame != startFrame)
    #expect(presentationFrame != control.frame)
    #expect(
      window.hitTest(
        CGPoint(x: presentationFrame.midX, y: presentationFrame.midY),
        with: nil
      ) === button
    )
    animator.stop()
    #expect(control.frame == presentationFrame)
  }
}
#endif
