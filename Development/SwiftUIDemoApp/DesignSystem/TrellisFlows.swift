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

// Screens that own their navigation, input, and safe-area layout. Storybook
// pushes them onto its own stack, so these check a preview-owned NavigationStack
// nested inside it.

/// The plant list in a preview-owned `NavigationStack`.
struct TrellisPlantListScreen: View {

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(spacing: Trellis.Spacing.s) {
          ForEach(TrellisPlant.collection) { plant in
            NavigationLink {
              PlantListDetail(plant: plant)
            } label: {
              TrellisPlantRow(plant: plant)
                .trellisCard(padding: Trellis.Spacing.s)
            }
            .buttonStyle(.plain)
          }
        }
        .padding(Trellis.Spacing.l)
      }
      .background(.trellisBackground)
      .navigationTitle("Plant List")
      .toolbar {
        Button("Add plant", systemImage: "plus") {}
      }
    }
    .tint(TrellisColor.trellisAccent)
  }
}

/// A pushed plant detail whose actions present a sheet and an alert.
private struct PlantListDetail: View {

  let plant: TrellisPlant

  @State private var isSharing = false
  @State private var isConfirmingRemoval = false

  var body: some View {
    TrellisPlantDetail(plant: plant) {
      VStack(spacing: Trellis.Spacing.s) {
        Button("Mark as watered", systemImage: "drop.fill") {}
          .buttonStyle(.trellis(.primary, isWide: true))
        Button("Remove plant", systemImage: "trash") {
          isConfirmingRemoval = true
        }
        .buttonStyle(.trellis(.destructive, isWide: true))
      }
    }
    #if os(iOS)
    .navigationBarTitleDisplayMode(.inline)
    #endif
    .toolbar {
      Button("Share", systemImage: "square.and.arrow.up") {
        isSharing = true
      }
    }
    .sheet(isPresented: $isSharing) {
      ShareCareSheet(plant: plant)
    }
    .alert("Remove \(plant.name)?", isPresented: $isConfirmingRemoval) {
      Button("Remove", role: .destructive) {}
      Button("Cancel", role: .cancel) {}
    } message: {
      Text("Its care history is removed too.")
    }
  }
}

/// A sheet that can present itself again, to check stacked presentations.
private struct ShareCareSheet: View {

  let plant: TrellisPlant

  @State private var isAddingPerson = false

  var body: some View {
    VStack(alignment: .leading, spacing: Trellis.Spacing.l) {
      VStack(alignment: .leading, spacing: Trellis.Spacing.xxs) {
        Text("Share care")
          .font(.trellisTitle)
          .foregroundStyle(.trellisLabel)
        Text("People you add get reminders for this plant.")
          .font(.trellisBody)
          .foregroundStyle(.trellisSecondaryLabel)
      }
      TrellisPlantRow(plant: plant)
        .trellisCard(padding: Trellis.Spacing.s)
      Button("Add another person", systemImage: "person.badge.plus") {
        isAddingPerson = true
      }
      .buttonStyle(.trellis(.tinted))
      Spacer(minLength: 0)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(Trellis.Spacing.xl)
    .background(.trellisBackground)
    .presentationDetents([.medium, .large])
    .sheet(isPresented: $isAddingPerson) {
      ShareCareSheet(plant: plant)
    }
  }
}

/// A form with text input that also opens a sheet with its own input.
struct TrellisAddPlantScreen: View {

  @State private var name = ""
  @State private var note = ""
  @State private var days = 7
  @State private var isEditingNote = false

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: Trellis.Spacing.xl) {
          VStack(alignment: .leading, spacing: Trellis.Spacing.xs) {
            TrellisField(
              title: "Name",
              prompt: "Kitchen basil",
              text: $name,
              fieldIdentifier: "storybook.shake.input"
            )
            Text("Entered: \(name)")
              .font(.trellisDetail)
              .foregroundStyle(.trellisSecondaryLabel)
              .accessibilityIdentifier("storybook.shake.enteredText")
          }

          TrellisIntervalStepper(days: $days)

          Button("Add a care note", systemImage: "note.text.badge.plus") {
            isEditingNote = true
          }
          .buttonStyle(.trellis(.tinted))
          .accessibilityIdentifier("storybook.shake.openSheet")
        }
        .padding(Trellis.Spacing.l)
      }
      .background(.trellisBackground)
      .navigationTitle("Add Plant")
      .toolbar {
        Button("Save") {}
      }
      .sheet(isPresented: $isEditingNote) {
        VStack(alignment: .leading, spacing: Trellis.Spacing.l) {
          TrellisField(
            title: "Care note",
            prompt: "Pinch the flowers so the leaves keep growing",
            text: $note,
            axis: .vertical,
            fieldIdentifier: "storybook.shake.sheetInput"
          )
          Button("Close note") {
            isEditingNote = false
          }
          .buttonStyle(.trellis(.primary, isWide: true))
          .accessibilityIdentifier("storybook.shake.closeSheet")
          Spacer(minLength: 0)
        }
        .padding(Trellis.Spacing.xl)
        .background(.trellisBackground)
        .presentationDetents([.medium, .large])
      }
    }
    .tint(TrellisColor.trellisAccent)
  }
}

/// A full-bleed watering guide: the fill reaches every display edge while the
/// header and controls stay inside the safe area.
struct TrellisWateringScreen: View {

  let plant: TrellisPlant

  @State private var poured = 350

  private let target = 600

  var body: some View {
    VStack(alignment: .leading, spacing: Trellis.Spacing.l) {
      VStack(alignment: .leading, spacing: Trellis.Spacing.xxs) {
        Text("Watering \(plant.name)")
          .font(.trellisTitle)
        Text("Pour slowly around the stem.")
          .font(.trellisBody)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier("storybook.safeArea.top")

      Spacer(minLength: 0)

      VStack(alignment: .leading, spacing: 0) {
        Text("\(poured) ml")
          .font(.system(size: 72, weight: .bold, design: .rounded))
          .monospacedDigit()
          .contentTransition(.numericText())
          .minimumScaleFactor(0.5)
          .lineLimit(1)
        Text("of \(target) ml")
          .font(.trellisTitle)
      }

      Spacer(minLength: 0)

      HStack(spacing: Trellis.Spacing.s) {
        Button("Start over") {
          withAnimation(.smooth) { poured = 0 }
        }
        .buttonStyle(.trellis(.tinted, isWide: true))
        .background(
          .trellisSurface,
          in: RoundedRectangle(cornerRadius: Trellis.Radius.control, style: .continuous)
        )
        Button("Add 50 ml", systemImage: "plus") {
          withAnimation(.smooth) { poured = min(target, poured + 50) }
        }
        .buttonStyle(.trellis(.primary, isWide: true))
        .disabled(poured == target)
      }
      .controlSize(.large)
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier("storybook.safeArea.bottom")
    }
    .foregroundStyle(.trellisLabel)
    .padding(Trellis.Spacing.l)
    .frame(maxWidth: 520)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background {
      GeometryReader { proxy in
        ZStack(alignment: .bottom) {
          Rectangle().fill(TrellisColor.trellisWater.opacity(0.12))
          Rectangle()
            .fill(TrellisColor.trellisWater.opacity(0.28))
            .frame(height: proxy.size.height * CGFloat(poured) / CGFloat(target))
        }
      }
      .background(.trellisBackground)
      .ignoresSafeArea()
    }
  }
}

#Preview("Screen - Plant List") {
  TrellisPlantListScreen()
}

#Preview("Screen - Add Plant") {
  TrellisAddPlantScreen()
}

#Preview("Screen - Watering") {
  TrellisWateringScreen(plant: .monstera)
}
