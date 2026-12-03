# UIKit: a scroll view doesn't scroll after a short rest on a row with a context menu

Single-file UIKit app (no storyboard, no third-party code). Each tab shows 40 rows in a scrolling container:

| Tab | Rows |
|---|---|
| Table | `UITableView` with `tableView(_:contextMenuConfigurationForRowAt:point:)` |
| View | `UIScrollView` (default `delaysContentTouches`), rows are `UIView`s with a `UIContextMenuInteraction` |
| View0 | same, `delaysContentTouches = false` |
| Btn | `UIButton` rows with `menu` and `showsMenuAsPrimaryAction = false` |
| Lib | `UIButton` with `menu` plus an extra `UIContextMenuInteraction` |
| None | plain `UIView` rows, no menu (control) |

The status line shows the content offset, how many times a menu configuration was requested, and taps.

## Steps

1. Boot an iOS simulator and run `./build.sh`.
2. Put a finger on a row, keep it still for 200 ms, then drag up by ~5 rows over 300 ms and release.
3. Repeat with a 400 ms rest.

**Expected:** the list scrolls in both cases, as it does on the None tab.
**Actual:** with a 400 ms rest the list doesn't move on any tab that has a context menu. No menu is presented and no tap fires. With a 200 ms rest it scrolls. With a ~1 s rest the menu opens.

## Results

Touches synthesized with XCUITest (press for duration, then drag). Content offset after the drag, in points:

| Tab | iOS 26.5, 200 ms | iOS 26.5, 400 ms | iOS 27.0, 200 ms | iOS 27.0, 400 ms |
|---|---|---|---|---|
| Table | 837 | 0 | 835 | 0 |
| View | 846 | 0 | 835 | 0 |
| View0 | 840 | 0 | not run | not run |
| Btn | 840 | 0 | not run | not run |
| Lib | 840 | 0 | 835 | 0 |
| None | not run | 835 | 843 | 836 |

On iOS 26.5 the Table tab also scrolled with 250 ms and 300 ms rests, and the None tab scrolled after a 1 s rest (835). Simulators: iPhone 17 Pro (iOS 26.5) and iPhone 17 (iOS 27.0), Xcode 27.2.

`hold-then-drag.mp4`: Table tab with a 200 ms rest, then a 400 ms rest; then the None tab with a 400 ms rest.
