using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Net;
using System.Net.Sockets;
using System.Runtime.InteropServices;
using System.Threading;
using Microsoft.Win32.SafeHandles;

[assembly: DefaultDllImportSearchPaths(DllImportSearchPath.System32)]

namespace NetBoost
{
    public static class Ipv4Probe
    {
        private sealed class EchoHandle : SafeHandleZeroOrMinusOneIsInvalid
        {
            public EchoHandle() : base(true) { }
            protected override bool ReleaseHandle() { return IcmpCloseHandle(handle); }
        }

        [DllImport("iphlpapi.dll", SetLastError = true)]
        private static extern EchoHandle IcmpCreateFile();
        [DllImport("iphlpapi.dll")]
        private static extern bool IcmpCloseHandle(IntPtr handle);
        [DllImport("iphlpapi.dll", SetLastError = true)]
        private static extern uint IcmpSendEcho2Ex(EchoHandle handle, IntPtr eventHandle,
            IntPtr callback, IntPtr context, uint source, uint destination, byte[] request,
            ushort requestSize, IntPtr options, [Out] byte[] reply, uint replySize, uint timeout);

        private static uint AddressBytes(IPAddress address)
        {
            if (address == null) throw new ArgumentNullException("address");
            if (address.AddressFamily != AddressFamily.InterNetwork || address.Equals(IPAddress.Any))
                throw new ArgumentException("A specific IPv4 address is required.");
            return BitConverter.ToUInt32(address.GetAddressBytes(), 0);
        }

        public static int[] Measure(IPAddress source, IPAddress destination, int count)
        {
            return Measure(source, destination, count, null);
        }

        public static int[] Measure(IPAddress source, IPAddress destination, int count, Action<int, int, int> onSample)
        {
            if (count < 1) throw new ArgumentOutOfRangeException("count");
            uint local = AddressBytes(source);
            uint remote = AddressBytes(destination);
            var samples = new List<int>(count);
            byte[] request = new byte[32];
            byte[] reply = new byte[256]; // ICMP_ECHO_REPLY, payload and error/options data.
            using (EchoHandle handle = IcmpCreateFile())
            {
                if (handle.IsInvalid) throw new Win32Exception(Marshal.GetLastWin32Error());
                bool lastTimedOut = false;
                for (int i = 0; i < count; i++)
                {
                    if (i > 0 && !lastTimedOut) Thread.Sleep(250);
                    Array.Clear(reply, 0, 12);
                    uint received = IcmpSendEcho2Ex(handle, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero,
                        local, remote, request, (ushort)request.Length, IntPtr.Zero, reply,
                        (uint)reply.Length, 1000);
                    lastTimedOut = (received == 0);
                    // The reply begins with three DWORDs on both x86 and x64 (address, status, RTT).
                    int rtt = (received > 0 && BitConverter.ToUInt32(reply, 4) == 0)
                        ? BitConverter.ToInt32(reply, 8)
                        : -1;
                    if (rtt >= 0) samples.Add(rtt);
                    if (onSample != null)
                    {
                        try { onSample(i + 1, count, rtt); }
                        catch { }
                    }
                }
            }
            return samples.ToArray();
        }
    }
}
