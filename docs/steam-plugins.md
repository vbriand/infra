# Millennium plugins for Steam

This repo builds its own Millennium plugins for the Steam client. Each one lives under `modules/aspects/applications/gaming/steam/assets/<name>/`, is built by a `<name>.nix` beside `steam.nix`, and is linked into `~/.local/share/millennium/plugins/` by the Steam aspect. `day-first-dates` is the first one.

## Working on a plugin

Run `npm` from the plugin's folder in the dev shell: `nix develop -c npm test`, `npm run typecheck`, `npm run build` (after `npm install`). The Nix build runs the type check and the tests, and is the plugin's flake check.

After changing `package-lock.json`, update the `npmDepsHash` in `<name>.nix` with `nix develop -c prefetch-npm-deps package-lock.json`.

A plugin is the loose-file layout Millennium 3.6 loads: `plugin.json`, and `.millennium/Dist/index.js` (Steam's own windows) and `webkit.js` (web pages Steam opens, such as the Store), both built by `@steambrew/ttc`.

## How scripts reach Steam

- `index.js` runs in Steam's shared JS context, the one realm behind the Library, Friends and the other client windows.
- `webkit.js` is added to each web page by an async loader, after several awaits. On a cached Store load, the Store's own scripts can render before the plugin runs: `day-first-dates` still shows a US-style date for a moment then.
- Chrome extensions installed through Extendium run in isolated worlds with their own `Date` and `Intl`, which a plugin can't reach. Plugins in Millennium's newer "star" format also run in an isolated world, so they can't patch the page's globals either.

## Unit tests use Node's ICU, not Steam's

Steam's browser ships a trimmed ICU. Node's has data Steam's lacks: `en-FR` formats day first in Node but falls back to US English in Steam. When a test depends on locale data, check the behaviour in Steam (below) and pick a locale that behaves the same in both (`day-first-dates` uses `en-BR` to stand for `en-FR`).

## Inspecting Steam live

Start Steam with `steam -dev`: with Millennium on Linux, that is what opens Steam's DevTools port on `127.0.0.1:8080` (Millennium otherwise talks to Steam over a pipe, and the `.cef-enable-remote-debugging` flag file does nothing). The port stays open for that session only: a normal start closes it. Ask the user before starting Steam this way.

- `nix run .#steam-probe [URL regex]` lists, for each matching page (Store pages by default), its languages, loaded plugins, and the US-style and day-first dates it shows. It exits 1 when a page shows a US-style date.
- `http://127.0.0.1:8080/json` lists every target. Node's global `WebSocket` is enough to drive the Chrome DevTools Protocol for anything else: `Runtime.enable` lists a page's worlds (extension worlds included), `Runtime.evaluate` with `awaitPromise` can `import()` a page's own module by URL to call its functions, and `DOMDebugger.setDOMBreakpoint` with `Debugger.paused` shows which script writes a node.
