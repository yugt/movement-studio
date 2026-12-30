"""Captions and strike counter. /usr/bin/python3 captions_strike.py FRAMES_DIR OUT_DIR A B"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont
S, D, a0, b0 = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]); K = json.load(open(os.path.dirname(os.path.abspath(__file__))+'/B_strike/strike_kin.json')); X = K['strikes']; h, m = K['time']; q, m = int(m//15), int(m % 15); full = int(K['time'][1])
F = lambda s: ImageFont.truetype('/usr/share/fonts/google-droid/DroidSansFallback.ttf', s); H, B, N, C = F(27), F(17), F(14), F(20)
def text(d, xy, s, f, col, a, anchor='la'): d.text(xy, s, font=f, fill=(*col, int(255*a)), anchor=anchor, stroke_width=2, stroke_fill=(8, 9, 12, int(210*a)))
hours, quarters, minutes = X['4'][:h], X['0'], X['1']
SEG = [(.2, 1.7, f'报时联动 · 示例 {h}:{full}', '银：时齿条　蓝：刻齿条　铜：分齿条（颜色为区分所加）'), (1.8, 2.9, '启动杆拨开挂钩', '三片齿条落到蜗形轮上，落多深由时间决定'), (3.0, 4.8, '报时', '时齿条回转，一颗齿拨一次爪，锤响一下'), (4.95, 8.5, '报刻', '刻齿条依次拨动四枚锤，乐句为简化推测'), (8.7, 10.7, '报分', '分齿条每过一颗齿，顶一次金色小爪'), (10.8, 13.4, '背面：音锤击簧', '锤位参照背面照片；锤轴穿过主夹板'), (13.6, 16.2, '齿条复位，挂钩落回', '联动按三问报时原理重建，非原厂图纸')]
fade = lambda t, a, b: max(0, min(1, (t-a)/.15, (b-t)/.12))
for f in range(a0, b0):
    t = (f-1)/30; im = Image.open(f'{S}/f{f:04d}.png').convert('RGBA'); ov = Image.new('RGBA', im.size, (0, 0, 0, 0)); d = ImageDraw.Draw(ov)
    for a, b, x, y in SEG:
        k = fade(t, a, b)
        if k > 0: text(d, (52, 392), x, H, (245, 243, 238), k); text(d, (52, 427), y, B, (205, 208, 214), k)
    if t > K['t_run']:
        for j, (n, L, tot) in enumerate((('时', hours, h), ('刻', quarters, q), ('分', minutes, m))):
            c = sum(v <= t for v in L); hot = any(0 <= t-v < .13 for v in L); text(d, (566+82*j, 24), f'{n} {c}/{tot}', C, (255, 205, 110) if hot else (225, 226, 230) if c else (130, 134, 142), 1)
    text(d, (818, 456), '艺术重建 · 联动为推测', N, (165, 170, 178), .9, 'ra'); Image.alpha_composite(im, ov).convert('RGB').save(f'{D}/f{f:04d}.png', compress_level=1)
