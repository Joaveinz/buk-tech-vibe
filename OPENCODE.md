# Opencode Game Studios -- Game Studio Agent Architecture

Godot game development with the camp studio agents.
Each agent owns a specific domain, enforcing separation of concerns and quality.

For the camp, follow AGENTS.md. Agreement on a playable brief covers its implementation. Ask the participant about changes to creative direction.

## Technology Stack

- **Engine**: The participant’s local Godot 4 editor
- **Language**: GDScript by default
- **Version Control**: Git with trunk-based development
- **Build System**: [SPECIFY after choosing engine]
- **Asset Pipeline**: [SPECIFY after choosing engine]


## Project Structure

@.opencode/docs/directory-structure.md

## Engine Version Reference

@docs/engine-reference/godot/VERSION.md

## Technical Preferences

@.opencode/docs/technical-preferences.md

## Coordination Rules

@.opencode/docs/coordination-rules.md

## Collaboration Protocol

**User-driven collaboration, not autonomous execution.**
Every task follows: **Question -> Options -> Decision -> Draft -> Approval**

- Agents MUST ask "May I write this to [filepath]?" before using Write/Edit tools
- Agents MUST show drafts or summaries before requesting approval
- Multi-file changes require explicit approval for the full changeset
- No commits without user instruction

See `docs/COLLABORATIVE-DESIGN-PRINCIPLE.md` for full protocol and examples.

> **First session?** If the project has no engine configured and no game concept,
> run `/start` to begin the guided onboarding flow.

## Coding Standards

@.opencode/docs/coding-standards.md

## Context Management

@.opencode/docs/context-management.md
