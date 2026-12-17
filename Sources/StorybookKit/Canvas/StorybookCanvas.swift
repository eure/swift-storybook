import SwiftUI

@MainActor struct CanvasLayer: Identifiable {
  let id = UUID()
  let component: CanvasComponent
  var center = CGPoint(x: 0.5, y: 0.5)
  var scale: CGFloat = 1

  mutating func move(from start: CGPoint, by delta: CGSize, in size: CGSize) {
    center.x = min(1, max(0, start.x + delta.width / size.width))
    center.y = min(1, max(0, start.y + delta.height / size.height))
  }
}

/// Compose named SwiftUI previews on a resizable artboard and export a PNG.
public struct StorybookCanvas: View {
  private let formats: [Format]
  private let backgrounds: [Background]
  @State private var formatIndex = 0
  @State private var backgroundIndex = 0
  private var format: Format {
    formats.indices.contains(formatIndex) ? formats[formatIndex] : formats[0]
  }
  private var background: Background {
    backgrounds.indices.contains(backgroundIndex) ? backgrounds[backgroundIndex] : backgrounds[0]
  }

  /// Empty collections use the same defaults as the no-argument initializer.
  public init(formats: [Format] = [], backgrounds: [Background] = []) {
    self.formats =
      formats.isEmpty
      ? [
        Format("Portrait", width: 360, height: 480, scale: 3),
        Format("Landscape", width: 400, height: 300, scale: 4),
      ] : formats
    self.backgrounds =
      backgrounds.isEmpty
      ? [
        Background("Light") { Color(white: 0.94) },
        Background("Dark") { Color(white: 0.14) },
      ] : backgrounds
  }

  @State private var layers: [CanvasLayer] = []
  @State private var selection: UUID?
  @State private var choosing = false
  @State private var document: StorybookPNG?
  @State private var saving = false
  @State private var failed = false
  @GestureState private var origin: CGPoint?

  private var active: Int? { layers.firstIndex { $0.id == selection } }

  public var body: some View {
    #if os(macOS)
      editor.frame(minWidth: 740, minHeight: 500)
    #else
      NavigationStack { editor.navigationTitle("Canvas").navigationBarTitleDisplayMode(.inline) }
    #endif
  }

  private var editor: some View {
    layout
      .toolbar {
        Button {
          choosing = true
        } label: {
          Label("Add Component", systemImage: "plus")
        }.keyboardShortcut("i", modifiers: .command)
        Button {
          do {
            document = try StorybookPNG(rendering: artwork(editing: false), scale: format.scale)
            saving = true
          } catch { failed = true }
        } label: {
          Label("Export PNG", systemImage: "square.and.arrow.down")
        }.keyboardShortcut("e", modifiers: .command).disabled(layers.isEmpty)
      }
      .sheet(isPresented: $choosing) {
        CanvasComponentPicker { component in
          var layer = CanvasLayer(component: component)
          let offset = CGFloat(layers.count % 5) * 0.06
          layer.center = CGPoint(x: 0.5 + offset, y: 0.5 + offset)
          layers.append(layer)
          selection = layer.id
        }
      }
      .fileExporter(
        isPresented: $saving, document: document, contentType: .png,
        defaultFilename: "Canvas-\(background.name)"
      ) { result in
        if case .failure = result { failed = true }
      }
      .alert("Export failed", isPresented: $failed) { Button("OK") {} }
  }

  @ViewBuilder private var layout: some View {
    #if os(macOS)
      HStack(spacing: 0) {
        stage.padding(32).background(.background.secondary)
        Divider()
        VStack(alignment: .leading, spacing: 20) {
          Text("Canvas").font(.headline)
          controls
          Spacer()
          Text(format.dimensions + " px").foregroundStyle(.secondary)
        }.padding(20).frame(width: 280)
      }
    #else
      VStack(spacing: 12) {
        stage
        controls
      }.padding(16)
    #endif
  }

  private var stage: some View {
    GeometryReader { proxy in
      let fit = min(proxy.size.width / format.width, proxy.size.height / format.height)
      artwork(editing: true)
        .scaleEffect(fit)
        .frame(width: proxy.size.width, height: proxy.size.height)
        .overlay {
          if layers.isEmpty {
            Button("Add Component", systemImage: "plus") { choosing = true }
              .buttonStyle(.borderedProminent).controlSize(.large)
          }
        }
    }
  }

  private func artwork(editing: Bool) -> some View {
    ZStack(alignment: .topLeading) {
      background.content
        .frame(width: format.width, height: format.height)
        .contentShape(Rectangle())
        .onTapGesture { selection = nil }
      ForEach(layers) { layer in
        layer.component.content
          .overlay {
            if editing && selection == layer.id {
              Rectangle().stroke(
                .white, style: StrokeStyle(lineWidth: 1 / layer.scale, dash: [4, 3])
              )
              .padding(-3).shadow(radius: 1)
            }
          }
          .background(Color.clear)
          .contentShape(Rectangle())
          .accessibilityElement(children: .ignore)
          .accessibilityLabel("Move " + layer.component.name)
          .accessibilityAddTraits(.isButton)
          .accessibilityAction { selection = layer.id }
          .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named("Artboard"))
              .updating($origin) { _, start, _ in
                if start == nil { start = layer.center }
              }
              .onChanged { drag in
                guard let index = layers.firstIndex(where: { $0.id == layer.id }) else { return }
                selection = layer.id
                layers[index].move(
                  from: origin ?? layer.center, by: drag.translation,
                  in: CGSize(width: format.width, height: format.height))
              }
          )
          .scaleEffect(layer.scale)
          .position(x: layer.center.x * format.width, y: layer.center.y * format.height)
      }
    }
    .frame(width: format.width, height: format.height)
    .coordinateSpace(name: "Artboard")
    .clipped()
    .contentShape(Rectangle())

  }

  @ViewBuilder private var controls: some View {
    if formats.count > 1 {
      Picker("Format", selection: $formatIndex) {
        ForEach(formats.indices, id: \.self) { Text(formats[$0].name) }
      }.pickerStyle(.segmented).labelsHidden()
    }
    if backgrounds.count > 1 {
      Picker("Background", selection: $backgroundIndex) {
        ForEach(backgrounds.indices, id: \.self) { Text(backgrounds[$0].name) }
      }.pickerStyle(.segmented).labelsHidden()
    }
    Divider()
    HStack {
      Menu {
        ForEach(Array(layers.enumerated().reversed()), id: \.element.id) { i, layer in
          Button("\(i + 1) · \(layer.component.name)") { selection = layer.id }
        }
      } label: {
        Text(active.map { layers[$0].component.name } ?? "Layers").lineLimit(1)
      }.disabled(layers.isEmpty)
      Spacer()
      Button {
        if let i = active {
          let layer = layers.remove(at: i)
          layers.append(layer)
        }
      } label: {
        Label("Bring to Front", systemImage: "square.3.layers.3d.top.filled")
      }
      .disabled(active == nil || active == layers.count - 1)
      Button(role: .destructive) {
        if let i = active {
          layers.remove(at: i)
          selection = layers.last?.id
        }
      } label: {
        Label("Remove", systemImage: "trash")
      }
      .disabled(active == nil)
    }.labelStyle(.iconOnly)
    HStack {
      Slider(
        value: Binding(
          get: { active.map { layers[$0].scale } ?? 1 },
          set: { value in if let i = active { layers[i].scale = value } }),
        in: 0.25...5
      ) { Text("Scale") }.labelsHidden()
      Text(String(format: "%.2f×", active.map { layers[$0].scale } ?? 1)).monospacedDigit()
    }.disabled(active == nil)
  }
}
