# Architecture

Godot 4.8, GDScript, built-in nodes only. Project: `game/`.

## Scenes and scripts

```
scenes/main.tscn -> scripts/main.gd        reads the command line, shows title or world, runs a dedicated server, or a bot
  scripts/ui/title.gd                      name, colour, system, join/host (browser: address comes from the page)
  scripts/world/world.gd                   the playable world (one per session)
    TileMapLayer "ground"                  tiles painted in code (core/tile_art.gd)
    Node2D "entities" (y-sorted)           animal_node.gd, avatar.gd, grove_tree.gd
    gate_node.gd (one per gate), pickup_node.gd (fireflies, acorns, lesson parts), Camera2D
    scripts/ui/hud.gd (CanvasLayer)        quest tracker, chat, emotes, items/hats, minimap, hands list, toasts
      lesson_panel.gd, glossary_panel.gd, minimap.gd, emote_icon.gd, hat_icon.gd, ui_kit.gd (theme/helpers)
```

Autoloads: `Content` (loads and validates data, text helpers), `Net` (peer set-up and every RPC) and `Sfx` (sound effects and music, generated in code).

Plain classes: `WorldMap` (terrain, gates, movement rules; used by server AND client), `GameServer` (all authority), `ProgressStore` (JSON save), `GameClient` (what this computer knows), `Art` (all drawing), `TileArt`, `Identity`, `Web` (browser helpers), `Bot` (scripted player).

## Who decides what

The server holds each player's record (`done`, `steps`, `challenge_ok`, `parts`, pickups, hat, last position) keyed by the saved player id. `WorldMap.step` is the only way a position changes, and it takes that player's `done` set, so every gate is checked per player. Clients send only intent: a direction, never a position. Clients predict with the same `WorldMap.step`; if the server disagrees by more than 90 px the server wins. A gate drawn open on one screen means nothing to the server.

Join: the saved position is used only if `WorldMap.is_legal` (not blocked AND reachable from the spawn through gates this player opened); otherwise the player spawns at the nest. Joining again with the same id replaces the old connection.

## Network protocol (WebSocket, `WebSocketMultiplayerPeer`, protocol version 2)

Client to server (`@rpc any_peer`; the server uses the real sender id):

| RPC | Server checks |
| --- | --- |
| `c_join(id, name, color, os, mentor_code, protocol)` | protocol equal, id matches `[A-Za-z0-9_-]{8,64}`, capacity (60), name cleaned and cut to 16, position decided server-side, mentor code compared |
| `c_input(dir)` unreliable | finite numbers; length clamped to 1; speed is fixed by the server; no input for 0.4 s stops the player |
| `c_chat(text)` | control characters removed, 80 characters, 3 message burst then one per 1.5 s |
| `c_emote(i)` | index 0-5 |
| `c_hand(up)` | joined only |
| `c_set_step(lesson, i, ticked)` | lesson exists, requirements done, player within 150 px of the animal, index in range |
| `c_submit(lesson, answer)` | same checks; quiz, order, terminal answers compared with the data (terminal by regex) |
| `c_finish(lesson)` | same checks; every step ticked; challenge passed (collect: all parts held) |
| `c_pickup(kind, key)` | item exists, within 64 px, not already taken, lesson requirements done (parts) |
| `c_set_hat(hat)` | hat is unlocked for this player |
| `c_hint(target, lesson, i)` | target has a raised hand, sender finished that lesson (or is a mentor), 3 s apart; only text is delivered |

Server to client (`@rpc authority`): `s_welcome(id, mentor, pos, state, n)`, `s_rejected(reason)`, `s_snapshot(data)` (15 Hz, 10 bytes per player, see `core/snapshot.gd`; skipped for a player whose outgoing buffer is backed up), `s_state(state)` (your own progress), `s_roster(entries, team)` (names, hats, hands, lesson, shared Grove totals; at most twice a second), `s_chat`, `s_emote`, `s_hint`, `s_notice`, `s_lesson_result(lesson, ok, code)`, `s_event("lesson_done", peer, lesson)`.

When a player hosts from the title screen, server and client share one program (peer id 1) and `Net.to_server` / `Net.to_client` call each other directly instead of using RPC.

## Data

See [CONTENT.md](CONTENT.md). Progress file: `{"version": 1, "players": {player_id: record}}`, written atomically every 5 s when something changed and on disconnect/stop.

## Web

`tools/serve.py` listens on the public port. Page requests are answered from `export/web`; requests with `Upgrade: websocket` are piped untouched to the Godot server on `127.0.0.1:port+1`. The browser build publishes a read-only `window.__grove` status object that `tests/web/web_test.mjs` reads.
