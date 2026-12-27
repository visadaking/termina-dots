# keybinds

Quick reference for the shortcuts configured in this repo. `Win` = `Meta` = `Super`.

## Kwi terminal

| Shortcut | Action |
| --- | --- |
| `Win+T` | Launch / focus Kwi |
| `Win+H` | New tab |
| `Win+Y` | Close current tab |
| `Ctrl+1` … `Ctrl+9` | Switch to tab 1–9 |

> `Alt+1`–`Alt+9` stay reserved for Plasma's taskbar entries.
> `Win+W` is KDE's **Grid View**, not close tab.

## Windows & desktop (KWin / Plasma)

| Shortcut | Action |
| --- | --- |
| `Win` | Open application launcher |
| `Alt+Tab` / `Win+Tab` | Window switcher |
| `Alt+Shift+Tab` / `Win+Shift+Tab` | Window switcher (reverse) |
| `Alt+\`` / `Win+\`` | Switch windows of the current app |
| `Win+Q` | Close active window |
| `Win+W` | Grid View |
| `Win+D` | Show desktop |
| `Alt+1` … `Alt+9` | Activate taskbar entry 1–9 |
| `Win+1` … `Win+9` | Switch to desktop 1–9 |
| `Win+Ctrl+←/→/↑/↓` | Switch desktop left/right/up/down |
| `Win+Shift+←/→` | Move window to previous/next screen |
| `Win+Ctrl+A` | Activate window demanding attention |
| `Win+Ctrl+Esc` | Kill window |
| `Win+Esc` | Lock session |
| `F10` / `F11` | Minimize / maximize window |
| `Ctrl+Shift+X` | Launch Spectacle (screenshot) |
| `Alt+Space` | Open maid-runner |
| `Volume` / media keys | Volume, mic mute, media playback |

## KZones tiling

| Shortcut | Action |
| --- | --- |
| `Win+Num 1` … `Win+Num 9` | Activate layout 1–9 |
| `Ctrl+Alt+D` | Cycle layouts |
| `Ctrl+Alt+Shift+D` | Cycle layouts (reverse) |
| `Ctrl+Alt+C` | Toggle zone overlay |
| `Win+←/→/↑/↓` | Move active window left/right/up/down |
| `Ctrl+Alt+←/→` | Move active window to previous/next zone |
| `Ctrl+Alt+↑/↓` | Switch to next/previous window in current zone |
| `Ctrl+Alt+Num 1` … `Ctrl+Alt+Num 9` | Move active window to zone 1–9 |
| `Win+Backspace` | Restore active window |
| `Win+Shift+Space` | Snap active window |
| `Win+Space` | Snap all windows |

Config lives in [`config/kde/kdeglobals`](config/kde/kdeglobals) (Kwi) and
[`config/kde/kglobalshortcutsrc`](config/kde/kglobalshortcutsrc) (KDE). Re-run
`./install.sh` (or re-login) after changing them. Kwi only reads its shortcuts
at startup, so fully close and reopen Kwi after editing its bindings.
