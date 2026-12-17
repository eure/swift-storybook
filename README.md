<div align="center">

<img src="docs/images/hero.png" alt="Storybook running on a Mac and two iPhones, showing the previews of a plant-care app">

# Storybook for iOS and macOS

**Your `#Preview`s, as a component catalog inside your app.**

[![CI](https://github.com/eure/swift-storybook/actions/workflows/build.yml/badge.svg)](https://github.com/eure/swift-storybook/actions/workflows/build.yml) [![Release](https://img.shields.io/github/v/release/eure/swift-storybook?color=1F7A4D)](https://github.com/eure/swift-storybook/releases) ![Platforms](https://img.shields.io/badge/platforms-iOS%2017%20%7C%20macOS%2014%20%7C%20Mac%20Catalyst%2017-1F7A4D) [![License](https://img.shields.io/github/license/eure/swift-storybook?color=1F7A4D)](LICENSE)

[Quick start](#quick-start) · [Features](#features) · [Coding agents](#built-for-coding-agents) · [Documentation](#documentation)

</div>

## Write a preview. It's in the catalog.

Add `Storybook()` to your app once. It finds every `#Preview` at runtime, so there is nothing to register.

<table>
<tr>
<td width="60%">

```swift
#Preview("Row - Plants") {
  VStack(spacing: Trellis.Spacing.s) {
    ForEach(TrellisPlant.collection) { plant in
      TrellisPlantRow(plant: plant)
        .trellisCard(padding: Trellis.Spacing.s)
    }
  }
  .trellisCanvas()
}
```

</td>
<td width="40%"><img src="docs/images/preview.png" alt="The Row - Plants preview open in Storybook"></td>
</tr>
</table>

SwiftUI views, `UIView`, `UIViewController`, `NSView`, and `NSViewController` previews all work, and they keep working in Xcode.

## Features

<table>
<tr>
<td width="50%" valign="top">
<img src="docs/images/catalog.png" alt="The catalog as a grid of thumbnails">
<h3>Thumbnail catalog</h3>
See every component at a glance, search by name, or switch to a folder list.
</td>
<td width="50%" valign="top">
<img src="docs/images/appearance.png" alt="The same page in light and dark">
<h3>Light and dark per page</h3>
Switch one page without relaunching the app or changing the device.
</td>
</tr>
<tr>
<td width="50%" valign="top">
<img src="docs/images/fullscreen.png" alt="Two previews shown fullscreen with a floating control">
<h3>Fullscreen</h3>
Show a screen edge to edge, without Storybook's bars. On iPhone, a draggable control takes you back.
</td>
<td width="50%" valign="top">
<img src="docs/images/macos.png" alt="The catalog as a native Mac app with a sidebar">
<h3>Native on the Mac</h3>
The same previews in a resizable sidebar layout, including AppKit views.
</td>
</tr>
</table>

There is also a [canvas](docs/canvas.md): place several previews on a background, arrange them, and export a PNG.

## Why

In a large project with a complex build, Xcode previews can be hard to keep working. The `#Preview` declarations still describe valuable component states, but they stop helping.

Storybook runs them from a regular build of your app instead. That also means you can:

- Open previews on a physical device.
- Browse the catalog in an installed app, without an Xcode session.
- Ship a Storybook entry point in debug or internal builds.

## Quick start

**1. Add the package** and link `StorybookKit` to your app.

```swift
.package(url: "https://github.com/eure/swift-storybook.git", from: "3.5.0")
```

**2. Show `Storybook()`** in a catalog app or a debug-only screen.

```swift
import StorybookKit
import SwiftUI

struct ContentView: View {
  var body: some View {
    Storybook()
  }
}
```

**3. Run the app.** Every `#Preview` in the app and its linked dynamic frameworks is there.

> [!IMPORTANT]
> Previews in a static library may need the `-all_load` linker flag. Without it, the linker can drop previews that look unused.

To see it first, open `Development/Storybook.xcodeproj` and run the `SwiftUIDemoApp` scheme on an iPhone, a simulator, or your Mac. The screenshots on this page come from that demo.

## Built for coding agents

An agent can open one exact preview, confirm that it's the right one, and capture it, without tapping through the catalog.

```sh
xcrun simctl launch booted com.example.app --storybook "Screen - Plant Detail"
```

Each open page exposes an accessibility identifier with its name, file, and line, so a check can prove which preview it captured. Two skills are included:

| Skill | Use it to |
| --- | --- |
| [`swift-storybook-visual-check`](.agents/skills/swift-storybook-visual-check/SKILL.md) | Launch a preview in the Simulator, verify it, and capture it. |
| [`create-storybook-project-skill`](.agents/skills/create-storybook-project-skill/SKILL.md) | Connect your app to the launch arguments and generate a visual-check skill for your repository. |

> [!NOTE]
> Your app must handle `StorybookLaunchRequest` at startup. See [Launch arguments](docs/launch-arguments.md).

## Documentation

- [Catalog](docs/catalog.md): thumbnails, appearance, and preview discovery
- [Canvas](docs/canvas.md): composing previews and exporting PNGs
- [Launch arguments](docs/launch-arguments.md): exact pages, fullscreen, custom books, and page identifiers
- [Native macOS](docs/macos.md): hosting, AppKit previews, and image export

## Maintainers

- [Hiroshi Kimura (Muukii)](https://github.com/muukii)
- [John Estropia](https://github.com/johnestropia)

## License

Storybook is released under the [MIT license](LICENSE).
