BeforeAll {
    . "$PSScriptRoot\..\lib\Native.ps1"; . "$PSScriptRoot\..\lib\Interop.ps1"; . "$PSScriptRoot\..\lib\Pump.ps1"; . "$PSScriptRoot\..\lib\Assets.ps1"; . "$PSScriptRoot\..\lib\Input.ps1"; . "$PSScriptRoot\..\lib\Model.ps1"; . "$PSScriptRoot\..\lib\Engine.ps1"
    function Act { param($m) $script:ran = $m.Name }
    function New-TestEngine {
        $script:calls = [System.Collections.ArrayList]::new(); $script:selected = 0; $script:ran = $null
        $keys = @((Key 'F13' 1 1), (Key 'F14' 1 2), (Key 'F15' 1 3))
        $layers = @((Layer 'A' (Icon 'chrome') @((Macro 'Act' 'M0'), '', (Macro { throw 'boom' } 'Bad'))), '', (Layer 'C' (Icon 'putty') @()))
        $layout = Layout (Key 'ScrollLock' 2 1 2 1) $keys $layers
        New-Engine $layout `
            -GetSelected { $script:selected } `
            -SelectLayer { param($i) [void]$script:calls.Add("select:$i"); if ($i -eq 2) { $script:selected = 2; $true } else { $false } } `
            -RunMacro { param($m) [void]$script:calls.Add("run:$($m.Name)"); Invoke-Macro $m } `
            -ShowOverlay { [void]$script:calls.Add('show') } -HideOverlay { [void]$script:calls.Add('hide') } `
            -OnError { param($m, $e) [void]$script:calls.Add("error:$($m.Name):$($e.Exception.Message)") }
    }
}
Describe 'Fn handling' {
    It 'enters mode 1 and shows the overlay, then hides on release' {
        $e = New-TestEngine
        Invoke-EngineFn $e; $e.Mode | Should -Be 1; $calls[-1] | Should -Be 'show'
        Invoke-EngineFnRelease $e; $e.Mode | Should -Be 0; $calls[-1] | Should -Be 'hide'
    }
}
Describe 'Invoke-EngineKey' {
    It 'selects layers in mode 1 and never runs macros' {
        $e = New-TestEngine; $e.Mode = 1
        Invoke-EngineKey $e 2; $calls | Should -Be @('select:2'); $e.Mode | Should -Be 1
    }
    It 'ignores blank layer in mode 1' {
        $e = New-TestEngine; $e.Mode = 1
        Invoke-EngineKey $e 1; $calls | Should -Be @('select:1'); $e.Mode | Should -Be 1; $selected | Should -Be 0
    }
    It 'runs the macro at the slot of the selected layer in mode 0' {
        $e = New-TestEngine; Invoke-EngineKey $e 0; $calls | Should -Be @('run:M0'); $ran | Should -Be 'M0'
    }
    It 'does nothing for a blank slot or a slot past the layer macros' {
        $e = New-TestEngine; Invoke-EngineKey $e 1; $script:selected = 2; Invoke-EngineKey $e 0; $calls.Count | Should -Be 0
    }
    It 'reports a throwing macro and keeps working' {
        $e = New-TestEngine
        Invoke-EngineKey $e 2; $calls[-1] | Should -Be 'error:Bad:boom'; $e.Mode | Should -Be 0
        Invoke-EngineKey $e 0; $calls[-1] | Should -Be 'run:M0'
    }
    It 'does nothing when the layout has no layers' {
        $e = New-TestEngine; $e.Layout = Layout (Key 'S') @((Key 'F13')) @('')
        Invoke-EngineKey $e 0; $calls.Count | Should -Be 0
    }
}
Describe 'Register-LayoutHotkeys' {
    BeforeAll {
        function New-FakeWindow([bool]$Result = $true, [bool]$HookResult = $true) {
            $w = [pscustomobject]@{
                Registered = [System.Collections.ArrayList]::new(); Hooked = $null; Context = $null
                Handler = $null; FnDownHandler = $null; FnUpHandler = $null; Result = $Result; HookResult = $HookResult
            }
            $w | Add-Member ScriptMethod Register { param($id, $mods, $vk) [void]$this.Registered.Add(@($id, $mods, $vk)); $this.Result }
            $w | Add-Member ScriptMethod HookFnKey { param($vk) $this.Hooked = $vk; $this.HookResult }
            $w | Add-Member ScriptMethod add_HotkeyPressed { param($h) $this.Handler = $h }
            $w | Add-Member ScriptMethod add_FnDown { param($h) $this.FnDownHandler = $h }
            $w | Add-Member ScriptMethod add_FnUp { param($h) $this.FnUpHandler = $h }
            $w
        }
    }
    It 'hooks Fn and registers keys by index with MOD_NOREPEAT' {
        $e = New-TestEngine; $w = New-FakeWindow
        Register-LayoutHotkeys $w $e.Layout $e
        $w.Hooked | Should -Be 0x91
        $w.Registered.Count | Should -Be 3
        $w.Registered[0] | Should -Be @(0, 0x4000, 0x7C); $w.Registered[2] | Should -Be @(2, 0x4000, 0x7E)
    }
    It 'routes Fn down/up and hotkey ids to the engine' {
        $e = New-TestEngine; $w = New-FakeWindow
        Register-LayoutHotkeys $w $e.Layout $e
        [object]::ReferenceEquals($w.Context.Engine, $e) | Should -BeTrue
        $w.FnDownHandler.Invoke($w, [System.EventArgs]::Empty); $e.Mode | Should -Be 1; $calls[-1] | Should -Be 'show'
        $w.Handler.Invoke($w, [pscustomobject]@{ Id = 2 }); $calls[-1] | Should -Be 'select:2'
        $w.FnUpHandler.Invoke($w, [System.EventArgs]::Empty); $e.Mode | Should -Be 0; $calls[-1] | Should -Be 'hide'
    }
    It 'throws naming the Fn key when the hook cannot be installed' {
        $e = New-TestEngine
        { Register-LayoutHotkeys (New-FakeWindow -HookResult $false) $e.Layout $e } | Should -Throw "Could not hook the Fn key 'ScrollLock'."
    }
    It 'throws naming the key when Register returns false' {
        $e = New-TestEngine
        { Register-LayoutHotkeys (New-FakeWindow $false) $e.Layout $e } | Should -Throw "Could not register hotkey 'F13'. Is the AutoHotkey macropad or another instance running?"
    }
}
Describe 'Invoke-EngineMacro guard' {
    It 'drops a macro key pressed while a macro is running' {
        $e = New-TestEngine; $script:eng = $e
        $e.Layout.Layers[0].Macros[1] = Macro { param($m) Invoke-EngineKey $script:eng 0 } 'Outer'
        Invoke-EngineKey $e 1
        $calls | Should -Be @('run:Outer'); $ran | Should -BeNullOrEmpty; $e.Busy | Should -BeFalse
    }
    It 'runs timer ticks but drops macros during a pumped wait' {
        $e = New-TestEngine
        $script:timer = New-Object System.Windows.Forms.Timer; $script:timer.Interval = 20; $script:timer.Tag = $e
        $script:timer.add_Tick({ param($sender, $a) $sender.Stop(); [void]$script:calls.Add('tick'); Invoke-EngineKey $sender.Tag 0 })
        $e.Layout.Layers[0].Macros[1] = Macro { param($m) $script:timer.Start(); Wait-Pump 200 } 'Waits'
        Invoke-EngineKey $e 1; $script:timer.Dispose()
        $calls | Should -Be @('run:Waits', 'tick')
    }
    It 'returns false when busy' { $e = New-TestEngine; $e.Busy = $true; Invoke-EngineMacro $e (Macro 'Act' 'M0') | Should -BeFalse; $calls.Count | Should -Be 0 }
    It 'clears Busy after a throwing macro' { $e = New-TestEngine; Invoke-EngineKey $e 2; $e.Busy | Should -BeFalse; $calls[-1] | Should -Be 'error:Bad:boom' }
    It 'does not report cancellation as an error' {
        $e = New-TestEngine
        $e.Layout.Layers[0].Macros[1] = Macro { throw [OperationCanceledException]::new('Macropad is exiting') } 'Cancelled'
        Invoke-EngineKey $e 1
        $calls | Should -Be @('run:Cancelled'); $e.Busy | Should -BeFalse
    }
}
Describe 'Invoke-Macro' {
    It 'runs the function of that name where PowerShell has an alias of the same name' {
        function global:sleep { param($Macro) $script:ranMine = $Macro.Name }
        try {
            $script:ranMine = $null
            Invoke-Macro ([pscustomobject]@{ Action = 'sleep'; Name = 'mine' })
            $script:ranMine | Should -Be 'mine' -Because 'the alias sleep is Start-Sleep, and the key must run the command'
        } finally { Remove-Item function:global:sleep }
    }
    It 'still runs an action that is a script block' {
        $script:ranBlock = $false
        Invoke-Macro ([pscustomobject]@{ Action = { param($Macro) $script:ranBlock = $true }; Name = 'block' })
        $script:ranBlock | Should -BeTrue
    }
    It 'runs a filter of that name, as a filter is a function too' {
        filter global:OmbTestFilter { param($Macro) $script:ranFilter = $Macro.Name }
        try {
            $script:ranFilter = $null
            Invoke-Macro ([pscustomobject]@{ Action = 'OmbTestFilter'; Name = 'filtered' })
            $script:ranFilter | Should -Be 'filtered'
        } finally { Remove-Item function:global:OmbTestFilter }
    }
    It 'does not run a cmdlet named with its module as if it were the command' {
        { Invoke-Macro ([pscustomobject]@{ Action = 'Microsoft.PowerShell.Management\Get-ChildItem'; Name = 'x' }) } |
            Should -Throw "*The command 'Microsoft.PowerShell.Management\Get-ChildItem' is not defined.*"
    }
    It 'says which command is not defined' {
        { Invoke-Macro ([pscustomobject]@{ Action = 'NoSuchCommandHere'; Name = 'x' }) } | Should -Throw "*The command 'NoSuchCommandHere' is not defined.*"
    }
    It 'takes <Written> as a name, not as a pattern that functions here match' -ForEach @(
        @{ Written = 'Get-*' }, @{ Written = '*' }, @{ Written = 'Do[1]' }
    ) {
        function Do1 { param($Macro) $script:ranPattern = $true }
        $script:ranPattern = $false
        { Invoke-Macro ([pscustomobject]@{ Action = $Written; Name = 'x' }) } | Should -Throw "*$([WildcardPattern]::Escape("The command '$Written' is not defined."))*"
        $script:ranPattern | Should -BeFalse
    }
    It 'runs a function that a module exports' {
        $module = New-Module -Name OmbTestActions -ScriptBlock { function OmbModuleAction { param($Macro) $global:OmbModuleRan = $Macro.Name } } | Import-Module -PassThru
        try {
            $global:OmbModuleRan = $null
            Invoke-Macro ([pscustomobject]@{ Action = 'OmbModuleAction'; Name = 'from a module' })
            $global:OmbModuleRan | Should -Be 'from a module'
        } finally { Remove-Module $module; Remove-Variable OmbModuleRan -Scope Global -ErrorAction SilentlyContinue }
    }
}
# The end-to-end test's command log (the wiki's Testing page, https://github.com/hotdog-Studio/Open-Macro-Builder/wiki/Testing): a macropad the test started writes a line
# when a command starts, and one when it has finished or failed, as the AutoHotkey version does.
Describe 'The command log of the end-to-end test' {
    BeforeAll {
        function Get-LogLines { @([System.IO.File]::ReadAllText($script:log) -split "`n" | Where-Object { $_ -ne '' }) }
    }
    BeforeEach {
        $script:envBefore = @{ OMB_E2E = $env:OMB_E2E; OMB_E2E_DIR = $env:OMB_E2E_DIR }
        $script:log = Join-Path $TestDrive 'commands.log'
        Remove-Item -LiteralPath $script:log -ErrorAction SilentlyContinue
        $script:held = $null
    }
    AfterEach {
        if ($script:held) { $script:held.Dispose() }
        $env:OMB_E2E = $script:envBefore.OMB_E2E; $env:OMB_E2E_DIR = $script:envBefore.OMB_E2E_DIR
    }

    It 'is the run folder''s commands.log when OMB_E2E and OMB_E2E_DIR are set' {
        $env:OMB_E2E = '1'; $env:OMB_E2E_DIR = $TestDrive
        (New-TestEngine).CommandLog | Should -Be $script:log
    }
    It 'is off (<Why>), and a macro then writes nothing' -ForEach @(
        @{ E2e = ''; Dir = 'set'; Why = 'OMB_E2E not set: a person''s macropad' }
        @{ E2e = '1'; Dir = ''; Why = 'OMB_E2E_DIR not set: no folder to write in' }
    ) {
        $env:OMB_E2E = $E2e; $env:OMB_E2E_DIR = $(if ($Dir) { $TestDrive } else { '' })
        $e = New-TestEngine
        $e.CommandLog | Should -BeNullOrEmpty
        Invoke-EngineKey $e 0; Invoke-EngineKey $e 2
        $calls | Should -Be @('run:M0', 'run:Bad', 'error:Bad:boom') -Because 'the macros run and report as without the log'
        Test-Path -LiteralPath $script:log | Should -BeFalse
    }
    It 'says start and done with the function the action names, not the macro''s name' {
        $e = New-TestEngine; $e.CommandLog = $script:log
        Invoke-EngineKey $e 0
        Get-LogLines | Should -Be @('start Act', 'done Act')
        $ran | Should -Be 'M0'
    }
    It 'names a scriptblock action by the macro''s name, and says failed with the message on one line, before the error is reported' {
        $e = New-TestEngine; $e.CommandLog = $script:log
        $e.OnError = { param($m, $err) [void]$script:calls.Add("error with the log: $((Get-LogLines) -join ' / ')") }
        $e.Layout.Layers[0].Macros[1] = Macro { throw "first line`r`n  second line" } 'Two Lines'
        Invoke-EngineKey $e 1
        Get-LogLines | Should -Be @('start Two Lines', 'failed Two Lines: first line second line')
        $calls[-1] | Should -Be 'error with the log: start Two Lines / failed Two Lines: first line second line'
        $e.Busy | Should -BeFalse
    }
    It 'says only start for a command that the macropad''s exit cancelled: it did not finish, and did not fail' {
        $e = New-TestEngine; $e.CommandLog = $script:log
        $e.Layout.Layers[0].Macros[1] = Macro { throw [OperationCanceledException]::new('Macropad is exiting') } 'Cancelled'
        Invoke-EngineKey $e 1
        Get-LogLines | Should -Be @('start Cancelled')
    }
    It 'writes nothing for a key dropped while a command runs, and the command''s own lines around it' {
        $e = New-TestEngine; $e.CommandLog = $script:log; $script:eng = $e
        $e.Layout.Layers[0].Macros[1] = Macro { param($m) Invoke-EngineKey $script:eng 0 } 'Outer'
        Invoke-EngineKey $e 1
        Get-LogLines | Should -Be @('start Outer', 'done Outer')
        $ran | Should -BeNullOrEmpty
    }
    It 'writes its line while the test has the log open to read it' {
        $e = New-TestEngine; $e.CommandLog = $script:log
        [System.IO.File]::WriteAllText($script:log, "start Earlier`n")
        # As the test's reader (Read-E2eLog) opens it.
        $script:held = [System.IO.FileStream]::new($script:log, 'Open', 'Read', 'ReadWrite')
        Invoke-EngineKey $e 0
        $script:held.Dispose(); $script:held = $null
        Get-LogLines | Should -Be @('start Earlier', 'start Act', 'done Act')
    }
    It 'writes UTF-8 without a byte order mark, each line ended by a bare line feed, as the AutoHotkey version' {
        $e = New-TestEngine; $e.CommandLog = $script:log
        $name = "Caf$([char]0xE9)"  # written as a code, since Windows PowerShell reads a script without a BOM in the ANSI code page
        $e.Layout.Layers[0].Macros[1] = Macro { } $name
        Invoke-EngineKey $e 1
        # GetString keeps a byte order mark as U+FEFF, so the exact text also says that there is none.
        [System.Text.Encoding]::UTF8.GetString([System.IO.File]::ReadAllBytes($script:log)) | Should -BeExactly "start $name`ndone $name`n"
    }
    It 'runs the macro and reports nothing when the log cannot be written' {
        $e = New-TestEngine; $e.CommandLog = Join-Path $TestDrive 'no such folder\commands.log'
        Invoke-EngineKey $e 0
        $calls | Should -Be @('run:M0'); $ran | Should -Be 'M0'; $e.Busy | Should -BeFalse
    }
}
