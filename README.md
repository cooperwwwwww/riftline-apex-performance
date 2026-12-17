# Riftline

Riftline is a Windows app for getting more FPS and less input lag in **Apex Legends**. It also handles Overwatch 2 and several Unreal Engine games.

Every change can be undone. Riftline backs up your settings files before it writes to them. It doesn't inject code, modify game files or touch Easy Anti-Cheat. Apex still starts through Steam as usual.

## Two versions

| | **Riftline Apex** | **Riftline** |
|---|---|---|
| Games | Apex Legends only | Apex Legends, Overwatch 2, THE FINALS, ARC Raiders, Fortnite, Marvel Rivals and more |
| Start-up | Faster. It doesn't look for other games. | Finds the games you have installed |
| Open it with | `Riftline-Apex.vbs` or the **Riftline Apex** desktop shortcut | `Riftline.exe` or the **Riftline** desktop shortcut |

Both versions are in the same folder and share the same settings, backups and profiles.

**To make Apex-only the default**, so `Riftline.exe` and a taskbar pin open Riftline Apex: create a file named `edition.txt` containing `apex` in `%LOCALAPPDATA%\ApexPerformanceHelper`. With that file in place, `Riftline-All.vbs` still opens every game.

## Get it

1. Download the ZIP from the [latest release](https://github.com/cooperwwwwww/riftline-apex-performance/releases/latest).
2. Extract the whole ZIP to a normal folder, such as your Desktop. Don't run it from inside the ZIP.
3. Double-click **`CREATE-DESKTOP-SHORTCUT.cmd`**. It puts both shortcuts on your desktop: **Riftline** and **Riftline Apex**.
4. Close Apex, open Riftline, pick a preset, check it under **Review**, then press **Apply changes**.

You need Windows 10 or 11 and the Microsoft Edge WebView2 Runtime. Windows 11 already includes WebView2.

## What it does

- **Presets and profiles.** One click gets you Competitive, Balanced, Best picture, 1080p, 720p or low-end setups. You can also save your own named profiles and share them as setup codes.
- **Display.**
  - Any resolution, with 90+ presets across 14 aspect ratios plus a custom ratio builder.
  - Stretched or black bars, fixed for the latest Apex season.
  - Adaptive 3D resolution.
- **Field of view.** You can set any FOV from 1 to 179, including decimals such as 104.5, not just the 70–110 the game's menu allows.
- **Visuals and Advanced.** Every graphics setting, with pictures captured in Apex, plus engine-level shadow, distance and particle controls.
- **Launch.**
  - Builds your Steam launch options from a checked list of commands: FPS cap, lobby FPS, raw input, crosshair colour and more.
  - Launches Apex through Steam with them.
- **All settings.** Every setting on one page, showing what it does, how much FPS it costs, its current value and what competitive players pick.
- **Search.** Press `Ctrl+K` to search. It understands everyday words ("crosshair", "blurry", "input lag") and small typos.
- **PC Check.** It checks the Windows settings that most often cost FPS:
  - refresh rate, graphics driver age and power plan
  - Game Mode, background recording and mouse acceleration
  - windowed-game optimizations and which graphics card Apex uses
  - in-game overlays such as Steam, NVIDIA, RivaTuner, Overwolf and Medal
  - free disk space, SSD or hard drive, and memory
  
  The safe ones have a **Fix it** button, and **Undo PC fixes** puts every value back exactly as it was.
- **Safety.**
  - Every apply makes a backup first, and **Undo** appears right after you apply.
  - You can restore the newest backup or your original pre-Riftline settings at any time.

## Safety notes

- Close the game before applying. Riftline refuses to write while the game is running.
- Riftline only writes to Apex's own config files (`videoconfig.txt`, `settings.cfg`, `profile.cfg`) and the launch options you build.
- PC Check fixes change only your own Windows user settings and the power plan, with no admin rights. They're saved first so they can be undone.

See [README.txt](README.txt) for the full guide and the change history.
