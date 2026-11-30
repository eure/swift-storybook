import SwiftUI
import Testing

@testable import StorybookKit

#if canImport(UIKit)
  import UIKit
#elseif os(macOS)
  import AppKit
#endif

@Suite("Thumbnail catalog")
@MainActor
struct StorybookThumbnailTests {

  @Test("The scaled container keeps the canvas aspect and lays out content at the canvas size")
  func scaledContainer() throws {
    var proposedSizes: [CGSize] = []
    let preview = StorybookScaledPreview(canvasSize: .init(width: 480, height: 360)) {
      GeometryReader { proxy in
        let _ = proposedSizes.append(proxy.size)
        Color(red: 1, green: 0, blue: 0).frame(height: 10_000)
      }
    }
    let image = try render(preview, width: 240)
    #expect(image.size == CGSize(width: 240, height: 180))
    #expect(proposedSizes.last == CGSize(width: 480, height: 360))
    let color = try centerColor(of: preview, appearance: .light)
    #expect(color.red > 0.9)
    #expect(color.green < 0.1)
  }

  @Test("Live previews follow the catalog appearance")
  func appearance() throws {
    let page = page { .viewport { AnyView(AppearanceFixture()) } }
    let light = try centerColor(of: StorybookThumbnailPreview(page: page), appearance: .light)
    let dark = try centerColor(of: StorybookThumbnailPreview(page: page), appearance: .dark)
    #expect(light.red > 0.9)
    #expect(dark.red < 0.1)
  }

  @Test("Controller and unsupported previews show a placeholder without being created")
  func placeholders() throws {
    let controller = page {
      .presentedViewController {
        Issue.record("The catalog must not create controller previews")
        #if canImport(UIKit)
          return UIViewController()
        #else
          return NSViewController()
        #endif
      }
    }
    let unsupported = page { .unsupported("Not previewable") }
    for page in [controller, unsupported] {
      let image = try render(StorybookThumbnailPreview(page: page), width: 240)
      #expect(image.size == CGSize(width: 240, height: 180))
    }
  }

  @Test("Native view previews are shown live")
  func nativeView() throws {
    let page = page {
      #if canImport(UIKit)
        .uiView {
          let view = UIView()
          view.backgroundColor = .blue
          return view
        }
      #else
        .nsView {
          let view = NSView()
          view.wantsLayer = true
          view.layer?.backgroundColor = NSColor.blue.cgColor
          return view
        }
      #endif
    }
    let color = try centerColor(of: StorybookThumbnailPreview(page: page), appearance: .light)
    #expect(color.blue > 0.9)
    #expect(color.red < 0.1)
  }

  @Test("Gallery entries preserve nested folder paths, page identity, and filtered nodes")
  func galleryEntries() {
    let first = BookPage(title: "Same name") { Color.red }
    let second = BookPage(title: "Same name") { Color.blue }
    let root = BookPage(title: "Root") { Color.green }
    let folder = Book(title: "Module") {
      Book(title: "Components.swift") {
        first
        second
      }
    }
    let entries = StorybookThumbnailGallery.entries(in: [.folder(folder), .page(root)])
    #expect(entries.map(\.id) == [first.id, second.id, root.id])
    #expect(
      entries.map(\.folderPath) == [
        "Module / Components.swift", "Module / Components.swift", "",
      ])
    #expect(StorybookThumbnailGallery.entries(in: [.page(second)]).map(\.id) == [second.id])
    #expect(StorybookThumbnailGallery.entries(in: []).isEmpty)
  }

  @Test("Overlapping folder and page search results produce one card per declaration")
  func overlappingSearchResults() async {
    let first = BookPage(title: "Counter") { Color.red }
    let second = BookPage(title: "Counter") { Color.blue }
    let folder = Book(title: "Counter") {
      first
      second
    }
    let store = BookStore(book: Book(title: "Catalog") { folder })
    let results = await store.search(query: "Counter")
    #expect(results.count == 3)
    for nodes in [results, Array(results.reversed())] {
      let entries = StorybookThumbnailGallery.entries(in: nodes)
      #expect(entries.count == 2)
      #expect(Set(entries.map(\.id)) == Set([first.id, second.id]))
    }
    let repeated = StorybookThumbnailGallery.entries(in: [.folder(folder), .folder(folder)])
    #expect(repeated.map(\.id) == [first.id, second.id])
    #expect(repeated.map(\.folderPath) == ["Counter", "Counter"])
  }

  #if canImport(UIKit)
    @Test("Native scrolling content uses the bounded viewport in both appearances")
    func nativeScrollView() throws {
      let page = page {
        .uiView {
          let root = UIView()
          root.backgroundColor = .systemBackground
          let scrollView = UIScrollView()
          let stack = UIStackView()
          stack.axis = .vertical
          stack.spacing = 12
          root.addSubview(scrollView)
          scrollView.translatesAutoresizingMaskIntoConstraints = false
          NSLayoutConstraint.activate([
            scrollView.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            scrollView.topAnchor.constraint(equalTo: root.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: root.bottomAnchor),
          ])
          scrollView.addSubview(stack)
          stack.translatesAutoresizingMaskIntoConstraints = false
          NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(
              equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(
              equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -20),
            stack.topAnchor.constraint(
              equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 20),
            stack.bottomAnchor.constraint(
              equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -20),
            stack.widthAnchor.constraint(
              equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -40),
          ])
          for _ in 0..<10 {
            let section = UIView()
            section.backgroundColor = .blue
            section.heightAnchor.constraint(equalToConstant: 120).isActive = true
            stack.addArrangedSubview(section)
          }
          return root
        }
      }
      for appearance in [StorybookViewportAppearance.light, .dark] {
        let color = try centerColor(
          of: StorybookThumbnailPreview(page: page), appearance: appearance)
        #expect(color.blue > 0.9)
        #expect(color.red < 0.1)
        #expect(color.green < 0.1)
      }
    }
  #endif

  private func render(
    _ view: some View,
    width: CGFloat,
    appearance: StorybookViewportAppearance = .light
  ) throws -> StorybookThumbnailImage {
    #if canImport(UIKit)
      let size = CGSize(width: width, height: width * 3 / 4)
      let host = UIHostingController(rootView: view)
      let window: UIWindow
      if let scene = UIApplication.shared.connectedScenes
        .compactMap({ $0 as? UIWindowScene })
        .first(where: { $0.activationState == .foregroundActive })
      {
        window = UIWindow(windowScene: scene)
      } else {
        window = UIWindow(frame: .zero)
      }
      window.frame = CGRect(origin: .zero, size: size)
      window.windowLevel = .init(rawValue: UIWindow.Level.normal.rawValue - 1)
      window.overrideUserInterfaceStyle = appearance == .dark ? .dark : .light
      window.rootViewController = host
      window.isHidden = false
      defer {
        window.isHidden = true
        window.rootViewController = nil
      }
      host.view.frame = window.bounds
      host.view.layoutIfNeeded()
      window.layoutIfNeeded()
      let format = UIGraphicsImageRendererFormat()
      format.scale = 1
      return UIGraphicsImageRenderer(size: size, format: format).image { context in
        if window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) == false {
          window.layer.render(in: context.cgContext)
        }
      }
    #else
      let viewport = StorybookViewport(
        descriptor: page { .unsupported("") }.descriptor,
        destination: { AnyView(view) }
      )
      return try StorybookViewportRenderer.render(
        viewport, width: width, scale: 1, appearance: appearance
      ).image
    #endif
  }

  private func centerColor(
    of view: some View,
    appearance: StorybookViewportAppearance
  ) throws -> (red: Double, green: Double, blue: Double) {
    let image = try render(view, width: 240, appearance: appearance)
    #if canImport(UIKit)
      let cgImage = try #require(image.cgImage)
      let pixel = try #require(cgImage.cropping(to: .init(x: 120, y: 90, width: 1, height: 1)))
      var bytes = [UInt8](repeating: 0, count: 4)
      let context = try #require(
        CGContext(
          data: &bytes, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
          space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
      context.draw(pixel, in: .init(x: 0, y: 0, width: 1, height: 1))
      return (Double(bytes[0]) / 255, Double(bytes[1]) / 255, Double(bytes[2]) / 255)
    #else
      let bitmap = try #require(image.representations.first as? NSBitmapImageRep)
      let color = try #require(bitmap.colorAt(x: 120, y: 90)?.usingColorSpace(.deviceRGB))
      return (color.redComponent, color.greenComponent, color.blueComponent)
    #endif
  }

  private func page(
    preview: @escaping @MainActor () -> StorybookViewPortPreview
  ) -> BookPage {
    BookPage(
      fileID: "ThumbnailTests/Fixture.swift", line: 1, title: "Fixture", usesScrollView: false,
      destination: {
        Issue.record("Thumbnail generation must not open the catalog destination")
        return AnyView(EmptyView())
      },
      viewPortPreview: preview
    )
  }
}

#if canImport(UIKit)
  private typealias StorybookThumbnailImage = UIImage
#else
  private typealias StorybookThumbnailImage = NSImage
#endif

private struct AppearanceFixture: View {
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    colorScheme == .dark ? Color.black : Color.white
  }
}
