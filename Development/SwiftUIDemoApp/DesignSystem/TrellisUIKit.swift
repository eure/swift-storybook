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

#if canImport(UIKit)
import SwiftUI
import UIKit

// Trellis drawn with UIKit, to cover UIView and UIViewController previews and to
// show that UIKit resolves the same tokens under a light/dark switch.

/// A bordered card with a symbol, two lines of text, and an optional accessory.
final class TrellisRowView: UIView {

  init(
    systemImage: String,
    tone: TrellisColor,
    title: String,
    subtitle: String,
    accessory: UIView? = nil
  ) {
    super.init(frame: .zero)
    backgroundColor = TrellisColor.trellisSurface.uiColor
    layer.cornerRadius = Trellis.Radius.card
    layer.cornerCurve = .continuous
    layer.borderWidth = 1
    updateBorder()
    registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: Self, _) in
      view.updateBorder()
    }

    let symbol = UIImageView(
      image: UIImage(
        systemName: systemImage,
        withConfiguration: UIImage.SymbolConfiguration(pointSize: 19, weight: .semibold)
      )
    )
    symbol.tintColor = tone.uiColor
    symbol.backgroundColor = tone.uiColor.withAlphaComponent(0.14)
    symbol.contentMode = .center
    symbol.layer.cornerRadius = 11
    symbol.layer.cornerCurve = .continuous

    let labels = UIStackView(arrangedSubviews: [
      UILabel.trellisLabel(title, style: .headline, color: .trellisLabel),
      UILabel.trellisLabel(subtitle, style: .subheadline, color: .trellisSecondaryLabel),
    ])
    labels.axis = .vertical
    labels.spacing = 2

    let row = UIStackView(arrangedSubviews: [symbol, labels] + (accessory.map { [$0] } ?? []))
    row.alignment = .center
    row.spacing = Trellis.Spacing.s
    accessory?.setContentHuggingPriority(.required, for: .horizontal)
    accessory?.setContentCompressionResistancePriority(.required, for: .horizontal)
    addSubview(row)
    row.pinEdges(to: self, inset: Trellis.Spacing.s)

    NSLayoutConstraint.activate([
      symbol.widthAnchor.constraint(equalToConstant: 44),
      symbol.heightAnchor.constraint(equalToConstant: 44),
    ])
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  private func updateBorder() {
    layer.borderColor = TrellisColor.trellisSeparator.uiColor
      .resolvedColor(with: traitCollection).cgColor
  }
}

/// The care log, sized by its content.
@MainActor
private func careLogView() -> UIView {
  let entries: [(title: String, subtitle: String, image: String, tone: TrellisColor)] = [
    ("Watered Monstera", "Today, 600 ml", "drop.fill", .trellisWater),
    ("Rotated Olive Tree", "Yesterday, a quarter turn", "arrow.clockwise", .trellisSun),
    ("Trimmed Peace Lily", "Monday, two leaves", "scissors", .trellisAccent),
    ("Found aphids on Basil", "Sunday, rinsed the leaves", "ladybug.fill", .trellisClay),
  ]
  return contentView(
    title: "Care Log",
    rows: entries.map {
      TrellisRowView(systemImage: $0.image, tone: $0.tone, title: $0.title, subtitle: $0.subtitle)
    }
  )
}

/// Reminder settings as a UIKit view controller.
private final class TrellisRemindersViewController: UIViewController {

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = TrellisColor.trellisBackground.uiColor

    let content = contentView(
      title: "Reminders",
      rows: [
        row("Morning summary", "Every day at 8:00", image: "sun.max.fill", tone: .trellisSun, isOn: true),
        row("Dry soil", "When a sensor drops below 20%", image: "drop.fill", tone: .trellisWater, isOn: true),
        row("Repotting", "Each spring", image: "leaf.fill", tone: .trellisAccent, isOn: false),
      ]
    )
    content.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(content)
    NSLayoutConstraint.activate([
      content.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
      content.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      content.trailingAnchor.constraint(equalTo: view.trailingAnchor),
    ])
  }

  private func row(
    _ title: String,
    _ subtitle: String,
    image: String,
    tone: TrellisColor,
    isOn: Bool
  ) -> UIView {
    let toggle = UISwitch()
    toggle.isOn = isOn
    toggle.onTintColor = TrellisColor.trellisAccent.uiColor
    toggle.accessibilityLabel = title
    return TrellisRowView(systemImage: image, tone: tone, title: title, subtitle: subtitle, accessory: toggle)
  }
}

/// A title and rows with Trellis margins. Its height comes from the content, so
/// Storybook can size the page without a fixed frame.
@MainActor
private func contentView(title: String? = nil, rows: [UIView]) -> UIView {
  let stack = UIStackView()
  stack.axis = .vertical
  stack.spacing = Trellis.Spacing.s
  if let title {
    stack.addArrangedSubview(UILabel.trellisLabel(title, style: .title1, color: .trellisLabel))
  }
  rows.forEach(stack.addArrangedSubview)

  let root = UIView()
  root.backgroundColor = TrellisColor.trellisBackground.uiColor
  root.addSubview(stack)
  stack.pinEdges(to: root, inset: Trellis.Spacing.l)
  return root
}

private extension UIView {

  func pinEdges(to container: UIView, inset: CGFloat) {
    translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
      topAnchor.constraint(equalTo: container.topAnchor, constant: inset),
      bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -inset),
      leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: inset),
      trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -inset),
    ])
  }
}

private extension UILabel {

  static func trellisLabel(_ text: String, style: UIFont.TextStyle, color: TrellisColor) -> UILabel {
    let label = UILabel()
    label.text = text
    label.font = .preferredFont(forTextStyle: style)
    label.adjustsFontForContentSizeCategory = true
    label.textColor = color.uiColor
    label.numberOfLines = 0
    return label
  }
}

#Preview("UIKit - Plant Row") {
  let plant = TrellisPlant.monstera
  return contentView(rows: [
    TrellisRowView(
      systemImage: plant.systemImage,
      tone: plant.tone,
      title: plant.name,
      subtitle: "\(plant.room), every \(plant.wateringInterval) days"
    )
  ])
}

#Preview("UIKit - Care Log") {
  careLogView()
}

#Preview("UIKit - Reminders Controller") {
  TrellisRemindersViewController()
}
#endif
