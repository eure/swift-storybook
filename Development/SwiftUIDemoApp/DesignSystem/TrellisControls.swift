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

/// A bordered text field with a label above it.
struct TrellisField: View {

  let title: String
  let prompt: String
  @Binding var text: String
  var axis = Axis.horizontal
  /// Identifies the text field itself, without its label.
  var fieldIdentifier = ""

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: Trellis.Radius.control, style: .continuous)
    VStack(alignment: .leading, spacing: Trellis.Spacing.xs) {
      Text(title)
        .font(.trellisDetail.weight(.semibold))
        .foregroundStyle(.trellisLabel)
      TextField(prompt, text: $text, axis: axis)
        .textFieldStyle(.plain)
        .lineLimit(axis == .vertical ? 3...6 : 1...1)
        .font(.trellisBody)
        .foregroundStyle(.trellisLabel)
        .padding(Trellis.Spacing.s)
        .background(.trellisSurface, in: shape)
        .overlay { shape.strokeBorder(.trellisSeparator) }
        .accessibilityLabel(title)
        .accessibilityIdentifier(fieldIdentifier)
    }
  }
}

/// How often a plant needs water.
struct TrellisIntervalStepper: View {

  @Binding var days: Int

  var body: some View {
    Stepper(value: $days, in: 1...30) {
      VStack(alignment: .leading, spacing: 2) {
        Text("Water every")
          .font(.trellisDetail)
          .foregroundStyle(.trellisSecondaryLabel)
        Text(days == 1 ? "1 day" : "\(days) days")
          .font(.trellisTitle)
          .monospacedDigit()
          .foregroundStyle(.trellisLabel)
      }
    }
    .trellisCard()
  }
}

/// Soil moisture as ten segments, from dry to wet.
struct TrellisMoistureMeter: View {

  let moisture: Double

  var body: some View {
    VStack(alignment: .leading, spacing: Trellis.Spacing.xs) {
      HStack {
        Label("Soil moisture", systemImage: "humidity")
          .foregroundStyle(.trellisLabel)
        Spacer()
        Text(moisture, format: .percent.precision(.fractionLength(0)))
          .monospacedDigit()
          .foregroundStyle(tone)
      }
      .font(.trellisDetail.weight(.semibold))
      HStack(spacing: 3) {
        ForEach(0..<10, id: \.self) { segment in
          RoundedRectangle(cornerRadius: 3, style: .continuous)
            .fill(Double(segment) < moisture * 10 ? tone : .trellisSeparator)
            .frame(height: 12)
        }
      }
    }
    .accessibilityElement(children: .combine)
  }

  private var tone: TrellisColor {
    moisture < 0.25 ? .trellisClay : .trellisWater
  }
}

private struct FieldPreview: View {

  @State private var empty = ""
  @State private var filled = "Basil"

  var body: some View {
    VStack(spacing: Trellis.Spacing.l) {
      TrellisField(title: "Name", prompt: "Kitchen basil", text: $empty)
      TrellisField(title: "Name", prompt: "Kitchen basil", text: $filled)
    }
  }
}

private struct IntervalStepperPreview: View {

  @State private var days = 7

  var body: some View {
    TrellisIntervalStepper(days: $days)
  }
}

#Preview("Field") {
  FieldPreview()
    .trellisCanvas()
}

#Preview("Interval Stepper") {
  IntervalStepperPreview()
    .trellisCanvas()
}

#Preview("Moisture Meter") {
  VStack(spacing: Trellis.Spacing.xl) {
    ForEach([0.1, 0.5, 0.9], id: \.self) { moisture in
      TrellisMoistureMeter(moisture: moisture)
    }
  }
  .trellisCard()
  .trellisCanvas()
}
