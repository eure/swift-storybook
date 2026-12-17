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

/// The state of a soil sensor sync.
///
/// The card is stateless so each state can be rendered on its own in
/// Storybook. Callers that need interaction own the state and update it from
/// `onAction`.
struct TrellisStatusCard: View {

  enum Status: Equatable {
    case syncing(progress: Double)
    case synced
    case failed
  }

  let status: Status
  let message: String
  var actionTitle: String?
  var onAction: @MainActor () -> Void = {}

  var body: some View {
    HStack(alignment: .top, spacing: Trellis.Spacing.s) {
      TrellisSymbolTile(systemImage: systemImage, tone: tone)
      VStack(alignment: .leading, spacing: Trellis.Spacing.xs) {
        Text(title)
          .font(.trellisHeadline)
          .foregroundStyle(.trellisLabel)
        Text(message)
          .font(.trellisDetail)
          .foregroundStyle(.trellisSecondaryLabel)
          .fixedSize(horizontal: false, vertical: true)
        if case .syncing(let progress) = status {
          ProgressView(value: progress)
            .tint(TrellisColor.trellisWater)
            .padding(.vertical, Trellis.Spacing.xxs)
        }
        if let actionTitle {
          Button(actionTitle, action: onAction)
            .buttonStyle(.trellis(.tinted))
            .controlSize(.small)
            .padding(.top, Trellis.Spacing.xxs)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .trellisCard()
  }

  private var title: String {
    switch status {
    case .syncing:
      return "Reading sensors"
    case .synced:
      return "Sensors up to date"
    case .failed:
      return "Couldn’t reach a sensor"
    }
  }

  private var systemImage: String {
    switch status {
    case .syncing:
      return "arrow.triangle.2.circlepath"
    case .synced:
      return "checkmark"
    case .failed:
      return "exclamationmark.triangle.fill"
    }
  }

  private var tone: TrellisColor {
    switch status {
    case .syncing:
      return .trellisWater
    case .synced:
      return .trellisAccent
    case .failed:
      return .trellisClay
    }
  }
}

/// Owns the state for the interactive Storybook page.
private struct InteractiveStatusCardPreview: View {

  @State private var status = TrellisStatusCard.Status.syncing(progress: 0.4)

  var body: some View {
    switch status {
    case .syncing:
      TrellisStatusCard(status: status, message: "Two of five sensors have replied.", actionTitle: "Finish now") {
        status = .synced
      }
    case .synced:
      TrellisStatusCard(status: status, message: "All five sensors replied just now.", actionTitle: "Simulate an error") {
        status = .failed
      }
    case .failed:
      TrellisStatusCard(status: status, message: "The balcony sensor didn’t reply.", actionTitle: "Try again") {
        status = .syncing(progress: 0.4)
      }
    }
  }
}

#Preview("Status Card - Success") {
  TrellisStatusCard(status: .synced, message: "All five sensors replied just now.")
    .trellisCanvas()
}

#Preview("Status Card - Loading") {
  TrellisStatusCard(status: .syncing(progress: 0.6), message: "Three of five sensors have replied.")
    .trellisCanvas()
}

#Preview("Status Card - Error") {
  TrellisStatusCard(
    status: .failed,
    message: "The balcony sensor didn’t reply. Check its battery.",
    actionTitle: "Try again"
  )
  .trellisCanvas()
}

#Preview("Status Card - Long Content") {
  ScrollView {
    TrellisStatusCard(
      status: .failed,
      message: "The balcony sensor hasn’t replied since Tuesday. Move it closer to the hub, check that the battery is seated, and make sure the probe is fully in the soil before you try again.",
      actionTitle: "Try again"
    )
    .trellisCanvas()
  }
  .background(.trellisBackground)
  .environment(\.dynamicTypeSize, .accessibility2)
}

#Preview("Status Card - Dark") {
  TrellisStatusCard(status: .synced, message: "All five sensors replied just now.")
    .trellisCanvas()
    .preferredColorScheme(.dark)
}

#Preview("Status Card - Interactive") {
  InteractiveStatusCardPreview()
    .trellisCanvas()
}
