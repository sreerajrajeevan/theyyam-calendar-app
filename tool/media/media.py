"""Media pipeline for real Theyyam photos (runs in GitHub Actions).

  python tool/media/media.py sheets   -> out/sheets/*.jpg contact sheets of candidates
  python tool/media/media.py build    -> assets/photos/* from tool/media/selection.json

All photos come from Wikimedia Commons under free licences (CC BY, CC BY-SA,
CC0, public domain, FAL). Credits are written to assets/photos/credits.json and
shown in the app.
"""
import io
import json
import os
import sys
import time
import urllib.request

from PIL import Image, ImageDraw, ImageFont, ImageOps

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
UA = 'TheyyamCalendarApp/2.0 (https://www.theyyamcalendar.in; media pipeline)'


def fetch(url, tries=4):
    for k in range(tries):
        try:
            req = urllib.request.Request(url, headers={'User-Agent': UA})
            with urllib.request.urlopen(req, timeout=60) as r:
                return r.read()
        except Exception as e:  # noqa: BLE001
            if k == tries - 1:
                raise
            time.sleep(2 + 3 * k)


def thumb_url(u, width):
    # Commons thumb URLs look like .../thumb/a/ab/Name.jpg/1280px-Name.jpg
    if '/thumb/' in u and '/1280px-' in u:
        return u.replace('/1280px-', f'/{width}px-')
    return u


def sheets():
    cand = json.load(open(os.path.join(HERE, 'candidates.json')))
    start = int(os.environ.get('SHEET_START', '0'))
    cand = [c for c in cand if c['i'] >= start]
    out = os.path.join(ROOT, 'out', 'sheets')
    os.makedirs(out, exist_ok=True)
    per, cols, cw, ch = 30, 6, 260, 300
    font = ImageFont.load_default(size=22)
    for s in range(0, len(cand), per):
        batch = cand[s:s + per]
        rows = (len(batch) + cols - 1) // cols
        sheet = Image.new('RGB', (cols * cw, rows * ch), (20, 6, 8))
        d = ImageDraw.Draw(sheet)
        for j, r in enumerate(batch):
            x, y = (j % cols) * cw, (j // cols) * ch
            try:
                im = Image.open(io.BytesIO(fetch(thumb_url(r['u'], 330)))).convert('RGB')
                im = ImageOps.contain(im, (cw - 8, ch - 36))
                sheet.paste(im, (x + (cw - im.width) // 2, y + 4))
            except Exception as e:  # noqa: BLE001
                d.text((x + 10, y + 100), 'ERR', fill=(255, 0, 0), font=font)
            d.text((x + 6, y + ch - 30), f"#{r['i']} {r['role'].split(':', 1)[1][:16]}", fill=(255, 220, 120), font=font)
        sheet.save(os.path.join(out, f'sheet_{start}_{s // per:02d}.jpg'), quality=80)
        print('sheet', s // per, flush=True)


def build():
    sel = json.load(open(os.path.join(HERE, 'selection.json')))
    cand = {c['i']: c for c in json.load(open(os.path.join(HERE, 'candidates.json')))}
    only = [x for x in os.environ.get('ONLY', '').split(',') if x]
    if only:  # rebuild just these photos into out/partial (merged into the app by hand)
        sel['photos'] = [p for p in sel['photos'] if p['id'] in only]
        out = os.path.join(ROOT, 'out', 'partial')
    else:
        out = os.path.join(ROOT, 'assets', 'photos')
    os.makedirs(out, exist_ok=True)
    credits = {}
    remover = None
    for item in sel['photos']:
        c = cand[item['i']]
        name = item['id']
        raw = fetch(thumb_url(c['u'], 1280))
        im = Image.open(io.BytesIO(raw))
        im = ImageOps.exif_transpose(im).convert('RGB')
        if 'crop' in item:  # [left, top, right, bottom] as fractions
            l, t, r_, b = item['crop']
            im = im.crop((int(l * im.width), int(t * im.height), int(r_ * im.width), int(b * im.height)))
        im.thumbnail((1080, 1440))
        im.save(os.path.join(out, f'{name}.webp'), 'WEBP', quality=80, method=6)
        if item.get('cutout'):
            if remover is None:
                from rembg import new_session, remove
                session = new_session('birefnet-general')
                remover = lambda x: remove(x, session=session)  # noqa: E731
            cut = remover(im)
            bbox = cut.getbbox()
            cut.save(os.path.join(out, f'{name}_cut.webp'), 'WEBP', quality=82, method=6)
            print('cutout', name, bbox, flush=True)
        credits[name] = {
            'title': c['t'],
            'author': c['a'] or 'Unknown',
            'license': c['l'],
            'source': 'https://commons.wikimedia.org/wiki/File:' + c['t'].replace(' ', '_'),
        }
        print('photo', name, im.size, flush=True)
    if only:
        json.dump(credits, open(os.path.join(out, 'credits.json'), 'w'), ensure_ascii=False, indent=1)
        return
    manifest = {
        'credits': credits,
        'theyyams': sel.get('theyyams', {}),
        'heroes': sel.get('heroes_order') or [p['id'] for p in sel['photos'] if p.get('cutout')],
        'gallery': sel.get('gallery', []),
    }
    json.dump(manifest, open(os.path.join(out, 'photos.json'), 'w'), ensure_ascii=False, indent=1)


if __name__ == '__main__':
    {'sheets': sheets, 'build': build}[sys.argv[1]]()
