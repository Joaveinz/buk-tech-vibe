# BUK Nyttårscamp game starter

Make a playable [Godot 4](https://godotengine.org/) game in about five hours, with an AI co-designer.

This folder is your workspace. You bring the idea; OpenCode asks questions, suggests options, and builds one playable loop with you. By the end, you'll have a game you can hand to a friend.

## What you need

- **Godot 4** — the game editor, installed on your computer.
- **OpenCode** — the AI coding client, with this folder open.
- **A camp card**, which gets you the OpenRouter key for Claude Sonnet 5.6. Vibe Grove walks you through activating it.

## Get started

1. [Download the ZIP](https://github.com/Joaveinz/buk-tech-vibe/archive/refs/heads/main.zip) and extract it.
2. Open the folder that contains `AGENTS.md` in OpenCode.
3. Describe your game — or type **Hi** to brainstorm from scratch.
4. When the first playable version sounds right, tell the guide **build it**.
5. Press **F5** in Godot to play.

## How it works

- **You are the game designer.** The guide reflects your idea, asks one question at a time, and keeps your favorite parts.
- **First playable first.** Expect one clear loop, understandable controls, feedback when you act, and an easy way to retry. Simple shapes and placeholder sounds come first.
- **Then iterate.** Play it, say what felt fun or awkward, and choose the next change together.

## Models and credits

Always use **Claude Sonnet 5.6** under **OpenRouter**. It is the default and uses the key from your camp card, for brainstorming, building and screenshot feedback.

Only fall back to a cheaper model when your credits run short. Select it in the model picker and resend your last message in the same chat.

- **Running low:** **GPT-6 Luna** under **OpenRouter**.
- **Run out:** **DeepSeek V4.1 Flash Free** under **OpenCode**. It is free and needs no key.
- **DeepSeek unavailable:** **MiMo V2.6 Flash Free** under **OpenCode**.
- **Music loops:** **Lyria 3 Clip** is available for a separate, single-clip generation. Agree on the asset and cost before generating.

You choose the model in the picker. Keep your OpenRouter key in your client's credential settings — never in the game files.

## Tips

- Keep the first version small: one loop, clear controls, a way to retry.
- Use **F6** to test a single scene while you work.
- After each playtest, ask yourself what the player should feel, then change one thing.
- Leave time for someone else to play without coaching.

## Set up your PC with a game

`game/` holds **Vibe Grove**, a multiplayer game (browser or desktop) that walks participants through installing OpenCode, VS Code, Git and Godot. Mentors: see [`game/README.md`](game/README.md).

## For repo maintainers

See [`CONTRIBUTING.md`](CONTRIBUTING.md) for how this starter is put together and how to change it.
