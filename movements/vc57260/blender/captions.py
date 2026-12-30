"""Burn preview captions. /usr/bin/python3 captions.py FRAMES_DIR ANCHORS OUT_DIR A B"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
S, AN, D, a0, b0 = sys.argv[1], None, sys.argv[3], int(sys.argv[4]), int(sys.argv[5])
F = lambda s: ImageFont.truetype('/usr/share/fonts/google-droid/DroidSansFallback.ttf', s); H, B, N, T = F(27), F(17), F(14), F(14)
def text(d, xy, s, f, col, a, anchor='la'): d.text(xy, s, font=f, fill=(*col, int(255*a)), anchor=anchor, stroke_width=2, stroke_fill=(8, 9, 12, int(210*a)))
steps = []
SEG = [(.2, 1.9, '陀飞轮', '底圈从正面装入，笼架从背面落下'), (2.1, 3.9, '六枚音锤', '位置：背面照片；哪一枚属于闹铃未知'), (4.3, 5.9, '表壳中圈、音簧与托架', '音簧与闹铃预先装在中圈内'), (6.1, 9.0, '报时机构', '齿条位置：正面照片；杠杆外形与动作为推测'), (9.3, 10.4, '计时机构与追针夹钳', '夹钳：专利图；安装位置为推测'), (10.6, 11.9, '计时轮系在走，追针被夹住', '齿数与传动路线为推测'), (12.6, 15.0, '正面历法层', '外形：散件照片；位置为推测'), (16.0, 17.1, '背面天文与历法层', '整层推测'), (17.3, 20.3, '表壳、柄轴与背面表盘', '背面 6 点位露出陀飞轮'), (21.3, 23.2, '正面表盘与指针', '指针由下方轮系的轴带动'), (24.0, 25.4, '合壳：正面', '刻度为中性重绘'), (27.1, 28.4, '合壳：背面', '直径 98 毫米，厚 50.55 毫米')]
fade = lambda t, a, b: max(0, min(1, (t-a)/.15, (b-t)/.12))
for f in range(a0, b0):
    t = (f-1)/30; im = Image.open(f'{S}/f{f:04d}.png').convert('RGBA'); ov = Image.new('RGBA', im.size, (0, 0, 0, 0)); d = ImageDraw.Draw(ov)
    for i, (a, b, cap, ev, col, ms) in enumerate(steps):
        k = fade(t, a, b)
        if k > 0:
            c = tuple(min(255, int(255*(x*.6+.4))) for x in col); d.rectangle((36, 398, 41, 446), fill=(*c, int(255*k))); text(d, (52, 392), cap, H, (245, 243, 238), k); text(d, (52, 427), ev, B, (205, 208, 214), k); text(d, (818, 430), f'{i+1} / {n_all}', B, (175, 180, 188), k, 'ra')
            x, y, v = AN[ms[0]][f-1]
            if v and 20 < x < 834 and 30 < y < 380 and 0 < t-a: d.ellipse((x-4, y-4, x+4, y+4), outline=(*c, int(230*k)), width=2)
    for a, b, h, s in SEG:
        k = fade(t, a, b)
        if k > 0: text(d, (52, 392), h, H, (245, 243, 238), k); text(d, (52, 427), s, B, (205, 208, 214), k)
    text(d, (818, 456), '艺术重建 · 内部高度为推测', N, (165, 170, 178), .9, 'ra')
    Image.alpha_composite(im, ov).convert('RGB').save(f'{D}/f{f:04d}.png', compress_level=1)
