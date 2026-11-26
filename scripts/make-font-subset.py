# -*- coding: utf-8 -*-
"""Generate a Noto Sans CJK SC subset covering every character used by the app."""
import glob, sys, subprocess, os

pkg = sys.argv[1]
src = sys.argv[2]
chars = set(chr(i) for i in range(0x20, 0x7f))
for c in "，。、；：？！“”‘’（）《》〈〉【】·—…￥％＃＆＠～²³¹⁰⁻×℃":
    chars.add(c)
for p in glob.glob(src + '/*.cpp') + glob.glob(src + '/*.h'):
    try:
        chars.update(ch for ch in open(p, encoding='utf-8').read() if ord(ch) > 127)
    except Exception:
        pass
cf = '/tmp/pt-chars.txt'
open(cf, 'w', encoding='utf-8').write(''.join(sorted(chars)))
print('CHARS:', len(chars))

base = '/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc'
if not os.path.exists(base):
    print('NO FONT'); sys.exit(1)
for w in ('Regular', 'Bold'):
    f = '/usr/share/fonts/opentype/noto/NotoSansCJK-%s.ttc' % w
    if not os.path.exists(f):
        f = base
    out = os.path.join(pkg, 'fonts', 'NotoSansSC-%s.otf' % w)
    subprocess.run([sys.executable, '-m', 'fontTools.subset', f,
                    '--font-number=2', '--text-file=' + cf,
                    '--output-file=' + out, '--layout-features=*',
                    '--no-hinting', '--desubroutinize', '--name-IDs=*'],
                   check=False)
    print('FONT:', out, os.path.getsize(out) if os.path.exists(out) else 'FAILED')
