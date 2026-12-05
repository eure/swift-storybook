import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif os(macOS)
import AppKit
#endif

public struct StorybookDisplayRootView: View {

  private let book: BookContainer
  @State private var returnToCatalog: (@MainActor () -> Void)?

  /// Creates a Storybook that opens its catalog, subject to the user's
  /// auto-open-last-page setting.
  @MainActor
  public init(bookStore: BookStore) {
    self.book = .init(
      store: bookStore,
      initialPresentation: .automaticCatalog
    )
  }

  /// Creates a Storybook that immediately opens an exactly matched page.
  ///
  /// An unresolved or ambiguous selector produces a diagnostic screen inside
  /// Storybook instead of silently opening a different page.
  @MainActor
  public init(
    bookStore: BookStore,
    initialPage: BookPageSelector
  ) {
    self.book = .init(
      store: bookStore,
      initialPresentation: Self.resolve(
        initialPage,
        in: bookStore
      )
    )
  }

  /// Creates a Storybook for a parsed programmable launch request.
  ///
  /// Use `StorybookLaunchRequest.init(arguments:)` at the host application's
  /// startup boundary, before constructing its normal root view.
  @MainActor
  public init(
    bookStore: BookStore,
    launchRequest: StorybookLaunchRequest
  ) {
    let initialPresentation: BookInitialPresentation
    switch launchRequest {
    case .catalog:
      initialPresentation = .catalog
    case .page(let selector):
      initialPresentation = Self.resolve(selector, in: bookStore)
    case .fullScreenPage(let selector):
      initialPresentation = Self.resolve(
        selector,
        in: bookStore,
        fullScreen: true
      )
    case .invalid(let diagnostic):
      initialPresentation = .failure(.invalid(diagnostic))
    }

    self.book = .init(
      store: bookStore,
      initialPresentation: initialPresentation
    )
  }

  public var body: some View {

    _ViewControllerHost {
      let controller = _ViewController(
        content: book.environment(\.storybookReturnAction, $returnToCatalog)
      )
      return controller
    }
    .ignoresSafeArea()
    .focusedSceneValue(\.storybookReturnToCatalog, returnToCatalog)

  }

  @MainActor
  private static func resolve(
    _ selector: BookPageSelector,
    in store: BookStore,
    fullScreen: Bool = false
  ) -> BookInitialPresentation {
    do {
      let page = try store.resolve(selector)
      return fullScreen ? .fullScreenPage(page) : .page(page)
    } catch let error as BookPageResolutionError {
      return .failure(.resolution(error))
    } catch {
      return .failure(.unexpected(error.localizedDescription))
    }
  }
}

public struct BookActionHosting<Content: View>: View {

  private let content: Content

  public init(@ViewBuilder content: () -> Content) {
    self.content = content()
  }

  public var body: some View {

    _ViewControllerHost {
      let controller = _ViewController(content: content)
      return controller
    }
    .ignoresSafeArea()

  }
}

/// The navigation state Storybook should establish on its first presentation.
private enum BookInitialPresentation {
  case automaticCatalog
  case catalog
  case page(BookPage)
  case fullScreenPage(BookPage)
  case failure(StorybookLaunchFailure)
}

/// A launch failure that can be rendered without choosing an unintended page.
private enum StorybookLaunchFailure {
  case invalid(StorybookLaunchDiagnostic)
  case resolution(BookPageResolutionError)
  case unexpected(String)

  var reason: String {
    switch self {
    case .invalid(let diagnostic):
      return diagnostic.message
    case .resolution(let error):
      switch error {
      case .notFound:
        return "No Storybook page exactly matched the request."
      case .ambiguous(let selector, _):
        if selector.line != nil {
          return
            "Multiple pages share this exact name and source location. Give each page a unique name."
        }
        if selector.fileID != nil {
          return
            "More than one Storybook page matched the request. Add a candidate line number."
        }
        return
          "More than one Storybook page matched the request. Add a candidate file ID and, when needed, its line number."
      }
    case .unexpected(let message):
      return message
    }
  }

  var launchArguments: [String]? {
    let selector: BookPageSelector
    switch self {
    case .invalid, .unexpected:
      return nil
    case .resolution(let error):
      switch error {
      case .notFound(let value, _), .ambiguous(let value, _):
        selector = value
      }
    }

    return selector.launchArguments
  }

  var candidates: [BookPageDescriptor] {
    switch self {
    case .invalid, .unexpected:
      return []
    case .resolution(let error):
      let candidates: [BookPageDescriptor]
      switch error {
      case .notFound(_, let values), .ambiguous(_, let values):
        candidates = values
      }

      var seen: Set<BookPageDescriptor> = []
      return candidates.filter { candidate in
        seen.insert(candidate).inserted
      }
    }
  }
}

/// Selects the catalog or diagnostic surface for the requested launch mode.
private struct BookContainer: View {

  private let store: BookStore
  private let initialPresentation: BookInitialPresentation

  init(
    store: BookStore,
    initialPresentation: BookInitialPresentation
  ) {
    self.store = store
    self.initialPresentation = initialPresentation
  }

  var body: some View {
    switch initialPresentation {
    case .automaticCatalog:
      BookCatalogView(
        store: store,
        initialPage: nil,
        shouldAutoOpenLastPage: true
      )
    case .catalog:
      BookCatalogView(
        store: store,
        initialPage: nil,
        shouldAutoOpenLastPage: false
      )
    case .page(let page):
      BookCatalogView(
        store: store,
        initialPage: page,
        shouldAutoOpenLastPage: false
      )
    case .fullScreenPage(let page):
      #if os(macOS)
      BookSidebarCatalogView(
        store: store,
        initialPage: page,
        shouldAutoOpenLastPage: false
      )
      #else
      BookCatalogView(
        store: store,
        initialPage: nil,
        shouldAutoOpenLastPage: false,
        initialFullScreenPage: page
      )
      #endif
    case .failure(let failure):
      StorybookLaunchFailureView(failure: failure)
    }
  }
}

#if os(macOS)
private typealias BookCatalogView = BookSidebarCatalogView
#else
/// Owns catalog navigation, search, settings, and page history presentation.
private struct BookCatalogView: View {

  private static let userDefaults =
    UserDefaults(suiteName: "jp.eure.storybook2") ?? .standard

  struct UniqueBox<T>: Hashable {

    static func == (lhs: UniqueBox<T>, rhs: UniqueBox<T>) -> Bool {
      lhs.uuid == rhs.uuid
    }

    func hash(into hasher: inout Hasher) {
      hasher.combine(uuid)
    }

    let uuid: UUID = .init()
    let value: T

    init(value: T) {
      self.value = value
    }
  }

  @ObservedObject private var store: BookStore
  @State private var thumbnailCache = StorybookThumbnailCache()

  @AppStorage("showThumbnails", store: BookCatalogView.userDefaults)
  private var showThumbnails = true

  @AppStorage("autoOpenLastPage", store: BookCatalogView.userDefaults)
  private var autoOpenLastPage: Bool = true

  private let shouldAutoOpenLastPage: Bool

  @State private var query: String = ""
  @State private var result: [Book.Node] = []
  @State private var currentTask: Task<Void, Error>?
  @State private var showSettings: Bool = false
  @State private var fullScreenPage: BookPage?
  @State private var path: NavigationPath

  @Environment(\.storybook_targetViewController) private var targetViewController
  @Environment(\.storybookReturnAction) private var returnAction

  @State private var appearanceContext = AppearanceContext()

  private var openFullScreenPageAction: @MainActor (BookPage) -> Void {
    { page in
      targetViewController?.view.window?.endEditing(true)
      fullScreenPage = page
    }
  }

  @MainActor
  init(
    store: BookStore,
    initialPage: BookPage?,
    shouldAutoOpenLastPage: Bool,
    initialFullScreenPage: BookPage? = nil
  ) {
    self.store = store
    self.shouldAutoOpenLastPage = shouldAutoOpenLastPage
    self._fullScreenPage = .init(initialValue: initialFullScreenPage)

    var initialPath = NavigationPath()
    if let initialPage {
      initialPath.append(UniqueBox(value: initialPage))
    }
    self._path = .init(initialValue: initialPath)

  }

  var body: some View {
    NavigationStack(path: $path) {
      Group {
        if showThumbnails {
          StorybookThumbnailGallery(
            nodes: query.isEmpty ? store.book.contents : result,
            cache: thumbnailCache
          ) { page in
            path.append(UniqueBox(value: page))
          }
        } else {
          catalogList
        }
      }
      .navigationTitle(store.title)
      .preferredColorScheme(appearanceContext.overrideColorScheme)
      .searchable(text: $query, prompt: "Search")
      .toolbar {
        ToolbarItem(placement: .navigation) {
          Button {
            showSettings = true
          } label: {
            Image(systemName: "gearshape.fill")
          }
        }
        ToolbarItem(placement: .topBarTrailing) {
          Button {
            showThumbnails.toggle()
          } label: {
            Label(
              showThumbnails ? "List" : "Thumbnails",
              systemImage: showThumbnails ? "list.bullet" : "square.grid.2x2"
            )
          }
          .accessibilityIdentifier("storybook.catalog.layout.toggle")
        }
        ToolbarItem(placement: .topBarTrailing) {
          AppearanceButton(context: appearanceContext)
            .accessibilityIdentifier("storybook.appearance.toggle")
        }
      }
      .navigationDestination(for: UniqueBox<BookPage>.self) { page in
        BookPageDestination(page: page.value)
          .environment(\.bookContext, store)
      }
      .sheet(isPresented: $showSettings) {
        SettingsView()
          #if os(macOS)
          .frame(minWidth: 400, minHeight: 220)
          #endif
      }
    }
    .environment(\.storybook_openFullScreenPage, openFullScreenPageAction)
    .fullScreenCover(item: $fullScreenPage) { page in
      _ViewControllerHost {
        _FullScreenPageViewController(
          content:
            BookPageDestination(page: page, presentation: .fullScreen)
              .environment(\.bookContext, store)
              .environment(\.appearanceContext, appearanceContext),
          onReturnToCatalog: {
            fullScreenPage = nil
          }
        )
      }
      .ignoresSafeArea()
    }
    .onChange(of: fullScreenPage != nil, initial: true) { _, hasFullscreenPage in
      guard StorybookCatalogCommand.usesMenuBar else { return }
      if hasFullscreenPage {
        returnAction.wrappedValue = { [page = $fullScreenPage] in page.wrappedValue = nil }
      } else {
        returnAction.wrappedValue = nil
      }
    }
    .environment(\.bookContext, store)
    .environment(\.appearanceContext, appearanceContext)
    .onChange(of: appearanceContext.overrideColorScheme, initial: true) { _, newValue in
      let style: UIUserInterfaceStyle = switch newValue {
      case .light?: .light
      case .dark?: .dark
      case nil: .unspecified
      @unknown default: .unspecified
      }
      targetViewController?.children.forEach { $0.overrideUserInterfaceStyle = style }
    }
    .onAppear {
      guard shouldAutoOpenLastPage, autoOpenLastPage else {
        return
      }

      // Deferring avoids an iOS 26 navigation hang when returning to the root.
      Task {
        guard path.isEmpty else {
          return
        }
        if let page = store.historyPages.first {
          path.append(UniqueBox(value: page))
        }
      }
    }
    .onChange(
      of: query,
      perform: { value in
        guard value.isEmpty == false else {
          currentTask?.cancel()
          result = []
          return
        }

        currentTask?.cancel()
        currentTask = Task {
          let result = await store.search(query: value)

          guard Task.isCancelled == false else {
            return
          }

          self.result = result
        }
      }
    )
  }

  private var catalogList: some View {
    List {
      if result.isEmpty == false {
        Section("Search Result") {
          ForEach(result) { node in
            SearchResultNodeView(node: node)
          }
        }
      }
      Section("History") {
        ForEach(store.historyPages) { page in
          page
        }
      }
      store.book
    }
  }
}
#endif

/// Presents an actionable launch diagnostic and deterministic candidates.
private struct StorybookLaunchFailureView: View {

  let failure: StorybookLaunchFailure

  var body: some View {
    NavigationStack {
      List {
        Section("Reason") {
          Text(failure.reason)
        }
        if let launchArguments = failure.launchArguments {
          Section("Launch arguments") {
            ForEach(
              Array(launchArguments.enumerated()),
              id: \.offset
            ) { _, argument in
              Text(argument)
                .font(.caption.monospaced())
                .textSelection(.enabled)
            }
          }
        }
        if failure.candidates.isEmpty == false {
          Section("Candidates") {
            ForEach(failure.candidates, id: \.self) { candidate in
              VStack(alignment: .leading) {
                Text(candidate.name)
                Text("\(candidate.fileID):\(candidate.line)")
                  .font(.caption.monospacedDigit())
                  .foregroundStyle(.secondary)
                  .textSelection(.enabled)
              }
            }
          }
        }
      }
      .navigationTitle("Storybook launch failed")
      .accessibilityIdentifier("storybook.launch.failure")
    }
  }
}

private struct SearchResultNodeView: View {
  let node: Book.Node

  var body: some View {
    switch node {
    case .folder(let folder):
      DisclosureGroup {
        ForEach(folder.contents) { childNode in
          SearchResultNodeView(node: childNode)
        }
      } label: {
        HStack {
          Image(systemName: "folder.fill")
            .foregroundStyle(.blue)
          Text(folder.title)
        }
      }
    case .page(let page):
      page
    }
  }
}

#if canImport(UIKit)
class _ViewController<Content: View>: UIViewController {

  private let content: Content

  init(content: Content) {
    self.content = content
    super.init(nibName: nil, bundle: nil)
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func viewDidLoad() {
    super.viewDidLoad()

    let hosting = UIHostingController(
      rootView: content._storybookTargetViewController(StorybookControllerReference(self))
    )

    addChild(hosting)
    view.addSubview(hosting.view)
    hosting.view.translatesAutoresizingMaskIntoConstraints = false

    NSLayoutConstraint.activate([
      hosting.view.topAnchor.constraint(equalTo: view.topAnchor),
      hosting.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
      hosting.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      hosting.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
    ])

    hosting.didMove(toParent: self)

  }

}

private final class _FullScreenPageViewController<Content: View>: _ViewController<Content> {

  private let onReturnToCatalog: @MainActor () -> Void

  init(
    content: Content,
    onReturnToCatalog: @escaping @MainActor () -> Void
  ) {
    self.onReturnToCatalog = onReturnToCatalog
    super.init(content: content)
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func viewDidLoad() {
    super.viewDidLoad()

    #if !targetEnvironment(macCatalyst)
    guard StorybookCatalogCommand.usesMenuBar == false else { return }
    let overlay = FullscreenControlOverlayViewController(onReturnToCatalog: onReturnToCatalog)
    addChild(overlay)
    overlay.view.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(overlay.view)
    NSLayoutConstraint.activate([
      overlay.view.topAnchor.constraint(equalTo: view.topAnchor),
      overlay.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
      overlay.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      overlay.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
    ])
    overlay.didMove(toParent: self)
    #endif
  }

  override var keyCommands: [UIKeyCommand]? {
    guard StorybookCatalogCommand.usesMenuBar else { return super.keyCommands }
    let command = UIKeyCommand(
      input: String(StorybookCatalogCommand.key.character),
      modifierFlags: [.command, .alternate, .shift],
      action: #selector(returnToCatalog(_:))
    )
    command.discoverabilityTitle = StorybookCatalogCommand.title
    return (super.keyCommands ?? []) + [command]
  }

  @objc private func returnToCatalog(_ sender: UIKeyCommand) {
    onReturnToCatalog()
  }
}

@available(iOS 26, *)
#Preview {

  @Previewable @State var flag = false

  NavigationStack {

    Color.purple
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Toggle(isOn: $flag) {
            Label("Hoge", systemImage: "sun.max")
          }
        }

      }

  }
  //  .preferredColorScheme(.dark)

}

#endif
