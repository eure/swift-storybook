import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Adds Storybook's Return to Catalog command to a host scene's menu bar.
public struct StorybookCatalogCommands: Commands {

  @FocusedValue(\.storybookReturnToCatalog) private var returnToCatalog

  public init() {}

  @CommandsBuilder
  public var body: some Commands {
    if StorybookCatalogCommand.usesMenuBar {
      CommandGroup(after: .sidebar) {
        Button(StorybookCatalogCommand.title) {
          returnToCatalog?()
        }
        .keyboardShortcut(StorybookCatalogCommand.key, modifiers: .init([.command, .option, .shift]))
        .disabled(returnToCatalog == nil)
      }
    }
  }
}

@MainActor
enum StorybookCatalogCommand {

  static let title = "Return to Catalog"
  static let key: KeyEquivalent = "r"

  static var usesMenuBar: Bool {
    #if os(macOS) || targetEnvironment(macCatalyst)
    true
    #elseif canImport(UIKit)
    UIDevice.current.userInterfaceIdiom == .pad
    #else
    false
    #endif
  }
}

extension FocusedValues {
  @Entry var storybookReturnToCatalog: (@MainActor () -> Void)?
}

extension EnvironmentValues {
  @Entry var storybookReturnAction: Binding<(@MainActor () -> Void)?> = .constant(nil)
}
