# Decisions (Vibe Grove)

Made autonomously during the build. Reverse any of them if they do not suit.

1. **Engine: Godot 4.8** (the Steam editor on the maintainer's machine; features tag `4.8`). The build began on 4.8, moved to 4.7.2 on instruction, then back to 4.8; everything was re-tested on 4.8. Export templates 4.8.stable were installed (checksum verified against the official SHA512-SUMS) and the 4.7.2 ones removed.
2. **Transport: WebSocket**, because it is the only option that also works in a browser. Cost: TCP head-of-line blocking; irrelevant at 15 Hz LAN snapshots.
3. **One port for page and game: `tools/serve.py`** (Python standard library). Godot cannot serve HTTP and WebSocket on one port with its multiplayer peer, so a small proxy serves the web build and passes WebSocket upgrades to the headless Godot server on a private loopback port. Python is already a documented prerequisite of this starter. Alternative: run Godot alone on 9080 (desktop only).
4. **Single-threaded web export** (`thread_support=false`): no cross-origin-isolation headers needed, so the page works from any plain HTTP address. The server sends them anyway.
5. **Server authority by intent only.** Clients send a direction, never a position; the server integrates movement with `WorldMap.step`. This makes speed hacks, teleporting and carrying impossible by construction, and needs no physics engine on the server. Simple tile-based collision instead of physics bodies.
6. **Progress file is plain JSON keyed by a client-held random id.** It is a bearer secret. Enough for a one-day camp; not an account system.
7. **Obstacles are static, skills are per player.** Every obstacle (fog, broken bridge, rune door, dam, lock, boulder, lift, gate) looks the same and stays in place for everyone; nothing opens or disappears. The finished lesson is the skill that lets that one player pass, checked on the server per player. The only per-player visual is the sigil above the obstacle: a padlock without the skill, a glowing badge with it, plus a toast when a skill is gained. Obstacles are drawn under the players so skilled players walk over or through them.
8. **Self-reported lessons.** The server still checks proximity, order, ticked steps and the in-game challenge, but nothing about the player's real PC. Steps can be unticked; finished lessons stay finished.
9. **Mentor code instead of a mentor flag.** Free roaming ignores gates, so it is only given to someone who knows a server-side secret.
10. **Journey order is the teaching order** (welcome, OpenCode, credits and models, assistant, VS Code, Git, clone, open folder, Godot, start, finale; credits moved up to right after OpenCode on request), one gate per step. In-world reasons are told in `data/en/world.json`. Real dependency is slightly looser (credits only need OpenCode); the chain is kept strict because the brief asks for it.
11. **Art drawn in code** (shapes, outlines, parametrised animals in `animals.json`); no third-party assets, so `docs/ASSETS.md` is short.
12. **UI built in code**, with tiny `.tscn` files. Easier for mentors' AI helpers to edit than hand-written scene files.
13. **Lesson setup text is honest about what could not be verified** (see `SOURCES.md`), e.g. whether the free model shows before the starter folder is opened.
14. **Hand-raise list is visible to everyone;** only people who finished that lesson (or mentors) get a Send hint button.
15. **Sound is synthesised in code** (`scripts/core/sfx.gd`: effects and a looping tune from sine/triangle/square/noise), so no audio files or licences. 16 kHz mono, quiet by default, M key or the button mutes. Silent on servers. Music starts on the title screen.
15b. **Not done:** a Norwegian translation (the format supports it), mobile touch controls. Sound was written but only checked for errors; nobody listened to it yet.
16. **Commits unsigned** (`commit.gpgsign=false`) by the maintainer's later instruction, replacing the brief's "never bypass signing".
