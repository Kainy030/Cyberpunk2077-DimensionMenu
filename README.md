# Dimension Menu

Dimension Menu is a Cyberpunk 2077 mod project for a compact, keyboard-controlled menu rendered with the game's native Ink UI. The current codebase is an early, working menu shell intended to grow into a modular single-player gameplay modifier.

## Current progress

The current prototype provides:

- An Ink UI panel that can be shown or hidden with **F8** while a save session is ready.
- A **480 × 720** white menu panel with the in-game `Dimension` title.
- Keyboard navigation with the arrow keys, Enter, and Backspace.
- **GUI Settings** for changing the panel's X and Y coordinates. The initial position is X = 50 and Y = 110. Coordinates can be adjusted with the arrow keys or entered with the main keyboard or numpad.
- JSON language selection and creation of `New-Language.json` in `mods/DimensionMenu/Language/`. The template includes all current menu strings, duplicate creation is reported, and missing or blank translations fall back to built-in English.

Coordinate and language choices are not saved to disk, so they do not survive a game restart. No gameplay modifier features have been implemented yet.

## Target environment and dependencies

The current native plugin targets **Cyberpunk 2077 version 2.51**. Its runtime dependencies are:

| Dependency | Development baseline | Purpose |
| --- | --- | --- |
| RED4ext | 1.32.1 | Loads the native plugin. |
| redscript | 0.5.32 | Compiles and loads the game's script extensions. |
| Codeware | 1.22.2 | Provides the Ink UI and input APIs used by the menu. |
| RED4ext.SDK | Commit `a8387fdd343564c0d5bf6fe6e0b9d9dc666ba551` | Native plugin headers and CMake project, pinned for the 2.51 runtime. |

The current implementation does not require Cyber Engine Tweaks (CET). Third-party dependencies are obtained separately and remain subject to their respective upstream licenses. Check each dependency's release notes before using a different game or framework version.

Official upstream projects are [RED4ext](https://github.com/WopsS/RED4ext), [redscript](https://github.com/jac3km4/redscript), [Codeware](https://github.com/psiberx/cp2077-codeware), and the [pinned RED4ext.SDK commit](https://github.com/WopsS/RED4ext.SDK/commit/a8387fdd343564c0d5bf6fe6e0b9d9dc666ba551).

## Repository layout

- `r6/scripts/DimensionMenu/` contains the Redscript service, Ink UI, input handling, and native-language bridge declarations.
- `native/` contains the RED4ext C++ plugin and its CMake build definition. The plugin loads language JSON files and exposes language functions to Redscript.
- `docs/architecture.md` records the planned module boundaries and gameplay-feature development principles.

## Building

Build the native plugin on 64-bit Windows with a Git version that supports SHA-256 repositories, CMake 3.21 or newer, and Visual Studio 2022 C++ build tools. Install RED4ext, redscript, and Codeware into the game separately for runtime use.

From the repository root, fetch the pinned SDK and build the plugin in PowerShell:

```powershell
$SdkRevision = 'a8387fdd343564c0d5bf6fe6e0b9d9dc666ba551'
$SdkPath = ".local/native-deps/RED4ext.SDK-$SdkRevision"
New-Item -ItemType Directory -Force (Split-Path $SdkPath) | Out-Null
git clone https://github.com/WopsS/RED4ext.SDK.git $SdkPath
git -C $SdkPath checkout $SdkRevision
cmake -S native -B .local/native-build
cmake --build .local/native-build --config Release
```

`native/CMakeLists.txt` uses the same SDK revision by default. Set the CMake cache variable `RED4EXT_SDK_DIR` if the SDK checkout is stored elsewhere. With the Visual Studio generator, the plugin is normally produced at `.local/native-build/Release/DimensionMenuNative.dll`.

Redscript source is already arranged in the game's `r6/scripts/DimensionMenu/` layout. To run the project, install the RED4ext, redscript, and Codeware releases that match the target game, copy that script directory into the game's `r6/scripts/` directory, then place the built DLL at `red4ext/plugins/DimensionMenu/DimensionMenuNative.dll`. Launch the game and inspect the RED4ext and redscript logs if either component fails to load.

## Development roadmap

1. Keep the menu shell, session handling, settings, and language support stable across supported game updates.
2. Add feature modules for areas such as the player, vehicles, entities, and world systems, with shared action handling and clear session cleanup.
3. Implement gameplay actions by calling verified native game functions first, using existing events or callbacks where needed, and considering more invasive hooks only when those approaches cannot meet a feature's needs.
4. Validate feature behavior and failure handling in-game, then prepare a clean user-facing installation package.

The proposed module responsibilities and lifecycle rules are documented in [Architecture notes](docs/architecture.md).

## License

Dimension Menu is licensed under the GNU General Public License, version 3.0 only. See [`LICENSE`](LICENSE). Third-party dependencies are not bundled in this repository and remain under their own licenses.
