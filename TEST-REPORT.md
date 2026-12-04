# Windows hardware test report

**December 4, 2026.** On this Windows 11 PC, Codex fitted above the taskbar at 1920×1080 with Windows scaling left at 150% and 175%. In both cases, ordinary resizing left the window too tall. The tray utility fitted both the normal and maximized window. Screen captures showed the composer, model selector, profile button and taskbar together.

## Display matrix

Windows 11 Pro 25H2, build 26200.9711, x64. Official Codex package 26.1123.13983.0, process `ChatGPT.exe`. Windows accessibility text size was 130% throughout. Results are physical pixels from a per-monitor-V2-aware thread. The 1920-wide test monitor's origin was **(−1920, −249)**. The 1280-wide monitor's origin was **(287, 1080)**. For each row, the work rectangle starts at that origin and spans the full display width. The primary monitor stayed at 1920×1080 and 125%.

| Display | Windows scale / window DPI | Work height | Ordinary resize height | Normal window with tray | Maximized height before → after | Final maximize state |
| --- | --- | ---: | ---: | ---: | --- | --- |
| 1920×1080 | **150% / 144** | **1008** | **1170** | **1008** | **1170 → 1008** | Normal |
| 1920×1080 | **175% / 168** | **996** | **1365** | **996** | **1365 → 996** | Normal |
| 1920×1080 | 100% / 96 | 1032 | 1032 | 1032 | 1032 → 1032 | Maximized |
| 1920×1080 | 125% / 120 | 1020 | 1020 | 1020 | 1020 → 1020 | Maximized |
| 1280×768 | 100% / 96 | 720 | 780 | 720 | 780 → 720 | Normal |
| 1280×800 | 100% / 96 | 752 | 780 | 752 | 780 → 752 | Normal |
| 1280×960 | 100% / 96 | 912 | 912 | 912 | 912 → 912 | Maximized |

An ordinary resize requested the full work rectangle with flags `0x4014`. For an oversized normal window the utility requested the same rectangle with `0x4414`, adding `SWP_NOSENDCHANGING`. For a broken maximized window it first requested a nonactivating restore and then fitted it to the original monitor. Every repaired rectangle matched all four work-area edges. The healthy maximized windows retained their native maximize state. [All 35 measurements, including pre-resize rectangles and window states](tests/measurements.csv)

## What was visible

We inspected physical-screen captures of the bottom of the monitor, including the Windows taskbar. At 150%, the ordinary maximized view cut off the composer toolbar. At 175%, even the typing area was outside the captured bottom strip. The corrected captures showed the full typing area, model control, microphone, profile button and taskbar at both scales. The other five post-test captures also showed the controls and taskbar. At 1280×800 before repair, the taskbar covered part of the profile button.

At both high-DPI settings, coordinate hit tests at the visible profile button, composer and model selector resolved to the Codex top-level window. A point beside the taskbar icons resolved to the shell's secondary taskbar. These checks covered visibility and pointer routing. Sending a message and changing the user's model were outside the test. The screenshots are local review material in the git-ignored folder `tests/local/`.

## Behavior on the desktop

| Check | Observed result |
| --- | --- |
| Refocus and background repair | An oversized maximized client fitted to 1280×752 while the test form kept foreground ownership. After switching back, Codex had focus and fitted the work area. |
| Minimize and restore | After 2.7 seconds of polling, the original client was still minimized. After an explicit restore, it fitted at 1280×752. An independent client at 175% also stayed minimized until restored and then fitted at 1920×996. |
| Move between monitors | A 950×820 normal window at (−1860, −200) kept its size. An oversized move to the 125% primary screen ended at (0, 0), 1920×1020, DPI 120. |
| Interactive move | With the native move loop active, the tray left the original oversized window alone. After the loop ended, the window fitted. The test entered the same native move loop using the keyboard move command. A sustained physical mouse drag was not separately recorded. |
| Client restart | A single running tray instance watched two launches of the installed Codex package with a temporary profile. Each had a new process and window handle. Both fitted to 1280×752. In a second run the relaunched client opened on the 175% monitor and fitted to 1920×996. An explicit ordinary resize there reasserted 1365 pixels and the tray repaired it. The original session stayed open. |
| Other windows | A separate visible application window titled “Codex” was excluded. An actual Codex instance launched directly outside the successful registered-activation test also failed the eligibility check. The production guard excludes owned windows, native dialog classes, tool windows, disabled parents, minimized windows and cloaked windows. Every possible client dialog was not exercised. |
| Pause, Fix now, Enable, Exit | Exercised the menu commands from the compiled assembly in an STA message loop. Pause held an oversized window, Fix now fitted it once while paused, Enable resumed automatic fitting, and Exit disposed the menu. Double-launching the executable left one running instance. |
| Repeated reversion | The test repeatedly requested an ordinary resize to reassert the client's minimum. Three repairs were observed at about 0.13, 2.49 and 7.38 seconds. The tray entered its stopped state and made no further repair during the 22-second challenge. Enable resumed fitting. |
| Standalone ChatGPT | Installed ChatGPT Desktop 1.2026.190.0 uses the caption “ChatGPT Classic”. After adding that exact caption, the final build fitted its deliberately oversized 1280×880 main window to 1280×752. This checks recognition and fitting. The native height defect and signed-in composer layout were tested on Codex. |

The main matrix used the launchable tray executable. The additional ChatGPT Classic caption and reordered identity checks were the only production changes after that first matrix. Both high-DPI rows, pointer hit tests, standalone ChatGPT and the high-DPI restart were exercised on the final executable.

## Stability and resource use

During one maximized-to-normal repair at 1280×800, 48 bottom-of-screen samples over 4.76 seconds showed one layout change. The 780-pixel height changed to 752 and stayed there. No repeated visual flash or size oscillation appeared in the contact sheet. The roughly 100 ms sampling interval cannot resolve individual display frames. The test saves the contact sheet locally as `tests/local/transition.png`.

Two separate 45-second idle observations recorded zero geometry changes (954 and 955 samples). The first run used 46.875 ms of process CPU time, about 0.10% of one logical core. The final executable accumulated 0 ms at the process counter's resolution. Its working set went from 33.49 to 34.09 MiB, with 22.56 MiB of private bytes at the end. The executable on disk is 15,360 bytes.

The first run kept the same foreground window in all samples. In the second, 455 of 955 samples had a different foreground handle from the first sample. That sampler did not record its owner. We repeated the background repair with process ownership recorded on each sample. Explorer held the foreground for all 393 samples over 15 seconds, while the final executable converted Codex from a maximized 1280×780 window to a normal 1280×752 window. The tray process held the foreground in zero samples.

## Limits of this result

The high-DPI monitor was a secondary display in a three-monitor setup. The reported problem at 125% did not reproduce on this machine. A single-monitor replica of the reporter's PC, other client builds, elevated clients, auto-hidden taskbars and Windows 10 were not tested. A correctly sized outer frame can still contain an inaccessible internal layout on a different build.

The test bench saved native display modes, relative scale steps, the foreground handle and the original window placement before changing settings. The matrix included a separate recovery process. At completion, the saved and final display-mode structures and scale steps matched on all three monitors. The original Codex window was back in its original normal state at (287, 1080), 1280×780, and all test tray processes had exited. Explorer held the foreground at the final check. Windows also reported a different unused minimized-icon position for the restored window. The release executable contains none of the display-changing or capture code.

## Reproducing the measurements

The files in [tests](tests/) are a lab bench for this recorded monitor layout. On another PC, first select the intended devices and replace the fixture-specific coordinates in the scripts. The public utility requires none of these steps.

1. Build the executable, leave one Codex main window open, and exit any already-running copy of Codex Window Fit.
2. In an interactive Windows PowerShell, run `.\tests\Save-State.ps1`, then `.\tests\Matrix.ps1`. The matrix checks reported modes and verifies the window DPI. Its display-scale API is driver-dependent.
3. Run `.\tests\Behavior.ps1` in an STA PowerShell, then `.\tests\Stability.ps1`, `.\tests\Transition.ps1` and `.\tests\Restart.ps1 -HighDpi` separately. Each test owns its own fixture or utility process. The standalone ChatGPT check requires that app to be closed beforehand.
4. Measurements, the recovery snapshot and private screen strips are written under `tests\local`. If a test is interrupted, `.\tests\Restore.ps1` reapplies the saved display settings and window placement. Review captures before sharing.

The prior human experiment and the accessibility report motivated the test cases. All numbers in the matrix above were measured during this run. [Issue #53027](https://github.com/openai/codex/issues/53027) · [1280-pixel monitor measurements](https://github.com/openai/codex/issues/53027#issuecomment-7210160963) · [High-DPI accessibility report](https://github.com/openai/codex/issues/53027#issuecomment-7402489125)

