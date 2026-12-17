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
