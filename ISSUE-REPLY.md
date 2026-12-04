I tested a small, free MIT-licensed tray utility on Windows 11 with Codex 26.1123.13983.0. At 1920×1080 and 150% scaling, a normal resize left the window 1,170 pixels tall. The utility fitted it to the 1,008-pixel work area. At 175%, it fitted 1,365 pixels into 996. At both scales I could see the composer, model selector, profile button and Windows taskbar together.

A second Windows laptop reproduced the clipping at 1920×1080 and 150% scaling. After running the utility, the tester could see the composer, send button and taskbar again. At the laptop’s original 1920×1200 resolution and the same 150% scaling, the window already fitted. These were visual checks.

The utility uses `SetWindowPos` with `SWP_NOSENDCHANGING` and checks again if the client grows back. Double-click **CodexWindowFit.exe** and keep your preferred Windows scale. Its tray menu has **Pause**, **Fix now** and **Exit**. It needs no administrator access. If the outer window already fits and the app still clips controls internally, this workaround may not help.

The beta executable is unsigned. [Download CodexWindowFit.exe](https://github.com/h1027-oi/CodexWindowFit/releases/download/v0.1.0-beta/CodexWindowFit.exe) · [Release notes and SHA-256 checksum](https://github.com/h1027-oi/CodexWindowFit/releases/tag/v0.1.0-beta)

