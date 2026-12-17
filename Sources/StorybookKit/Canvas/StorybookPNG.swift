import SwiftUI
import UniformTypeIdentifiers

/// A PNG rendered from SwiftUI content, ready to save with fileExporter.
public struct StorybookPNG: FileDocument {
  public static var readableContentTypes: [UTType] { [.png] }
  public let data: Data
  @MainActor public init(rendering content: some View, scale: CGFloat) throws {
    guard scale.isFinite && scale > 0 else { throw CocoaError(.fileWriteUnknown) }
    let renderer = ImageRenderer(content: content)
    renderer.scale = scale
    #if os(macOS)
      guard let image = renderer.cgImage,
        let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
      else { throw CocoaError(.fileWriteUnknown) }
    #else
      guard let data = renderer.uiImage?.pngData() else { throw CocoaError(.fileWriteUnknown) }
    #endif
    self.data = data
  }

  public init(configuration: ReadConfiguration) throws {
    guard let bytes = configuration.file.regularFileContents else {
      throw CocoaError(.fileReadCorruptFile)
    }
    data = bytes
  }
  public func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
    FileWrapper(regularFileWithContents: data)
  }
}
