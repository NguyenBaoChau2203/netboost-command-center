using System;
using System.IO;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;

[assembly: DefaultDllImportSearchPaths(DllImportSearchPath.System32)]

namespace NetBoost
{
    // Each deletion resolves the entire path from the volume/share root without
    // following reparse points. Inspect and remove the entry using that same handle.
    public sealed class CleanupDirectory : IDisposable
    {
        private const uint Traverse = 0x20, ReadAttributes = 0x80, Delete = 0x10000;
        private const uint OpenExisting = 3, BackupSemantics = 0x02000000;
        private const uint ObjDontReparse = 0x1000, ObjCaseInsensitive = 0x40;
        private const uint FileDirectory = 1, FileNonDirectory = 0x40;
        private const int FileBasicInfo = 0, FileDispositionInfo = 4, FileDispositionInfoEx = 21;
        private const int DispositionDelete = 1, DispositionIgnoreReadonly = 0x10;
        private const int StatusReparsePointEncountered = unchecked((int)0xC000050B);
        private readonly SafeFileHandle volume;
        private readonly string rootPrefix;
        private readonly string volumePrefix;

        [StructLayout(LayoutKind.Sequential)]
        private struct UnicodeName { public ushort Length, MaximumLength; public IntPtr Buffer; }

        [StructLayout(LayoutKind.Sequential)]
        private struct ObjectAttributes
        {
            public int Length;
            public IntPtr RootDirectory, ObjectName;
            public uint Attributes;
            public IntPtr SecurityDescriptor, SecurityQualityOfService;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct IoStatusBlock { public IntPtr Status, Information; }

        [StructLayout(LayoutKind.Sequential)]
        private struct BasicInfo
        {
            public long CreationTime, LastAccessTime, LastWriteTime, ChangeTime;
            public FileAttributes Attributes;
        }

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        private static extern SafeFileHandle CreateFile(string path, uint access, FileShare share,
            IntPtr security, uint disposition, uint flags, IntPtr template);

        [DllImport("ntdll.dll")]
        private static extern int NtOpenFile(out SafeFileHandle file, uint access,
            ref ObjectAttributes attributes, out IoStatusBlock status, FileShare share, uint options);

        [DllImport("ntdll.dll")]
        private static extern int RtlNtStatusToDosError(int status);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool GetFileInformationByHandleEx(SafeFileHandle file, int kind,
            out BasicInfo info, int size);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool SetFileInformationByHandle(SafeFileHandle file, int kind,
            ref int disposition, int size);

        public CleanupDirectory(string root)
        {
            string full = Path.GetFullPath(root);
            if (full.StartsWith(@"\\?\") || full.StartsWith(@"\\.\"))
                throw new ArgumentException("Expected a drive or share path.", "root");
            volumePrefix = Path.GetPathRoot(full).TrimEnd('\\') + "\\";
            rootPrefix = full.TrimEnd('\\') + "\\";
            if (rootPrefix.Length <= volumePrefix.Length)
                throw new ArgumentException("A volume root cannot be cleaned.", "root");
            volume = CreateFile(volumePrefix, Traverse, FileShare.ReadWrite | FileShare.Delete,
                IntPtr.Zero, OpenExisting, BackupSemantics, IntPtr.Zero);
            if (volume.IsInvalid) ThrowFileError(Marshal.GetLastWin32Error());
        }

        private static void ThrowFileError(int code)
        {
            Marshal.ThrowExceptionForHR(unchecked((int)0x80070000) | code, new IntPtr(-1));
        }

        // The object manager resolves this relative name against our open volume,
        // including ancestors above the selected folder, in the same open operation.
        private SafeFileHandle OpenEntry(string relative, bool directory)
        {
            ushort length = checked((ushort)(relative.Length * 2));
            var buffer = GCHandle.Alloc(relative, GCHandleType.Pinned);
            GCHandle name = default(GCHandle);
            bool retained = false;
            try
            {
                name = GCHandle.Alloc(new UnicodeName { Length = length, MaximumLength = length,
                    Buffer = buffer.AddrOfPinnedObject() }, GCHandleType.Pinned);
                volume.DangerousAddRef(ref retained);
                var attributes = new ObjectAttributes { Length = Marshal.SizeOf(typeof(ObjectAttributes)),
                    RootDirectory = volume.DangerousGetHandle(), ObjectName = name.AddrOfPinnedObject(),
                    Attributes = ObjDontReparse | ObjCaseInsensitive };
                IoStatusBlock io;
                SafeFileHandle entry;
                int status = NtOpenFile(out entry, Delete | ReadAttributes, ref attributes, out io,
                    FileShare.ReadWrite, directory ? FileDirectory : FileNonDirectory);
                if (status >= 0) return entry;
                if (entry != null) entry.Dispose();
                if (status == StatusReparsePointEncountered) return null;
                ThrowFileError(RtlNtStatusToDosError(status));
                return null;
            }
            finally
            {
                if (retained) volume.DangerousRelease();
                if (name.IsAllocated) name.Free();
                buffer.Free();
            }
        }

        public bool RemoveEntry(string path, bool directory, DateTime olderThanUtc)
        {
            string full = Path.GetFullPath(path);
            if (!full.StartsWith(rootPrefix, StringComparison.Ordinal) || full.Length == rootPrefix.Length)
                return false;
            using (var entry = OpenEntry(full.Substring(volumePrefix.Length), directory))
            {
                if (entry == null) return false;
                BasicInfo info;
                if (!GetFileInformationByHandleEx(entry, FileBasicInfo, out info, Marshal.SizeOf(typeof(BasicInfo))))
                    ThrowFileError(Marshal.GetLastWin32Error());
                if ((info.Attributes & FileAttributes.ReparsePoint) != 0) return false;
                if (!directory && DateTime.FromFileTimeUtc(info.LastWriteTime) >= olderThanUtc) return false;

                bool readOnly = (info.Attributes & FileAttributes.ReadOnly) != 0;
                int disposition = readOnly ? DispositionDelete | DispositionIgnoreReadonly : DispositionDelete;
                if (!SetFileInformationByHandle(entry, readOnly ? FileDispositionInfoEx : FileDispositionInfo,
                    ref disposition, sizeof(int))) ThrowFileError(Marshal.GetLastWin32Error());
                return true;
            }
        }

        public void Dispose() { volume.Dispose(); }
    }
}
