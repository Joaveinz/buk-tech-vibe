# Sources checked (2026-12-19)

| Topic | Source | What was confirmed |
| --- | --- | --- |
| OpenCode install | https://opencode.ai/docs/ | Desktop app downloads for macOS (Apple silicon, Intel), Windows (x64, ARM64), Linux (.deb, .rpm, AppImage); CLI `curl -fsSL https://opencode.ai/v2/install \| bash`; Windows package managers are not supported for the CLI; CPU requirements. |
| VS Code | https://code.visualstudio.com/docs/setup/mac and /linux | Mac: open the .dmg, drag to Applications. Linux: .deb via `apt install ./file.deb`, or `snap install --classic code`. |
| Git | https://git-scm.com/install/windows, /mac, /linux | Windows installer (Git for Windows); macOS `xcode-select --install` or `brew install git`; Linux `apt`, `dnf`, `pacman` packages. |
| Godot | https://godotengine.org/download/windows/ | Godot 4.8 current; standard and .NET builds; "extract and run", no installation. |
| Project facts | this repository's `README.md`, `AGENTS.md`, `opencode.json` | Model names and where they appear (DeepSeek V4.1 Flash Free and MiMo V2.6 Flash Free under OpenCode; GPT-6.2 Sol, Claude Sonnet 5.6, GPT-6 Luna under OpenRouter), key privacy, clone URL, F5/F6. |

## Not verified (wording in the lessons is hedged)

- Whether **DeepSeek V4.1 Flash Free** appears in the model picker *before* the starter folder is open (the repo's `opencode.json` defines it), and whether **Claude Sonnet 5.6** is listed before a key is connected. The lessons say so.
- The exact look of the OpenCode desktop installer and first-run screens on each system, and the Mac Gatekeeper prompt for Godot.
- VS Code Windows installer options (the lesson says "defaults are fine").
- Godot on Linux (marking the file executable) and macOS first launch; the lesson sends players to a mentor.
- Opening a folder in OpenCode desktop ("Open project/folder" is described generally).
