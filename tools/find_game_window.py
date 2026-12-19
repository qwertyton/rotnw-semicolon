import ctypes, sys
from ctypes import wintypes
user32=ctypes.windll.user32
EnumWindowsProc=ctypes.WINFUNCTYPE(wintypes.BOOL,wintypes.HWND,wintypes.LPARAM)
wins=[]
def cb(hwnd,lparam):
    if user32.IsWindowVisible(hwnd):
        n=user32.GetWindowTextLengthW(hwnd)
        if n:
            buf=ctypes.create_unicode_buffer(n+1)
            user32.GetWindowTextW(hwnd,buf,n+1)
            title=buf.value
            if 'Ragnarok' in title or 'roworld' in title.lower():
                pid=wintypes.DWORD(); user32.GetWindowThreadProcessId(hwnd,ctypes.byref(pid))
                rect=wintypes.RECT(); user32.GetWindowRect(hwnd,ctypes.byref(rect))
                wins.append((hwnd,pid.value,title,rect.left,rect.top,rect.right,rect.bottom))
    return True
user32.EnumWindows(EnumWindowsProc(cb),0)
for w in wins: print(w)
