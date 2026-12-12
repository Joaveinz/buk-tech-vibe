---
name: setup-engine
description: Create or resume the Godot project in the open folder and check that it runs.
---

After the participant approves a playable brief, identify the editor they are using. Prefer the running Godot editor or Project Manager, then the configured Godot executable. Run that exact binary with `--version` and take its major.minor. If several versions are installed and the active one is ambiguous, resolve it with the organizer before setting the version.

Create project.godot in the open folder. Under [application], set config/features to a PackedStringArray containing that major.minor and the chosen renderer tag. For instance, an editor reporting 4.7.2 with the compatibility renderer needs `config/features=PackedStringArray("4.7", "GL Compatibility")`. Keep the separate file format field `config_version=5`. For an existing project, preserve its settings and check compatibility before changing a version.

Read back the project’s feature tag and compare it with the selected binary’s major.minor. Import and run the main scene using that same executable. Fix loading errors and retry. Once ready, tell the participant how to play.
