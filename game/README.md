# Vibe Grove

A multiplayer Godot 4.8 game that teaches camp participants to set up their PC: OpenCode, VS Code, Git, the project folder, Godot, credits and models, and starting their own game. Walk a 2D world together, talk to animals, finish small challenges, and learn the skills that let you cross the terrain in your way: fog, rivers, hedges, ravines, thickets, rockfalls, cliffs and gorges. The terrain never moves; only players who learned the skill can cross it, and their character shows how while they do.

![fog gate](../docs/grove-screenshots/fog_locked.png)

## Play (participants)

- **In a browser:** open the address your mentor gives you, for example `http://192.168.1.20:9080`. Type a name and press **Join the Grove**.
- **Desktop game:** open the `game/` folder in Godot 4.8 and press F5, then type the same address (`192.168.1.20:9080`).
- Keys: **WASD** or arrows move, **E** talks, **Enter** chats, **1-6** emotes, **H** raises your hand, **T** changes hat, **G** word list, **M** sound on/off. Mouse: click to walk, click an animal, mouse wheel zooms.

No account, key or card is needed. Never type secrets into the game.

### Black screen in a browser?

- **Firefox with a black screen and `Could not create render target, status: 36054` in the console:** reproduced here with Firefox's `privacy.resistFingerprinting` turned on (even an empty Godot 4.8 web project fails the same way, so it is not specific to this game). Fix: turn that setting off, or exempt the server address in `about:config` (`privacy.resistFingerprinting.exemptedDomains`), or use Chrome/Chromium/Edge. Hardware acceleration off or a very old GPU driver can cause the same error.
- **"Could not connect":** some browser security add-ons block `ws://` addresses on plain HTTP pages. Open `http://<address>:9080/check` to test the connection outside the game.

## Run a server (mentors)

You need Godot 4.8 and Python 3 on one laptop. Everyone must be on the same Wi-Fi.

```sh
# macOS / Linux
GODOT=/path/to/godot python3 game/tools/serve.py
# Windows (PowerShell)
$env:GODOT="C:\path\to\Godot_v4.8-stable_win64.exe"; py game\tools\serve.py
```

It prints the addresses to give out. One port (9080) serves the web page and the game traffic, so desktop and browser players join the same world. Options: `--port`, `--save FILE` (progress file), `--mentor-code WORD`, `--godot PATH`. Press Ctrl+C to stop; progress is saved.

- **Mentor code:** mentors type it in the title screen's code box. It lets them walk everywhere (lessons are still theirs to finish) and send hints for any lesson. Without `--mentor-code` nobody has these powers.
- **Firewall:** the first start may show an "allow network access" prompt. Choose *Private networks / Allow* (Windows, macOS). On Linux with ufw: `sudo ufw allow 9080/tcp`. Guest Wi-Fi often blocks devices from talking to each other; use a normal or hotspot network.
- **Without Python (desktop clients only):** `godot --headless --path game -- --server --port 9080 --mentor-code WORD`.
- **Small group, no server laptop:** press **Host a Grove here** on the title screen (desktop game only). Others join with the host's address.
- Progress is saved on the server in a JSON file, so restarting the server or reconnecting keeps everyone's progress. Players keep an identity in their own `identity.json` (the browser keeps it in its own storage). Do not share it; it is the key to their progress.

## Build the web version

```sh
GODOT=/path/to/godot game/tools/export_web.sh     # needs the 4.8 export templates
```

Output: `game/export/web/` (index.html is the entry point; a built copy is committed). It is a single-threaded build, so no special headers are required.

## Tests

```sh
godot --headless --path game res://tests/run_tests.tscn        # data, rules and a live server with bot clients
node game/tests/web/web_test.mjs                                # two Chromium pages (needs Chromium, Node 22+, built web export)
```

`TEST_ONLY=data|rules|live` runs one part. Screenshots helpers: `-- --shot file.png` (title), `-- --gallery file.png` (all art), bots: `-- --bot script.json --join host:port` (see `tests/bots`).

## Edit the content

Wording, lessons, animals, gates and the map are all JSON in `game/data/`. See [../docs/CONTENT.md](../docs/CONTENT.md). Code layout and network protocol: [../docs/ARCHITECTURE.md](../docs/ARCHITECTURE.md). Why things are the way they are: [../docs/DECISIONS.md](../docs/DECISIONS.md).
