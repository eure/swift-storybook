# Catalog

## Thumbnails

The catalog shows previews as a thumbnail grid. Select a card to open the normal,
interactive preview. On iOS, use the toolbar to switch between thumbnails and the
existing folder list; the choice is remembered. On macOS, the sidebar remains
available alongside the grid, and the **Thumbnails** toolbar button returns from
a selected preview to the grid. Search filters the thumbnail catalog too.

Thumbnails capture SwiftUI and native view previews in a fixed 480 × 360-point
viewport, then scale that image into each card. Tall content is clipped rather
than exported at its full height. Images are generated on demand and kept in a
bounded, in-memory cache keyed by declaration and light/dark appearance; relaunch
the host to regenerate them. Snapshot creation executes preview code, so previews
should use safe fixture data. Async content may show its initial loading state.
Controller and unsupported previews show an **Open to Preview** placeholder;
browsing thumbnails never automatically presents a controller.

## Appearance

Each page has a Light / Dark toggle in its navigation bar. A page opens in the host's appearance, and a tap switches only that page, including UIKit views inside it, without relaunching the app. The catalog and other pages keep the host's appearance.

The toggle sets the SwiftUI color scheme of the page's content. A SwiftUI sheet presented from the page inherits it for its content, but its background keeps the host's appearance, and alerts keep the host's appearance. To check presented UI, change the host's appearance instead.

The page toggle exposes the accessibility identifier `storybook.page.appearance.toggle`. The catalog has its own toggle, `storybook.appearance.toggle`.

## Discovery

Storybook discovers previews in the app executable and linked dynamic frameworks.

Each catalog entry renders one preview. Parameterized or grouped preview
declarations show an unsupported-content diagnostic.

Previews in a static library may require the `-all_load` linker flag. Without it,
the linker can remove preview symbols that appear unused, so Storybook can't
find them.
