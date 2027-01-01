"""Opens the built app on Windows, uses it like a person would and takes
pictures. Used by the GitHub workflow.  python tool/try.py <exe> <folder>

Checks that the window takes the shape of every device, and that nothing shows
past the edge of the phone's screen, at the display scales people use."""
import ctypes, glob, math, os, shutil, struct, subprocess, sys, time
from ctypes import byref, wintypes
from PIL import ImageGrab

exe, out = sys.argv[1], os.path.abspath(sys.argv[2])
os.makedirs(out, exist_ok=True)
user = ctypes.windll.user32
user.SetProcessDpiAwarenessContext(ctypes.c_void_p(-4))  # real pixels
problems = []
def check(name, fine, *details):
    print('ok  ' if fine else 'BAD ', name, *details, flush=True)
    if not fine: problems.append(name)

# --- The display -----------------------------------------------------------

def modes():
    found, i, mode = {}, 0, ctypes.create_string_buffer(220)
    struct.pack_into('<H', mode, 68, 220)
    while user.EnumDisplaySettingsW(None, i, mode):
        found[struct.unpack_from('<II', mode, 172)] = bytes(mode); i += 1
    return found

def resolution(most):
    sizes = {k: v for k, v in modes().items() if k[0] <= most[0] and k[1] <= most[1]}
    best = max(sizes, key=lambda k: k[0] * k[1])
    print('display', best, 'of', sorted(sizes), 'answer', user.ChangeDisplaySettingsW(sizes[best], 0))
    time.sleep(2)

STEPS = [100, 125, 150, 175, 200, 225, 250, 300, 350, 400, 450, 500]
def scales(to=None):
    """The display scales Windows allows here. Switches to one of them."""
    n, m = wintypes.UINT(), wintypes.UINT()
    user.GetDisplayConfigBufferSizes(2, byref(n), byref(m))
    paths = ctypes.create_string_buffer(72 * n.value)
    user.QueryDisplayConfig(2, byref(n), paths, byref(m), ctypes.create_string_buffer(64 * m.value), None)
    source = struct.unpack_from('<IiI', paths)
    info = ctypes.create_string_buffer(struct.pack('<iIIiI', -3, 32, *source), 32)
    if user.DisplayConfigGetDeviceInfo(info): return [100]
    least, _, most = struct.unpack_from('<iii', info, 20)
    if to:
        change = ctypes.create_string_buffer(struct.pack('<iIIiIi', -4, 24, *source, STEPS.index(to) + least), 24)
        print('scale', to, 'answer', user.DisplayConfigSetDeviceInfo(change)); time.sleep(2)
    return STEPS[:most - least + 1]

# --- The simulator ---------------------------------------------------------

app = window = None
log = os.path.join(out, 'timings.txt')
def start():
    global app, window
    if os.path.exists(log): os.remove(log)
    with open(os.path.join(out, 'log.txt'), 'a') as f:
        app = subprocess.Popen([exe], env={**os.environ, 'SIM_LOG': log}, stdout=f, stderr=f)
    for _ in range(80):
        time.sleep(.25)
        window = user.FindWindowW(None, 'iPhone Simulator')
        if window and user.IsWindowVisible(window): break
    time.sleep(3)
    user.SetForegroundWindow(window)
def stop():
    app.kill(); app.wait(); time.sleep(.5)

def client():
    """The inside of the window on the screen: left, top, width, height"""
    area, at = wintypes.RECT(), wintypes.POINT(0, 0)
    user.GetClientRect(window, byref(area)); user.ClientToScreen(window, byref(at))
    return at.x, at.y, area.right, area.bottom
def phone():
    """Where the app says the phone's screen is: left, top, pixels per point and per unit"""
    with open(log) as f: return [float(v) for v in [l for l in f if l.startswith('phone')][-1].split()[1:]]
def at(x, y):
    left, top, k, _ = phone(); ox, oy, _, _ = client()
    return int(ox + left + x * k), int(oy + top + y * k)
def mouse(flag): user.mouse_event(flag, 0, 0, 0, 0)
def press(x, y, wait=.9):
    user.SetCursorPos(int(x), int(y)); time.sleep(.05); mouse(2); time.sleep(.1); mouse(4); time.sleep(wait)
def tap(x, y, wait=.9): press(*at(x, y), wait)
def move(a, b, steps=15):
    user.SetCursorPos(*a); time.sleep(.05); mouse(2)
    for i in range(1, steps + 1):
        user.SetCursorPos(*(int(p + (q - p) * i / steps) for p, q in zip(a, b))); time.sleep(.016)
def drag(x, y, x2, y2, wait=.9, up=True):
    global held
    move(at(x, y), at(x2, y2)); held = not up
    if up: mouse(4)
    time.sleep(wait)
def release(wait=.5):
    global held
    mouse(4); held = False; time.sleep(wait)
def key(code, up=None):
    scan = user.MapVirtualKeyW(code, 0)
    if up is not True: user.keybd_event(code, scan, 0, 0)
    if up is None: time.sleep(.04)
    if up is not False: user.keybd_event(code, scan, 2, 0); time.sleep(.05)
def combo(code, shift=True, wait=1.2):
    held = [0x11, 0x10] if shift else [0x11]
    for k in held: key(k, False)
    key(code)
    for k in held: key(k, True)
    time.sleep(wait)
def bar(x, wait=1.2):
    """Clicks in the toolbar, x units from its middle"""
    ox, oy, w, _ = client(); unit = phone()[3]
    press(ox + w / 2 + x * unit, oy + 33 * unit, wait)
def rotate(): bar(81)
def model(row):
    bar(-100, .6); ox, oy, w, _ = client(); unit = phone()[3]
    press(ox + w / 2, oy + (62 + 6 + 38 * row + 19) * unit, 1.4)
held = False  # the mouse is down, and has to stay where it is
def shot(name):
    if not held: user.SetCursorPos(0, 0); time.sleep(.15)
    x, y, w, h = client()
    image = ImageGrab.grab((x, y, x + w, y + h)).convert('RGB')
    image.save(os.path.join(out, name + '.png')); return image
def whole(): combo(0x53, wait=4.5)

SIZES = {'pro': (402, 874, 62), 'max': (440, 956, 62), 'pad': (834, 1210, 30)}
def shape(name, kind, wide=False):
    """Takes a picture. The phone fills the window, and its edge is black all
    around the screen: nothing of the app shows past it."""
    image = shot(name)
    w, h, r = SIZES[kind]
    if wide: w, h = h, w
    left, top, k, unit = phone(); _, _, cw, ch = client()
    room = [round(v / unit, 1) for v in (left - 17 * k, cw - left - (w + 17) * k, ch - top - (h + 17) * k)]
    check(name + ' fills the window', max(room) < 19 or cw / unit < 340, 'client', (cw, ch), 'scale', round(k / unit, 3), 'room', room)
    bad = []
    for beyond in (1.5, min(3, 9 * k), min(6, 9 * k)):  # pixels outside the screen
        d = beyond / k; R = r + d
        points = [(x, y) for x in range(r, w - r, 3) for y in (-d, h + d)] + [(x, y) for y in range(r, h - r, 3) for x in (-d, w + d)]
        for cx, cy, turn in ((r, r, 180), (w - r, r, 270), (w - r, h - r, 0), (r, h - r, 90)):
            points += [(cx + R * math.cos(math.radians(turn + a)), cy + R * math.sin(math.radians(turn + a))) for a in range(0, 91, 2)]
        for x, y in points:
            color = image.getpixel((int(left + x * k), int(top + y * k)))
            if max(color) > 60: bad.append((beyond, round(x), round(y), color))
    check(name + ' has clean edges', not bad, len(bad), bad[:4])

# --- What a person does ----------------------------------------------------

resolution((2560, 1600))
start()
print('window', window, 'still running', app.poll() is None, 'client', client(), 'phone', phone())
shot('1-welcome')
tap(200, 570)
for c in 'SAMM': key(ord(c))
key(8); time.sleep(.3); shot('2-typing'); tap(200, 636, 1.5)
shape('3-learn', 'pro')
for n, x in enumerate((130, 200, 270, 340, 60)): tap(x, 809); shape('4-tab%d' % n, 'pro')
drag(200, 600, 200, 300); shape('5-scrolled', 'pro')
drag(60, 809, 125, 809, .2, up=False); shot('6-held'); release(1)
shutil.copy(log, os.path.join(out, 'frames.txt'))

# Every device, both ways up. The window follows.
before = client()
for row, kind in ((1, 'max'), (2, 'pad'), (0, 'pro')):
    model(row); shape('7-' + kind, kind)
    rotate(); shape('7-' + kind + '-wide', kind, True); rotate()
check('back to the first size', client()[2:] == before[2:], before, client())
# Dragging an edge keeps the shape, and the next device keeps the scale
x, y, w, h = client()
move((x + w + 2, y + h // 2), (x + w * 3 // 4, y + h // 2)); mouse(4); time.sleep(1.2)
shape('8-smaller', 'pro'); small = phone()[2]
model(1); shape('8-smaller-max', 'max'); check('same scale', abs(phone()[2] - small) < .01, small, phone()[2])
user.ShowWindow(window, 3); time.sleep(1.5); shot('8-maximized'); model(2); shot('8-maximized-pad')
user.ShowWindow(window, 9); time.sleep(1.5); shape('8-restored-pad', 'pad'); model(0)
x, y, w, h = client()
move((x + w + 2, y + h + 2), (x + w * 3, y + h * 3)); mouse(4); time.sleep(1.2); shape('8-largest', 'pro')

# Pictures of the whole window, sharp enough for a phone
drag(200, 868, 200, 700, .3, up=False); whole(); release()
combo(0x48); whole(); tap(60, 120, 1.2); tap(340, 809)
drag(200, 700, 200, 200); drag(200, 700, 200, 200, 1.5)
user.SetCursorPos(*at(200, 700)); mouse(2); time.sleep(1.2); mouse(4); time.sleep(4)  # sample progress
drag(200, 250, 200, 760); drag(200, 250, 200, 760, 1.5)
tap(60, 809); drag(200, 250, 200, 760); drag(200, 250, 200, 760, 1.5)
for x in (60, 130, 200, 270, 340): tap(x, 809, 1.2); whole()
tap(130, 809); tap(200, 590, 1.2); drag(60, 541, 130, 541, .5, up=False); whole(); release(); tap(38, 90, 1)
tap(60, 809); bar(-100); whole(); bar(-100)
combo(0x41); whole(); combo(0x41)          # dark
combo(0x48); tap(200, 790, 1.2); whole(); combo(0x48); tap(60, 120, 1.2)
rotate(); whole(); rotate(); model(1); whole(); model(2); whole(); rotate(); whole(); rotate(); model(0)
print('still running', app.poll() is None); stop()

# The edges again at every display scale
allowed = scales(); print('scales', allowed)
for percent in allowed:
    scales(percent); start(); unit = phone()[3]
    check('scale %d' % percent, abs(unit * 100 - percent) < 1, unit)
    shape('9-%d-pro' % percent, 'pro')
    drag(200, 868, 200, 640, .4, up=False); shape('9-%d-held' % percent, 'pro'); release()
    shape('9-%d-home' % percent, 'pro'); tap(60, 120, 1.2)
    rotate(); shape('9-%d-wide' % percent, 'pro', True); rotate()
    model(2); shape('9-%d-pad' % percent, 'pad'); model(0); stop()
# Changing it while the simulator is open, as a move to another screen does
scales(100); start(); shape('9-live-100', 'pro')
for percent in (allowed[-1], 100):
    scales(percent); shape('9-live-to-%d' % percent, 'pro')
    _, top, _, tall = client(); work = wintypes.RECT(); user.SystemParametersInfoW(48, 0, byref(work), 0)
    check('on the screen', top + tall <= work.bottom, top + tall, work.bottom)
stop()
with open(os.path.join(out, 'log.txt'), encoding='utf-8', errors='replace') as f: missing = f.read().count('Frame bounds')
# Impeller loses a few in single frames of an animation. On a screen that stands
# still it would be hundreds.
check('letters', missing < 100, missing, 'missing')

for f in glob.glob(os.path.expanduser('~/Downloads/**/Simulator *'), recursive=True):
    shutil.move(f, os.path.join(out, os.path.basename(f).replace(' ', '-')))
print('PROBLEMS:' if problems else 'All fine.', *problems, sep='\n  ')
with open(os.path.join(out, 'problems.txt'), 'w') as f: f.write('\n'.join(problems))
