<p align="center">
  <img src="img/logo.svg" alt="Open Macro Builder logo: a hotdog on a macropad key" width="128" height="128">
</p>

<h1 align="center">Open Macro Builder</h1>

<p align="center"><em>Build your perfect macropad, with any keyboard.</em></p>

<p align="center">
  <a href="https://github.com/hotdog-Studio/Open-Macro-Builder/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/hotdog-Studio/Open-Macro-Builder?sort=semver"></a>
  <a href="LICENSE"><img alt="License: GPL v3" src="https://img.shields.io/badge/license-GPLv3-blue"></a>
  <img alt="Runs on Windows" src="https://img.shields.io/badge/runs%20on-Windows-0078D4">
  <a href="https://github.com/hotdog-Studio/Open-Macro-Builder/wiki"><img alt="Documentation: wiki" src="https://img.shields.io/badge/docs-wiki-informational"></a>
</p>

Turn a spare keypad into layers of macros. Bind its keys to F13 to F24 and pick one key as Fn. Hold Fn to see an overlay of your layers and tap a key to choose one. Let go, and each key runs the macro in its slot of that layer.

![The overlay on a numpad](img/showcase.png)

- **Any keyboard.** Anything that can send F13 to F24 works: a numpad, a QMK or VIA board, a remapped spare keyboard.
- **Two versions, one layout.** Run it with AutoHotkey v2, or with the PowerShell that is already in Windows and install nothing.
- **A visual configurator.** Draw the pad, arrange layers and drop commands onto keys, in a desktop app or in the browser.
- **Yours stays yours.** Your layout and commands live in one git-ignored folder.

**The documentation is in the [wiki](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki).** This page is the short version.

## Get it

The macropad runs from a copy of this repository, so start with that:

```
git clone https://github.com/hotdog-Studio/Open-Macro-Builder.git
```

Or download the source of the [latest release](https://github.com/hotdog-Studio/Open-Macro-Builder/releases/latest) and unzip it.

The configurator, which edits the layout in that folder, comes three ways:

| | Where | Notes |
| --- | --- | --- |
| **Desktop app** (Windows) | [Releases](https://github.com/hotdog-Studio/Open-Macro-Builder/releases/latest): `Open-Macro-Builder-Setup-<version>.exe`, or the portable `.exe` | Can also reload the macropad after a save, when it runs from the folder you opened, and checks a command file's syntax. |
| **Docker image** | `ghcr.io/hotdog-studio/open-macro-builder` | The browser version on a small web server. See [Docker](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Docker). |
| **From source** | `cd configurator && npm install && npm run dev` | See [Development](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Development). |

You can also start from the configurator alone: press **Open folder** and pick an empty folder, or press **Create new folder…**, and it sets up a fresh copy there.

The desktop app is unsigned, so Windows SmartScreen asks for confirmation on the first run: choose **More info**, then **Run anyway**.

[Installation](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Installation) has the details, and how to start the macropad with Windows.

## Getting started

| Folder | Runs on | Notes |
| --- | --- | --- |
| `ahk/` | [AutoHotkey v2](https://www.autohotkey.com/download/) | The original version. |
| `powershell/` | Windows PowerShell 5.1, built into Windows | Nothing to install. See [powershell/README.md](powershell/README.md). |

Both read the same layout file and have the same command names, so you can switch between them without touching your layout. Run one at a time: both claim the macro keys.

1. Set your keypad's keys to send F13 to F24, with whatever tool your keypad uses. The `qmk/` folder has the VIA/QMK layout of the EPOMAKER EK21 this was built for.
2. Copy the example `config.json` to `local/config.json` and edit it, by hand or with the configurator. The `local/` folder is yours: git ignores it.
3. **AutoHotkey:** install AutoHotkey v2, then run `ahk/main.ahk`. **PowerShell:** run `wscript powershell\launch.vbs`.

The wiki's [Getting started](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Getting-Started) goes through each step, and [Layout file](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Layout-File), [Commands](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Commands) and [Writing commands](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Writing-Commands) say what you can put in it.

## Configurator

A visual editor for the layout (the pad shape, the layers and the macros), the command files in both languages and the icon sets. In a browser it needs Chrome or Edge. [Configurator](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Configurator) describes every tab, and [Updating the scripts](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Updating-the-Scripts) what it does when it carries newer scripts than your folder.

| Pad shape | Layers |
| --- | --- |
| ![Pad shape tab](docs/img/configurator-shape.png) | ![Layers tab](docs/img/configurator-layers.png) |
| Place and size the keys of your pad. | Choose which layer each key selects while Fn is held. |

| Macros | Commands |
| --- | --- |
| ![Macros tab](docs/img/configurator-macros.png) | ![Commands tab](docs/img/configurator-commands.png) |
| Drag commands onto the keys of a layer. | Read and edit the command files, in AutoHotkey and PowerShell. |

## For developers

- [CONTRIBUTING.md](CONTRIBUTING.md): how to propose a change.
- [Development](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Development): setting up, the repository layout, and where to change what.
- [Testing](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Testing): every test suite.
- How each part works inside: [the AutoHotkey version](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/How-the-AutoHotkey-Version-Works), [the PowerShell version](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/How-the-PowerShell-Version-Works) and [the configurator](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Configurator-Architecture).
- [Continuous integration](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Continuous-Integration) and [Releasing](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Releasing).
- [CHANGELOG.md](CHANGELOG.md): what changed in each version.

> [!WARNING]
> **Photosensitivity warning.** Running the test suites opens, moves and closes windows in quick succession, which makes the screen flash and flicker. If you have photosensitive epilepsy, or flashing affects you, do not watch the screen while they run: look away, switch the monitor off, or let CI run them. [Testing](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Testing) says which suites do it.

## AI assistance

The original AutoHotkey version was written by hand by the maintainer. Most of what came after was written with [Claude Code](https://claude.com/claude-code), Anthropic's coding assistant, working under the maintainer's direction: the configurator, the PowerShell version, the rework of the AutoHotkey version, the tests and the documentation.

- Every commit Claude took part in says so with a `Co-Authored-By: Claude` line, so `git log --grep="Co-Authored-By: Claude"` lists them.
- Nothing is merged on the assistant's word. Each change has to pass CI: the test suites it runs, on Linux and on a Windows agent with a real desktop, and the SonarQube quality gate. [Continuous integration](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Continuous-Integration) lists the stages, and the few tests that cannot run there.

## License

[GNU General Public License v3](LICENSE). Made by [hotdog Studio](https://hotdog.studio). Its page there: [hotdog.studio/projects/open-macro-builder](https://hotdog.studio/projects/open-macro-builder).
