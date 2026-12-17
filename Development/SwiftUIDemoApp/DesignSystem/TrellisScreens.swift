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

// Screens composed only from Trellis components. They show the system at work;
// each component's own states live in its file.

/// The day's care list.
struct TrellisTodayScreen: View {

  @State private var done: Set<String> = ["water-basil"]

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: Trellis.Spacing.xl) {
        VStack(alignment: .leading, spacing: Trellis.Spacing.xxs) {
          Text("Today")
            .font(.trellisDisplay)
            .foregroundStyle(.trellisLabel)
          Text("\(done.count) of \(TrellisTask.today.count) done")
            .font(.trellisBody)
            .foregroundStyle(.trellisSecondaryLabel)
            .monospacedDigit()
        }

        TrellisTaskList(tasks: TrellisTask.today, done: $done)

        TrellisStatusCard(status: .synced, message: "All five sensors replied just now.")
      }
      .padding(Trellis.Spacing.l)
      .frame(maxWidth: 560)
      .frame(maxWidth: .infinity)
    }
    .background(.trellisBackground)
  }
}

/// The whole collection as a grid.
struct TrellisCollectionScreen: View {

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: Trellis.Spacing.l) {
        Text("My Plants")
          .font(.trellisDisplay)
          .foregroundStyle(.trellisLabel)
        TrellisPlantGrid(plants: TrellisPlant.collection)
      }
      .padding(Trellis.Spacing.l)
      .frame(maxWidth: 720)
      .frame(maxWidth: .infinity)
    }
    .background(.trellisBackground)
  }
}

/// A single plant with actions supplied by the host.
struct TrellisPlantDetail<Actions: View>: View {

  let plant: TrellisPlant
  @ViewBuilder let actions: Actions

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: Trellis.Spacing.l) {
        HStack(spacing: Trellis.Spacing.m) {
          TrellisSymbolTile(systemImage: plant.systemImage, tone: plant.tone, size: 80)
          VStack(alignment: .leading, spacing: Trellis.Spacing.xxs) {
            Text(plant.name)
              .font(.trellisDisplay)
              .foregroundStyle(.trellisLabel)
            Text(plant.species)
              .font(.trellisDetail.italic())
              .foregroundStyle(.trellisSecondaryLabel)
          }
        }
        TrellisMoistureMeter(moisture: plant.moisture)
          .trellisCard()
        TrellisCareTable(plant: plant)
        actions
      }
      .padding(Trellis.Spacing.l)
      .frame(maxWidth: 560)
      .frame(maxWidth: .infinity)
    }
    .background {
      ZStack(alignment: .top) {
        Rectangle().fill(.trellisBackground)
        Rectangle()
          .fill(plant.tone.opacity(0.12))
          .frame(height: 260)
      }
      .ignoresSafeArea()
    }
  }
}

#Preview("Screen - Today") {
  TrellisTodayScreen()
}

#Preview("Screen - My Plants") {
  TrellisCollectionScreen()
}

#Preview("Screen - Plant Detail") {
  TrellisPlantDetail(plant: .monstera) {
    Button("Mark as watered", systemImage: "drop.fill") {}
      .buttonStyle(.trellis(.primary, isWide: true))
      .controlSize(.large)
  }
}
