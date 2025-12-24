# ESP32 / device integration

This project already has two relevant integration surfaces:

1. **Experimental HTTP script access** (`httpserver` + `/exec.lua`) for remote control/telemetry.
2. A **hardware output subsystem** (`hardware.ini`) designed for driving external devices (DMX, Philips Hue, sACN).

This doc outlines practical ways to integrate ESP32-based panels, lights, and displays.

## Option A: Use the HTTP script endpoint (fastest)

If you can keep the device on a trusted LAN, the simplest integration is:

- ESP32 sends `POST /exec.lua` with Lua code
- Lua returns JSON using `toJSON(...)`

Why this works well:

- You can both **query state** and **issue commands** using the existing Lua API.
- You don’t need to patch C++ immediately.

See: [docs/1_http_api.md](1_http_api.md)

### Suggested client pattern

- Poll at a modest rate (e.g., 2–10 Hz) for telemetry.
- Separate “read” scripts from “write” scripts.
- Always return JSON (`toJSON`) so the device can parse responses predictably.

Example telemetry payload (suggested):

- ship callsign
- hull fraction
- shields status
- alert level
- energy/heat values for engineering displays

### Security note

`/exec.lua` is powerful and dangerous. If you plan to hand this to users or ship it as a turnkey “bridge”, strongly consider implementing Option B.

## Option B: Implement a constrained `/get.lua` + `/set.lua`

In this repository state, `GET /get.lua` and `GET /set.lua` are present but stubbed (they return `"TODO"`). The file contains commented-out code showing the intended behavior.

- Implementation location: [src/httpScriptAccess.cpp](../src/httpScriptAccess.cpp)

Why it helps ESP32 integration:

- You can expose an allowlisted, parameterized API instead of arbitrary Lua execution.
- You can enforce read-only vs write separation.

A minimal, device-friendly design is:

- `/get.lua` only allows reads and returns JSON
- `/set.lua` only allows a small allowlist of commands (alert level, impulse, shields, target selection)

## Option C: Use the existing hardware output subsystem (great for LEDs)

EmptyEpsilon has a configurable “hardware controller” that maps game state variables to external device output channels.

Key pieces:

- Loader/controller: [src/hardware/hardwareController.cpp](../src/hardware/hardwareController.cpp)
- Devices already implemented:
  - Philips Hue (HTTP)
  - DMX over serial
  - sACN (E1.31) over UDP

Device list: [src/hardware/devices](../src/hardware/devices)

### ESP32 + sACN (E1.31) recommendation

If your ESP32 project is primarily **lighting output** (status LEDs, underlighting, alert strips), the path of least resistance is:

- Run EmptyEpsilon with a `hardware.ini` configured for `sACNDevice`
- Implement an ESP32 listener for **E1.31/sACN** UDP packets (port 5568)
- Drive LEDs from DMX channels

This avoids inventing a custom protocol and fits the existing code.

See: [src/hardware/devices/sACNDMXDevice.h](../src/hardware/devices/sACNDMXDevice.h)

## Option D: Add a new `HardwareOutputDevice` for ESP32

If you want a custom protocol (e.g., JSON over UDP/TCP) but still want to use `hardware.ini` mapping, add a new device under:

- `src/hardware/devices/YourEsp32Device.{h,cpp}`

And register it in:

- [src/hardware/hardwareController.cpp](../src/hardware/hardwareController.cpp)

Recommended direction:

- Output-only first (status lights, gauges)
- Keep messages small and fixed-format
- Prefer UDP for low-latency best-effort updates

## Input devices (buttons/knobs)

The existing `hardware.ini` subsystem is oriented toward output. For physical inputs:

- Easiest today: have the ESP32 call the HTTP API (Option A/B) to issue commands.
- More integrated: add an input subsystem or extend the HTTP server with specific endpoints.

A practical near-term approach is:

- ESP32 → HTTP `POST /exec.lua` → Lua calls `player:command*` functions

Lua-side command wrappers exist in `scripts/api/entity/playerspaceship.lua`.

## What I’d do first (minimal, robust)

- Start with Option A for prototypes.
- For anything shared/public: implement Option B to remove arbitrary Lua execution.
- For lighting-heavy bridges: strongly consider Option C (sACN → ESP32).
