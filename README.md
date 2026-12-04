# Codex Window Fit

Keep your preferred Windows display scale and bring the bottom of an oversized Codex window back above the taskbar. Codex Window Fit is a free, independent Windows tray utility. It also recognizes the packaged ChatGPT Classic main window.

## Start here

1. Double-click **CodexWindowFit.exe**. It starts enabled. You can open it before or after Codex. [Open the executable](dist/CodexWindowFit.exe)
2. Use Codex as usual. When the window is too tall for its screen, the utility fits it inside that screen's work area.
3. Look for the blue icon with white arrows near the clock. If it is hidden, open **Show hidden icons**. Click or right-click the icon to open the menu. You can also focus the notification area with **Windows+B** and use the arrow keys and Enter.

| Menu item | What it does |
| --- | --- |
| **Pause** | Leaves the window at its current size and suspends automatic fitting. |
| **Enable** | Resumes monitoring and checks open windows. |
| **Fix now** | Checks supported windows once. Works while paused. |
| **Exit** | Closes the utility. Double-click the executable to start it again. |

The executable runs under your normal Windows account and uses the built-in .NET Framework. There is no installer, administrator prompt or automatic startup entry. To remove it, choose **Exit** and delete the executable. The local build is unsigned.

## What to expect

A healthy maximized window and a normal window that fits vertically keep their size. An oversized window becomes a normal window filling its monitor's work area. You can still move it or make it smaller. A native maximize-to-normal transition can briefly show the old restored size. If the client makes the window too tall again, the utility normally notices within about 1.2 seconds.

After three attempts on a window that keeps reverting, automatic fitting stops. Open the tray menu and choose **Enable** to retry. **Fix now** requests one fit while paused. Windows can suppress tray notifications, so the icon tooltip also shows when automatic fitting has stopped.

The utility checks window geometry and the identity of the installed app. It runs offline, has no telemetry and reads no chat content. It does not change display scaling, modify client files or inject a DLL.

## Tested result and limits

On Windows 11 and Codex 26.1123.13983.0, the composer, model control, profile button and taskbar were visible at **1920×1080, 150% and 175%** after fitting. At 175% the window height dropped from 1,365 to 996 physical pixels. Results vary with the client version and the space Windows reserves for the taskbar. [Hardware test report](TEST-REPORT.md)

- The trigger is a visible window frame taller than the monitor's work area. Internal clipping inside an already-fitting frame, horizontal clipping alone, and a fitting window deliberately positioned partly off-screen are outside its scope.
- The recognized windows are resizable, unowned Chromium main windows from the official Windows packages for Codex and ChatGPT Desktop. The executable name and fixed product caption must also match. A renamed, unpackaged or redesigned client can be skipped. Dialogs, minimized windows and background virtual desktops are excluded.
- Positioning is asynchronous. A busy client may take longer to respond. During a native move/resize loop or while a mouse button is held, the utility defers fitting. It targets windows on the same interactive desktop.
- The tool changes the current window rectangle. Exiting leaves it where it is. If you want a different size, drag its border.

## Build

On Windows with .NET Framework 4.8 and its standard C# compiler, open PowerShell in this project folder and run:

```powershell
.\build.ps1
```

The script builds a single AnyCPU Windows executable at `dist\CodexWindowFit.exe`. It uses the framework compiler in `%WINDIR%\Microsoft.NET\Framework\v4.0.30319`, Windows Forms for the tray menu, and Win32 for window management. It downloads no packages. The DPI APIs require Windows 10 version 1703 or later. Hardware testing for this build used Windows 11 x64.

The production source is in [Windows.cs](src/Windows.cs) and [Tray.cs](src/Tray.cs). [MIT license](LICENSE)

## Background

The original PowerShell experiment found that an ordinary resize left a 780-pixel window extending below a 752-pixel work area. Adding `SWP_NOSENDCHANGING` to `SetWindowPos` allowed the window to fit. This utility uses that same call and watches for the client to reapply its minimum. [Original issue](https://github.com/openai/codex/issues/53027) · [Portable-monitor measurements](https://github.com/openai/codex/issues/53027#issuecomment-7210160963) · [Accessibility report at 150% and 175%](https://github.com/openai/codex/issues/53027#issuecomment-7402489125)

