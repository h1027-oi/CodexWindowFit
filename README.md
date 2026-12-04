# Codex Window Fit

A free, unofficial Windows tray utility that restores access to the bottom of oversized Codex and ChatGPT windows without changing your preferred display scaling.

Inspired by [a community accessibility report](https://github.com/openai/codex/issues/53027#issuecomment-7402489125). Nobody should have to choose between being able to read an application and being able to use it.

## Download and run (Windows)

**[Download CodexWindowFit.exe (v0.1.0-beta, 15 KB)](https://github.com/h1027-oi/CodexWindowFit/releases/download/v0.1.0-beta/CodexWindowFit.exe)** · [Release page](https://github.com/h1027-oi/CodexWindowFit/releases/tag/v0.1.0-beta)

1. Click the download link. If asked where to save the file, choose **Downloads**.
2. Press **Windows+E**, open **Downloads**, and double-click **CodexWindowFit.exe**. Alternatively, press **Ctrl+J** in your browser to find the download.
3. Open Codex or return to its window. The utility starts enabled and automatically fits oversized windows above the taskbar. No setup or display-scale changes are required.
4. To pause or exit, find the blue icon with white arrows near the clock. If hidden, open **Show hidden icons**. You can also press **Windows+B**, use the arrow keys to select the icon, then press Enter.

The tray menu offers **Pause**, **Enable**, **Fix now**, and **Exit**. There is no main window, installer, administrator requirement, or automatic startup entry. To remove the utility, exit it and delete the exe.

**Security note:** This beta is unsigned. Your browser or Windows SmartScreen may warn that it is unfamiliar. Confirm the download source before deciding whether to proceed. Do not disable security protection or override malware detections or administrator policies.

## How it works

Ordinary resizing could not reduce a 780-pixel window to fit a 752-pixel work area. Using Win32 `SetWindowPos` with `SWP_NOSENDCHANGING` bypassed the observed size constraint. A one-time fix did not survive switching windows, so the utility checks every 1.2 seconds and fits oversized windows in their monitor's work area, restoring them to normal window state if necessary.

Healthy windows are left alone; minimized windows and active move/resize operations are skipped. Automatic fitting stops after three repeated repair attempts; select **Enable** to retry.

The utility runs offline, with no telemetry, chat-content access, DLL injection, client-file modifications, or system-wide display changes.

## Testing and limitations

Tested on two independent Windows PCs.

| Display configuration | Before | After |
| --- | ---: | ---: |
| 1280×768, 100% | 780 px | 720 px |
| 1280×800, 100% | 780 px | 752 px |
| 1920×1080, 150% | 1170 px | 1008 px |
| 1920×1080, 175% | 1365 px | 996 px |

The desktop measurements use physical window heights. A separate laptop reproduced the clipping at 1920×1080 and 150%; the composer and taskbar were restored in a visual before/after test. Its original 1920×1200 configuration did not reproduce the defect.

The [hardware test report](TEST-REPORT.md) covers seven desktop configurations, focus changes, minimize/restore, cross-DPI movement, client restarts, resource use, and test limitations.

This workaround targets oversized outer window frames, not internal layout clipping or horizontal overflow. It recognizes supported official Windows app packages; other client versions or renamed/unpackaged builds may be skipped. Hardware tests used Windows 11. The beta is not an official fix.

## Build and verify

On Windows with .NET Framework 4.8, run `.\build.ps1` in PowerShell. The build uses the built-in C# compiler, with no downloaded dependencies. Output: `dist/CodexWindowFit.exe`.

[SHA-256 checksum](https://github.com/h1027-oi/CodexWindowFit/releases/download/v0.1.0-beta/SHA256SUMS.txt) · [Source code](src/) · [MIT License](LICENSE)

## Acknowledgements

Developed with assistance from ChatGPT and Codex. Special thanks to the community members whose [bug reports](https://github.com/openai/codex/issues/53027) and [experiments](https://github.com/openai/codex/issues/53027#issuecomment-7210160963) made this project possible.

OpenAI makes remarkably capable coding agents. We sincerely encourage OpenAI to use them.

We look forward to the day this repository becomes unnecessary.
