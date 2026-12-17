import SwiftUI

@MainActor struct CanvasComponent: Identifiable {
  let id: String
  let name: String
  let viewport: StorybookViewport

  @MainActor static func discover(in nodes: [Book.Node] = Book.allBookPreviews() ?? [])
    -> [CanvasComponent]
  {
    let book = Book(title: "Canvas") { nodes }
    return book.allPages().compactMap { page in
      guard !page.descriptor.fileID.hasPrefix("StorybookKit/"),
        let viewport = try? StorybookViewport(page: page)
      else { return nil }
      return CanvasComponent(
        id: page.descriptor.accessibilityIdentifier,
        name: page.title, viewport: viewport)
    }
  }

  var content: some View {
    PreviewBounds {
      viewport.allowsHitTesting(false).accessibilityHidden(true)
    }
  }
}

// Propose a viewport to flexible previews while preserving intrinsic control sizes.
private struct PreviewBounds: Layout {
  private let proposal = ProposedViewSize(width: 288, height: 216)

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    subviews[0].sizeThatFits(self.proposal)
  }

  func placeSubviews(
    in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
  ) {
    subviews[0].place(at: bounds.origin, anchor: .topLeading, proposal: self.proposal)
  }
}

struct CanvasComponentPicker: View {
  let insert: (CanvasComponent) -> Void
  @Environment(\.dismiss) private var dismiss
  @State private var query = ""
  @State private var components: [CanvasComponent] = []

  private var results: [CanvasComponent] {
    components.filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }
  }

  var body: some View {
    NavigationStack {
      ScrollView {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 148), spacing: 12)], spacing: 16) {
          ForEach(results) { item in
            Button {
              insert(item)
              dismiss()
            } label: {
              VStack(alignment: .leading, spacing: 8) {
                item.content
                  .frame(width: 288, height: 216)
                  .scaleEffect(0.48)
                  .frame(width: 144)
                  .frame(height: 120)
                  .background(
                    Color(white: 0.33).gradient,
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                  )
                  .clipped()
                Text(item.name).font(.callout.weight(.medium)).lineLimit(1)
              }.contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(item.name)
          }
        }.padding(16)
      }
      .overlay {
        if results.isEmpty {
          ContentUnavailableView("No components", systemImage: "square.dashed")
        }
      }
      .navigationTitle("Add Component")
      .searchable(text: $query)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
      }
    }
    .task { components = CanvasComponent.discover() }
    #if os(macOS)
      .frame(width: 580, height: 490)
    #endif
  }
}
