# AI Agent Rules — awto-gui-inspect-flutter

## Hardware access

- All hardware control goes through the one project CLI/API. Never access `/dev/ttyACM*`, `/dev/ttyUSB*`, serial ports, baud rates, or raw device protocols directly from GUI code, tests, scripts, or ad-hoc shell — unless explicitly requested by the project owner.
- Examples: `awto rabbit hop`, `awto lion roar`, `awto z status`, `awto mux status`.
- If a needed hardware action does not exist, add or propose a project CLI/API command first; do not bypass the CLI.

## Flutter GUI development

Follow `docs/AWTO_FLUTTER_GUI_INSPECT_LIBRARY.md`. During development, GUIs must support Visual Debug / AI Inspect Mode:

1. Every interactive object has a stable debug ID.
2. Debug mode shows object IDs + hit boxes.
3. Debug mode uses a full-window crosshair cursor.
4. Bottom status line shows mouse position + hovered object.
5. Right-click / long-press object provides copy/inspect actions.
6. Inspected object data copyable as JSON.
7. Inspected object data loggable for AI review, with an optional user comment.
8. GUI actions call the project CLI/API, not raw serial.

Stable IDs (good): `fl-bt`, `fr-bt`, `rl-bt`, `rr-bt`, `fl-ln:p1`, `rabbit-hop-bt`, `lion-roar-bt`, `z-st`, `pdm-out3-toggle`.
Avoid vague IDs: `button1`, `panel2`, `thing`, `f-button`, `q`.

## AI behaviour

- Before editing GUI code, inspect existing object IDs, command wiring, debug-overlay conventions.
- Don't invent a new hardware-control path; don't wire GUI buttons directly to serial.
- GUI object without a debug ID → add one before further GUI changes.
- User-provided copied inspect data = source of truth for object identity, geometry, state, command wiring.
- UI tests select objects by stable debug ID, not coordinates — unless the test is specifically about layout geometry.
