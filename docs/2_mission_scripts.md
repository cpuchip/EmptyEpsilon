# Mission scripting (Lua scenarios)

EmptyEpsilon scenarios are Lua scripts under `scripts/` (typically named `scenario_*.lua`). A scenario is loaded on the server, its `init()` is called once, and then its `update(delta)` is called every frame.

This doc focuses on authoring a “Star Trek episode” style mission (~1 hour gameplay).

## Where scenarios come from

- The game discovers scenario scripts via resource lookup of `scenario_*.lua`.
- Scenario metadata (name/description/category/settings) is parsed from the **top comment block** of the file, and parsing stops at the first non-comment line.

See: [src/scenarioInfo.cpp](../src/scenarioInfo.cpp)

## Lifecycle

When starting a scenario, the engine:

1. Builds a base Lua environment and loads core APIs.
2. Loads base data scripts like `model_data.lua`, `factionInfo.lua`, `shipTemplates.lua`, `science_db.lua`.
3. Runs the scenario file.
4. Calls `init()` once (if defined).
5. Calls `update(delta)` repeatedly (if defined).

See:

- [src/gameGlobalInfo.cpp](../src/gameGlobalInfo.cpp)
- [src/script.cpp](../src/script.cpp)

## Scenario metadata (how it appears in UI)

The scenario list UI uses metadata at the top of the file.

Common fields:

```lua
-- Name: Beacon of Light series
-- Description: One-line summary
---
--- Multi-line description continues with three dashes.
-- Type: Mission
-- Author: Your Name
```

Example: [scripts/scenario_05_beacon.lua](../scripts/scenario_05_beacon.lua)

### Settings (difficulty/length knobs)

You can define settings that show up in the server scenario setup UI:

```lua
-- Setting[TimeLimit]: Time limit before enemy victory. Default is 60
-- TimeLimit[30]: 30 minutes
-- TimeLimit[60|Default]: 1 hour (Default)
-- TimeLimit[90]: 1.5 hours
```

This is parsed by `ScenarioInfo` and exposed to Lua via `getScenarioSetting("TimeLimit")`.

Example: [scripts/scenario_31_payload.lua](../scripts/scenario_31_payload.lua)

## A practical mission structure (1 hour “episode”)

A reliable pattern is a **state machine** driven by `update(delta)`.

### Recommended “episode beats”

- Cold open (0–5m): briefing via `sendCommsMessage()` or `globalMessage()`.
- Act 1 (5–20m): travel + investigation (scans, docking, first clue).
- Act 2 (20–45m): escalation (combat, chase, timed objective, moral choice).
- Act 3 (45–60m): twist + resolution (boss encounter, diplomacy, extraction).

Tie the overall length to settings:

- enemy strength/quantity
- distances between objectives
- explicit timeouts (e.g., “in 10 minutes, reinforcements arrive”)

### Example: clean state-machine style

In `init()` set initial world and state:

```lua
function init()
  player = PlayerSpaceship():setFaction("Human Navy"):setTemplate("Atlantis")
  mission_state = mission_intro
end
```

In `update(delta)` delegate to the current state:

```lua
function update(delta)
  if mission_state then mission_state(delta) end
end
```

This is the same shape used in [scripts/scenario_05_beacon.lua](../scripts/scenario_05_beacon.lua).

## Comms, GM hooks, and utility scripts

Useful building blocks:

- Default comms scripts live in:
  - [scripts/comms_ship.lua](../scripts/comms_ship.lua)
  - [scripts/comms_station.lua](../scripts/comms_station.lua)
- You can override comms per object:
  - `obj:setCommsScript("somefile.lua")`
  - `obj:setCommsFunction(callback)`

The scripts directory structure overview is in:

- [scripts/README.md](../scripts/README.md)

GM controls:

- `addGMFunction(label, callback)` and `clearGMFunctions()` are exposed by the Lua environment.
- Use these for testing (spawn wave, skip act, toggle debug).

## Concurrency: timed sequences without giant `update()`

The Lua environment supports cooperative “threads”:

- `startThread(function() ... end)`
- `yield()` inside a coroutine

This is useful for scripted sequences (multi-step dialogues, delayed spawns) without turning `update(delta)` into a monolith.

## Persistence

For missions that need state across restarts, use `ScriptStorage`:

- Stores key/value pairs in `$HOME/.emptyepsilon/scriptstorage.json`.

See: [src/script/dataStorage.cpp](../src/script/dataStorage.cpp)

## Fast iteration tips

- Keep most logic in helper files you `require()` so you can reuse patterns.
- Create scenario settings for “Debug/Skip” and “TimeScale” so you can validate all branches quickly.
- For automated control, run headless + enable the HTTP server and drive the mission via `POST /exec.lua`.
