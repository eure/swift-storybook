# Canvas

Use the standalone canvas in an iOS 17 or macOS 14 app with SwiftUI previews.
The default initializer provides portrait and landscape formats and two backgrounds.

```swift
import StorybookKit
import SwiftUI

struct Composer: View {
  var body: some View {
    StorybookCanvas()
  }
}
```

Use **Add Component** to find a preview, then drag it to position it. Add the same
preview multiple times, change the selected layer's scale, or use the layer menu
to select an obscured layer. While dragging, centers snap to centers and edges
snap to edges of the artboard or other layers within 5 points on screen. Pink
guides show the alignment. Export PNG omits guides and selection outlines. Layers live
only for the lifetime of the canvas. Use the catalog for interactive previews.

Supply formats in points and a pixel scale, and use a SwiftUI view for each background.
The first item in each array is initially selected. This example exports 1080 × 1440 pixels.

```swift
StorybookCanvas(
  formats: [.init("Portrait", width: 360, height: 480, scale: 3)],
  backgrounds: [.init("Ocean") {
    LinearGradient(colors: [.indigo, .teal], startPoint: .top, endPoint: .bottom)
  }]
)
```

Use finite positive dimensions and scale, with at least one pixel per axis and up to
32 million pixels total. Canvas uses SwiftUI ImageRenderer. Native platform views,
controllers, and asynchronously loaded content may be missing in the exported file.
Use self-contained SwiftUI previews with fixture data.
