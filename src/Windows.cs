using System;
using System.Runtime.InteropServices;
using System.Text;

namespace WindowFit
{
    [StructLayout(LayoutKind.Sequential)]
    public struct Rect
    {
        public int Left, Top, Right, Bottom;
        public int Width { get { return Right - Left; } }
        public int Height { get { return Bottom - Top; } }
        public override string ToString()
        {
            return String.Format("({0},{1}) {2}x{3}", Left, Top, Width, Height);
        }
    }

    public static class Windows
    {
        [StructLayout(LayoutKind.Sequential)]
        public struct MonitorInfo
        {
            public int Size;
            public Rect Screen, Work;
            public uint Flags;
        }

        [StructLayout(LayoutKind.Sequential)]
        struct GuiInfo
        {
            public int Size, Flags;
            public IntPtr Active, Focus, Capture, Menu, MoveSize, Caret;
            public Rect CaretRect;
        }

        public delegate bool EnumProc(IntPtr h, IntPtr data);
        [DllImport("user32")] public static extern bool EnumWindows(EnumProc callback, IntPtr data);
        [DllImport("user32")] public static extern bool GetWindowRect(IntPtr h, out Rect rect);
        [DllImport("user32")] public static extern bool IsWindowVisible(IntPtr h);
        [DllImport("user32")] public static extern bool IsWindowEnabled(IntPtr h);
        [DllImport("user32")] public static extern bool IsZoomed(IntPtr h);
        [DllImport("user32")] public static extern bool IsIconic(IntPtr h);
        [DllImport("user32")] public static extern IntPtr GetWindow(IntPtr h, uint cmd);
        [DllImport("user32")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
        [DllImport("user32", EntryPoint="GetWindowLongW")] public static extern int Style(IntPtr h, int index);
        [DllImport("user32", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder b, int count);
        [DllImport("user32", CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder b, int count);
        [DllImport("user32")] public static extern IntPtr MonitorFromWindow(IntPtr h, uint flags);
        [DllImport("user32", EntryPoint="GetMonitorInfoW")] public static extern bool GetMonitorInfo(IntPtr m, ref MonitorInfo info);
        [DllImport("user32")] public static extern uint GetDpiForWindow(IntPtr h);
        [DllImport("user32")] public static extern bool ShowWindowAsync(IntPtr h, int cmd);
        [DllImport("user32")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int w, int height, uint flags);
        [DllImport("user32")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
        [DllImport("user32")] static extern bool GetGUIThreadInfo(uint thread, ref GuiInfo info);
        [DllImport("user32")] static extern short GetAsyncKeyState(int key);
        [DllImport("dwmapi")] static extern int DwmGetWindowAttribute(IntPtr h, int attribute, out int value, int size);
        [DllImport("dwmapi")] static extern int DwmGetWindowAttribute(IntPtr h, int attribute, out Rect value, int size);
        [DllImport("kernel32")] static extern IntPtr OpenProcess(int access, bool inherit, uint pid);
        [DllImport("kernel32")] static extern bool CloseHandle(IntPtr h);
        [DllImport("kernel32", CharSet=CharSet.Unicode)] static extern int GetPackageFamilyName(IntPtr process, ref uint length, StringBuilder name);
        [DllImport("kernel32", CharSet=CharSet.Unicode)] static extern bool QueryFullProcessImageName(IntPtr process, int flags, StringBuilder path, ref int size);

        public static string ClassName(IntPtr h)
        {
            var b = new StringBuilder(128);
            GetClassName(h, b, b.Capacity);
            return b.ToString();
        }

        public static bool MainCaption(IntPtr h)
        {
            var b = new StringBuilder(32);
            GetWindowText(h, b, b.Capacity);
            string caption = b.ToString();
            return caption == "ChatGPT" || caption == "Codex" || caption == "ChatGPT Classic";
        }

        public static bool Target(IntPtr h, out uint pid)
        {
            GetWindowThreadProcessId(h, out pid);
            if (!IsWindowVisible(h) || !IsWindowEnabled(h) || IsIconic(h) || GetWindow(h, 4) != IntPtr.Zero)
                return false;
            const int child = 0x40000000, resize = 0x40000, maximize = 0x10000;
            if ((Style(h, -16) & (child | resize | maximize)) != (resize | maximize)
                || (Style(h, -20) & (0x80 | 0x8000000 | 1)) != 0 || ClassName(h) != "Chrome_WidgetWin_1")
                return false;
            int cloaked;
            if (DwmGetWindowAttribute(h, 14, out cloaked, 4) != 0 || cloaked != 0)
                return false;
            IntPtr p = OpenProcess(0x1000, false, pid);
            if (p == IntPtr.Zero) return false;
            try
            {
                uint length = 128;
                var family = new StringBuilder((int)length);
                if (GetPackageFamilyName(p, ref length, family) != 0) return false;
                int size = 1024;
                var path = new StringBuilder(size);
                if (!QueryFullProcessImageName(p, 0, path, ref size)) return false;
                string exe = System.IO.Path.GetFileName(path.ToString());
                bool supported = (family.ToString() == "OpenAI.Codex_2p2nqsd0c76g0" &&
                    (exe.Equals("ChatGPT.exe", StringComparison.OrdinalIgnoreCase) || exe.Equals("Codex.exe", StringComparison.OrdinalIgnoreCase)))
                    || (family.ToString() == "OpenAI.ChatGPT-Desktop_2p2nqsd0c76g0" &&
                    (exe.Equals("ChatGPT Classic.exe", StringComparison.OrdinalIgnoreCase) || exe.Equals("ChatGPT.exe", StringComparison.OrdinalIgnoreCase)));
                return supported && MainCaption(h);
            }
            finally { CloseHandle(p); }
        }

        public static bool Busy(IntPtr h)
        {
            uint pid;
            uint thread = GetWindowThreadProcessId(h, out pid);
            var gui = new GuiInfo { Size = Marshal.SizeOf(typeof(GuiInfo)) };
            return GetAsyncKeyState(1) < 0 || GetAsyncKeyState(2) < 0 ||
                !GetGUIThreadInfo(thread, ref gui) || (gui.Flags & 0x1e) != 0;
        }

        public static bool Monitor(IntPtr m, out MonitorInfo info)
        {
            info = new MonitorInfo { Size = Marshal.SizeOf(typeof(MonitorInfo)) };
            return m != IntPtr.Zero && GetMonitorInfo(m, ref info) && info.Work.Height > 0 && info.Work.Width > 0;
        }

        public static bool TooTall(IntPtr h, Rect outer, Rect work)
        {
            Rect frame;
            // Maximized windows often have invisible resize borders outside the work area.
            if (DwmGetWindowAttribute(h, 9, out frame, 16) != 0 || frame.Height <= 0) frame = outer;
            return frame.Height > work.Height + 2;
        }

        public static bool Fit(IntPtr h, Rect work)
        {
            // SWP_NOZORDER | SWP_NOACTIVATE | SWP_ASYNCWINDOWPOS | SWP_NOSENDCHANGING
            return SetWindowPos(h, IntPtr.Zero, work.Left, work.Top, work.Width, work.Height, 0x4414);
        }
    }
}
