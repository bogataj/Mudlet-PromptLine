"""Run the built archive on an isolated Windows desktop with a loopback-only fixture."""
from pathlib import Path
import ctypes as c
from ctypes import wintypes as w
import hashlib
import os
import re
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parents[1]
LAB = ROOT / ".lab"
SCENARIOS = ("appearance","compact","host","editing","ordering","scripts","upgrade")
OFFLINE = ("appearance","compact","restart","scripts","upgrade")
u = c.WinDLL("user32", use_last_error=True)
u.CreateDesktopW.argtypes = [w.LPCWSTR,w.LPCWSTR,c.c_void_p,w.DWORD,w.DWORD,c.c_void_p]
u.CreateDesktopW.restype = w.HANDLE
u.PostMessageW.argtypes = [w.HWND,w.UINT,w.WPARAM,w.LPARAM]
u.CloseDesktop.argtypes = [w.HANDLE]
callback = c.WINFUNCTYPE(w.BOOL,w.HWND,w.LPARAM)
u.EnumDesktopWindows.argtypes = [w.HANDLE, callback, w.LPARAM]
u.GetWindowThreadProcessId.argtypes = [w.HWND,c.POINTER(w.DWORD)]
u.GetWindowTextW.argtypes = [w.HWND,w.LPWSTR,c.c_int]


def find_window(desk, pid, match):
    found = []
    @callback
    def visit(hwnd,_):
        p = w.DWORD()
        u.GetWindowThreadProcessId(hwnd,c.byref(p))
        if p.value==pid:
            title = c.create_unicode_buffer(512)
            u.GetWindowTextW(hwnd,title,512)
            if match(title.value,hwnd):
                found.append(hwnd)
        return True
    u.EnumDesktopWindows(desk, visit, 0)
    return found[0] if found else None


def window(desk, pid):
    hwnd = find_window(desk, pid, lambda title,_: "PromptLineLab" in title)
    if not hwnd:
        raise RuntimeError("No matching isolated profile window")
    return hwnd


def press(hwnd, key):
    param = 1 | (u.MapVirtualKeyW(key,0)<<16)
    if key in (0x26,0x28,0x25,0x24,0x23):
        param |= 1<<24
    assert u.PostMessageW(hwnd,0x100,key,param)
    assert u.PostMessageW(hwnd,0x101,key,param|0xc0000000)
    time.sleep(0.055)


def keys(hwnd, text):
    # Only the private desktop's verified test process receives keyboard messages.
    for ch in text:
        key={"↑":0x26, "←":0x25, "⇤":0x24, "⇥":0x23}.get(ch,ord(ch.upper()))
        press(hwnd,key)


def compact_menu(desk,pid,path):
    """Pinned English PTB at 100% scale. Never activate an unrecognised item."""
    from capture import frame
    from PIL import Image
    main=window(desk,pid)
    pos=80 | 9<<16
    for msg,button in ((0x200,0),(0x201,1),(0x202,0)):
        assert u.PostMessageW(main,msg,button,pos)
        time.sleep(.03)
    time.sleep(.15)
    def toolbox(_,hwnd):
        rect=w.RECT()
        return (u.IsWindowVisible(w.HWND(hwnd)) and u.GetClientRect(w.HWND(hwnd),c.byref(rect))
                and (rect.right,rect.bottom)==(258,292))
    menu=find_window(desk,pid,toolbox)
    assert menu,"Expected English Toolbox menu at 100% scale"
    for _ in range(4):
        press(menu,0x28)
    frame(menu,path)
    with Image.open(path) as image:
        # Compare the selected item's pixels to the reviewed Compact input line row.
        selected=image.crop((0,72,258,96))
        assert hashlib.sha256(selected.tobytes()).hexdigest()=="d81c91379c5fe2ff6d7249fd2e8fc2c9388d159fbb7a91197b0cd0484bf1ca86"
    assert find_window(desk,pid,toolbox)==menu
    press(menu,0x0d)


def fixture(sock, received, peer):
    for _ in range(2):
        serve(sock, received, peer)


def serve(sock, received, peer):
    conn, addr = sock.accept()
    assert addr[0]=="127.0.0.1"
    peer.append(conn)
    with conn:
        conn.sendall(b"PromptLine test world\r\nYou are in a quiet garden.\r\n")
        try:
            while True:
                data=conn.recv(4096)
                if not data:
                    return
                received.extend(data)
        except ConnectionError:
            pass


def profile(lab,port,mode):
    script=(ROOT/"tests/client.lua").read_text(encoding="utf-8")
    test="host" if mode.startswith("host-") else mode
    if test=="scripts":
        for name in ("clock.lua","event.lua","literal.lua","party.lua"):
            shutil.copyfile(ROOT/"examples"/name,lab/name)
    if test in SCENARIOS:
        scenario=(ROOT/"tests"/(test+".lua")).read_text(encoding="utf-8")
        script=script.replace("-- @SCENARIO@",scenario)
    for marker,value in {"LAB":lab.as_posix(),"PORT":str(port),"MODE":mode,
                         "ARCHIVE":(ROOT/"dist/PromptLine.mpackage").as_posix()}.items():
        script=script.replace("@"+marker+"@",value)
    folder=lab/"data/profiles/PromptLineLab/current"
    folder.mkdir(parents=True)
    (folder/"initial.xml").write_text(f"""<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE MudletPackage>
<MudletPackage version="1.001">
<HostPackage><Host autoClearCommandLineAfterSend="yes" printCommand="yes">
<name>PromptLineLab</name><url>127.0.0.1</url><port>{port}</port></Host></HostPackage>
<ScriptPackage><Script isActive="yes" isFolder="no"><name>PromptLine test</name>
<script>{escape(script)}</script><eventHandlerList/></Script></ScriptPackage>
</MudletPackage>
""",encoding="utf-8",newline="\n")


class Startup(c.Structure):
    _fields_=[("cb",w.DWORD),("reserved",w.LPWSTR),("desktop",w.LPWSTR),("title",w.LPWSTR),
              ("values",w.DWORD*8),("show",w.WORD),("size",w.WORD),("ptr",c.c_void_p),
              ("input",w.HANDLE),("output",w.HANDLE),("error",w.HANDLE)]


class Process(c.Structure):
    _fields_=[("process",w.HANDLE),("thread",w.HANDLE),("pid",w.DWORD),("tid",w.DWORD)]


def run(mode=None,previous=None):
    if mode not in ("ptb","stable","restart",*SCENARIOS) or not __debug__:
        raise SystemExit("Use python tests/lab.py stable|ptb|restart|"+"|".join(SCENARIOS)+" without -O")
    if bool(previous) != (mode=="upgrade"):
        raise SystemExit("Only upgrade takes a second argument, the previous trusted PromptLine archive.")
    LAB.mkdir(exist_ok=True)
    assert LAB.resolve().parent==ROOT and not LAB.is_symlink()
    if mode=="host":
        # Install the public example as a disposable XML package so that
        # Mudlet raises real install and uninstall events in either order.
        example=(ROOT/"examples/host.lua").read_text(encoding="utf-8")
        for order in ("host-first","host-last"):
            lab=Path(tempfile.mkdtemp(dir=LAB,prefix="fixture-")).resolve()
            (lab/"LabHost.xml").write_text(f"""<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE MudletPackage>
<MudletPackage version="1.001">
<ScriptPackage><Script isActive="yes" isFolder="no"><name>LabHost</name>
<script>LabHost = (function()
{escape(example)}
end)()</script><eventHandlerList/></Script></ScriptPackage>
</MudletPackage>
""",encoding="utf-8",newline="\n")
            launch(lab,order)
        return
    lab=Path(tempfile.mkdtemp(dir=LAB,prefix="fixture-")).resolve()
    if mode=="upgrade":
        (lab/"previous").mkdir()
        shutil.copyfile(previous,lab/"previous/PromptLine.mpackage")
    launch(lab,mode)
    if mode=="restart":
        (lab/"progress").rename(lab/"first-boot")
        launch(lab,mode,resume=True)


def application_bytes(received):
    data=re.sub(rb"\xff\xfa.*?\xff\xf0",b"",bytes(received),flags=re.S)
    return re.sub(rb"\xff[\xfb-\xfe].",b"",data,flags=re.S)


EDIT_KEYS={"middle":"lok←","insert":"o","home":"⇤a","end":"⇥z","completion":"orch",
           "tab":"\t","replace":"look","enter":"\r","recall":"↑","dummy":"look"}


def launch(lab,mode,resume=False):
    build="stable" if mode=="stable" else "ptb"
    src=(LAB/"ptb/lib/native" if build=="ptb" else
         Path(os.environ["LOCALAPPDATA"])/"Mudlet_64_/app-5.1.2")
    exe="Mudlet PTB.exe" if build=="ptb" else "Mudlet.exe"
    assert (src/exe).is_file()
    app=LAB/("client-"+build)
    if not app.exists():
        shutil.copytree(src,app,ignore=shutil.ignore_patterns("portable.txt","portable","profiles"))
    # Only the fixture copy ever gets a portable marker.
    assert app.resolve()==app and not app.samefile(src)
    assert not (app/"portable.txt").is_symlink()
    deskname="PromptLineTest"+str(os.getpid())
    desk=u.CreateDesktopW(deskname,None,None,0,0x1ff,None)
    if not desk:
        raise c.WinError(c.get_last_error())
    received,peer=bytearray(),[]
    with socket.socket() as sock:
        sock.bind(("127.0.0.1",0))
        sock.listen(1)
        if not resume:
            profile(lab,sock.getsockname()[1],mode)
        (app/"portable.txt").write_text((lab/"data").as_posix(),encoding="utf-8",newline="\n")
        if mode not in OFFLINE:
            threading.Thread(target=fixture if mode=="ptb" else serve,args=(sock,received,peer),daemon=True).start()
        startup=Startup()
        startup.cb=c.sizeof(startup)
        startup.desktop=deskname
        env=dict(os.environ,MUDLET_TEST_MODE="1",USERPROFILE=str(lab),HOME=str(lab),
                 APPDATA=str(lab/"Roaming"),LOCALAPPDATA=str(lab/"Local"),MUDLET_PROFILES="")
        print("Isolated",mode,lab.name,flush=True)
        with (lab/"client.log").open("wb") as log:
            k=c.WinDLL("kernel32",use_last_error=True)
            proc=Process()
            command=c.create_unicode_buffer(subprocess.list2cmdline([str(app/exe),"--offline","--profile=PromptLineLab"]))
            block=c.create_unicode_buffer("\0".join(f"{key}={value}" for key,value in sorted(env.items()))+"\0")
            if not k.CreateProcessW(str(app/exe),command,None,None,False,0x400,block,str(app),c.byref(startup),c.byref(proc)):
                raise c.WinError(c.get_last_error())
            handle=w.HANDLE(proc.process)
            k.CloseHandle(w.HANDLE(proc.thread))
            try:
                progress=lab/"progress"
                count=0
                reference=None
                end=time.monotonic()+58
                while time.monotonic()<end:
                    if k.WaitForSingleObject(handle,0)==0:
                        raise RuntimeError("Client stopped")
                    time.sleep(.04)
                    if not progress.exists():
                        # Decline the Windows protocol association prompt in this
                        # child only. Do not opt in or save a system preference.
                        dialog=find_window(desk,proc.pid,lambda title,_: title=="Telnet Protocol Handler")
                        if dialog:
                            assert u.PostMessageW(dialog,0x0010,0,0)  # WM_CLOSE
                        continue
                    for message in progress.read_text(encoding="utf-8").splitlines()[count:]:
                        print(message,flush=True)
                        count+=1
                        if message.startswith("FAIL"):
                            raise RuntimeError(message)
                        if mode=="restart":
                            if message in ("SAVED","RESUMED"):
                                assert message==("RESUMED" if resume else "SAVED")
                                return
                            continue
                        if mode in OFFLINE:
                            if message in ("light","zoom","theme","footer"):
                                from capture import frame
                                frame(window(desk,proc.pid),lab/(message+".png"))
                            elif mode=="compact" and message.startswith("compact-"):
                                compact_menu(desk,proc.pid,lab/(message+".png"))
                            elif message=="DONE":
                                return
                            continue
                        if mode=="ordering":
                            if message in ("order control","order erase"):
                                assert peer and peer[0].getpeername()[0]=="127.0.0.1"
                                peer[0].sendall(b"Keep this question?\r\nHP 42/100 >\xff\xf9")
                            if message=="DONE":
                                assert application_bytes(received)==b""
                                return
                            continue
                        if mode=="editing":
                            if message.startswith("key "):
                                assert peer and peer[0].getpeername()[0]=="127.0.0.1"
                                keys(window(desk,proc.pid),EDIT_KEYS[message[4:]])
                            elif message=="mask":
                                peer[0].sendall(b"\r\n\xff\xfb\x01Password: \xff\xf9")
                            elif message=="unmask":
                                peer[0].sendall(b"\xff\xfc\x01\r\nWelcome back.\r\n")
                            elif message in ("mask-before","mask-after"):
                                from capture import frame
                                frame(window(desk,proc.pid),lab/(message+".png"))
                            elif message=="baseline complete":
                                reference=application_bytes(received)
                                assert reference==b"look\r\n\r\n"+b"look\r\n"*5,repr(reference)
                            elif message=="DONE":
                                assert reference and application_bytes(received)==reference*2
                                print("Baseline and active application bytes identical",len(reference),"bytes each")
                                return
                            continue
                        if mode=="ptb" and message in ("before","plain","typing","party","low","submit","result","removed","host-full","host-compact"):
                            from capture import frame
                            frame(window(desk,proc.pid),lab/(message+".png"))
                        if message in ("baseline","type","low","submit","result","baseline up","replace selection"):
                            assert peer and peer[0].getpeername()[0]=="127.0.0.1"
                            keys(window(desk,proc.pid),{"baseline":"look\r","type":"lo","low":"ok","submit":"\r","result":"↑","baseline up":"↑","replace selection":"lo"}[message])
                        if message=="enabled":
                            peer[0].sendall(b"Character name? \xff\xf9")
                        if message=="question retained":
                            peer[0].sendall(b"\r\n\x1b[32mHP 85/100 >\x1b[0m\xff\xf9")
                        if message=="eor":
                            peer[-1].sendall(b"\r\n\xff\xfb\x19")
                            time.sleep(.15)
                            peer[-1].sendall(b"HP 41/100 >\xff\xef")
                        if message=="unmarked":
                            peer[-1].sendall(b"\r\nEnergy 5 >\r\n")
                        if message=="split":
                            peer[-1].sendall(b"HP 6")
                            time.sleep(.08)
                            peer[-1].sendall(b"2/100 >\xff\xf9")
                        if message=="disconnect":
                            peer[-1].shutdown(socket.SHUT_RDWR)
                        if message=="DONE":
                            data=application_bytes(received)
                            print("Loopback",repr(data[:100]))
                            assert data==b"look\r\n"*(1 if mode=="stable" else 2)
                            if mode=="ptb":
                                from capture import animate
                                animate(lab)
                            return
                raise RuntimeError("Timed out. See fixture log.")
            finally:
                if k.WaitForSingleObject(handle,0)!=0:
                    k.TerminateProcess(handle,0)
                    k.WaitForSingleObject(handle,10000)
                k.CloseHandle(handle)
                u.CloseDesktop(desk)


if __name__=="__main__":
    run(*sys.argv[1:])
