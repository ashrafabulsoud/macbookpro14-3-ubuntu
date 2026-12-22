#!/usr/bin/python3 -I
"""Check the Mac shortcut rules on a fake keyboard. Run with: sudo ./install.sh mac-keys-test

A uinput keyboard (1234:5678) types each shortcut; keyd's output is read and
kept away from the desktop, so nothing reaches any app.
"""
import fcntl, glob, os, runpy, select, struct, subprocess, sys, time

KEY = dict(esc=1, i=23, o=24, enter=28, j=36, dot=52, r=19, p=25, g=34, y=21, u=22, minus=12, equal=13, backspace=14, tab=15, q=16, w=17, e=18, t=20, lbr=26, rbr=27, ctrl=29,
           a=30, s=31, d=32, f=33, h=35, k=37, grave=41, shift=42, z=44, x=45, c=46, v=47, b=48, n=49, m=50,
           comma=51, alt=56, space=57, f4=62, f11=87, sysrq=99, home=102, up=103, pageup=104, left=105,
           right=106, end=107, down=108, pagedown=109, delete=111, cmd=125, fn=464, l=38, one=2, three=4, four=5, zero=11)
KEY['rshift'], KEY['rctrl'], KEY['ralt'], KEY['rcmd'] = 54, 97, 100, 126
NAME = {v: k for k, v in KEY.items()}
MODS = {'ctrl': 'C', 'rctrl': 'C', 'shift': 'S', 'rshift': 'S', 'alt': 'A', 'ralt': 'A', 'cmd': 'M', 'rcmd': 'M'}
EV = struct.Struct('llHHi')

# shortcut: (in an app, in a terminal[, in Files]). '' means it must do nothing.
# Files is like an app unless given.
CASES = {
    'cmd c': ('C-c', 'C-S-c'), 'cmd v': ('C-v', 'C-S-v'), 'cmd x': ('C-x', ''),
    'cmd z': ('C-z', ''), 'cmd shift z': ('C-S-z', ''), 'cmd a': ('C-a', 'C-S-a'), 'cmd s': ('C-s', ''),
    'cmd d': ('C-d', ''), 'cmd t': ('C-t', 'C-S-t'), 'cmd w': ('C-w', 'C-S-w'), 'cmd n': ('C-n', 'C-S-n'),
    'cmd f': ('C-f', 'C-S-f'), 'cmd k': ('C-k', 'C-S-k'), 'cmd q': ('A-f4', 'C-S-q'),
    'cmd h': ('M-h', 'M-h'), 'cmd m': ('M-h', 'M-h'), 'cmd space': ('M-space', 'M-space'),
    'cmd tab': ('M-tab', 'M-tab'), 'cmd grave': ('M-grave', 'M-grave'),
    'cmd left': ('home', 'home'), 'cmd right': ('end', 'end'), 'cmd shift left': ('S-home', 'S-home'),
    'cmd up': ('C-home', 'S-home', 'A-up'), 'cmd down': ('C-end', 'S-end', 'A-down'),
    'cmd backspace': ('home S-end backspace', 'C-e C-u', 'delete'), 'cmd lbr': ('A-left', ''), 'cmd one': ('A-one', 'A-one'),
    'cmd equal': ('C-equal', 'C-S-equal'), 'cmd minus': ('C-minus', 'C-minus'), 'cmd zero': ('C-zero', 'C-zero'),
    'cmd comma': ('C-comma', 'C-comma'),
    'cmd shift three': ('S-sysrq', 'S-sysrq'), 'cmd shift four': ('sysrq', 'sysrq'),
    'cmd shift lbr': ('C-pageup', 'C-pageup'), 'cmd shift rbr': ('C-pagedown', 'C-pagedown'),
    'cmd ctrl f': ('f11', 'f11'), 'cmd ctrl q': ('M-l', 'M-l'),
    'alt left': ('C-left', 'A-b'), 'alt right': ('C-right', 'A-f'), 'alt shift left': ('C-S-left', None),
    'alt backspace': ('C-backspace', 'A-backspace'), 'alt f': ('A-f', 'A-f'),
    'cmd e': ('C-e', ''), 'cmd shift d': ('C-S-d', ''),
    'cmd i': ('C-i', '', 'A-enter'), 'cmd o': ('C-o', '', 'A-down'), 'cmd r': ('C-r', ''), 'cmd p': ('C-p', ''),
    'cmd l': ('C-l', ''), 'cmd g': ('C-g', ''), 'cmd shift g': ('C-S-g', ''), 'cmd b': ('C-b', ''), 'cmd u': ('C-u', ''),
    'cmd shift n': ('C-S-n', None), 'cmd shift t': ('C-S-t', 'C-S-A-t'), 'cmd enter': ('C-enter', ''),
    'cmd shift q': ('C-A-delete', 'C-A-delete'), 'cmd ctrl space': ('C-dot', None),
    'cmd alt left': ('C-pageup', 'C-pageup'), 'cmd alt right': ('C-pagedown', 'C-pagedown'), 'cmd alt i': ('C-S-i', None),
    'ctrl a': ('home', 'C-a'), 'ctrl e': ('end', 'C-e'), 'ctrl k': ('S-end delete', 'C-k'), 'ctrl z': ('C-z', 'C-z'),
    'ctrl c': ('C-c', 'C-c'), 'ctrl d': ('delete', 'C-d'), 'ctrl left': ('C-A-left', 'C-A-left'),
    'ctrl up': ('M-space', 'M-space'), 'fn': ('C-space', 'C-space'), 'fn hold': ('', ''), 'fn a': ('a', 'a'),
    'shift a': ('S-a', 'S-a'), 'c': ('c', 'c'), 'rcmd c': ('C-c', 'C-S-c'),
}


def fake_keyboard():
    fd = os.open('/dev/uinput', os.O_WRONLY | os.O_NONBLOCK)
    fcntl.ioctl(fd, 0x40045564, 1)
    for code in [*range(1, 128), KEY['fn']]:
        fcntl.ioctl(fd, 0x40045565, code)
    fcntl.ioctl(fd, 0x405c5503, struct.pack('HHHH80sI', 3, 0x1234, 0x5678, 1, b'mac-keys test keyboard', 0))
    fcntl.ioctl(fd, 0x5501)
    return fd


def keyd_output():
    for path in glob.glob('/sys/class/input/event*/device/name'):
        if open(path).read().strip() == 'keyd virtual keyboard':
            fd = os.open('/dev/input/' + path.split('/')[4], os.O_RDONLY | os.O_NONBLOCK)
            fcntl.ioctl(fd, 0x40044590, 1)
            return fd
    sys.exit('keyd is not running')


def send(fd, code, value):
    os.write(fd, EV.pack(0, 0, 1, code, value) + EV.pack(0, 0, 0, 0, 0))
    time.sleep(0.004)


def read(fd):
    held, out = set(), []
    while select.select([fd], [], [], 0.025)[0]:
        data = os.read(fd, EV.size * 64)
        for i in range(0, len(data), EV.size):
            _, _, kind, code, value = EV.unpack_from(data, i)
            if kind != 1 or value == 2:
                continue
            name = NAME.get(code, str(code))
            if name in MODS:
                (held.add if value else held.discard)(MODS[name])
            elif value:
                out.append('-'.join([m for m in 'CASM' if m in held] + [name]))
    return ' '.join(out), held


def norm(text):
    return ' '.join('-'.join(sorted(p.split('-')[:-1]) + p.split('-')[-1:]) for p in text.split())


focus = runpy.run_path('/usr/local/lib/mac-keys/mac-keys-focus')
keyboard = fake_keyboard()
time.sleep(0.6)
output = keyd_output()
failed = total = 0
for column, mode in enumerate((b'a', b't', b'f')):
    # Directly, not through the service: the desktop may be using that right now.
    subprocess.run([focus['KEYD'], 'bind', *focus['MODES'][mode]], check=True, stdout=subprocess.DEVNULL)
    time.sleep(0.2)
    read(output)
    for keys, wanted in CASES.items():
        want = wanted[column] if column < len(wanted) else wanted[0]
        if want is None:
            continue
        codes = [KEY[k] for k in keys.split() if k != 'hold']
        for c in codes:
            send(keyboard, c, 1)
        if 'hold' in keys:
            time.sleep(0.4)
        for c in reversed(codes):
            send(keyboard, c, 0)
        got, stuck = read(output)
        total += 1
        if norm(got) != norm(want) or stuck:
            failed += 1
            print(f"FAIL {['app', 'terminal', 'Files'][column]}: {keys}: wanted '{want}', got '{got}'" + (f', stuck {stuck}' if stuck else ''))
print(f'{total - failed} of {total} shortcuts correct')
sys.exit(bool(failed))
