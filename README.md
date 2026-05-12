# dock-toggler

Make the macOS Dock behave like the Windows taskbar: clicking a Dock icon
toggles the app — bring it forward if it's hidden or in the background, hide
it if it's currently the frontmost app.

## What's in here

- `dock-toggle.sh` — toggles two native macOS Dock preferences
  (`single-app`, `minimize-to-application`).
- `init.lua` — Hammerspoon config that intercepts Dock clicks and provides
  the real Windows-style toggle behavior, plus a `Cmd+Alt+H` hotkey fallback.

## Requirements

- macOS
- [Homebrew](https://brew.sh)

## Install

```sh
# 1. Apply the native Dock preferences
./dock-toggle.sh enable

# 2. Install Hammerspoon (provides the toggle behavior)
brew install --cask hammerspoon

# 3. Drop the Hammerspoon config in place
mkdir -p ~/.hammerspoon
cp init.lua ~/.hammerspoon/init.lua

# 4. Launch Hammerspoon
open -a Hammerspoon
```

On first launch, Hammerspoon asks for **Accessibility permission**. Grant it
via System Settings → Privacy & Security → Accessibility → enable Hammerspoon,
then reload the config (Hammerspoon menu bar icon → Reload Config). Without
this permission, the Dock-click interceptor cannot fire.

The config registers Hammerspoon to launch at login automatically
(`hs.autoLaunch(true)`), so it survives reboots.

## How it works

The Hammerspoon config installs a global mouse-down eventtap. On every left
click:

1. Locate the AX element under the cursor by walking the Dock's accessibility
   tree.
2. If the click landed on an `AXDockItem`, resolve which application it
   represents via the item's `AXURL` attribute.
3. If that application is currently the frontmost app, consume the click
   and call `:hide()` on it.
4. Otherwise, let the click pass through so macOS handles it normally
   (bring the app forward, etc).

Consuming the click in case (3) is what avoids a flicker — the Dock never
gets to re-activate the app right as we're hiding it.

The eventtap auto-recovers if macOS disables it for being slow.

## Usage

- Click any frontmost app's Dock icon → app hides.
- Click a non-frontmost app's Dock icon → normal macOS behavior (bring
  forward).
- `Cmd+Alt+H` → reliable hotkey to hide the frontmost app, useful as a
  fallback or when the mouse isn't handy.

`Finder` is special: clicking its Dock icon while frontmost opens a new
Finder window rather than hiding (macOS quirk). The toggle only works
reliably on regular apps.

## Debugging

Open the Hammerspoon Console (menu bar icon → Console) to see live logs.
Each click prints lines prefixed with `[docktoggle]`. Useful commands:

```lua
print_dock()              -- dump every Dock item's title and frame
hs.accessibilityState()   -- false means accessibility permission is missing
hs.reload()               -- reload the config
```

If clicks are reported but the app isn't hidden, the log line
`app=X currentFrontmost=Y isFront=false` means the system says a different
app was actually frontmost at click time. The Hammerspoon Console window
itself counts as Hammerspoon being frontmost — close it before testing.

## Uninstall

```sh
# Revert the native Dock preferences
./dock-toggle.sh disable

# Remove the Hammerspoon config
rm ~/.hammerspoon/init.lua

# Quit Hammerspoon from its menu bar icon, then:
brew uninstall --cask hammerspoon
rm -rf ~/.hammerspoon
```

## Files

- `dock-toggle.sh enable|disable|status` — manages
  `com.apple.dock single-app` and `com.apple.dock minimize-to-application`,
  then restarts the Dock.
- `init.lua` — Hammerspoon config. Lives in `~/.hammerspoon/init.lua` at
  runtime; this copy is the version-controlled source.
