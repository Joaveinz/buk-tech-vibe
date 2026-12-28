# Editing Vibe Grove content

All files are plain JSON in `game/data/`. Structure (ids, rules, answers) is language-free; words live in `game/data/<lang>/`. After editing run `godot --headless --path game res://tests/run_tests.tscn`; it checks that everything agrees.

| File | What it holds |
| --- | --- |
| `world.json` | Map size, `carve` rectangles (terrain, in order), `gates` (rect, `requires` lesson ids = the skill needed, `helper` placement, `kind` one of `fog`, `river`, `hedge`, `ravine`, `thicket`, `rockfall`, `cliff`, `gorge` for the terrain drawing and the avatar skill effect; the obstacle always looks the same), `placements` (animal positions), acorns, spawn, Grove Tree. Tile coordinates, 32 px per tile. Everything not carved is forest. |
| `lessons.json` | Per lesson: `id`, `main` (journey) or side quest, `requires`, `at` (placement id), `steps` (count), `hat`, `glossary` ids, and the `challenge`. |
| `animals.json` | Art parameters per species (colours, ears, tail, face). |
| `en/lessons.json` | Per lesson id: `title`, `tagline`, `story` (lines), `explain`, `steps`, `challenge` texts, `hints`, `done`, `reward`. |
| `en/animals.json`, `en/world.json` | Animal names and bios. Area names, and per gate: `name`, `skill` (the skill that lets you pass), `locked` (why you cannot pass), `help` (who and where), `open` (why you can pass once you have the skill). |
| `en/ui.json`, `en/glossary.json` | Interface strings (`{0}` = value), word list. |

## Add or change a lesson

1. Add an entry to `lessons.json` (`requires` is what must be finished first; the server enforces it).
2. Add its text under the same id in `en/lessons.json`. A step is `{"text": {"all": "..."}}` or `{"text": {"windows": "...", "macos": "...", "linux": "..."}}`. The number of steps must equal `steps`.
3. Give it an animal: a `placements` entry (`animal` must exist in `animals.json` and `en/animals.json`).
4. To make it block a place, add or edit a gate in `world.json` and its text in `en/world.json`.

## Challenge types (`challenge.type`)

- `quiz`: `questions: [{"answer": index}]`; text has `questions: [{q, options[]}]`.
- `order`: `count`; text `items` listed in the correct order (the game shuffles them).
- `terminal`: `commands: [{accept: [regex], sample}]` (start a regex with `(?i)` to ignore upper/lower case); text `lines: [{output, hint}]`.
- `collect`: `parts: [{id, at:[tx,ty]}]`; text `parts: {id: {label, text}}`.
- `none`.

## Translate

Copy `data/en/` to `data/nb/` and translate the values only. Keep ids, order, and the number of steps, options, items and lines. The title screen then offers the language. The test runner checks every language folder is complete. The server always uses the structure files, so a translation cannot change the rules.
