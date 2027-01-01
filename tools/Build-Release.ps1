# Builds the GitHub downloads from the committed files:
#   Riftline-Apex-build-N.zip  Apex Legends only (Steam or EA app), without any other game's code
#   Riftline-build-N.zip       every supported game
# Usage: powershell -ExecutionPolicy Bypass -File tools\Build-Release.ps1 -OutDir <folder>
param([Parameter(Mandatory)][string]$OutDir)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$utf8 = [System.Text.UTF8Encoding]::new($false)
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

if ((& git -C $repo status --porcelain) -join '') { throw 'Commit your changes first: the downloads are built from the last commit.' }
if ([System.IO.File]::ReadAllText((Join-Path $repo 'Apex-Performance.ps1')) -notmatch '(?m)^        version = (\d+)') { throw 'The build number was not found.' }
$build = $Matches[1]
$OutDir = [System.IO.Path]::GetFullPath($OutDir)
[void][System.IO.Directory]::CreateDirectory($OutDir)

$fullZip = Join-Path $OutDir "Riftline-build-$build.zip"
& git -C $repo archive --format=zip --prefix=Riftline/ -o $fullZip HEAD -- . ':(exclude)qa' ':(exclude)tools' ':(exclude)design-qa.md' ':(exclude).gitignore'
if ($LASTEXITCODE -ne 0) { throw 'git archive failed.' }

$work = Join-Path $OutDir "apex-$([guid]::NewGuid().ToString('N'))"
[System.IO.Compression.ZipFile]::ExtractToDirectory($fullZip, $work)
Rename-Item -LiteralPath (Join-Path $work 'Riftline') -NewName 'Riftline Apex'
$app = Join-Path $work 'Riftline Apex'
foreach ($name in 'games\Overwatch.ps1', 'games\Unreal.ps1', 'web\overwatch.js', 'web\games.js', 'Riftline-All.vbs', 'Riftline-Apex.vbs', '00-READ-ME-FIRST.txt', 'README.md',
    'Apply-1080P.cmd', 'Apply-AUTO.cmd', 'Apply-BALANCED.cmd', 'Apply-COMPETITIVE.cmd', 'Apply-LOW-END-720P.cmd', 'Apply-POTATO-360P.cmd', 'Apply-TURBO-KEEP-RESOLUTION.cmd', 'Apply-ULTRA-LOW.cmd') {
    Remove-Item -LiteralPath (Join-Path $app $name) -Force
}

# The page without the other games.
$indexPath = Join-Path $app 'web\index.html'
$html = [System.IO.File]::ReadAllText($indexPath)
function Remove-Part($Text, $Pattern, $What) {
    if ($Text -notmatch $Pattern) { throw "The Apex page could not be built: $What was not found." }
    return [regex]::Replace($Text, $Pattern, '')
}
foreach ($page in 'overwatch', 'unreal', 'games') {
    # These pages hold nested sections, so they end where the next page starts.
    $html = Remove-Part $html "(?s) *<section class=`"page`" data-page-panel=`"$page`".*?(?=\r?\n *<section class=`"page`" data-page-panel=)" "the $page page"
}
$html = Remove-Part $html '(?m)^ *<button class="(?:button|nav-item)[^>]*data-game="(?:overwatch|unreal)".*</button>\r?\n' 'the buttons of other games'
$html = Remove-Part $html '(?m)^ *<button class="nav-item" data-page="games".*</button>\r?\n' 'the Games button'
$html = Remove-Part $html '(?m)^ *<div class="game-switch".*</div>\r?\n' 'the game switcher'
$html = Remove-Part $html '(?m)^ *<script src="(?:overwatch|games)\.js"></script>\r?\n' 'the scripts of other games'
$html = $html.Replace('<body>', '<body class="edition-apex" data-family="apex" data-active-game="apex">').Replace('APEX PERFORMANCE SUITE', 'APEX EDITION')
if ($html -match '(?i)overwatch|unreal|data-switch-game') { throw 'The Apex page still mentions another game.' }
if (([regex]::Matches($html, '<section\b')).Count -ne ([regex]::Matches($html, '</section>')).Count) { throw 'The Apex page has unbalanced sections.' }
[System.IO.File]::WriteAllText($indexPath, $html, $utf8)

$shortcut = @'
@echo off
setlocal
if not exist "%~dp0Riftline.exe" (
  echo Riftline.exe is missing. Extract the entire folder first.
  pause
  exit /b 1
)
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -Command "$w=New-Object -ComObject WScript.Shell; $s=$w.CreateShortcut([Environment]::GetFolderPath('Desktop')+'\Riftline Apex.lnk'); $s.TargetPath='%~dp0Riftline.exe'; $s.WorkingDirectory='%~dp0'; $s.IconLocation='%~dp0Riftline.exe,0'; $s.Description='Riftline Apex - Apex Legends only'; $s.Save()"
if errorlevel 1 (
  echo The desktop shortcut could not be created.
  pause
  exit /b 1
)
echo Riftline Apex desktop shortcut created.
timeout /t 2 /nobreak >nul
'@
[System.IO.File]::WriteAllText((Join-Path $app 'CREATE-DESKTOP-SHORTCUT.cmd'), ($shortcut -replace "`r?`n", "`r`n") + "`r`n", [System.Text.Encoding]::ASCII)

$readme = @"
RIFTLINE APEX - BUILD $build
=========================

FPS and settings app for Apex Legends on PC. Works with the Steam version and
the EA app version. Every change is backed up first and can be undone. It does
not inject code, change game files or touch the anti-cheat.

START
-----
1. Extract this whole folder. Do not run it from inside the ZIP.
2. Double-click CREATE-DESKTOP-SHORTCUT.cmd, or just Riftline.exe.
3. Just installed Apex? Open the game once, get to the lobby, then close it.
   Apex only creates its settings files then.
4. Choose your settings and press Apply changes. Apex has to be closed.
5. Press Launch Apex.

STEAM OR EA APP
---------------
Launch page > Launch with:
  Automatic  uses the one Apex is installed with (Steam first if you have both)
  Steam      always starts it through Steam
  EA app     always starts it through the EA app
Your launch commands are sent along either way. Riftline never downloads the
game.

APEX NOT FOUND?
---------------
Click the status at the bottom left. It shows where Riftline looked, and Copy
report puts that in a message you can send. Your Windows user name is left out.

NEEDS
-----
Windows 10 or 11 with the Microsoft Edge WebView2 Runtime (Windows 11 has it).
Riftline is not code-signed, so Windows may show a SmartScreen warning once.

Source and updates:
https://github.com/cooperwwwwww/riftline-apex-performance
"@
[System.IO.File]::WriteAllText((Join-Path $app 'README.txt'), ($readme -replace "`r?`n", "`r`n") + "`r`n", $utf8)

$apexZip = Join-Path $OutDir "Riftline-Apex-build-$build.zip"
if (Test-Path -LiteralPath $apexZip) { Remove-Item -LiteralPath $apexZip -Force }
# Written entry by entry: CreateFromDirectory stores backslashes here, which some unzip tools mishandle.
$zip = [System.IO.Compression.ZipFile]::Open($apexZip, 'Create')
try {
    foreach ($file in Get-ChildItem -LiteralPath $work -Recurse -File) {
        $entry = $file.FullName.Substring($work.Length + 1).Replace('\', '/')
        [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $file.FullName, $entry, 'Optimal')
    }
} finally { $zip.Dispose() }
Remove-Item -LiteralPath $work -Recurse -Force
Get-Item -LiteralPath $apexZip, $fullZip | ForEach-Object { "$($_.Name)  $([math]::Round($_.Length / 1MB, 1)) MB" }
