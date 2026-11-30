"""Flutter(左)と Web(右)の画像を並べ、明るさの簡単な数字も出す。使い方: .venv/bin/python compare.py"""
import json, sys
from pathlib import Path
from PIL import Image, ImageStat

d = Path(__file__).parent / 'patched'
out = {}
for f in sorted(d.glob('flutter_*.png')):
    key = f.name[len('flutter_'):-4]
    w = d / f'web_{key}.png'
    if not w.exists():
        continue
    a, b = Image.open(f).convert('RGB'), Image.open(w).convert('RGB')
    canvas = Image.new('RGB', (a.width + b.width + 8, max(a.height, b.height)), (255, 0, 0))
    canvas.paste(a, (0, 0)); canvas.paste(b, (a.width + 8, 0))
    canvas.save(d / f'side_{key}.png')
    def stats(im):
        g = im.convert('L')
        hist = g.histogram()
        bright = sum(hist[100:])
        return {'mean': round(ImageStat.Stat(g).mean[0], 2), 'pixels_over_100': bright}
    out[key] = {'flutter': stats(a), 'web': stats(b)}
print(json.dumps(out, indent=1))
