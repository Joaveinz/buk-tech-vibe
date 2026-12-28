# Brief: "Ghostbird's Grove", a Godot multiplayer game that teaches PC setup

Work completely autonomously. Never stop to ask questions: make a decision, write it down in `docs/DECISIONS.md`, and continue. Work in the current branch (it was created for you). You are in a git worktree of the `buk-tech-vibe` repository.

**Your first action:** save this entire brief, verbatim, to `docs/PROMPT.md` in this repository, before doing anything else.

## Context

BUK Tech Vibe is a camp where children aged 12 to 18, accompanied by mentors aged 18 to 26, make their own Godot game with an AI agent. Each participant has about 15 euros of OpenRouter credits for one five-hour session. The repository you are in is the starter they will use. Read `README.md`, `AGENTS.md`, `CONTRIBUTING.md` and `opencode.json` first: they describe what participants will do after setup (open the folder in OpenCode, say "Hi", brainstorm, "build it", press F5 in Godot).

We need a **multiplayer game, made in Godot 4, that teaches participants to set up their PC** so they can start that workflow. Participants play it at camp while they set up their own computers, side by side with other participants. An earlier attempt (a browser-canvas game) failed for these reasons, so read them carefully:

1. It was not fun and not really a game. It was a quiz with a map.
2. The order of the lessons was enforced by locks with no reason inside the game world.
3. It taught the installs in the wrong order (see "Lesson order").
4. It was not built in Godot, which is what participants will use.
5. The animals were nearly invisible. Art readability matters.

## Hard requirements

- **Engine:** Godot 4, GDScript, built-in nodes. Follow the `setup-engine` skill in `.opencode/skills` and `docs/engine-reference/godot` to find or install Godot and to record the real major.minor in `application/config/features`. Godot is probably NOT installed on this machine: if you must download it, download it from godotengine.org into a fresh empty directory under `/tmp/opencode`, keep scripts elsewhere, and verify the version you run. Put the game in `game/` with its own `project.godot` (so it does not collide with participants' own Godot project at the repository root).
- **World:** 2D, top-down, open world, with several distinct areas the player can walk between freely, except where a barrier (below) blocks them. Use `TileMapLayer` or similar for terrain. Players move with WASD and arrow keys, with an obvious interact key (E) and mouse support where reasonable.
- **Multiplayer:** many players (design for 30, test with 3) share one world and see each other move, emote and chat. One mentor laptop hosts a dedicated server (`godot --headless` with a command-line flag, plus a "host" button in the game menu for small groups). Clients join by typing the host's address. Prefer WebSocket (`WebSocketMultiplayerPeer`) if it lets you also make a Web export; otherwise ENet. Decide, justify it in `docs/DECISIONS.md`, and document how a mentor starts the server on Windows, macOS and Linux and how players on the same Wi-Fi join (firewall notes included). A Web export is a nice-to-have, not required.
- **Progress is per player, and the server is authoritative.** This is the most important multiplayer rule:
  - Every barrier in the world is checked against **that player's own progress**, on the server. If player A has met the prerequisites and passes a gate, player B still has to meet the same prerequisites to pass.
  - Gates are not shared state. Do not make a gate open for everyone when one player opens it. Each client may draw the gate open for itself and closed for others, but the server must refuse movement into locked areas for players who have not unlocked them.
  - No way around it: a player cannot follow another through a gate, be carried, teleport past it, spawn behind it, or reconnect behind it. Server-side position validation, speed limits and area checks are required. Rejoining with the same saved identity restores that player's progress and a legal position.
  - Progress is stored on the server (a JSON file under `user://`) keyed by a player id saved by the client, so reconnects and server restarts keep progress.
- **Prerequisites are self-reported.** The game cannot check a player's PC. A lesson counts as done when the player confirms it, for example by ticking steps, by answering a short question about what they just did, or by a small in-world action ("I did it"). Keep this light and honest: no attempts to detect installs, no punishment for honest mistakes, and let the player un-tick or redo a step.
- **Readable art:** characters, animals and key objects must be clearly visible at the default window size (1280x720) and when the window is small. Animals are at least 48 pixels tall on screen, with strong contrast against the ground, a dark outline or soft shadow, a name label and a clear quest marker. Do not rely on emoji (Godot exports often lack an emoji font). Use either art drawn in code or in the editor (polygons, shapes, gradients, a small pixel palette) or free CC0 assets (for example Kenney), recording every asset and its licence in `docs/ASSETS.md`. Check each character visually at actual size.
- **Everything works for the first-time user:** no account, no key and no credit card needed to play.

## The game itself (this is the part that must be fun)

Make a game people want to keep playing for 45 to 90 minutes while they set up their PC, even when they are waiting for an installer. Required qualities:

- **There is a reason for everything in the world.** Barriers have causes that mirror the real dependencies. Examples of the kind of thinking we want (invent your own, better): the Grove is wrapped in fog until you carry a lantern (the first tool); a bridge needs a plank you can only craft with an item an earlier animal gives you; a gate only opens for the key you cloned; a cave is dark until you have a light source. Each locked place must **say why it is locked and who can help**. The in-world reason must match the real reason (for example, Git must come before cloning the repository, because cloning is done with Git).
- **Verbs, not just reading.** The player explores, collects, talks, solves small puzzles, crafts, and unlocks places. Each lesson has at least one small interactive challenge beyond reading text: for example typing a command into an in-world terminal that has some game effect, arranging steps in order, a short maze or collect-the-parts task whose parts are the real steps. Make challenges quick and forgiving.
- **Characters with personality.** Each animal has a voice, a small story, and a reason to want the thing it teaches. Ghostbird the Owl is the guide and appears at the start and the end. Include at least eight other animals, each a different species.
- **Multiplayer is part of the fun, not a bolt-on:** shared chat bubbles and emotes, seeing others' progress (names, badges, a hat for finished players), a shared goal that grows as people finish (for example a campfire or a tree that blooms), a "raise your hand" signal that mentors can see, and players who have finished a lesson being able to help others with hints (but never to open gates for them).
- **Rewards and discovery:** collectables, cosmetic unlocks, a small secret or two, and a final celebration when a player is ready to start their own game.
- **Pacing:** the first five minutes (reaching the first lesson) must be immediately engaging and require no reading of a manual.

## Lesson order (this is what we are teaching, in this order)

The first thing a participant does is **install OpenCode and open it with a free model**, because from that moment they have an AI assistant that can help with everything after. This must be taught clearly and completely:

1. **Get OpenCode working.** Install OpenCode (check the current instructions on opencode.ai: desktop app and terminal options), open it, select the free model (**DeepSeek V4.1 Flash Free** under **OpenCode**; no account or key needed), and send a first message. Teach what OpenCode is, what a model is, and how the model picker works. Include Windows, macOS and Linux variants.
2. **Learn to use the assistant as a helper for the rest of the setup.** Teach participants to ask it things like "How do I install Git on my computer?", to read what it proposes before approving, and to say yes or no to permission requests. Mentors verify. (It can explain, run commands with permission and help when something goes wrong, but participants still make the decisions.)
3. **VS Code**, to view and edit the project files.
4. **Git**, then **getting this repository** (git clone, or Download ZIP as a fallback), then **opening the repository folder in VS Code and in OpenCode** (the folder that contains `AGENTS.md`). Explain why the folder matters.
5. **Godot 4** and its version, and importing the project.
6. **Credits and models**: the free model versus paid models in OpenRouter, how to keep the OpenRouter key private (credential settings, never in files or chat), and when to switch models. Use exactly the model advice in `README.md` and `AGENTS.md`.
7. **Starting the real thing**: say "Hi" in OpenCode with the repository open, how the guide asks one question at a time, approving the first-version summary, "build it", F5 to play, giving feedback.
8. **Afterwards (optional lessons):** writing good requests, playtesting, saving work with Git commits, fixing bugs, art and music basics, sharing the game.

A world layout that makes this order a natural journey (for example, a path through the world that mirrors the lessons) is encouraged. Some lessons can be side quests that do not block anything, but the main chain above must be enforced server-side as described.

## Content rules

- **Accuracy:** do not rely on memory for install instructions. Verify every step against the official, current sources (opencode.ai and its docs, code.visualstudio.com, git-scm.com, godotengine.org) and against this repository's own `README.md`, `AGENTS.md` and `opencode.json`. Record the sources and the date in `docs/SOURCES.md`. Where you could not verify something, say so in the lesson data or in `docs/SOURCES.md`, and keep the in-game wording honest.
- **Audience:** 12 to 18 years old, mixed experience, English first, with all player-facing text in data files so it can be translated (Norwegian is likely next). Short sentences, friendly tone, no jargon without a one-line explanation (add a glossary).
- **Data-driven:** lessons, animals, dialogue, gates and prerequisites live in data files (JSON or Godot `Resource`s) so a mentor with a text editor can fix wording or add a lesson without touching game code. Document the format in `docs/CONTENT.md`.
- Operating system matters: commands, paths and screenshots must be correct for Windows, macOS and Linux, and the game asks the player which one they use.
- Safety: never ask players to paste their OpenRouter key or any secret into the game. Chat is plain text only, length-limited, with simple rate limiting. No external network calls from the game other than to the host the player typed.

## Constraints on how it is built

The game itself is meant to be maintainable by mentors and by participants working with a modest AI model (Claude Sonnet or GPT-6 Luna class). Therefore:

- Small scenes, small scripts, clear names, short comments that explain why. No clever metaprogramming, no editor plugins, no GDExtension, no C#.
- A short `docs/ARCHITECTURE.md` with a diagram-in-words of the scenes, autoloads, the network protocol (every RPC and what the server checks) and the data formats.
- Keep the first version of everything small and playable. Work in vertical slices: (1) a walkable world with 2 connected players, (2) per-player gating enforced by the server with a test, (3) the first lesson end to end with a real interaction, (4) all main lessons, (5) polish, art pass and the secondary lessons.

## Verification (do not skip; report honestly)

- Automated tests runnable with `godot --headless` (a simple script-based test runner is fine, no third-party addon): lesson data validation (every prerequisite exists, no cycles, every lesson reachable), and a **multiplayer gating test with a server and at least two simulated clients** proving that when player A unlocks a gate, player B is still blocked until B meets the prerequisites, and that A cannot drag, teleport or reconnect B past it. Also test that progress survives a server restart.
- Run the game for real (windowed if a display exists, otherwise a virtual display or Godot's movie-writer/screenshot mode) and look at screenshots of the title screen, the world, an animal with a quest marker and a lesson dialog. Fix anything unreadable.
- Run at least two clients and one server together and exercise movement, chat, a lesson, and a locked gate.
- Check scripts and scenes load without errors or warnings.
- `README.md` in `game/` (not the repository root README): how to run, host, join, test, edit content. Also add a short pointer from the repository root `README.md`.

## Finish

- Commit your work in sensible steps. If `git commit` fails because of GPG signing (for example a pinentry timeout), do **not** disable or bypass signing: leave the work staged and say so in your final message.
- Your final message must list what works, what you tested and how, what you could not test, any content you could not verify, and the decisions you made that someone might want to reverse.

## Amendments (from the maintainer, after the session started)

1. **Godot is already installed (Steam), version 4.7.2.** Do not download or install any Godot editor. Run it with `tools`-style resolution: `/mnt/data/gijsbert/Games/steam/steamapps/common/Godot Engine/godot.x11.opt.tools.64` (see `/home/gijsbert/workspace/witchcraft/tools/godot.sh` for the lookup logic; honour a `GODOT` env override). Record `4.7` in `application/config/features`. If you already downloaded a Godot into `/tmp/opencode/godot-dl`, stop using it; the maintainer is deleting it.
2. **Godot MCP** is now configured at user level (tool namespace `godot`, pinned `@coding-solo/godot-mcp`, same as the witchcraft repo). Use it if it appears in your tools, otherwise the CLI.
3. **Blender** is installed (Steam): `/mnt/data/gijsbert/Games/steam/steamapps/common/Blender/blender` (5.2), with a user-level Blender MCP. Optional, for making art.
4. **Web export is required, not a nice-to-have.** The game must be exported as a hostable Web build (Godot Web export, committed export preset in `game/export_presets.cfg`) into `game/export/web/` or similar, with `index.html` as the entry point. Requirements:
   - Multiplayer must work from the browser, so use `WebSocketMultiplayerPeer` for transport (ENet does not work on the web). The same server serves the static web build and accepts WebSocket connections on one port, so a mentor starts one thing and participants open one URL. If Godot cannot serve HTTP itself, provide a tiny documented server script (Node or Python standard library only) that serves the build with correct headers (cross-origin isolation headers if you use a threaded build; otherwise prefer the single-threaded "no threads" export) and proxies or runs alongside the Godot headless server. Decide and document in `docs/DECISIONS.md`.
   - Export templates for 4.7.2 are NOT installed (`~/.local/share/godot/export_templates` is empty). Install the official 4.7.2 stable export templates from godotengine.org into the standard location `~/.local/share/godot/export_templates/4.7.2.stable/`. Download into a fresh empty directory under `/tmp/opencode`, verify the checksum if one is published, and remove the download afterwards. This is the only Godot-related download allowed. Report it in your final message.
   - Test the web build for real: serve it, load it in headless Chromium (`/usr/bin/chromium`, driven over the DevTools protocol; Node 24 has a built-in WebSocket client) with two browser tabs or pages, and prove that two browser clients see each other and that the per-player gate rule holds in the browser build. Take screenshots.
   - Commit a built copy of the web export if its size is reasonable (under about 60 MB), otherwise document the one-line command that builds it, and add a script `game/tools/export_web.sh` that exports headlessly.
5. **Commits:** always commit with `git -c commit.gpgsign=false commit ...`. Never leave work uncommitted because of signing. This replaces the earlier instruction about GPG.
