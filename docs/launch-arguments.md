# Launch arguments

Storybook can parse a standard process argument and open its catalog or an exact page immediately. The host app must check the request before starting its normal UI; this package cannot intercept or replace an app's startup path by itself.

```swift
import Foundation
import StorybookKit
import SwiftUI

@main
struct ExampleApp: App {
  private let storybookLaunchRequest: StorybookLaunchRequest? = .init(
    arguments: ProcessInfo.processInfo.arguments
  )

  var body: some Scene {
    WindowGroup {
      if let storybookLaunchRequest {
        Storybook(launchRequest: storybookLaunchRequest)
      } else {
        AppRootView()
      }
    }
  }
}
```

## Custom books

Use the same request with a custom book:

```swift
@MainActor
func makeCustomStorybook(
  launchRequest: StorybookLaunchRequest
) -> some View {
  let book = Book(title: "Design System") {
    BookPage(title: "Primary button") {
      Button("Continue") {}
    }
  }

  return StorybookDisplayRootView(
    bookStore: BookStore(book: book),
    launchRequest: launchRequest
  )
}
```

## Arguments

The standard arguments are:

```text
--storybook
--storybook <page-name>
--storybook --storybook-name=<page-name>
--storybook <page-name> --storybook-fullscreen
--storybook <page-name> --storybook-file <module/file.swift>
--storybook <page-name> --storybook-file <module/file.swift> --storybook-line <line>
--storybook <page-name> --storybook-fullscreen --storybook-file <module/file.swift> --storybook-line <line>
```

`--storybook` opens the catalog. Supply each token above as a distinct process argument; a page name containing spaces remains one argument. The positional form is convenient for ordinary names; use the single argument `--storybook-name=<page-name>` when the exact name is empty or begins with `-`.

A name-only page request succeeds only when exactly one page has that name. Add the compiler-emitted `#fileID`, then the declaration line when necessary, to disambiguate duplicate names. Supplied page names and file identifiers are matched by their original UTF-8 bytes, without trimming, Unicode normalization, case folding, fuzzy search, or order-dependent fallback. Not-found and ambiguous requests remain visible in Storybook with candidate source locations and reusable launch-argument entries instead of opening another page. Pages that share the same name, file ID, and line must be given a unique declaration name or source location; Storybook does not choose between indistinguishable declarations.

## Fullscreen

Add `--storybook-fullscreen` after a page name to open that page without Storybook's navigation presentation. On iPhone, iPad, and Mac Catalyst, this uses a full-screen cover and displays the preview without Storybook's `NavigationStack`, title, appearance toolbar, or outer scrolling container; a preview-owned `NavigationStack` then supplies its own navigation and toolbar. Existing page requests continue to use push navigation. On native macOS, the request selects the page in the existing sidebar detail view rather than opening a separate cover.

On iPhone, the fullscreen preview has a draggable circular control near the lower trailing edge, with a glass effect on iOS 26 and later. Drag it to move, release to spring toward a horizontal edge based on release velocity, or catch it mid-spring to drag again. Tap it to open a SwiftUI `Menu` with **Return to Catalog**; dismissing the menu without choosing the action preserves the preview. The control is hosted alongside the preview inside the same fullscreen view controller, and touches outside the visible circle reach the preview. A sheet or controller presented by the preview can cover the control; close that presentation first to return. The control avoids a docked keyboard but does not move for a floating or undocked keyboard.

On iPad, Mac Catalyst, and native macOS, there is no floating control. Add `.commands { StorybookCatalogCommands() }` to your host's SwiftUI scene to expose **View > Return to Catalog** and the shortcut **⌘⌥⇧R**, as the demo does. On iPadOS versions without a menu bar, use the hardware keyboard shortcut. On native macOS, the command clears the current detail selection.

From the catalog on iPhone, iPad, or Mac Catalyst, open a page row's context menu and choose **Open Fullscreen**. The catalog, search text, and navigation state remain underneath the cover. Opening from the catalog ends active catalog text editing without clearing the query or resetting the scroll position.

## Try it with the demo

The demo app is the storybook of Trellis, a fictional design system in `Development/SwiftUIDemoApp/DesignSystem`. Previews are pushed onto Storybook's own `NavigationStack`, and a preview may still own a `NavigationStack` of its own. `#Preview("Screen - Plant List")` in `TrellisFlows.swift` does: its title and toolbar appear in Storybook's navigation bar, and it pushes a plant detail that opens a sheet and an alert. Open it with these distinct arguments:

```text
--storybook
Screen - Plant List
--storybook-file
SwiftUIDemoApp/TrellisFlows.swift
--storybook-line
271
```

The expected page identifier is `storybook.page|19:Screen - Plant List|33:SwiftUIDemoApp/TrellisFlows.swift|271`.

The [Add Plant screen](../Development/SwiftUIDemoApp/DesignSystem/TrellisFlows.swift#L275) lets you check preview-owned text input, child presentations, and the floating control.

For safe-area rendering, open `Screen - Watering` with `--storybook-fullscreen`. It draws a tinted background to every display edge while its header (`storybook.safeArea.top`) and pouring controls (`storybook.safeArea.bottom`) stay inside the safe area. Its page marker is `storybook.page|17:Screen - Watering|33:SwiftUIDemoApp/TrellisFlows.swift|279`.

## Page identifiers

After a page opens, its root exposes a deterministic accessibility identifier in this form:

```text
storybook.page|<name-byte-count>:<name>|<fileID-byte-count>:<fileID>|<line>
```

The counts are UTF-8 byte counts. This lets automation prove that a qualified request opened the intended page before taking a screenshot.
