# HTTP API (Experimental)

EmptyEpsilon contains an **optional** built-in HTTP server intended for local/LAN tooling. It serves static files from the `www/` directory and exposes a Lua execution endpoint.

**Important security note:** enabling this effectively allows remote code execution in the game’s Lua environment. Only enable it on trusted networks.

## Enabling the server

The HTTP server is enabled when the preference `httpserver` is non-zero.

You can set it via:

- `options.ini` (persisted): add a line like `httpserver=8080`
- command line (temporary): pass `httpserver=8080` as an argument

EmptyEpsilon loads `options.ini` from the “configuration path”:

- If `EE_CONF_DIR` is set: `$EE_CONF_DIR/options.ini`
- Else if `HOME` is set: `$HOME/.emptyepsilon/options.ini`
- Else: `./options.ini`

Source: [src/init/config.cpp](../src/init/config.cpp)

### Static file directory

The static file root defaults to `www/` and can be changed via:

- `www_directory=www` (or another directory)

Source: [src/main.cpp](../src/main.cpp)

## Endpoints

### Static content (`/`)

The server serves files from `www_directory`. For example, the built-in sandbox UI is:

- `http://localhost:8080/` → `www/index.html`

See: [www/index.html](../www/index.html)

### `POST /exec.lua` (implemented)

Runs arbitrary Lua code sent as the POST body.

- If no scenario/game is running, returns: `{ "ERROR": "No game" }`
- On script error, returns: `{ "ERROR": "Script error: ..." }`
- On success, returns the Lua result converted to a string by the script environment.

Implementation: [src/httpScriptAccess.cpp](../src/httpScriptAccess.cpp)

#### Practical usage pattern: always return JSON

If you want a stable client protocol (ESP32, dashboards, etc.), have your Lua return JSON explicitly:

- Use `toJSON(...)` from the Lua environment to serialize tables

Example (ship hull fraction):

```bash
curl -sS -X POST http://localhost:8080/exec.lua \
  --data-binary 'player = getPlayerShip(-1)
if player == nil then return toJSON({error="No ship"}) end
return toJSON({
  callsign = player:getCallSign(),
  hull = player:getHull(),
  hull_max = player:getHullMax(),
  hull_frac = player:getHull() / player:getHullMax(),
})'
```

Example (issue a command):

```bash
curl -sS -X POST http://localhost:8080/exec.lua \
  --data-binary 'player = getPlayerShip(-1)
if player == nil then return toJSON({error="No ship"}) end
player:commandSetAlertLevel("Red")
return toJSON({ok=true})'
```

Note: which `command*` helpers exist depends on the Lua API wrappers under `scripts/api/`.

### `GET /get.lua` and `GET /set.lua` (currently stubbed)

The UI in [www/index.html](../www/index.html) describes `/get.lua` and `/set.lua`, but in this repository state both handlers currently return the literal string `"TODO"`.

If you want a more constrained, safer API surface for devices, implementing these two endpoints is a good next step. See the commented-out intended implementation in:

- [src/httpScriptAccess.cpp](../src/httpScriptAccess.cpp)

## Headless/server automation

Because preferences can be set via command line (`key=value`), headless automation often enables the HTTP server for remote control/testing.

Example from the Discord bot:

- [discordBot/game.py](../discordBot/game.py)

## Safety checklist

- Do not expose the port to the public internet.
- Prefer binding behind a firewall/VPN.
- If building a device API, prefer implementing `/get.lua` + `/set.lua` with allowlisted calls over using `/exec.lua` directly.
