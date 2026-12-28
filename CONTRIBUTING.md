# Contributing to the BUK Nyttårscamp game starter

This repository is the starter workspace handed to camp participants. It is not a game itself: it is the instructions, configuration, and reference material that let a participant go from an idea to a playable Godot 4 game in one session (roughly five hours).

This document is for people who maintain or extend the starter. Participants don't need it — send them to [`README.md`](README.md).

---

## How the starter is organized

| Path | What it is | Who it's for |
| --- | --- | --- |
| `README.md` | Participant quickstart: what to install, how to start, models and credits. | Participants |
| `AGENTS.md` | The behavior contract the coding agent loads first. Defines the conversation-first flow, the five-hour scope, Godot conventions, and credit guidance. | Agent + maintainers |
| `OPENCODE.md` | The "studio" configuration: technology stack, project structure, collaboration protocol, coding standards. Pulls in `.opencode/docs/` via `@` references. | Agent + maintainers |
| `opencode.json` | Model picker and provider policy for the camp. | Maintainers |
| `.opencode/agents/` | 38 specialist agent definitions (YAML frontmatter). | Agent runtime |
| `.opencode/commands/` | 37 slash-command workflows (`/start`, `/brainstorm`, `/prototype`, team skills, …). | Agent runtime |
| `.opencode/skills/` | 37 skill definitions backing the commands. | Agent runtime |
| `.opencode/rules/` | 11 path-specific standards. | Agent runtime |
| `.opencode/hooks/` | 8 session/commit/asset validation scripts. | Agent runtime |
| `.opencode/docs/` | Templates, references, quick-start, coordination rules, coding standards. | Maintainers |
| `docs/` | Human-facing deep dives: workflow guide, collaboration principle, engine reference, session examples. | Maintainers |

The detailed material already lives in a few places, so this file summarizes and links instead of duplicating it:

- [`docs/WORKFLOW-GUIDE.md`](docs/WORKFLOW-GUIDE.md) — the full phase-by-phase studio workflow.
- [`docs/COLLABORATIVE-DESIGN-PRINCIPLE.md`](docs/COLLABORATIVE-DESIGN-PRINCIPLE.md) — the question → options → decision → draft → approval protocol.
- [`.opencode/docs/quick-start.md`](.opencode/docs/quick-start.md) — agent tiers, command table, file-structure reference.
- [`.opencode/docs/setup-requirements.md`](.opencode/docs/setup-requirements.md) — Git, Bash, `jq`, Python prerequisites.

---

## Design constraints (don't break these)

The starter is tuned for a single camp session. Changes should preserve:

1. **Five-hour scope.** One playable loop beats a broad unfinished feature. Prefer the smallest change that delivers the requested behavior.
2. **Participant owns the design.** The agent asks questions and presents options; it does not silently decide creative direction or generate a pile of content before approval.
3. **First playable fast.** Simple shapes, placeholder sounds, clear controls, a way to retry. Finished art and music are agreed on separately and generated only when asked.
4. **Godot 4 + GDScript.** Built-in nodes by default. Set the first playable scene as the main scene so **F5** runs the game and **F6** tests a single scene. Define gameplay controls in the Input Map.
5. **No secrets in the repo.** Participants keep their OpenRouter key in their client's credential settings — not in scripts, project settings, or exported builds. `opencode.json` contains no keys.

When you change agent behavior, edit `AGENTS.md` first. Keep it short and behavioral: what the agent should do, in what order, and when to wait. Detailed rationale belongs in `docs/`.

---

## Models and providers

`opencode.json` is the camp's model picker and provider allow-list. It is not a general-purpose OpenCode config.

- The default is `camp-free/deepseek-v4.1-flash-free` (`DeepSeek V4.1 Flash Free` under the OpenCode provider). It is free and needs no key, so a participant can start immediately.
- `camp-free` exposes `deepseek-v4.1-flash-free` and `mimo-v2.6-flash-free` as a backup. Both accept screenshots.
- `camp` (display name OpenRouter) exposes the paid models: `openai/gpt-6-luna`, `openai/gpt-6.2-sol`, `anthropic/claude-sonnet-5.6`, and the audio model `google/lyria-3-clip-preview`.
- The `policies` block denies reconnecting the `openrouter` and `opencode` providers directly, so the camp aliases (`camp` and `camp-free`) stay in control of the picker.
- Keep the `limit.output` values consistent (8192) when adding a chat model, unless there is a reason to change them.
- Every model change must be reflected in `README.md` (participant-facing model guidance) and in `AGENTS.md` (when the agent should recommend it).

Guidance on when to spend credits lives in `AGENTS.md` under "Use the participant's credits deliberately." If you change the recommendation logic, update that section rather than adding a second source of truth.

---

## Common maintenance tasks

### Add or change a model
Edit `opencode.json`, then update the participant guidance in `README.md` and the recommendation rules in `AGENTS.md`. Verify no keys or secrets are included and that `limit.output` is set.

### Add a command or skill
Add a file under `.opencode/commands/` (and `.opencode/skills/` if it has a backing skill) with valid YAML frontmatter. Write a description that triggers on the situations where a participant would need it. Update `.opencode/docs/skills-reference.md` and the quick-start command table if you add a user-visible command.

### Add an agent
Add a definition under `.opencode/agents/` and register it in `.opencode/docs/agent-roster.md` and `.opencode/docs/agent-coordination-map.md`. Keep the tier and delegation relationships consistent.

### Change project standards
Path-specific standards live in `.opencode/rules/`. Coding and design-doc standards live in `.opencode/docs/coding-standards.md` and `technical-preferences.md`. Update references in `OPENCODE.md` if files move.

### Update reference docs
The full workflow is in `docs/WORKFLOW-GUIDE.md`; the collaboration protocol is in `docs/COLLABORATIVE-DESIGN-PRINCIPLE.md`. Keep links from `README.md`, `CONTRIBUTING.md`, and `OPENCODE.md` working.

---

## Verifying a change

1. **Fresh-chat smoke test.** Open this folder in OpenCode and start a new chat. Confirm the agent follows the README flow: greets, reflects an idea, asks one question, and does not create files or generate assets before approval.
2. **Godot check.** If you changed project or scene instructions, open the project in Godot 4, press **F5** for the main scene and **F6** for affected scenes. Look for script and scene-loading errors.
3. **No secrets.** Check that no OpenRouter key, token, or credential is committed. `.gitignore` should keep `.godot/` and exported builds out of the repo.
4. **Links.** Make sure any moved path is updated everywhere it is referenced.

---

## Reporting problems and contributing

- Keep changes small and explain the participant problem they solve.
- Prefer editing the existing source of truth (e.g. `AGENTS.md` for behavior, `opencode.json` for models) over adding parallel docs.
- Don't commit `.godot/`, exported builds, API keys, or generated media that wasn't agreed on.
- When a change affects the participant experience, note what a first-time camper will now see differently.
