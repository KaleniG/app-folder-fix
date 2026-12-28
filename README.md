# app-folder-fix

A small GNOME Shell extension that stops app folders from getting stuck between
pages.

GNOME Shell (seen in 51.1) has a bug with app folders of more than one page. Drag
an app out of such a folder, and until you log out the folder can

- show part of the previous or next page beside the current one,
- draw icons from two pages over each other,
- jump back whenever you change the page.

While an app is dragged, its folder shows the edges of the neighboring pages and
starts a timer that keeps turning pages. Dragging the app out closes the folder,
which then stops listening to the drag before it is over, so neither is ever
undone. This extension undoes both at that moment. It has no settings.

## Install

With Home Manager:

```nix
inputs.app-folder-fix.url = "github:KaleniG/app-folder-fix";

# in your Home Manager configuration
imports = [ inputs.app-folder-fix.homeManagerModules.default ];
programs.app-folder-fix.enable = true;
```

Or copy `extension/` to
`~/.local/share/gnome-shell/extensions/app-folder-fix@kalenig.github.io` and turn
it on in the Extensions app. Either way, log out and back in once.

## Test

`tests/drag.sh` drags an app out of a folder in a private, headless GNOME Shell and
checks the folder afterwards. `tests/drag.sh --bug` does the same without the
extension: when that passes, GNOME has fixed the bug and you no longer need this.

## License

MIT
