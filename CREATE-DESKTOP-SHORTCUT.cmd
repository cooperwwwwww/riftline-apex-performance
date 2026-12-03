@echo off
setlocal
if not exist "%~dp0Riftline.exe" (
  echo Riftline.exe is missing. Extract the entire folder first.
  pause
  exit /b 1
)
rem Two shortcuts: Riftline (every game) and Riftline Apex (Apex Legends only).
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -Command "$w=New-Object -ComObject WScript.Shell; $d=[Environment]::GetFolderPath('Desktop'); $s=$w.CreateShortcut($d+'\Riftline.lnk'); $s.TargetPath='%~dp0Riftline.exe'; $s.WorkingDirectory='%~dp0'; $s.IconLocation='%~dp0Riftline.exe,0'; $s.Description='Riftline - Apex Performance Suite'; $s.Save(); $a=$w.CreateShortcut($d+'\Riftline Apex.lnk'); $a.TargetPath=$env:WINDIR+'\System32\wscript.exe'; $a.Arguments='\"%~dp0Riftline-Apex.vbs\"'; $a.WorkingDirectory='%~dp0'; $a.IconLocation='%~dp0Riftline.exe,0'; $a.Description='Riftline Apex - Apex Legends only'; $a.Save()"
if errorlevel 1 (
  echo The desktop shortcuts could not be created.
  pause
  exit /b 1
)
echo Riftline and Riftline Apex desktop shortcuts created.
timeout /t 2 /nobreak >nul
