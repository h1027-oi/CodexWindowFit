# Codex Window Fit

Keep your preferred Windows display scale and bring the bottom of an oversized Codex window back above the taskbar. Codex Window Fit is a free, independent Windows tray utility. It also recognizes the packaged ChatGPT Classic main window.

This project was prompted by an [80-year-old Codex user's accessibility report](https://github.com/openai/codex/issues/53027#issuecomment-7402489125). Nobody should have to choose between being able to read an application and being able to use it.

## Download and run (Windows)

### 1. Download the program

**[Download CodexWindowFit.exe (15 KB)](https://github.com/h1027-oi/CodexWindowFit/releases/download/v0.1.0-beta/CodexWindowFit.exe)**

Click the link above. If your browser asks where to save the file, choose **Downloads**, then **Save**.

If the direct link does not work, [open the executable's file page on GitHub](dist/CodexWindowFit.exe). At the upper right of the file panel, select the down-arrow icon labelled **Download raw file**, or select **View raw** in the file panel. Do not use the green Code button or download the entire repository.

### 2. Find and open the downloaded file

Open File Explorer (press **Windows+E**), select **Downloads**, and double-click **CodexWindowFit.exe**. You can also open your browser's downloads list with **Ctrl+J** and find the file there.

**About security notices:** This small, community-built program is currently unsigned. A browser may report that it is not commonly downloaded, and Windows SmartScreen may report an unrecognized app or unknown publisher. If you see an unfamiliar-file notice, first confirm you downloaded the file from this repository. If you trust the source and choose to proceed, your browser may offer **Keep** or a similar option. Windows may offer additional information about the publisher. You do not have to proceed if you are uncomfortable. Do not disable SmartScreen or antivirus protection. If your security software reports malware or an administrator policy blocks the file, stop and do not override that warning.

### 3. Use Codex as usual

The utility starts enabled and runs quietly in the notification area (near the clock). There is no main window or setup wizard to complete. Open Codex, or return to it if it is already open. Keep your preferred display scaling; you do not need to change Windows settings.

If the Codex window is taller than the usable screen area, the tool normally notices within about 1.2 seconds and fits it above the taskbar. If the window already fits, the tool leaves it alone.

### 4. Find the controls for the utility

Look for the blue icon with white arrows near the clock. If it is hidden, open **Show hidden icons** (the up-arrow near the clock). Click or right-click the icon to open its menu. You can also press **Windows+B**, use the arrow keys to find the icon, and press Enter.

| Menu item | What it does |
| --- | --- |
| **Pause** | Leaves the window at its current size and suspends automatic fitting. |
| **Enable** | Resumes monitoring and checks open windows. |
| **Fix now** | Checks supported windows once. Works while paused. |
| **Exit** | Closes the utility. Double-click the executable to start it again. |

The executable runs under your normal Windows account and uses the built-in .NET Framework. There is no installer, administrator prompt or automatic startup entry. To remove it, choose **Exit** and delete the executable. The current executable is unsigned. No coding tools, command line, or separate installer are required.

## What to expect

A healthy maximized window and a normal window that fits vertically keep their size. An oversized window becomes a normal window filling its monitor's work area. You can still move it or make it smaller. A native maximize-to-normal transition can briefly show the old restored size. If the client makes the window too tall again, the utility normally notices within about 1.2 seconds.

After three attempts on a window that keeps reverting, automatic fitting stops. Open the tray menu and choose **Enable** to retry. **Fix now** requests one fit while paused. Windows can suppress tray notifications, so the icon tooltip also shows when automatic fitting has stopped.

The utility checks window geometry and the identity of the installed app. It runs offline, has no telemetry and reads no chat content. It does not change display scaling, modify client files or inject a DLL.

## Tested results and limits

On Windows 11 and Codex 26.1123.13983.0, the composer, model control, profile button and taskbar were visible at **1920×1080, 150% and 175%** after fitting. At 175% the window height dropped from 1,365 to 996 physical pixels. Results vary with the client version and the space Windows reserves for the taskbar. [Hardware test report](TEST-REPORT.md)

A second, independent Windows laptop was also tested manually on December 4, 2026. At its original 1920×1200 resolution and 150% display scaling, the issue did not reproduce. After changing to **1920×1080 at 150%**, the bottom of the client was visibly clipped. Running the utility restored the composer, send button and taskbar. This was a visual before/after test; the laptop's accessibility text size, exact client build and long-term stability were not recorded in that test. The seven-configuration instrumented matrix remains a separate desktop-PC test.

- The trigger is a visible window frame taller than the monitor's work area. Internal clipping inside an already-fitting frame, horizontal clipping alone, and a fitting window deliberately positioned partly off-screen are outside its scope.
- The recognized windows are resizable, unowned Chromium main windows from the official Windows packages for Codex and ChatGPT Desktop. The executable name and fixed product caption must also match. A renamed, unpackaged or redesigned client can be skipped. Dialogs, minimized windows and background virtual desktops are excluded.
- Positioning is asynchronous. A busy client may take longer to respond. During a native move/resize loop or while a mouse button is held, the utility defers fitting. It targets windows on the same interactive desktop.
- The tool changes the current window rectangle. Exiting leaves it where it is. If you want a different size, drag its border.

## Verify the download (optional)

The current repository executable is 15,360 bytes. Its SHA-256 is:

`cf821578e84632cff00c2b8a0151e1ddb75ac89de7762958079273cd9291d5ac`

Advanced users can check it in PowerShell with:

```powershell
Get-FileHash -Algorithm SHA256 "$env:USERPROFILE\Downloads\CodexWindowFit.exe"
```

A matching hash confirms that the downloaded file matches the binary currently documented here; it is not a code signature or a guarantee of safety. You can also build from the source below.

## Build

On Windows with .NET Framework 4.8 and its standard C# compiler, open PowerShell in this project folder and run:

```powershell
.\build.ps1
```

The script builds a single AnyCPU Windows executable at `dist\CodexWindowFit.exe`. It uses the framework compiler in `%WINDIR%\Microsoft.NET\Framework\v4.0.30319`, Windows Forms for the tray menu, and Win32 for window management. It downloads no packages. The DPI APIs require Windows 10 version 1703 or later. Hardware testing for this build used Windows 11 x64.

The production source is in [Windows.cs](src/Windows.cs) and [Tray.cs](src/Tray.cs). [MIT license](LICENSE)

## Background

The original PowerShell experiment found that an ordinary resize left a 780-pixel window extending below a 752-pixel work area. Adding `SWP_NOSENDCHANGING` to `SetWindowPos` allowed the window to fit. Changing the window once was not enough: switching away and back could make the client reassert its minimum. This utility therefore uses the same call and checks for renewed overflow, with a retry limit to avoid fighting the application indefinitely. [Original issue](https://github.com/openai/codex/issues/53027) · [Portable-monitor measurements](https://github.com/openai/codex/issues/53027#issuecomment-7210160963) · [Accessibility report at 150% and 175%](https://github.com/openai/codex/issues/53027#issuecomment-7402489125)

## Acknowledgements

Built collaboratively by a human, ChatGPT, and Codex:

- **Human maintainer (@h1027-oi):** identified the accessibility problem, directed the project, ran the original PowerShell experiment, independently tested the utility on a second Windows machine, and oversaw the release preparation.
- **ChatGPT (GPT):** proposed and wrote the initial PowerShell proof of concept using `SWP_NOSENDCHANGING`, helped interpret the measurements, specified the utility's requirements, reviewed the implementation and test report, and improved the user documentation.
- **Codex (Astra):** implemented the Windows tray utility, built the executable, carried out the instrumented Windows hardware and regression tests, and prepared the source code and technical documentation.

Thanks also to the users who documented the issue, especially the [80-year-old community member](https://github.com/openai/codex/issues/53027#issuecomment-7402489125) whose careful high-DPI experiments motivated this project. Earlier portable-monitor investigations were assisted by Gemini, Claude, and ChatGPT.

This is an independent community project, not an official OpenAI product.

OpenAI makes remarkably capable coding agents. We sincerely encourage OpenAI to use them. Our preferred long-term solution is an official client that does not need this workaround. We look forward to archiving this repository.
