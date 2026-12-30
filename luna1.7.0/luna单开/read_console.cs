using System;
using System.Text;
using System.Runtime.InteropServices;
public class ConRd {
    [StructLayout(LayoutKind.Sequential)] public struct COORD { public short X, Y; }
    [StructLayout(LayoutKind.Sequential)]
    public struct CSBI {
        public COORD dwSize; public COORD dwCursorPosition; public short wAttributes;
        public short srLeft, srTop, srRight, srBottom; public COORD dwMaximumWindowSize;
    }
    [DllImport("kernel32.dll")] public static extern bool FreeConsole();
    [DllImport("kernel32.dll", SetLastError=true)] public static extern bool AttachConsole(uint pid);
    [DllImport("kernel32.dll")] public static extern IntPtr GetStdHandle(int n);
    [DllImport("kernel32.dll")] public static extern bool GetConsoleScreenBufferInfo(IntPtr h, out CSBI i);
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    public static extern IntPtr CreateFileW(string name, uint access, uint share, IntPtr sec, uint disp, uint flags, IntPtr tmpl);
    [DllImport("kernel32.dll", CharSet=CharSet.Ansi, SetLastError=true)]
    public static extern bool ReadConsoleOutputCharacterA(IntPtr h, StringBuilder s, uint len, COORD p, out uint read);

    /* attach to target console, get a usable CONOUT handle (GetStdHandle can be
       invalid for spawned/child processes - fall back to CreateFile("CONOUT$")) */
    private static bool Acquire(uint pid, out IntPtr h) {
        FreeConsole();
        h = IntPtr.Zero;
        if (!AttachConsole(pid)) return false;
        IntPtr hs = GetStdHandle(-11);
        CSBI tmp;
        if (hs != IntPtr.Zero && hs != (IntPtr)(-1) && GetConsoleScreenBufferInfo(hs, out tmp)) {
            h = hs;
            return true;
        }
        IntPtr h2 = CreateFileW("CONOUT$", 0xC0000000, 3, IntPtr.Zero, 3, 0, IntPtr.Zero);
        if (h2 != IntPtr.Zero && h2 != (IntPtr)(-1)) { h = h2; return true; }
        return false;
    }

    public static string Probe(uint pid) {
        StringBuilder d = new StringBuilder();
        IntPtr h;
        bool got = Acquire(pid, out h);
        d.Append("attach=").Append(got).Append('\n');
        if (!got) {
            d.Append("attach fail err=").Append(Marshal.GetLastWin32Error());
            return d.ToString();
        }
        CSBI info;
        if (!GetConsoleScreenBufferInfo(h, out info)) {
            d.Append("info fail err=").Append(Marshal.GetLastWin32Error());
            return d.ToString();
        }
        d.Append("size=").Append(info.dwSize.X).Append('x').Append(info.dwSize.Y);
        d.Append(" sr=").Append(info.srTop).Append('-').Append(info.srBottom);
        d.Append(" cur=").Append(info.dwCursorPosition.Y).Append('\n');
        int top = info.srTop, bot = info.srBottom;
        for (int y = top; y <= bot && y < top + 6; y++) {
            StringBuilder line = new StringBuilder(info.dwSize.X + 8);
            uint rd;
            ReadConsoleOutputCharacterA(h, line, (uint)info.dwSize.X, new COORD { X = 0, Y = (short)y }, out rd);
            string t = line.ToString();
            StringBuilder esc = new StringBuilder();
            foreach (char c in t) {
                if (c >= 0x20 && c < 0x7f) esc.Append(c);
                else esc.Append('<').Append(((int)c).ToString("x4")).Append('>');
                if (esc.Length > 120) break;
            }
            d.Append('[').Append(y).Append("] rd=").Append(rd).Append(' ').Append(esc.ToString()).Append('\n');
        }
        return d.ToString();
    }

    public static string ReadAll(uint pid) {
        IntPtr h;
        if (!Acquire(pid, out h)) {
            return "attach fail err=" + Marshal.GetLastWin32Error();
        }
        CSBI info;
        if (!GetConsoleScreenBufferInfo(h, out info)) return "info fail err=" + Marshal.GetLastWin32Error();
        int w = info.dwSize.X;
        int top = info.srTop, bot = info.srBottom;
        StringBuilder sb = new StringBuilder();
        for (int y = top; y <= bot; y++) {
            StringBuilder line = new StringBuilder(w + 8);
            uint rd;
            ReadConsoleOutputCharacterA(h, line, (uint)w, new COORD { X = 0, Y = (short)y }, out rd);
            string t = line.ToString().TrimEnd('\0', ' ');
            bool vis = false;
            foreach (char c in t) { if (!Char.IsControl(c)) { vis = true; break; } }
            if (vis) sb.AppendLine(t);
        }
        return sb.ToString();
    }

    /* full buffer dump: entire scrollback 0..dwSize.Y-1, not just the viewport */
    public static string FullRead(uint pid) {
        IntPtr h;
        if (!Acquire(pid, out h)) {
            return "attach fail err=" + Marshal.GetLastWin32Error();
        }
        CSBI info;
        if (!GetConsoleScreenBufferInfo(h, out info)) return "info fail err=" + Marshal.GetLastWin32Error();
        int w = info.dwSize.X, hgt = info.dwSize.Y;
        StringBuilder sb = new StringBuilder();
        sb.Append("DEBUG size=").Append(w).Append('x').Append(hgt)
          .Append(" sr=").Append(info.srTop).Append('-').Append(info.srBottom)
          .Append(" cur=").Append(info.dwCursorPosition.Y).Append('\n');
        for (int y = 0; y < hgt; y++) {
            StringBuilder line = new StringBuilder(w + 8);
            uint rd;
            ReadConsoleOutputCharacterA(h, line, (uint)w, new COORD { X = 0, Y = (short)y }, out rd);
            string t = line.ToString().TrimEnd('\0', ' ');
            bool vis = false;
            foreach (char c in t) { if (!Char.IsControl(c)) { vis = true; break; } }
            if (vis) { sb.Append('[').Append(y).Append("] ").Append(t).Append('\n'); }
        }
        return sb.ToString();
    }
}
