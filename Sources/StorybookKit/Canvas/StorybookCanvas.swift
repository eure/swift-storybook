import SwiftUI

@MainActor struct CanvasLayer: Identifiable {
  let id = UUID()
  let component: CanvasComponent
  var center = CGPoint(x: 0.5, y: 0.5)
  var scale: CGFloat = 1
  var contentSize: CGSize = .zero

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

  private struct Placement {
    let id: UUID
    let center: CGPoint
    let guides: CanvasGuides
  }
  @GestureState private var dragPreview: Placement?

  private var active: Int? { layers.firstIndex { $0.id == selection } }

  public var body: some View {
    #if os(macOS)
      editor.frame(minWidth: 740, minHeight: 560)
    #else
      NavigationStack { editor.navigationTitle("Canvas").navigationBarTitleDisplayMode(.inline) }
    #endif
  }

  private var addButton: some View {
    Button {
      choosing = true
    } label: {
      Label("Add Component", systemImage: "plus")
        .frame(maxWidth: layers.isEmpty ? .infinity : nil)
    }
    .keyboardShortcut("i", modifiers: .command)
    .help("Add Component")
  }

  private var exportButton: some View {
    Button {
      do {
        document = try StorybookPNG(rendering: artwork(editing: false), scale: format.scale)
        saving = true
      } catch { failed = true }
    } label: {
      Label("Export PNG", systemImage: "square.and.arrow.down")
        #if os(macOS)
          .frame(maxWidth: .infinity)
        #endif
    }
    .keyboardShortcut("e", modifiers: .command)
    .disabled(layers.isEmpty)
  }

  private var editor: some View {
    layout
      #if !os(macOS)
        .toolbar {
          Button {
            choosing = true
          } label: {
            Label("Add Component", systemImage: "plus")
          }
          .keyboardShortcut("i", modifiers: .command)
          exportButton
        }
      #endif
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
        stage.padding(32)
          .background(Color(nsColor: .underPageBackgroundColor))
        Divider()
        inspector
      }
    #else
      VStack(spacing: 12) {
        stage
        controls
      }.padding(16)
    #endif
  }

  #if os(macOS)
    private var inspector: some View {
      VStack(alignment: .leading, spacing: 0) {
        VStack(alignment: .leading, spacing: 16) {
          HStack(spacing: 8) {
            Text("Format").font(.headline)
            Spacer(minLength: 0)
            Picker("Format", selection: $formatIndex) {
              ForEach(formats.indices, id: \.self) { index in
                Label(
                  formats[index].name,
                  systemImage: formats[index].width < formats[index].height
                    ? "rectangle.portrait" : "rectangle")
              }
            }
            .labelsHidden().controlSize(.large)
          }
          VStack(alignment: .leading, spacing: 8) {
            Text("Background").font(.headline)
            let swatchWidth: CGFloat = backgrounds.count == 2 ? 114 : 72
            ScrollView(.horizontal) {
              HStack(spacing: 12) {
                ForEach(backgrounds.indices, id: \.self) { index in
                  let choice = backgrounds[index]
                  let selected = index == backgroundIndex
                  Button {
                    backgroundIndex = index
                  } label: {
                    VStack(spacing: 6) {
                      let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
                      choice.content
                        .allowsHitTesting(false)
                        .frame(width: swatchWidth, height: 40)
                        .clipShape(shape)
                        .overlay(shape.strokeBorder(.primary.opacity(0.14)))
                        .overlay {
                          if selected {
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                              .strokeBorder(Color.accentColor, lineWidth: 2).padding(-3)
                          }
                        }
                      Text(choice.name).font(.caption).lineLimit(1)
                    }
                    .frame(width: swatchWidth)
                    .contentShape(Rectangle())
                  }
                  .buttonStyle(.plain)
                  .help(choice.name)
                  .accessibilityLabel(choice.name)
                  .accessibilityAddTraits(selected ? .isSelected : [])
                }
              }
              .padding(4)
            }
            .scrollIndicators(.hidden)
            .padding(.horizontal, -4)
          }
        }
        .padding(20)
        Divider()
        HStack {
          Text("Layers").font(.headline)
          Spacer()
          if !layers.isEmpty {
            addButton.labelStyle(.iconOnly).buttonStyle(.borderless)
          }
        }.padding(.horizontal, 20).frame(height: 44)
        if layers.isEmpty {
          addButton.frame(maxWidth: .infinity)
            .buttonStyle(.borderedProminent).controlSize(.large)
            .padding(.horizontal, 20)
          Spacer()
        } else {
          List(selection: $selection) {
            ForEach(layers.reversed()) { layer in
              Label(layer.component.name, systemImage: "square.on.square")
                .lineLimit(1).tag(layer.id)
            }
          }
          .listStyle(.sidebar).scrollContentBackground(.hidden)
          if active != nil {
            Divider()
            VStack(spacing: 12) {
              HStack {
                Text("Scale").font(.headline)
                Spacer()
                layerActions.labelStyle(.iconOnly).buttonStyle(.borderless)
              }
              scaleControl
            }.padding(20)
          }
        }
        Divider()
        VStack(spacing: 10) {
          Text(format.dimensions + " px").monospacedDigit().foregroundStyle(.secondary)
          exportButton.controlSize(.large).buttonStyle(.borderedProminent)
        }.padding(20)
      }
      .frame(width: 280)
      .background(.regularMaterial)
    }
  #endif

  private var stage: some View {
    GeometryReader { proxy in
      let fit = min(proxy.size.width / format.width, proxy.size.height / format.height)
      artwork(editing: true, fit: fit)
        .sensoryFeedback(trigger: dragPreview?.guides ?? CanvasGuides()) { old, new in
          guard new.hasNewAlignment(since: old) else { return nil }
          #if os(macOS)
            return .alignment
          #else
            return .selection
          #endif
        }
        #if os(macOS)
          .shadow(color: .black.opacity(0.15), radius: 8, y: 3)
        #endif
        .scaleEffect(fit)
        .frame(width: proxy.size.width, height: proxy.size.height)
        #if !os(macOS)
          .overlay {
            if layers.isEmpty {
              Button("Add Component", systemImage: "plus") { choosing = true }
              .buttonStyle(.borderedProminent).controlSize(.large)
            }
          }
        #endif
    }
  }

  private func placement(of layer: CanvasLayer, by delta: CGSize, fit: CGFloat) -> Placement {
    var moving = layer
    let size = CGSize(width: format.width, height: format.height)
    moving.move(from: layer.center, by: delta, in: size)
    let guides = delta == .zero ? CanvasGuides() : moving.snap(in: size, to: layers, fit: fit)
    return Placement(id: layer.id, center: moving.center, guides: guides)
  }

  private func artwork(editing: Bool, fit: CGFloat = 1) -> some View {
    ZStack(alignment: .topLeading) {
      background.content
        .frame(width: format.width, height: format.height)
        .contentShape(Rectangle())
        .onTapGesture { selection = nil }
      ForEach(layers) { layer in
        let preview = editing && dragPreview?.id == layer.id ? dragPreview : nil
        let center = preview?.center ?? layer.center
        layer.component.content
          .onGeometryChange(for: CGSize.self) { $0.size } action: { size in
            if editing, let index = layers.firstIndex(where: { $0.id == layer.id }) {
              layers[index].contentSize = size
            }
          }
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
              .updating($dragPreview) { drag, state, _ in
                state = placement(of: layer, by: drag.translation, fit: fit)
              }
              .onChanged { _ in selection = layer.id }
              .onEnded { drag in
                guard let index = layers.firstIndex(where: { $0.id == layer.id }) else { return }
                layers[index].center = placement(of: layer, by: drag.translation, fit: fit).center
              }
          )
          .scaleEffect(layer.scale)
          .position(x: center.x * format.width, y: center.y * format.height)
      }
    }
    .overlay {
      if editing, let guides = dragPreview?.guides, fit > 0 {
        Path { path in
          if let x = guides.x {
            path.move(to: CGPoint(x: x, y: 0))
            path.addLine(to: CGPoint(x: x, y: format.height))
          }
          if let y = guides.y {
            path.move(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: format.width, y: y))
          }
        }
        .stroke(.pink, lineWidth: 1 / fit)
        .allowsHitTesting(false)
      }
    }
    .frame(width: format.width, height: format.height)
    .coordinateSpace(name: "Artboard")
    .clipped()
    .contentShape(Rectangle())
    .environment(\.colorScheme, .light)
  }

  #if !os(macOS)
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
        layerActions
      }.labelStyle(.iconOnly)
      scaleControl
    }

  #endif

  @ViewBuilder private var layerActions: some View {
    Button {
      if let i = active {
        let layer = layers.remove(at: i)
        layers.append(layer)
      }
    } label: {
      Label("Bring to Front", systemImage: "square.3.layers.3d.top.filled")
    }
    .help("Bring to Front")
    .disabled(active == nil || active == layers.count - 1)
    Button(role: .destructive) {
      if let i = active {
        layers.remove(at: i)
        selection = layers.last?.id
      }
    } label: {
      Label("Remove", systemImage: "trash")
    }
    .help("Remove Layer")
    .disabled(active == nil)
  }

  private var scaleControl: some View {
    HStack {
      Slider(
        value: Binding(
          get: { active.map { layers[$0].scale } ?? 1 },
          set: { value in if let i = active { layers[i].scale = value } }),
        in: 0.25...5
      ) { Text("Scale") }.labelsHidden()
      Text(active.map { String(format: "%.2f×", layers[$0].scale) } ?? "—").monospacedDigit()
    }.disabled(active == nil)
  }
}
