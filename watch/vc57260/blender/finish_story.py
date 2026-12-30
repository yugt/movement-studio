"""Finishing of the story film: black title card, the film frames with story.json's fades, black end card. No text is ever drawn on a film frame.
/usr/bin/python3 finish_story.py FRAMES_DIR OUT_DIR [PART PARTS]     writes OUT_DIR/f0001.png.. (card, film, card); PART 0..PARTS-1 for parallel runs
/usr/bin/python3 finish_story.py --selftest
Chapter transitions are the fades story.json asks for (dip through black). env STORY=path uses another story.json."""
import json, os, shutil, sys, tempfile
from PIL import Image, ImageChops, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__))
W, H = 480, 854
FONT = lambda s: ImageFont.truetype('/usr/share/fonts/google-droid/DroidSansFallback.ttf', s)
CARD_FADE = .5
# (seconds, [(text, size, y of the centre, colour)])
HEAD_CARD = (3.5, [('江诗丹顿 57260', 44, 386, (245, 243, 238)), ('一位藏家的委托，三位制表师，八年', 22, 450, (190, 194, 202))])
END_CARD = (5.0, [('57 项功能，260 周年', 36, 350, (245, 243, 238)), *[(x, 20, y, (160, 165, 174)) for x, y in (('艺术重建，非官方影片。', 424), ('部分结构与传动为推测，', 456), ('部分镜头经过加速或放慢。', 488))]])

clip = lambda x: max(0., min(1., x))
load = lambda: json.load(open(os.environ.get('STORY') or HERE+'/story.json'))

def gains(story):
    """brightness of every film frame, in order: 1 = untouched; the first frame of a fade in and the last of a fade out are black"""
    fps, out = story.get('fps', 30), []
    for s in story['shots']:
        if round(s['start']*fps) != len(out): raise SystemExit(f'shot {s["id"]} does not start where the previous one ends')
        n = round(s['dur']*fps); fi, fo = s.get('fade_in') or 0, s.get('fade_out') or 0
        for i in range(n):
            k = 1.
            if fi: k = min(k, clip(i/fps/fi))
            if fo: k = min(k, clip((n-1-i)/fps/fo))
            out.append(k)
    return out

def card_items(card):
    d = ImageDraw.Draw(Image.new('RGB', (W, H)))
    return [(t, FONT(size), (W/2, y), col, d.textbbox((W/2, y), t, font=FONT(size), anchor='mm')) for t, size, y, col in card[1]]

def card_faults(items):
    bad = []
    for i, (t, _f, _xy, _c, b) in enumerate(items):
        if b[0] < 20 or b[1] < 20 or b[2] > W-20 or b[3] > H-20: bad.append(f'"{t}" outside the safe area {b}')
        for u, _g, _p, _d, c in items[:i]:
            if b[0] < c[2] and c[0] < b[2] and b[1] < c[3] and c[1] < b[3]: bad.append(f'"{t}" overlaps "{u}"')
    return bad

def card_frame(card, i, fps):
    n = round(card[0]*fps); k = clip(min(i, n-1-i)/fps/CARD_FADE); im = Image.new('RGB', (W, H)); d = ImageDraw.Draw(im); items = card_items(card)
    if card_faults(items): raise SystemExit(card_faults(items)[0])
    for t, f, xy, col, _b in items: d.text(xy, t, font=f, anchor='mm', fill=tuple(round(c*k) for c in col))
    return im

def finish(src, out, story, part=0, parts=1):
    """-> number of frames of the whole output"""
    fps = story.get('fps', 30); g = gains(story); a, b = round(HEAD_CARD[0]*fps), round(END_CARD[0]*fps); total = a+len(g)+b
    os.makedirs(out, exist_ok=True)
    if os.path.samefile(src, out): raise SystemExit('OUT_DIR must differ from FRAMES_DIR')
    for n in range(part+1, total+1, parts):
        dst = f'{out}/f{n:04d}.png'
        if n <= a: card_frame(HEAD_CARD, n-1, fps).save(dst, compress_level=1); continue
        if n > a+len(g): card_frame(END_CARD, n-1-a-len(g), fps).save(dst, compress_level=1); continue
        f = n-a; path = f'{src}/f{f:04d}.png'
        if g[f-1] >= 1: shutil.copyfile(path, dst)                       # untouched: the very same file
        else:
            im = Image.open(path).convert('RGB'); Image.blend(Image.new('RGB', im.size), im, g[f-1]).save(dst, compress_level=1)
    return total

def selftest():
    for card in (HEAD_CARD, END_CARD):
        assert not card_faults(card_items(card)), card_faults(card_items(card))
    assert card_faults(card_items((1, [('超出画面'*20, 30, 240, (255,)*3)]))), 'a too wide line must be reported'
    assert card_faults(card_items((1, [('重叠', 30, 240, (255,)*3), ('重叠', 30, 250, (255,)*3)]))), 'an overlap must be reported'
    story = load(); g = gains(story); fps = story.get('fps', 30)
    for s in story['shots']:
        mid = round(s['start']*fps)+round(s['dur']*fps)//2; assert g[mid] == 1, f'shot {s["id"]}: its middle frame would be changed'
    toy = dict(fps=30, shots=[dict(id='01', start=0, dur=1, fade_in=.2), dict(id='02', start=1, dur=1, fade_out=.2)])
    with tempfile.TemporaryDirectory(dir=os.path.dirname(HERE)) as T:
        src, out = T+'/in', T+'/out'; os.makedirs(src); frames = {f: Image.frombytes('RGB', (W, H), os.urandom(W*H*3)) for f in range(1, 61)}
        for f, im in frames.items(): im.save(f'{src}/f{f:04d}.png', compress_level=1)
        for p in range(3): total = finish(src, out, toy, p, 3)
        assert total == 105+60+150 and sorted(os.listdir(out)) == [f'f{n:04d}.png' for n in range(1, total+1)], 'frames are not numbered continuously'
        get = lambda n: Image.open(f'{out}/f{n:04d}.png').convert('RGB')
        same = lambda f: ImageChops.difference(get(105+f), frames[f]).getbbox() is None
        assert all(same(f) for f in range(7, 55)), 'a frame outside the fades differs from its input'
        assert not same(2) and not same(59) and get(106).getbbox() is None and get(165).getbbox() is None, 'fades are not applied'
        assert get(1).getbbox() is None and get(50).getbbox() and get(315).getbbox() is None and get(240).getbbox(), 'cards are wrong'
    print(f'RESULT PASS (cards inside and apart; {sum(k >= 1 for k in g)} of {len(g)} film frames are copied untouched)')

if __name__ == '__main__':
    if sys.argv[1:] == ['--selftest']: selftest(); sys.exit(0)
    src, out, *p = sys.argv[1:]; part, parts = (int(p[0]), int(p[1])) if p else (0, 1)
    print('OUTPUT FRAMES', finish(src, out, load(), part, parts))
