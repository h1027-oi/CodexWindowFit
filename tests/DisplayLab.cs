using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;

// Test bench only. The tray program does not call display-configuration APIs.
public static class DisplayLab
{
    [ComImport, Guid("45BA127D-10A8-46EA-8AB7-56EA9078943C")]
    class ActivationManager { }
    [ComImport, Guid("2E941141-7F97-4756-BA1D-9DECDE894A3D"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IActivationManager
    {
        void ActivateApplication([MarshalAs(UnmanagedType.LPWStr)]string app,
            [MarshalAs(UnmanagedType.LPWStr)]string args, uint options, out int pid);
    }
    public static int Launch(string app, string args)
    {
        int pid;
        ((IActivationManager)new ActivationManager()).ActivateApplication(app,args,0,out pid);
        return pid;
    }
    [DllImport("user32")] static extern int GetDisplayConfigBufferSizes(uint flags, out uint paths, out uint modes);
    [DllImport("user32")] static extern int QueryDisplayConfig(uint flags, ref uint paths, [Out] byte[] path, ref uint modes, [Out] byte[] mode, IntPtr topology);
    [DllImport("user32")] static extern int DisplayConfigGetDeviceInfo([In,Out] byte[] data);
    [DllImport("user32")] static extern int DisplayConfigSetDeviceInfo(byte[] data);
    [DllImport("user32", CharSet=CharSet.Unicode)] static extern bool EnumDisplaySettings(string device, int index, [In,Out] byte[] mode);
    [DllImport("user32", CharSet=CharSet.Unicode)] static extern int ChangeDisplaySettingsEx(string device, byte[] mode, IntPtr hwnd, uint flags, IntPtr param);
    [DllImport("user32")] public static extern IntPtr GetForegroundWindow();
    [StructLayout(LayoutKind.Sequential)]
    public struct Point { public int X, Y; }
    [DllImport("user32")] static extern IntPtr WindowFromPoint(Point p);
    [DllImport("user32")] static extern IntPtr GetAncestor(IntPtr h,uint flags);
    public static IntPtr WindowAt(int x,int y) { return GetAncestor(WindowFromPoint(new Point { X=x,Y=y }),2); }
    [DllImport("user32")] public static extern uint GetWindowPlacement(IntPtr h, [In,Out] byte[] data);
    [DllImport("user32")] public static extern bool SetWindowPlacement(IntPtr h, byte[] data);
    [DllImport("user32")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("shcore")] public static extern int GetDpiForMonitor(IntPtr m, int kind, out uint x, out uint y);
    public static int Read(byte[] b, int i) { return BitConverter.ToInt32(b, i); }
    static void Put(byte[] b, int i, int v) { Buffer.BlockCopy(BitConverter.GetBytes(v),0,b,i,4); }
    static byte[] Packet(int type, int length, byte[] source)
    {
        var b = new byte[length]; Put(b,0,type); Put(b,4,length);
        Buffer.BlockCopy(source,0,b,8,12); return b;
    }
    public class Display
    {
        public string Device;
        public byte[] Source, OriginalMode;
        public int MinScale, Scale, MaxScale;
        public bool CanScale;
    }
    public static Display[] Snapshot()
    {
        uint pc, mc;
        if (GetDisplayConfigBufferSizes(2,out pc,out mc)!=0) throw new Exception("No active display paths.");
        var paths = new byte[pc*72]; var modes = new byte[mc*64];
        if (QueryDisplayConfig(2,ref pc,paths,ref mc,modes,IntPtr.Zero)!=0) throw new Exception("Display query failed.");
        var result = new List<Display>();
        for (int i=0;i<pc;i++)
        {
            var d = new Display { Source = new byte[12] };
            Buffer.BlockCopy(paths,i*72,d.Source,0,12);
            var name = Packet(1,84,d.Source);
            if (DisplayConfigGetDeviceInfo(name)!=0) throw new Exception("Display name unavailable.");
            d.Device = Encoding.Unicode.GetString(name,20,64).TrimEnd('\0');
            d.OriginalMode = Mode(d.Device,-1);
            var dpi = Packet(-3,32,d.Source);
            d.CanScale = DisplayConfigGetDeviceInfo(dpi)==0;
            d.MinScale = Read(dpi,20); d.Scale = Read(dpi,24); d.MaxScale = Read(dpi,28);
            result.Add(d);
        }
        return result.ToArray();
    }
    public static byte[] Mode(string device,int index)
    {
        var b = new byte[220]; b[68] = 220;
        return EnumDisplaySettings(device,index,b) ? b : null;
    }
    public static bool Supports(string device,int w,int h)
    {
        byte[] b;
        for(int i=0;(b=Mode(device,i))!=null;i++)
            if (Read(b,172)==w && Read(b,176)==h) return true;
        return false;
    }
    public static void Resolution(string device,int w,int h)
    {
        if(!Supports(device,w,h)) throw new Exception("Mode not advertised by driver.");
        var b=Mode(device,-1); Put(b,72,0x180000); Put(b,172,w); Put(b,176,h);
        ApplyMode(device,b);
    }
    public static void ApplyMode(string device,byte[] b)
    {
        int status=ChangeDisplaySettingsEx(device,b,IntPtr.Zero,2,IntPtr.Zero);
        if(status==0) status=ChangeDisplaySettingsEx(device,b,IntPtr.Zero,0,IntPtr.Zero);
        if(status!=0) throw new Exception("Display mode result "+status);
    }
    public static void SetScale(byte[] source,int relative)
    {
        var b=Packet(-4,24,source); Put(b,20,relative);
        int status=DisplayConfigSetDeviceInfo(b);
        if(status!=0) throw new Exception("Display scale result "+status);
    }
    public static byte[] Placement(IntPtr h)
    {
        var b=new byte[44]; Put(b,0,b.Length);
        if(GetWindowPlacement(h,b)==0) throw new Exception("GetWindowPlacement failed.");
        return b;
    }
}

