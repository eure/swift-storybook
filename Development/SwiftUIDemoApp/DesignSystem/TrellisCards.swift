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

/// A plant in the collection grid.
struct TrellisPlantCard: View {

  let plant: TrellisPlant

  var body: some View {
    VStack(alignment: .leading, spacing: Trellis.Spacing.s) {
      HStack(alignment: .top) {
        TrellisSymbolTile(systemImage: plant.systemImage, tone: plant.tone, size: 52)
        Spacer(minLength: Trellis.Spacing.xs)
        TrellisTag(wateringOf: plant)
      }
      VStack(alignment: .leading, spacing: 2) {
        Text(plant.name)
          .font(.trellisHeadline)
          .foregroundStyle(.trellisLabel)
        Text(plant.room)
          .font(.trellisDetail)
          .foregroundStyle(.trellisSecondaryLabel)
      }
      .lineLimit(1)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .trellisCard(padding: Trellis.Spacing.s)
    .accessibilityElement(children: .combine)
  }
}

/// The plant's light, interval, and room as a small table.
struct TrellisCareTable: View {

  let plant: TrellisPlant

  var body: some View {
    VStack(spacing: Trellis.Spacing.s) {
      row("Light", value: plant.light, systemImage: "sun.max.fill", tone: .trellisSun)
      Divider()
      row("Water", value: "Every \(plant.wateringInterval) days", systemImage: "drop.fill", tone: .trellisWater)
      Divider()
      row("Room", value: plant.room, systemImage: "house.fill", tone: .trellisAccent)
    }
    .trellisCard()
  }

  private func row(_ title: String, value: String, systemImage: String, tone: TrellisColor) -> some View {
    HStack(spacing: Trellis.Spacing.s) {
      Image(systemName: systemImage)
        .foregroundStyle(tone)
        .frame(width: 24)
      Text(title)
        .foregroundStyle(.trellisLabel)
      Spacer()
      Text(value)
        .foregroundStyle(.trellisSecondaryLabel)
    }
    .font(.trellisBody)
    .accessibilityElement(children: .combine)
  }
}

struct TrellisPlantGrid: View {

  let plants: [TrellisPlant]

  var body: some View {
    LazyVGrid(
      columns: [GridItem(.adaptive(minimum: 150), spacing: Trellis.Spacing.s)],
      spacing: Trellis.Spacing.s
    ) {
      ForEach(plants) { plant in
        TrellisPlantCard(plant: plant)
      }
    }
  }
}

#Preview("Card - Plants") {
  TrellisPlantGrid(plants: TrellisPlant.collection)
    .trellisCanvas()
}

#Preview("Card - Care Table") {
  TrellisCareTable(plant: .monstera)
    .trellisCanvas()
}
