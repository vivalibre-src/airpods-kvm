using System;
using System.Runtime.InteropServices;
using System.Windows.Forms;

namespace AirPodsKvm {
    public sealed class Events : NativeWindow, IDisposable {
        [DllImport("user32.dll")] static extern bool RegisterHotKey(IntPtr hwnd,int id,uint modifiers,uint vk);
        [DllImport("user32.dll")] static extern bool UnregisterHotKey(IntPtr hwnd,int id);
        [DllImport("cfgmgr32.dll", CharSet=CharSet.Unicode)]
        static extern int CM_Get_Device_ID_List_Size(out uint length, string filter, uint flags);
        [DllImport("cfgmgr32.dll", CharSet=CharSet.Unicode)]
        static extern int CM_Get_Device_ID_List(string filter, [Out] char[] list, uint length, uint flags);

        // CM_GETIDLIST_FILTER_ENUMERATOR | CM_GETIDLIST_FILTER_PRESENT
        public static string[] Usb() {
            const uint flags = 0x101;
            uint size;
            for (int i=0; i<3; ++i) {
                if (CM_Get_Device_ID_List_Size(out size,"USB",flags)!=0) break;
                var ids = new char[size];
                if (CM_Get_Device_ID_List("USB",ids,size,flags)==0)
                    return new string(ids).Split(new char[] {'\0'},StringSplitOptions.RemoveEmptyEntries);
            }
            throw new InvalidOperationException("Cannot determine USB state.");
        }

        public bool Retry, Wake;
        private bool registered;
        public Events(bool watch) {
            CreateHandle(new CreateParams());
            if (watch) {
                registered=RegisterHotKey(Handle,38,0x4007,0x7A);
                if (!registered) {
                    DestroyHandle();
                    throw new InvalidOperationException("Retry shortcut unavailable. Check for another Watch.");
                }
            }
        }
        protected override void WndProc(ref Message m) {
            if (m.Msg==0x312) Retry=true;
            if (m.Msg==0x218 && (m.WParam.ToInt32()==18 || m.WParam.ToInt32()==7)) Wake=true;
            base.WndProc(ref m);
        }
        public void Dispose() {
            if (registered) UnregisterHotKey(Handle,38);
            DestroyHandle();
        }
    }
}
