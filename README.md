# AetherUI

![build](https://img.shields.io/badge/build-python%20build.py-brightgreen)
![license](https://img.shields.io/badge/license-MIT-blue)
![luau](https://img.shields.io/badge/language-Luau-00a2ff)
![api](https://img.shields.io/badge/API-Obsidian%20%2F%20Linoria%20compatible-blueviolet)

A modular glass-style UI library for Roblox script hubs. API-compatible with **Obsidian** and **Linoria**
(`Library:CreateWindow`, `Tab:AddLeftGroupbox`, `Groupbox:AddToggle`, `Library.Options`, `Library.Toggles`, ...),
with spring physics, themeable glass materials, satellite HUD pods, a command palette and more.

> **Status:** the bundles pass the real Luau compiler plus `build.py` static checks (block balance, global leaks,
> load order), but they have **not** been run inside Roblox by the author of this scaffold. Expect to fix small runtime issues
> on first test, and please open issues for anything you find.

## Quick start

```lua
local repo = "https://raw.githubusercontent.com/WithKevinDev/aetherUI/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()

local Window = Library:CreateWindow({Title = "My Hub", Footer = "v1.0"})
local Tab = Window:AddTab("Main", "Home")
local Box = Tab:AddLeftGroupbox("Hello")
Box:AddToggle("Enabled", {Text = "Enabled", Default = true})
```

Try everything at once: `loadstring(game:HttpGet(repo .. "dist/DemoBundle.lua"))()`.

## API

| Area | Calls |
|---|---|
| Library | `CreateWindow`, `Notify`, `Dialog`, `Unload`, `OnUnload`, `SetTheme`, `SetFont`, `SetIcon`, `SetDPIScale`, `SetWatermark`, `SetWatermarkVisibility`, `SetNotifySide`, `AddToolTip`, `OpenCommandPalette`, `Options`, `Toggles`, `Labels`, `Buttons`, `ToggleKeybind`, `KeybindFrame` |
| Window | `AddTab`, `SelectTab`, `SetVisible`, `Toggle`, `Minimize`, `SetTabLayout`, `SetTitle`, `SetFooter`, `SetSize` |
| Tab | `AddLeftGroupbox`, `AddRightGroupbox`, `AddGroupbox`, `AddLeftTabbox`, `AddRightTabbox`, `AddTabbox`, `AddWarningBox`, `UpdateWarningBox` |
| Groupbox | `AddToggle`, `AddCheckbox`, `AddSlider`, `AddDropdown`, `AddInput`, `AddButton`, `AddLabel`, `AddDivider`, `AddParagraph`, `AddGradientPalette`, `AddViewportPreview`, `AddDependencyBox`, `AddWarningBox`, `AddBlank` |
| Tabbox | `AddTab(name)` returns a groupbox-like container |
| Toggle / Label | `AddKeyPicker`, `AddColorPicker` (inline addons) |
| DependencyBox | `SetupDependencies({{Toggles.X, true}, {Options.Y, "Value"}})` |
| Elements | `.Value`, `:SetValue`, `:OnChanged`, `:SetVisible`, `:SetDisabled`, `:SetText`, `:SetTooltip`, `:Reset`, `:Destroy` |
| Satellites | `Library.Satellites.Show/Hide/Toggle(name)`; pods: `Session`, `Performance`, `Radar`, `Coordinates`, `Keybinds`, `Server`, `Watermark` |
| Addons | `ThemeManager`, `SaveManager` (Obsidian-style API) |

Advanced internals (springs, theme engine, tween driver, ...) are reachable through `Library.Internal`.

## Interaction cheat sheet

* **Right-click** a toggle or slider: Pin to HUD / Copy value / Reset to default.
* **Ctrl+K**: command palette over every tab, toggle, slider and button.
* **Drag the window past a screen edge**: dock into the edge rail.
* **Drag a sidebar tab**: reorder (springs snap neighbours aside).
* **Click a slider value**: type an exact number.
* **Double-click a pod header**: re-dock it to the window.

## Architecture

```
src/
  01_core       Env (executor shims), Namespace + UI factory, Signal, Maid, Math, Input
  02_engine     Spring physics, Tween driver, Scheduler, Sound, Cursor, Blur
  03_graphics   Glass frame builder, specular rim, noise grain, glow, ripple, gradient math
  04_themes     ThemeEngine, FontManager, 16 theme files
  05_assets     8 cursors, icon loader + 5 icon packs
  06_window     ScreenGui layers, Window, Header, Sidebar, TabBar, EdgeRail, CommandPalette, Onboarding
  07_containers Tab, Groupbox, Tabbox, DependencyBox, WarningBox
  08_elements   BaseElement + Toggle, Slider, Dropdown, Input, Button, Label, Divider, KeyPicker,
                ColorPicker, GradientPalette, Paragraph, ViewportPreview
  09_satellites SatelliteManager + 6 pods
  10_overlays   Tooltip, Notification, Dialog, ContextMenu
addons/         ThemeManager, SaveManager
examples/       demo.lua, minimal.lua
dist/           Library.lua, DemoBundle.lua   (built, do not edit)
Library.lua     identical copy of dist/Library.lua at the repo root (Obsidian / FishyUI layout)
build.py        bundler + checker
```

Files are concatenated in folder/number order. Each file runs inside its own function with two shared upvalues:
`Library` (public table) and `A` (internal registry). `build.py` verifies that nothing reads an `A.Name` at load
time before the file that defines it, that blocks are balanced, that no accidental globals are assigned, and that
no deprecated `wait`/`spawn`/`delay` calls slipped in.

```
python build.py            # rebuild dist/
python build.py --check    # verify only
```

## Honest notes

* Sounds ship **empty**: register your own asset ids with `Library.Internal.Sound.SetAsset("Tick", id)`.
* Built-in icons are Unicode glyphs; any name can be overridden with `Library:SetIcon("Home", "rbxassetid://...")`.
* The "glass" is layered frames, gradients and strokes (no image assets). The noise grain and the colour wheel
  use `EditableImage` when available and quietly fall back otherwise.
* The `JetBrainsMono` font slot maps to Roboto Mono until you register a face with `FontManager.Register`.
* Right-click menus need a mouse; long-press is not implemented on touch.

## License

MIT, see [LICENSE](LICENSE).
