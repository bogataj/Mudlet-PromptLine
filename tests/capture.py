"""Record only the client area of the verified synthetic process, never the desktop."""
from ctypes import WinDLL, byref, create_string_buffer
from ctypes.wintypes import HWND, HANDLE, RECT
import struct
from PIL import Image

u, g = WinDLL("user32"), WinDLL("gdi32")
u.GetDC.restype = g.CreateCompatibleDC.restype = g.CreateCompatibleBitmap.restype = g.SelectObject.restype = HANDLE


def frame(hwnd, path):
    rect = RECT()
    assert u.GetClientRect(HWND(hwnd), byref(rect))
    w, h = rect.right, rect.bottom
    assert 20 < w < 5000 and 20 < h < 4000
    dc = HANDLE(u.GetDC(HWND(hwnd)))
    mem = HANDLE(g.CreateCompatibleDC(dc))
    bmp = HANDLE(g.CreateCompatibleBitmap(dc, w, h))
    old = HANDLE(g.SelectObject(mem, bmp))
    try:
        assert u.PrintWindow(HWND(hwnd), mem, 3)
        info = struct.pack("<IiiHHIIiiII",40,w,-h,1,32,0,0,0,0,0,0)
        data = create_string_buffer(4*w*h)
        g.SelectObject(mem, old)
        assert g.GetDIBits(mem,bmp,0,h,data,info,0)==h
        im = Image.frombytes("RGB",(w,h),data.raw,"raw","BGRX")
        im.save(path)
    finally:
        g.SelectObject(mem, old)
        g.DeleteObject(bmp)
        g.DeleteDC(mem)
        u.ReleaseDC(HWND(hwnd), dc)


def animate(folder):
    frames = [Image.open(folder/(name+".png")) for name in
              ("before","plain","typing","party","low","submit","result","removed")]
    frames[0].save(folder/"demo.gif",save_all=True,append_images=frames[1:],
        loop=0,duration=[2000,1400,1300,1800,1800,1500,2000,2200],disposal=2)
