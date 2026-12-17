import ImageIO
import SwiftUI
import Testing

@testable import StorybookKit

@MainActor
@Suite("Storybook Canvas")
struct StorybookCanvasTests {
  @Test("A nested book keeps distinct previews with the same name")
  func discovery() {
    let book = Book(title: "Components") {
      BookPage("Demo/Buttons.swift", 1, title: "Button") { Text("One") }
      BookPage("Demo/Buttons.swift", 2, title: "Button") { Text("Two") }
      BookPage("StorybookKit/Internal.swift", 3, title: "Internal") { Text("Hidden") }
    }
    let components = CanvasComponent.discover(in: [.folder(book)])
    #expect(components.map(\.name) == ["Button", "Button"])
    #expect(Set(components.map(\.id)).count == 2)
  }

  @Test("Copies move independently and their centers stay inside the canvas")
  func placement() throws {
    let page = BookPage("Demo/Badge.swift", 1, title: "Badge") { Text("Badge") }
    let component = try #require(CanvasComponent.discover(in: [.page(page)]).first)
    let first = CanvasLayer(component: component)
    var second = CanvasLayer(component: component)
    #expect(first.id != second.id)
    let size = CGSize(width: 360, height: 480)
    second.move(from: first.center, by: CGSize(width: 90, height: -120), in: size)
    #expect(second.center == CGPoint(x: 0.75, y: 0.25))
    second.move(from: second.center, by: CGSize(width: 500, height: -500), in: size)
    #expect(second.center == CGPoint(x: 1, y: 0))
    #expect(first.center == CGPoint(x: 0.5, y: 0.5))
  }

  private func layer(x: CGFloat, y: CGFloat, scale: CGFloat = 1) throws -> CanvasLayer {
    let page = BookPage("Demo/Badge.swift", 1, title: "Badge") { Text("Badge") }
    let component = try #require(CanvasComponent.discover(in: [.page(page)]).first)
    return CanvasLayer(
      component: component, center: CGPoint(x: x / 200, y: y / 200),
      scale: scale, contentSize: CGSize(width: 20, height: 20))
  }

  private let board = CGSize(width: 200, height: 200)

  @Test("Snap each axis independently to the artboard center and scaled edge")
  func artboardSnap() throws {
    var moving = try layer(x: 104, y: 177, scale: 2)
    let guides = moving.snap(in: board, to: [], fit: 1)
    #expect(guides == CanvasGuides(x: 100, y: 200))
    #expect(moving.center == CGPoint(x: 0.5, y: 0.9))
  }

  @Test("Align adjacent scaled edges and centers, ignoring the moving layer")
  func layerSnap() throws {
    let target = try layer(x: 50, y: 60, scale: 2)
    var moving = try layer(x: 83, y: 58)
    let guides = moving.snap(in: board, to: [moving, target], fit: 1)
    #expect(guides == CanvasGuides(x: 70, y: 60))
    #expect(moving.center == CGPoint(x: 0.4, y: 0.3))
  }

  @Test("Use the closest alignment within five screen points")
  func snapDistance() throws {
    let target = try layer(x: 106, y: 150)
    var moving = try layer(x: 104, y: 103)
    let guides = moving.snap(in: board, to: [target], fit: 2)
    #expect(guides == CanvasGuides(x: 106))
    #expect(moving.center == CGPoint(x: 0.53, y: 0.515))
    #expect(moving.snap(in: board, to: [], fit: 0.5) == CanvasGuides(x: 100, y: 100))
  }

  @Test("Only newly acquired or changed guides trigger snap feedback")
  func snapFeedback() {
    let none = CanvasGuides()
    let vertical = CanvasGuides(x: 50)
    let both = CanvasGuides(x: 50, y: 100)
    #expect(vertical.hasNewAlignment(since: none))
    #expect(both.hasNewAlignment(since: none))
    #expect(both.hasNewAlignment(since: vertical))
    #expect(CanvasGuides(x: 60).hasNewAlignment(since: vertical))
    #expect(!both.hasNewAlignment(since: both))
    #expect(!vertical.hasNewAlignment(since: both))
    #expect(!none.hasNewAlignment(since: both))
  }

  @Test("PNG export scales the SwiftUI surface")
  func export() throws {
    let format = StorybookCanvas.Format("Test", width: 40, height: 30, scale: 3)
    let surface = Color.orange.frame(width: format.width, height: format.height)
    let data = try StorybookPNG(rendering: surface, scale: format.scale).data
    let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    #expect(image.width == 120)
    #expect(image.height == 90)
    #expect(format.dimensions == "120 × 90")
  }
}
