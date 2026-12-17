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

/// A symbol on a tinted square. It identifies plants and kinds of care.
struct TrellisSymbolTile: View {

  let systemImage: String
  let tone: TrellisColor
  var size: CGFloat = 44

  var body: some View {
    Image(systemName: systemImage)
      .font(.system(size: size * 0.44, weight: .semibold))
      .foregroundStyle(tone)
      .frame(width: size, height: size)
      .background(
        tone.opacity(0.14),
        in: RoundedRectangle(cornerRadius: size * 0.25, style: .continuous)
      )
      .accessibilityHidden(true)
  }
}

/// A short status label, such as when a plant next needs water.
struct TrellisTag: View {

  let text: String
  let tone: TrellisColor

  init(_ text: String, tone: TrellisColor) {
    self.text = text
    self.tone = tone
  }

  init(wateringOf plant: TrellisPlant) {
    switch plant.daysUntilWatering {
    case ..<0:
      self.init("Overdue", tone: .trellisClay)
    case 0:
      self.init("Today", tone: .trellisWater)
    default:
      self.init("In \(plant.daysUntilWatering) days", tone: .trellisSecondaryLabel)
    }
  }

  var body: some View {
    Text(text)
      .font(.trellisCaption)
      .foregroundStyle(tone)
      .padding(.horizontal, Trellis.Spacing.xs)
      .padding(.vertical, Trellis.Spacing.xxs)
      .background(tone.opacity(0.14), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
      .fixedSize()
  }
}

/// A plant with its room and next watering.
struct TrellisPlantRow: View {

  let plant: TrellisPlant

  var body: some View {
    HStack(spacing: Trellis.Spacing.s) {
      TrellisSymbolTile(systemImage: plant.systemImage, tone: plant.tone)
      VStack(alignment: .leading, spacing: 2) {
        Text(plant.name)
          .font(.trellisHeadline)
          .foregroundStyle(.trellisLabel)
        Text(plant.room)
          .font(.trellisDetail)
          .foregroundStyle(.trellisSecondaryLabel)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      TrellisTag(wateringOf: plant)
    }
    .contentShape(Rectangle())
    .accessibilityElement(children: .combine)
  }
}

/// A care task that the whole row checks off.
struct TrellisTaskRow: View {

  let task: TrellisTask
  @Binding var isDone: Bool

  var body: some View {
    Button {
      isDone.toggle()
    } label: {
      HStack(spacing: Trellis.Spacing.s) {
        Image(systemName: isDone ? "checkmark.square.fill" : "square")
          .font(.title2)
          .foregroundStyle(isDone ? TrellisColor.trellisAccent : .trellisSecondaryLabel)
          .contentTransition(.symbolEffect(.replace))
        VStack(alignment: .leading, spacing: 2) {
          Text(task.title)
            .font(.trellisHeadline)
            .strikethrough(isDone)
            .foregroundStyle(isDone ? TrellisColor.trellisSecondaryLabel : .trellisLabel)
          Text(task.detail)
            .font(.trellisDetail)
            .foregroundStyle(.trellisSecondaryLabel)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        Image(systemName: task.systemImage)
          .foregroundStyle(task.tone)
          .accessibilityHidden(true)
      }
      .frame(minHeight: 44)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(isDone ? .isSelected : [])
  }
}

/// The day's tasks in one card.
struct TrellisTaskList: View {

  let tasks: [TrellisTask]
  @Binding var done: Set<String>

  var body: some View {
    VStack(spacing: Trellis.Spacing.s) {
      ForEach(tasks) { task in
        if task.id != tasks.first?.id {
          Divider()
        }
        TrellisTaskRow(
          task: task,
          isDone: Binding {
            done.contains(task.id)
          } set: { isDone in
            if isDone {
              done.insert(task.id)
            } else {
              done.remove(task.id)
            }
          }
        )
      }
    }
    .trellisCard()
  }
}

private struct TaskListPreview: View {

  @State private var done: Set<String> = ["water-basil"]

  var body: some View {
    TrellisTaskList(tasks: TrellisTask.today, done: $done)
  }
}

#Preview("Symbol Tile") {
  HStack(alignment: .bottom, spacing: Trellis.Spacing.m) {
    TrellisSymbolTile(systemImage: "drop.fill", tone: .trellisWater, size: 32)
    TrellisSymbolTile(systemImage: "sun.max.fill", tone: .trellisSun)
    TrellisSymbolTile(systemImage: "leaf.fill", tone: .trellisAccent, size: 64)
    TrellisSymbolTile(systemImage: "ladybug.fill", tone: .trellisClay, size: 88)
  }
  .trellisCanvas()
}

#Preview("Tag") {
  HStack(spacing: Trellis.Spacing.xs) {
    TrellisTag("Overdue", tone: .trellisClay)
    TrellisTag("Today", tone: .trellisWater)
    TrellisTag("In 4 days", tone: .trellisSecondaryLabel)
    TrellisTag("Healthy", tone: .trellisAccent)
  }
  .trellisCanvas()
}

#Preview("Row - Plants") {
  VStack(spacing: Trellis.Spacing.s) {
    ForEach(TrellisPlant.collection) { plant in
      TrellisPlantRow(plant: plant)
        .trellisCard(padding: Trellis.Spacing.s)
    }
  }
  .trellisCanvas()
}

#Preview("Row - Tasks") {
  TaskListPreview()
    .trellisCanvas()
}
