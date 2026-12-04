using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Threading;
using System.Windows.Forms;

namespace WindowFit
{
    internal sealed class WindowWatch
    {
        internal uint Pid;
        internal int Attempts;
        internal long NextAttempt, HealthySince = -1, RestoreStarted;
        internal IntPtr RestoreMonitor;
    }

    internal sealed class Tray : ApplicationContext
    {
        readonly NotifyIcon icon = new NotifyIcon();
        readonly ContextMenuStrip menu = new ContextMenuStrip();
        readonly System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer();
        readonly Dictionary<IntPtr, WindowWatch> watches = new Dictionary<IntPtr, WindowWatch>();
        readonly Stopwatch clock = Stopwatch.StartNew();
        readonly ToolStripMenuItem enable, pause;
        bool enabled = true, stopped;
        string feedback;

        internal Tray()
        {
            menu.Font = new Font(SystemFonts.MenuFont.FontFamily, Math.Max(12f, SystemFonts.MenuFont.Size));
            enable = (ToolStripMenuItem)menu.Items.Add("&Enable", null, delegate { SetEnabled(true); Scan(false); });
            pause = (ToolStripMenuItem)menu.Items.Add("&Pause", null, delegate { SetEnabled(false); });
            menu.Items.Add("&Fix now", null, delegate { FixNow(); });
            menu.Items.Add(new ToolStripSeparator());
            menu.Items.Add("E&xit", null, delegate { ExitThread(); });
            icon.Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            icon.ContextMenuStrip = menu;
            icon.MouseClick += delegate(object sender, MouseEventArgs e) {
                if (e.Button == MouseButtons.Left) menu.Show(Cursor.Position);
            };
            icon.Visible = true;
            timer.Tick += delegate { Scan(false); };
            SetEnabled(true);
            timer.Start();
        }

        void SetEnabled(bool value)
        {
            enabled = value;
            stopped = false;
            watches.Clear();
            UpdateStatus();
        }

        void UpdateStatus()
        {
            icon.Text = "Codex Window Fit - " + (stopped ? "Stopped after repeated attempts" : enabled ? "Enabled" : "Paused");
            enable.Enabled = !enabled;
            pause.Enabled = enabled;
            enable.Checked = enabled;
            pause.Checked = !enabled && !stopped;
            timer.Interval = 1200;
        }

        void Notice(string message)
        {
            icon.ShowBalloonTip(3500, "Codex Window Fit", message, ToolTipIcon.Info);
        }

        void FixNow()
        {
            stopped = false;
            watches.Clear();
            UpdateStatus();
            feedback = "No oversized supported window found.";
            Scan(true);
            Notice(feedback);
        }

        void Scan(bool manual)
        {
            bool pending = false;
            foreach (var w in watches.Values) pending |= w.RestoreMonitor != IntPtr.Zero;
            if (!enabled && !manual && !pending) return;
            var seen = new HashSet<IntPtr>();
            var handles = new List<IntPtr>();
            Windows.EnumWindows(delegate(IntPtr h, IntPtr unused) { handles.Add(h); return true; }, IntPtr.Zero);
            long now = clock.ElapsedMilliseconds;
            foreach (IntPtr h in handles)
            {
                uint pid;
                if (!Windows.Target(h, out pid)) continue;
                seen.Add(h);
                WindowWatch w;
                if (!watches.TryGetValue(h, out w) || w.Pid != pid)
                    watches[h] = w = new WindowWatch { Pid = pid };
                var m = Windows.MonitorFromWindow(h, 2);
                Windows.MonitorInfo mi;
                Rect r;
                if (!Windows.Monitor(m, out mi) || !Windows.GetWindowRect(h, out r)) continue;
                if (Windows.Busy(h))
                {
                    w.RestoreMonitor = IntPtr.Zero;
                    if (manual) feedback = "Finish moving the window, then choose Fix now.";
                    continue;
                }
                if (w.RestoreMonitor != IntPtr.Zero)
                {
                    // Restore can land on the previous monitor. Use the original destination,
                    // re-reading its current work area after Windows completes the transition.
                    if (!Windows.IsZoomed(h))
                    {
                        if (Windows.Monitor(w.RestoreMonitor, out mi)) Windows.Fit(h, mi.Work);
                        w.RestoreMonitor = IntPtr.Zero;
                    }
                    else if (now - w.RestoreStarted >= 1200) w.RestoreMonitor = IntPtr.Zero;
                    continue;
                }
                if (!enabled && !manual) continue;
                if (!Windows.TooTall(h, r, mi.Work))
                {
                    if (w.HealthySince < 0) w.HealthySince = now;
                    if (now - w.HealthySince >= 30000) w.Attempts = 0;
                    continue;
                }
                w.HealthySince = -1;
                if (now < w.NextAttempt) continue;
                if (w.Attempts >= 3)
                {
                    SetEnabled(false);
                    stopped = true;
                    UpdateStatus();
                    Notice("The window keeps changing back. Automatic fitting has stopped. Choose Enable to try again.");
                    return;
                }
                w.Attempts++;
                w.NextAttempt = now + (2000L << (w.Attempts - 1));
                feedback = "Requested a fit to the monitor's work area.";
                if (Windows.IsZoomed(h))
                {
                    // SW_SHOWNOACTIVATE restores without activating a background window.
                    if (Windows.ShowWindowAsync(h, 4))
                    {
                        w.RestoreMonitor = m;
                        w.RestoreStarted = now;
                    }
                }
                else Windows.Fit(h, mi.Work);
            }
            // Keep the attempt budget across minimization, a modal dialog or a virtual
            // desktop switch. Drop handles when destroyed or reassigned to another PID.
            foreach (var h in new List<IntPtr>(watches.Keys))
            {
                if (seen.Contains(h)) continue;
                var w = watches[h];
                w.RestoreMonitor = IntPtr.Zero;
                uint pid;
                if (Windows.GetWindowThreadProcessId(h, out pid) == 0 || w.Pid != pid)
                    watches.Remove(h);
            }
            pending = false;
            foreach (var w in watches.Values) pending |= w.RestoreMonitor != IntPtr.Zero;
            timer.Interval = pending ? 100 : 1200;
        }

        protected override void ExitThreadCore()
        {
            timer.Dispose();
            icon.Visible = false;
            icon.Dispose();
            menu.Dispose();
            base.ExitThreadCore();
        }

        [STAThread]
        static void Main()
        {
            bool first;
            using (var single = new Mutex(true, @"Local\CodexWindowFit.371bdf5d", out first))
            {
                if (!first) return;
                Application.EnableVisualStyles();
                if (Windows.SetThreadDpiAwarenessContext(new IntPtr(-4)) == IntPtr.Zero)
                {
                    MessageBox.Show("Windows could not enable per-monitor scaling.", "Codex Window Fit");
                    return;
                }
                Application.Run(new Tray());
            }
        }
    }
}

