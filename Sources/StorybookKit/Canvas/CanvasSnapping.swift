import Foundation

struct CanvasGuides: Equatable {
  var x: CGFloat?
  var y: CGFloat?

  func hasNewAlignment(since previous: Self) -> Bool {
    (x != nil && x != previous.x) || (y != nil && y != previous.y)
  }
}

extension CanvasLayer {
  func frame(in size: CGSize) -> CGRect {
    let width = contentSize.width * scale
    let height = contentSize.height * scale
    return CGRect(
      x: center.x * size.width - width / 2, y: center.y * size.height - height / 2,
      width: width, height: height)
  }

  mutating func snap(in size: CGSize, to layers: [CanvasLayer], fit: CGFloat) -> CanvasGuides {
    guard fit > 0, contentSize != .zero else { return CanvasGuides() }
    let moving = frame(in: size)
    let tolerance = 5 / fit
    var x = AxisSnap(center: moving.midX, length: moving.width, limit: size.width, tolerance: tolerance)
    var y = AxisSnap(center: moving.midY, length: moving.height, limit: size.height, tolerance: tolerance)
    func consider(_ rect: CGRect) {
      x.consider(center: rect.midX, length: rect.width)
      y.consider(center: rect.midY, length: rect.height)
    }
    consider(CGRect(origin: .zero, size: size))
    for layer in layers where layer.id != id && layer.contentSize != .zero {
      consider(layer.frame(in: size))
    }
    if x.guide != nil { center.x = (x.center + x.offset) / size.width }
    if y.guide != nil { center.y = (y.center + y.offset) / size.height }
    return CanvasGuides(x: x.guide, y: y.guide)
  }
}

private struct AxisSnap {
  let center: CGFloat
  let length: CGFloat
  let limit: CGFloat
  let tolerance: CGFloat
  var guide: CGFloat?
  var offset: CGFloat = .infinity

  // Compare centers to centers, and either edge to either edge.
  mutating func consider(center target: CGFloat, length span: CGFloat) {
    func match(_ anchor: CGFloat, to line: CGFloat) {
      let delta = line - anchor
      guard (0...limit).contains(line), (0...limit).contains(center + delta),
        abs(delta) <= tolerance, abs(delta) < abs(offset)
      else { return }
      offset = delta
      guide = line
    }
    match(center, to: target)
    for edge in [target - span / 2, target + span / 2] {
      match(center - length / 2, to: edge)
      match(center + length / 2, to: edge)
    }
  }
}
