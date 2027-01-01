"""Opens the built app on Windows, uses it like a person would and takes
pictures. Used by the GitHub workflow.  python tool/try.py <exe> <folder>"""
import ctypes, os, shutil, subprocess, sys, time
from ctypes import wintypes
from PIL import ImageGrab

exe, out = sys.argv[1], os.path.abspath(sys.argv[2])
os.makedirs(out, exist_ok=True)
user = ctypes.windll.user32
user.SetProcessDPIAware()
timings = os.path.join(out, 'timings.txt')
log = open(os.path.join(out, 'log.txt'), 'w')
app = subprocess.Popen([exe], env={**os.environ, 'SIM_TIMINGS': timings}, stdout=log, stderr=log)
window = 0
for _ in range(60):
    time.sleep(.5)
    window = user.FindWindowW(None, 'iPhone Simulator')
    if window and user.IsWindowVisible(window): break
print('window', window, 'still running', app.poll() is None)
time.sleep(4)
if len(sys.argv) > 3:
    w, h = map(int, sys.argv[3].split('x'))
    user.MoveWindow(window, 0, 0, w, h, True); time.sleep(1)
user.SetForegroundWindow(window)
area = wintypes.RECT(); user.GetClientRect(window, ctypes.byref(area))
origin = wintypes.POINT(0, 0); user.ClientToScreen(window, ctypes.byref(origin))
W, H = area.right, area.bottom
# The same sums as _stage in lib/shell.dart
k = min(1, (W - 20) / 442, (H - 78) / 908)
left, top = (W - 436 * k) / 2 + 17 * k, 66 + (H - 78 - 908 * k) / 2 + 17 * k
at = lambda x, y: (int(origin.x + left + x * k), int(origin.y + top + y * k))
def mouse(flag): user.mouse_event(flag, 0, 0, 0, 0)
def tap(x, y, wait=.9):
    user.SetCursorPos(*at(x, y)); time.sleep(.05); mouse(2); time.sleep(.1); mouse(4); time.sleep(wait)
def drag(x, y, x2, y2, wait=.9, up=True):
    user.SetCursorPos(*at(x, y)); time.sleep(.05); mouse(2)
    for i in range(1, 16): user.SetCursorPos(*at(x + (x2 - x) * i / 15, y + (y2 - y) * i / 15)); time.sleep(.016)
    if up: mouse(4)
    time.sleep(wait)
def shot(name):
    ImageGrab.grab((origin.x, origin.y, origin.x + W, origin.y + H)).save(os.path.join(out, name + '.png')); print(name, app.poll())
def key(code, up=None):
    scan = user.MapVirtualKeyW(code, 0)
    if up is not True: user.keybd_event(code, scan, 0, 0)
    if up is None: time.sleep(.04)
    if up is not False: user.keybd_event(code, scan, 2, 0); time.sleep(.05)
def typed(text):
    for c in text: key(ord(c))
print('size', W, H, 'scale', k)
shot('1-welcome')
tap(200, 570); typed('SAMM'); key(8); time.sleep(.3)
shot('2-typing'); tap(200, 636, 1.5); shot('3-learn')
for n, x in enumerate((130, 200, 270, 340, 60)): tap(x, 809); shot('4-tab%d' % n)
drag(200, 600, 200, 300); shot('5-scrolled')
drag(60, 809, 125, 809, .2, up=False); shot('6-held'); mouse(4); time.sleep(1)
key(0x11, False); key(0x53); key(0x11, True)
time.sleep(1.5); shot('7-screenshot')
drag(200, 868, 200, 500, 1.2); shot('8-home')
# Pictures of the whole window, sharp enough for a phone
def whole():
    key(0x11, False); key(0x10, False); key(0x53); key(0x10, True); key(0x11, True); time.sleep(4.5)
def combo(code): key(0x11, False); key(0x10, False); key(code); key(0x10, True); key(0x11, True); time.sleep(1.2)
def press(x, y):  # a place in the window itself
    user.SetCursorPos(int(origin.x + x), int(origin.y + y)); time.sleep(.05); mouse(2); time.sleep(.1); mouse(4); time.sleep(.8)
def model(row):
    press(W / 2 - 100, 33)
    if row is not None: press(W / 2, 62 + 6 + 38 * row + 19); time.sleep(.8)
time.sleep(4); whole()                      # home screen
tap(60, 120, 1.2); tap(340, 809)
drag(200, 700, 200, 200); drag(200, 700, 200, 200, 1.5)
user.SetCursorPos(*at(200, 700)); mouse(2); time.sleep(1.2); mouse(4); time.sleep(4)  # sample progress
shot('a-sample'); drag(200, 250, 200, 760); drag(200, 250, 200, 760, 1.5)
tap(60, 809); drag(200, 250, 200, 760); drag(200, 250, 200, 760, 1.5)
for x in (60, 130, 200, 270, 340): tap(x, 809, 1.2); whole()
tap(130, 809); tap(200, 590, 1.2); drag(60, 541, 130, 541, .5, up=False); whole(); mouse(4); time.sleep(.5); tap(38, 90, 1)
tap(60, 809); model(None); whole(); press(W / 2, H - 6)
combo(0x41); whole(); combo(0x41)          # dark
combo(0x48); tap(200, 790, 1.2); whole(); combo(0x48); tap(60, 120, 1.2)
def resize(w, h):
    global W
    user.MoveWindow(window, 0, 0, w, h, True); time.sleep(1)
    user.GetClientRect(window, ctypes.byref(area)); W = area.right
    origin.x = origin.y = 0; user.ClientToScreen(window, ctypes.byref(origin))
resize(1000, 560); press(W / 2 + 81, 33); whole(); press(W / 2 + 81, 33)   # on its side
resize(560, 760); model(2); whole()
print('still running', app.poll() is None)
app.kill()
for root, _, files in os.walk(os.path.expanduser('~/Downloads')):
    for f in files:
        if f.startswith('Simulator '): shutil.move(os.path.join(root, f), os.path.join(out, f.replace(' ', '-')))
