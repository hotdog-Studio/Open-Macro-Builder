# Layered Macropad (PowerShell)

A Windows PowerShell 5.1 port of the AutoHotkey macropad in `../ahk`. It uses the same images (`../img`), the same config shape and the same command names.

Hold the Fn key (ScrollLock) to show the overlay, and press a macro key (F13 to F24) while holding it to pick that key's layer. Release Fn to hide the overlay. Without Fn, a macro key runs the macro in its slot of the selected layer.

## Requirements

- Windows PowerShell 5.1 (`powershell.exe`). PowerShell 7 is not needed.
- Nothing else at runtime. WinForms and System.Drawing come with .NET Framework.
- For the tests only, which are in the project's repository and not in a folder the configurator set up: Pester 6.2.0 or newer, the version CI runs and the only one the suite is run on (`tests\run.ps1` stops with exit code 1 before any test when an older one, or none, is installed), installed for the current user:

```powershell
Install-Module Pester -MinimumVersion 6.2.0 -Scope CurrentUser -Force -SkipPublisherCheck
```

## Run

Close the AutoHotkey macropad first (tray icon, then Exit). Its keyboard hook swallows F13 to F24 and ScrollLock, so the two versions cannot run at the same time. This version refuses to start while an AutoHotkey macropad runs, from any folder, and says so in a message box. The AutoHotkey version makes no such check, so exit this one before you start that one.

```
wscript powershell\launch.vbs
```

`launch.vbs` starts `main.ps1` with no console window. A tray icon appears with Reload and Exit. Launching again replaces the running instance.

Errors from macros show as a tray balloon and are appended to `%TEMP%\LayeredMacropad.log`. Once that file passes 1 MB it becomes `LayeredMacropad.log.old` and a new one starts. Startup errors, such as a config naming a command that does not exist, show a message box and stop the program.

## Configure

The layout is a JSON file that the AutoHotkey version reads too, so both stay in step: the file named by `$env:OMB_CONFIG`, else your own `../local/config.json` (ignored by git), else the example `../config.json`. `config.ps1` here and `../ahk/config.ahk` only load it. A test in the project's repository checks that both versions build the same layout from the example and from your own file.

Your own commands go in `../local/powershell/commands`, which is loaded after `commands/`, and, in a copy of the repository, their tests in `../local/powershell/tests`. The wiki's [Your own files](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Your-Own-Files) page describes the `local` folder; it is in the repository, not in a folder the configurator set up.

```json
{
  "fn": { "key": "ScrollLock", "row": 4, "col": 1, "width": 2 },
  "keys": [ { "key": "F13", "row": 1, "col": 1 }, { "key": "F22", "row": 1, "col": 4, "height": 2 } ],
  "layers": [
    {
      "title": "Examples",
      "icon": "default_commands",
      "macros": [
        { "action": "ExampleOpenWebsite", "name": "Website", "description": "Open example.com" },
        null
      ]
    },
    null,
    { "title": "Old layer", "icon": "default_commands", "disabled": true, "macros": [] }
  ],
  "default": 1,
  "showFn": " ",
  "showMacroMarkers": true,
  "showLabels": true,
  "useMacroIcons": false,
  "iconAction": "Layer",
  "hotkeys": [],
  "hotstrings": []
}
```

- `keys` are the macro keys; `width` and `height` default to 1. Layers and macros are matched to keys by position.
- `null` leaves a layer or macro slot empty. `"disabled": true` keeps a layer in the file without giving it a key.
- `icon` names a folder in `../img`. A macro can have its own `icon`, used with `useMacroIcons`.
- `action` is the name of a command function in `commands/` or `../local/powershell/commands`. Command functions take the macro as their only parameter. A name that matches no function stops startup with every missing name listed.
- `default` is the layer selected at startup, counted from 1. `showFn` is the text above the Fn key (`" "` for none, `true` for its name).

Key chords in commands are key names joined by `+`, for example `Send-Chord 'Ctrl+Shift+t'`. The key names are listed in `lib/Input.ps1`.

## Hotkeys and hotstrings

Besides the macropad keys, `config.json` can define ordinary AutoHotkey-style hotkeys and hotstrings. Both versions register them.

```json
"hotkeys": [
  { "hotkey": "^!e", "action": "OpenFileExplorer" },
  { "hotkey": "XButton1 & WheelUp", "action": "NextDesktop" },
  { "hotkey": "^+d", "action": "VsCodeDebug", "ifWinActive": "ahk_exe Code.exe" }
],
"hotstrings": [
  { "hotstring": "::btw", "replacement": "by the way" },
  { "hotstring": ":*:@@", "replacement": "hello@example.com" },
  { "hotstring": ":X:now", "action": "SomeCommand" }
]
```

The hotkey syntax is AutoHotkey's: `^ ! + #` for Ctrl, Alt, Shift and Win, `<` / `>` for the left or right one, `~` to let the key through as well, `*` to ignore extra modifiers, a trailing ` up` to fire on release, and `A & B` for a custom combination. A hotkey on a macropad key (F13 to F24 or the Fn key) stops startup with an error.

Hotkeys run through the same guard as macros: while one macro or hotkey is running, further ones are dropped. Their errors are reported in the tray like macro errors. The hook that catches them ignores everything the macropad sends itself. The hook is only installed when the config has hotkeys or hotstrings.

Hotstring options are `*` (no end character needed), `?` (fire inside words), `C` (case-sensitive), `C1` (match any case, keep the replacement as written), `B0` (keep the typed abbreviation), `O` (leave out the end character) and `X` (run `action` instead of typing a replacement; an `action` needs `X`). Without `C` or `C1` the replacement follows the case you typed: `BTW` gives `BY THE WAY`, `Btw` gives `By the way`. Clicking, switching windows, the arrow keys and any Ctrl, Alt or Win combination start the abbreviation over.

`ifWinActive` or `ifWinNotActive` take a WinTitle (for example `"ahk_exe Code.exe"`), like AutoHotkey's `#HotIfWinActive`. A window-specific variant wins over a global one with the same keys.

In PowerShell code, the same definitions can be built with `Hotkey` and `Hotstring` from `lib/Hotkeys.ps1`, which also accept a scriptblock as the action.

## AutoHotkey built-ins

[docs/ahk-builtins.md](docs/ahk-builtins.md) maps every AutoHotkey built-in to its PowerShell equivalent: a port in this folder, something PowerShell or .NET already does, or a reason it is not ported. Commands can use the ports directly:

| File | Ports |
| --- | --- |
| `lib/Send.ps1` | `Send-Ahk`, `Send-Text`, `Wait-Key`, `Test-KeyToggled`, `Set-LockKeyState` |
| `lib/Input.ps1` | `Send-Chord`, `Send-Key`, `Send-Click`, `Test-KeyPressed` |
| `lib/Pump.ps1` | `Wait-Pump` (use it instead of `Start-Sleep` in commands) |
| `lib/WinTitle.ps1` | `Find-Window`, `Test-WindowActive`, `Get-WindowInfo` |
| `lib/WindowOps.ps1` | window actions, waits, styles, controls and messages |
| `lib/Hotkeys.ps1` | `Hotkey`, `Hotstring` |
| `lib/Screen.ps1` | pixels, image search, the mouse and tooltips |
| `lib/Sound.ps1` | volume and mute |

Window functions take an AutoHotkey WinTitle such as `'ahk_exe chrome.exe'` or `'Untitled - Notepad ahk_class Notepad'`.

The configurator's Commands tab reads these functions' docs. A function with a help block directly above it, with no blank line between, is listed under "Functions to call" in the right panel, and hovering its name in the editor shows the block: what it does (`.SYNOPSIS`, `.DESCRIPTION`), each `.PARAMETER`, `.OUTPUTS` and every `.EXAMPLE`. A function with only `#` notes above it shows them on hover but is not listed. A command (a function whose only parameter is `Macro`) is never listed under "Functions to call", block or not: a command in another command file is listed under "Commands in other files" instead. The same blocks are what `Get-Help` reads. A helper of your own, in `../local/powershell/commands`, is documented the same way:

```powershell
<#
.SYNOPSIS
Types a greeting for a name.
.PARAMETER Name
Who the greeting is for.
.EXAMPLE
Send-Greeting 'Sam'
#>
function Send-Greeting {
    param([string]$Name)
    Send-Text "Hello, $Name"
}
```

A parameter's `.PARAMETER` line must give its name as the function declares it. The first line of a library file (a file directly in `lib`), when it is a `#` comment, is the file's heading in the list. A first line that is `#requires`, `#region` or `#endregion` is not a heading, and neither is a first line that is not a `#` comment. For those files the file's name is the heading.

## Test

> [!WARNING]
> **Photosensitivity warning.** These tests open, move and close windows in quick succession, which makes the screen flash and flicker, with or without the Integration tests. If you have photosensitive epilepsy, or flashing affects you, do not watch the screen while they run: look away, switch the monitor off, or let CI run them.

The tests are in the project's repository only: a folder the configurator sets up does not get `tests/`. From the root of a copy of the repository (the folder that holds `powershell`):

```
powershell -NoProfile -File powershell\tests\run.ps1
powershell -NoProfile -File powershell\tests\run.ps1 -ExcludeTag Integration
powershell -NoProfile -File powershell\tests\run.ps1 -Integration
```

The first runs every test but the end-to-end test, the second leaves out the Integration tests as well, and the third runs only the Integration tests. The Integration tests send real keys and clicks, open and close Character Map, and run AutoHotkey check scripts. They type only into their own test windows, and the Fn hook swallows their ScrollLock press. One of them (in `Send.Tests.ps1`) switches NumLock, which is the whole keyboard's, for about a third of a second, and puts it back, also when it fails. Exclude them when you do not want keys sent or other programs started. The unit tests still flash a few of their own windows while they run: a tooltip, and the small test windows that the window tests move, resize, minimize and close. The overlay and the delayed key and click forms are built but never shown.

CI runs them on every branch: `run.ps1 -Ci` on the Windows agent, which leaves the Integration tests out (`-Ci` alone does) and measures the code coverage of `lib`, `commands` and `config.ps1`, then `run.ps1 -Ci -Integration` on the Windows agent with a real desktop.

The end-to-end test is left out of all three, and runs alone:

```
powershell -NoProfile -File powershell\tests\run.ps1 -EndToEnd
```

It starts the real macropad, this version and the AutoHotkey one in turn, presses the macro keys and checks what every command did (see [the end-to-end test](https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Testing#the-end-to-end-test) in the wiki). It flashes more than the unit tests, at most three changes of the screen a second; the list of what it opens, moves and shows is on the same page. It stops any macropad that runs and starts it again at the end, as it was started; the macropads it tests start from a copy that leaves out your own commands in `local/`. It needs AutoHotkey v2 and Python, and skips itself without AutoHotkey (under `-Ci` it fails instead). CI runs it on every branch, on the Windows agent with a real desktop; a case whose need that desktop does not meet (a second monitor, for example) does not run there, and the run's last lines name each case that did not run, with the reason.

`tests/tools/spike-hotkeys.ps1`, `tests/tools/spike-inputhook.ps1` and `tests/tools/preview-overlay.ps1` are manual checks for the hotkeys and the overlay. They are in the project's repository only: a folder the configurator sets up does not get `tests/`.

## Start with Windows

A shortcut in your Startup folder (`shell:startup`, which is `%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup`) starts the macropad when you sign in. The AutoHotkey and PowerShell versions cannot run at the same time, so point it at only one of them.

These commands make the shortcut `LayeredMacropad.lnk` there for the PowerShell version, or point it at the PowerShell version when it is already there. Replace `<folder>` with the folder that holds `ahk` and `powershell`: your copy of the repository, or the folder the configurator set up.

```powershell
$lnk = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup\LayeredMacropad.lnk"
$s = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
$s.TargetPath = 'C:\Windows\System32\wscript.exe'
$s.Arguments = '"<folder>\powershell\launch.vbs"'
$s.WorkingDirectory = '<folder>\powershell'
$s.Save()
```

For the AutoHotkey version, run the same commands with `TargetPath` set to `<folder>\ahk\main.ahk`, `Arguments` to `''` and `WorkingDirectory` to `<folder>\ahk`.

## How the Fn key is detected

The Fn key (ScrollLock) is handled by a low-level keyboard hook (`WH_KEYBOARD_LL`), not by `RegisterHotKey`.

`RegisterHotKey` was tried first (see the history of `tests/tools/spike-hotkeys.ps1` in the project's repository). It fired once per press with `MOD_NOREPEAT`, and polling `GetAsyncKeyState` caught the release. But Windows still toggled the Scroll Lock state on every Fn press, because a registered hotkey does not stop the key from reaching the keyboard state. The AutoHotkey version never toggled it, because its hook swallows the key.

The hook in `lib/Native.ps1` (`Macropad.KeyHook`) swallows ScrollLock and posts its down and up transitions to the hotkey window, which raises `FnDown` and `FnUp`. The hook runs on its own thread with its own message loop. A macro that keeps the PowerShell thread busy for seconds therefore cannot stall keyboard input for the rest of the system, and Windows never removes the hook for timing out.

The twelve macro keys (F13 to F24) still use `RegisterHotKey` with `MOD_NOREPEAT`.

## Differences from the AutoHotkey version

- `ifWinActive` and `ifWinNotActive`, on hotkeys and on hotstrings, are decided at another moment. The AutoHotkey version looks at the active window when the key comes. This version notes which conditions hold each time the active window, or the active window's title, changes, a moment after Windows reports the change, and matches the key against that note. A hand cannot switch windows and press a hotkey inside that moment. A program that brings a window forward and sends a hotkey at once can, and while one of your commands is running the note can come later still: the key is then taken or let through as it would have been in the window that was active before. (The hotkey's own command does not run while another one runs anyway: see "Hotkeys and hotstrings" above.)
- The built-in commands send keys as chords (`'LWin+Left'`, with `Send-Chord`) instead of AutoHotkey `Send` syntax. Your own commands can use `Send` syntax too, with `Send-Ahk`.
- The helpers for your own commands (`commands/helper.ps1`) are not quite the same set. The first parameter of `ActivateOrOpen`, `Open` and `EnsureActiveOrOpen` is the program's exe name (`'notepad.exe'`), where the AutoHotkey version takes a WinTitle (`"ahk_exe notepad.exe"`). Only this version has `ActivateOrOpenWindow` (a window found by its WinTitle, such as a shell in Windows Terminal), `Show-MessageBox` (AutoHotkey's `MsgBox`), `Get-ExplorerWindows` and `Open-ExplorerWindow`.
