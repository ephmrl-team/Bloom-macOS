# Navigation and chrome

Read this before adding a screen, window, toolbar or context menu.

## Window and sidebar

- The main window is a native 2-column `NavigationSplitView`: the chat list sidebar on the left and the
  selected chat in the detail column. Keep the system sidebar toggle and toolbar; do not build a custom bar.
- Selection is a single chat id. When no chat is selected, the detail column shows a placeholder using
  `Theme.colors.secondaryText`; never show an empty blank pane.
- Settings is a separate window opened with ⌘, (`Settings` scene). Do not present settings as a sheet or a
  detail screen inside the main window.
- There is no iOS `TabView`, no `KeyboardTracker`, no Dynamic Island and no bottom tab bar. macOS keyboard
  input is native: Enter sends, Shift+Enter inserts a newline, Escape dismisses transient popovers.

## Toolbars

- Keep the system toolbar (`.toolbar`, `.navigationTitle`) and its own configuration. Only the chat list title
  is 18 pt bold rounded with a leading catalog icon at 23 pt and a 6 pt gap (`Theme.chatListTitle`). Every
  other title is 17 pt semibold rounded (`Theme.toolbarTitle`).
- Toolbar buttons carry an `accessibilityLabel`; icons are catalog images with `.renderingMode(.template)`.
  Never draw or generate an icon; ask before adding a new one.
- A button is 44×44 pt by default; the icon inside is 28×28 pt. Do not paint a custom toolbar background.

## Context menus

- Use native SwiftUI `.contextMenu` on chat rows and message bubbles. The menu actions follow the Bloom-iOS
  vocabulary (copy, reply, forward, delete, pin/unpin, mute/unmute); destructive items use `Theme.colors.red`.
- Do not replace the native menu with a hand-rolled overlay window. Progressive blur is not wired yet and
  will be added later as a separate package.

## Surfaces

- Screen background is `Theme.colors.background`; cards use `Theme.colors.foreground` and
  `Theme.radius.xl` (28). Keep spacing on `Theme.spacing` tokens.
- Floating chrome over scrolling content is a macOS 26 Liquid Glass concern: gate it with
  `#available(macOS 26, *)` and use the system material / `Theme` surfaces on macOS 15 until the progressive
  blur package lands.
