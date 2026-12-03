# Riftline build 40: one-click Windows fixes for the PC Check page.
# Every fix changes only the current user's settings or the active power plan: no admin rights,
# no system files. Before the first change to a value, its original is saved to pc-fixes.json,
# so Undo-RiftlinePcFixes can put every value back exactly as it was.
# Self-test: RIFTLINE_PC_HKCU points the HKCU keys somewhere harmless and skips powercfg and
# the live mouse update.

function Get-PcFixRoot { if ($env:RIFTLINE_PC_HKCU) { return $env:RIFTLINE_PC_HKCU.TrimEnd('\') } return 'HKCU:' }
function Get-PcFixStorePath {
    # The self-test keeps its record apart, so it can never touch the real list of originals.
    if ($env:RIFTLINE_PC_HKCU) { return (Join-Path $env:TEMP 'riftline-pc-fixes-selftest.json') }
    return (Join-Path (Join-Path $env:LOCALAPPDATA 'ApexPerformanceHelper') 'pc-fixes.json')
}

$script:PcPowerPlans = @{
    saver    = 'a1841308-3541-4fab-bc81-f71556f20b4a'
    balanced = '381b4222-f694-41f0-9685-ff5bb260df2e'
    high     = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
    ultimate = 'e9a42b02-d5df-448d-aa00-03f14749eb61'
}

function Read-PcFixStore {
    $path = Get-PcFixStorePath
    $store = @{}
    if (Test-Path -LiteralPath $path) {
        try {
            $json = [System.IO.File]::ReadAllText($path) | ConvertFrom-Json
            foreach ($property in $json.PSObject.Properties) { $store[$property.Name] = $property.Value }
        } catch { }
    }
    return $store
}

function Save-PcFixStore {
    param([hashtable]$Store)
    $path = Get-PcFixStorePath
    [void][System.IO.Directory]::CreateDirectory((Split-Path -Parent $path))
    [System.IO.File]::WriteAllText($path, ([pscustomobject]$Store | ConvertTo-Json -Depth 5), [System.Text.UTF8Encoding]::new($false))
}

function Get-PcRegistryValue {
    param([string]$SubKey, [string]$Name)
    try { return (Get-ItemProperty -LiteralPath "$(Get-PcFixRoot)\$SubKey" -Name $Name -ErrorAction Stop).$Name } catch { return $null }
}

# Remembers the original value of a registry entry the first time Riftline changes it.
function Save-PcOriginal {
    param([hashtable]$Store, [string]$SubKey, [string]$Name, [string]$Kind)
    $key = "reg|$SubKey|$Name"
    if ($Store.ContainsKey($key)) { return }
    $value = Get-PcRegistryValue -SubKey $SubKey -Name $Name
    $Store[$key] = [pscustomobject]@{ subKey = $SubKey; name = $Name; kind = $Kind; existed = ($null -ne $value); value = $(if ($null -ne $value) { [string]$value } else { '' }) }
}

function Set-PcRegistryValue {
    param([hashtable]$Store, [string]$SubKey, [string]$Name, [string]$Value, [ValidateSet('DWord', 'String')][string]$Kind)
    Save-PcOriginal -Store $Store -SubKey $SubKey -Name $Name -Kind $Kind
    $path = "$(Get-PcFixRoot)\$SubKey"
    if (-not (Test-Path -LiteralPath $path)) { [void](New-Item -Path $path -Force) }
    if ($Kind -eq 'DWord') { [void](New-ItemProperty -LiteralPath $path -Name $Name -Value ([int]$Value) -PropertyType DWord -Force) }
    else { [void](New-ItemProperty -LiteralPath $path -Name $Name -Value $Value -PropertyType String -Force) }
}

function Get-PcPowerScheme {
    try {
        $active = (& powercfg.exe /getactivescheme) -join ' '
        $guid = if ($active -match '([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})') { $Matches[1].ToLowerInvariant() } else { '' }
        $name = if ($active -match '\(([^)]+)\)') { $Matches[1] } else { 'Unknown' }
        $list = (& powercfg.exe /list) -join "`n"
        return [pscustomobject]@{ guid = $guid; name = $name; hasHigh = ($list -match $script:PcPowerPlans.high); hasUltimate = ($list -match $script:PcPowerPlans.ultimate) }
    } catch { return $null }
}

function Set-PcMouseAcceleration {
    param([bool]$Enabled, [string]$Speed = '0', [string]$Threshold1 = '0', [string]$Threshold2 = '0')
    if ($env:RIFTLINE_PC_HKCU) {
        foreach ($pair in @(@('MouseSpeed', $Speed), @('MouseThreshold1', $Threshold1), @('MouseThreshold2', $Threshold2))) {
            $path = "$(Get-PcFixRoot)\Control Panel\Mouse"
            if (-not (Test-Path -LiteralPath $path)) { [void](New-Item -Path $path -Force) }
            [void](New-ItemProperty -LiteralPath $path -Name $pair[0] -Value $pair[1] -PropertyType String -Force)
        }
        return
    }
    # SystemParametersInfo changes it right away and also saves it to the registry.
    if (-not ('Riftline.Mouse' -as [type])) {
        Add-Type -Namespace Riftline -Name Mouse -MemberDefinition '[DllImport("user32.dll", SetLastError = true)] public static extern bool SystemParametersInfo(uint action, uint param, int[] values, uint flags);'
    }
    $values = [int[]]@([int]$Threshold1, [int]$Threshold2, [int]$Speed)
    if (-not [Riftline.Mouse]::SystemParametersInfo(0x0004, 0, $values, 0x03)) { throw 'Windows did not accept the mouse change.' }
}

function Get-ApexExePath {
    $install = Get-ApexInstallFolder
    if (-not $install) { return $null }
    return (Join-Path $install 'r5apex_dx12.exe')
}

# Settings the PC Check can fix with one click, with a test for whether each is already fixed.
function Get-PcFixState {
    $state = @{}
    $gameMode = Get-PcRegistryValue -SubKey 'Software\Microsoft\GameBar' -Name 'AutoGameModeEnabled'
    $state.gamemode = ($null -eq $gameMode -or [int]$gameMode -ne 0)
    $capture = Get-PcRegistryValue -SubKey 'Software\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'HistoricalCaptureEnabled'
    $state.capture = -not ($null -ne $capture -and [int]$capture -eq 1)
    $speed = Get-PcRegistryValue -SubKey 'Control Panel\Mouse' -Name 'MouseSpeed'
    $state.mouse = ($null -eq $speed -or [string]$speed -eq '0')
    $global = [string](Get-PcRegistryValue -SubKey 'Software\Microsoft\DirectX\UserGpuPreferences' -Name 'DirectXUserGlobalSettings')
    $state.windowed = ($global -match 'SwapEffectUpgradeEnable=1')
    $exe = Get-ApexExePath
    $state.gpupref = $true
    if ($exe) { $state.gpupref = ([string](Get-PcRegistryValue -SubKey 'Software\Microsoft\DirectX\UserGpuPreferences' -Name $exe) -match 'GpuPreference=2') }
    return $state
}

function Set-RiftlinePcFix {
    param([Parameter(Mandatory)][string]$Id)
    $store = Read-PcFixStore
    switch ($Id) {
        'gamemode' {
            Set-PcRegistryValue -Store $store -SubKey 'Software\Microsoft\GameBar' -Name 'AutoGameModeEnabled' -Value '1' -Kind DWord
            $message = 'Game Mode is on.'
        }
        'capture' {
            Set-PcRegistryValue -Store $store -SubKey 'Software\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'HistoricalCaptureEnabled' -Value '0' -Kind DWord
            $message = 'Background recording is off. Game Bar can still record when you ask it to.'
        }
        'mouse' {
            foreach ($name in 'MouseSpeed', 'MouseThreshold1', 'MouseThreshold2') { Save-PcOriginal -Store $store -SubKey 'Control Panel\Mouse' -Name $name -Kind 'Mouse' }
            Save-PcFixStore -Store $store
            Set-PcMouseAcceleration -Enabled $false
            $message = 'Mouse acceleration is off.'
        }
        'windowed' {
            $sub = 'Software\Microsoft\DirectX\UserGpuPreferences'
            $current = [string](Get-PcRegistryValue -SubKey $sub -Name 'DirectXUserGlobalSettings')
            $parts = @($current -split ';' | Where-Object { $_ -and $_ -notmatch '^SwapEffectUpgradeEnable=' })
            $value = (($parts + 'SwapEffectUpgradeEnable=1') -join ';') + ';'
            Set-PcRegistryValue -Store $store -SubKey $sub -Name 'DirectXUserGlobalSettings' -Value $value -Kind String
            $message = 'Optimizations for windowed games are on. Restart Apex to use them.'
        }
        'gpupref' {
            $exe = Get-ApexExePath
            if (-not $exe) { throw 'Apex was not found, so its graphics card choice cannot be set.' }
            Set-PcRegistryValue -Store $store -SubKey 'Software\Microsoft\DirectX\UserGpuPreferences' -Name $exe -Value 'GpuPreference=2;' -Kind String
            $message = 'Apex will always use your fastest graphics card.'
        }
        'power' {
            if ($env:RIFTLINE_PC_HKCU) { throw 'Power plans are not changed during the self-test.' }
            $scheme = Get-PcPowerScheme
            if (-not $scheme) { throw 'Windows did not report its power plans.' }
            $target = if ($scheme.hasHigh) { $script:PcPowerPlans.high } else { $script:PcPowerPlans.balanced }
            if (-not $store.ContainsKey('power')) { $store['power'] = [pscustomobject]@{ guid = $scheme.guid; name = $scheme.name } }
            & powercfg.exe /setactive $target | Out-Null
            if ($LASTEXITCODE -ne 0) { throw 'Windows did not switch the power plan.' }
            $message = $(if ($scheme.hasHigh) { 'Power plan set to High performance.' } else { 'Power plan set to Balanced.' })
        }
        default { throw 'That PC fix is not available.' }
    }
    Save-PcFixStore -Store $store
    return $message
}

function Undo-RiftlinePcFixes {
    $store = Read-PcFixStore
    if ($store.Count -eq 0) { return 'There were no PC fixes to undo.' }
    $mouse = @{}
    foreach ($key in @($store.Keys)) {
        $entry = $store[$key]
        if ($key -eq 'power') {
            if (-not $env:RIFTLINE_PC_HKCU -and $entry.guid) { & powercfg.exe /setactive $entry.guid | Out-Null }
            continue
        }
        if ($entry.kind -eq 'Mouse') { $mouse[$entry.name] = $(if ($entry.existed) { [string]$entry.value } else { '0' }); continue }
        $path = "$(Get-PcFixRoot)\$($entry.subKey)"
        if ($entry.existed) {
            if (-not (Test-Path -LiteralPath $path)) { [void](New-Item -Path $path -Force) }
            if ($entry.kind -eq 'DWord') { [void](New-ItemProperty -LiteralPath $path -Name $entry.name -Value ([int]$entry.value) -PropertyType DWord -Force) }
            else { [void](New-ItemProperty -LiteralPath $path -Name $entry.name -Value ([string]$entry.value) -PropertyType String -Force) }
        } elseif (Test-Path -LiteralPath $path) {
            Remove-ItemProperty -LiteralPath $path -Name $entry.name -ErrorAction SilentlyContinue
        }
    }
    if ($mouse.Count) { Set-PcMouseAcceleration -Enabled ($mouse.MouseSpeed -ne '0') -Speed $mouse.MouseSpeed -Threshold1 $mouse.MouseThreshold1 -Threshold2 $mouse.MouseThreshold2 }
    Remove-Item -LiteralPath (Get-PcFixStorePath) -Force -ErrorAction SilentlyContinue
    return 'Every Windows setting Riftline changed is back to how it was.'
}

function Invoke-PcFixSelfTest {
    $root = 'HKCU:\Software\RiftlineSelfTest'
    $savedRoot = $env:RIFTLINE_PC_HKCU
    $env:RIFTLINE_PC_HKCU = $root
    try {
        Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath (Get-PcFixStorePath) -Force -ErrorAction SilentlyContinue
        [void](New-Item -Path "$root\Software\Microsoft\GameBar" -Force)
        [void](New-ItemProperty -LiteralPath "$root\Software\Microsoft\GameBar" -Name 'AutoGameModeEnabled' -Value 0 -PropertyType DWord -Force)
        [void](New-Item -Path "$root\Software\Microsoft\DirectX\UserGpuPreferences" -Force)
        [void](New-ItemProperty -LiteralPath "$root\Software\Microsoft\DirectX\UserGpuPreferences" -Name 'DirectXUserGlobalSettings' -Value 'VRROptimizeEnable=0;' -PropertyType String -Force)
        [void](New-Item -Path "$root\Control Panel\Mouse" -Force)
        [void](New-ItemProperty -LiteralPath "$root\Control Panel\Mouse" -Name 'MouseSpeed' -Value '1' -PropertyType String -Force)
        [void](New-ItemProperty -LiteralPath "$root\Control Panel\Mouse" -Name 'MouseThreshold1' -Value '6' -PropertyType String -Force)
        [void](New-ItemProperty -LiteralPath "$root\Control Panel\Mouse" -Name 'MouseThreshold2' -Value '10' -PropertyType String -Force)

        $before = Get-PcFixState
        if ($before.gamemode -or $before.windowed -or $before.mouse) { throw 'Self-test failed: PC fix state did not see the problems.' }
        foreach ($id in 'gamemode', 'capture', 'mouse', 'windowed') { [void](Set-RiftlinePcFix -Id $id) }
        [void](Set-RiftlinePcFix -Id 'gamemode')   # fixing twice must keep the first original
        $after = Get-PcFixState
        if (-not ($after.gamemode -and $after.capture -and $after.mouse -and $after.windowed)) { throw 'Self-test failed: a PC fix did not apply.' }
        if ([string](Get-PcRegistryValue -SubKey 'Software\Microsoft\DirectX\UserGpuPreferences' -Name 'DirectXUserGlobalSettings') -ne 'VRROptimizeEnable=0;SwapEffectUpgradeEnable=1;') { throw 'Self-test failed: windowed optimization did not keep the other DirectX settings.' }
        $rejected = $false; try { [void](Set-RiftlinePcFix -Id 'format-c') } catch { $rejected = $true }
        if (-not $rejected) { throw 'Self-test failed: an unknown PC fix was accepted.' }

        [void](Undo-RiftlinePcFixes)
        if ([int](Get-PcRegistryValue -SubKey 'Software\Microsoft\GameBar' -Name 'AutoGameModeEnabled') -ne 0) { throw 'Self-test failed: Game Mode was not restored.' }
        if ($null -ne (Get-PcRegistryValue -SubKey 'Software\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'HistoricalCaptureEnabled')) { throw 'Self-test failed: a value Riftline added was not removed.' }
        if ([string](Get-PcRegistryValue -SubKey 'Software\Microsoft\DirectX\UserGpuPreferences' -Name 'DirectXUserGlobalSettings') -ne 'VRROptimizeEnable=0;') { throw 'Self-test failed: DirectX settings were not restored.' }
        if ([string](Get-PcRegistryValue -SubKey 'Control Panel\Mouse' -Name 'MouseThreshold1') -ne '6') { throw 'Self-test failed: mouse settings were not restored.' }
        if (Test-Path -LiteralPath (Get-PcFixStorePath)) { throw 'Self-test failed: the PC fix record was not cleared after undo.' }
    } finally {
        Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
        $env:RIFTLINE_PC_HKCU = $savedRoot
    }
}
