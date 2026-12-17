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

/// A plant in the fictional collection. Fixture data for previews.
struct TrellisPlant: Identifiable {

  let id: String
  let name: String
  let species: String
  let room: String
  let light: String
  let systemImage: String
  let tone: TrellisColor
  /// Soil moisture from 0 (dry) to 1 (wet).
  let moisture: Double
  let wateringInterval: Int
  /// Days until the next watering. Negative when overdue.
  let daysUntilWatering: Int

  static let monstera = TrellisPlant(
    id: "monstera",
    name: "Monstera",
    species: "Monstera deliciosa",
    room: "Living room",
    light: "Bright, indirect",
    systemImage: "leaf.fill",
    tone: .trellisAccent,
    moisture: 0.18,
    wateringInterval: 7,
    daysUntilWatering: 0
  )
  static let olive = TrellisPlant(
    id: "olive",
    name: "Olive Tree",
    species: "Olea europaea",
    room: "Balcony",
    light: "Full sun",
    systemImage: "tree.fill",
    tone: .trellisSun,
    moisture: 0.46,
    wateringInterval: 10,
    daysUntilWatering: 4
  )
  static let peaceLily = TrellisPlant(
    id: "peace-lily",
    name: "Peace Lily",
    species: "Spathiphyllum wallisii",
    room: "Bathroom",
    light: "Low to medium",
    systemImage: "camera.macro",
    tone: .trellisWater,
    moisture: 0.72,
    wateringInterval: 5,
    daysUntilWatering: 3
  )
  static let basil = TrellisPlant(
    id: "basil",
    name: "Basil",
    species: "Ocimum basilicum",
    room: "Kitchen",
    light: "Full sun",
    systemImage: "leaf",
    tone: .trellisClay,
    moisture: 0.08,
    wateringInterval: 2,
    daysUntilWatering: -1
  )

  static let collection: [TrellisPlant] = [.monstera, .olive, .peaceLily, .basil]
}

/// One item on the day's care list.
struct TrellisTask: Identifiable {

  let id: String
  let title: String
  let detail: String
  let systemImage: String
  let tone: TrellisColor

  static let today: [TrellisTask] = [
    TrellisTask(id: "water-basil", title: "Water Basil", detail: "Kitchen, 150 ml", systemImage: "drop.fill", tone: .trellisWater),
    TrellisTask(id: "water-monstera", title: "Water Monstera", detail: "Living room, 600 ml", systemImage: "drop.fill", tone: .trellisWater),
    TrellisTask(id: "rotate-olive", title: "Rotate Olive Tree", detail: "Balcony, a quarter turn", systemImage: "arrow.clockwise", tone: .trellisSun),
    TrellisTask(id: "trim-lily", title: "Trim Peace Lily", detail: "Bathroom, two yellow leaves", systemImage: "scissors", tone: .trellisAccent),
  ]
}
