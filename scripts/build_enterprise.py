# -*- coding: utf-8 -*-
"""Build an enterprise-grade product deck with python-pptx (hand-crafted layout)."""
from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.enum.shapes import MSO_SHAPE, MSO_CONNECTOR
from pptx.oxml.ns import qn
from lxml import etree
from PIL import Image
import os, sys

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(BASE, 'dist', 'ppt-assets', 'main.png')

# ---------------- design tokens ----------------
BG      = RGBColor(0x0A, 0x11, 0x20)   # deep space
SURFACE = RGBColor(0x12, 0x1C, 0x31)
SURF2   = RGBColor(0x18, 0x25, 0x40)
ACCENT  = RGBColor(0x3D, 0xA5, 0xFF)   # tech blue
GOLD    = RGBColor(0xF5, 0xC2, 0x4B)
TEXT    = RGBColor(0xEC, 0xF2, 0xFF)
MUTED   = RGBColor(0x86, 0x9A, 0xB8)
LINE    = RGBColor(0x26, 0x36, 0x54)
GREEN   = RGBColor(0x34, 0xD3, 0x99)

SW, SH = 13.333, 7.5
M = 0.9                      # side margin
CW = SW - 2 * M              # content width
TOTAL = 16
CN = 'Microsoft YaHei'
MONO = 'Consolas'

prs = Presentation()
prs.slide_width = Inches(SW)
prs.slide_height = Inches(SH)
BLANK = prs.slide_layouts[6]


# ---------------- helpers ----------------
def set_alpha(fill, pct):
    """pct 0-100 opacity."""
    sf = fill._xPr.solidFill
    clr = sf.srgbClr
    for a in clr.findall(qn('a:alpha')):
        clr.remove(a)
    a = etree.SubElement(clr, qn('a:alpha'))
    a.set('val', str(int(pct * 1000)))


def set_font(run, name=CN, size=None, bold=None, color=None, italic=None):
    if size is not None:
        run.font.size = Pt(size)
    if bold is not None:
        run.font.bold = bold
    if color is not None:
        run.font.color.rgb = color
    if italic is not None:
        run.font.italic = italic
    run.font.name = name
    rPr = run._r.get_or_add_rPr()
    for tag in ('a:ea', 'a:cs'):
        el = rPr.find(qn(tag))
        if el is None:
            el = etree.SubElement(rPr, qn(tag))
        el.set('typeface', name)


def textbox(slide, x, y, w, h, anchor=MSO_ANCHOR.TOP):
    tb = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf = tb.text_frame
    tf.word_wrap = True
    tf.margin_left = tf.margin_right = tf.margin_top = tf.margin_bottom = 0
    tf.vertical_anchor = anchor
    return tb, tf


def para(tf, text, size=13, color=TEXT, bold=False, font=CN,
         align=PP_ALIGN.LEFT, before=0, after=0, line=None):
    p = tf.paragraphs[0] if (len(tf.paragraphs) == 1 and not tf.paragraphs[0].runs) else tf.add_paragraph()
    p.alignment = align
    p.space_before = Pt(before)
    p.space_after = Pt(after)
    if line is not None:
        p.line_spacing = line
    r = p.add_run()
    r.text = text
    set_font(r, font, size, bold, color)
    return p


def rect(slide, x, y, w, h, fill=None, line=None, lw=1, rounded=False, alpha=None):
    shp = slide.shapes.add_shape(
        MSO_SHAPE.ROUNDED_RECTANGLE if rounded else MSO_SHAPE.RECTANGLE,
        Inches(x), Inches(y), Inches(w), Inches(h))
    if fill is None:
        shp.fill.background()
    else:
        shp.fill.solid()
        shp.fill.fore_color.rgb = fill
        if alpha is not None:
            set_alpha(shp.fill, alpha)
    if line is None:
        shp.line.fill.background()
    else:
        shp.line.color.rgb = line
        shp.line.width = Pt(lw)
    shp.shadow.inherit = False
    return shp


def glow(slide, x, y, d, color, alpha=8):
    c = slide.shapes.add_shape(MSO_SHAPE.OVAL, Inches(x), Inches(y), Inches(d), Inches(d))
    c.fill.solid()
    c.fill.fore_color.rgb = color
    set_alpha(c.fill, alpha)
    c.line.fill.background()
    c.shadow.inherit = False
    return c


def base(slide, warm=False):
    rect(slide, 0, 0, SW, SH, BG)
    glow(slide, SW - 5.4, -2.2, 8.5, ACCENT if not warm else GOLD, 7)
    glow(slide, -3.0, SH - 4.5, 7.0, ACCENT if not warm else GOLD, 5)


def header(slide, kicker, title, page):
    tb, tf = textbox(slide, M, 0.40, 9.5, 0.26)
    para(tf, kicker.upper(), 10, ACCENT, True)
    tb, tf = textbox(slide, M, 0.72, 11.0, 0.66)
    para(tf, title, 29, TEXT, True)
    rect(slide, M, 1.52, CW, 0.012, LINE)
    tb, tf = textbox(slide, SW - M - 1.6, 0.42, 1.6, 0.26)
    para(tf, '%02d / %02d' % (page, TOTAL), 10, MUTED, align=PP_ALIGN.RIGHT)
    tb, tf = textbox(slide, M, SH - 0.46, 7.5, 0.24)
    para(tf, '元素周期表 PRO   ·   项目介绍', 9, MUTED)


def section_slide(num, kicker, title, subtitle, page):
    s = prs.slides.add_slide(BLANK)
    base(s, warm=(num == '03'))
    glow(s, SW - 6.0, 0.6, 8.0, GOLD if num == '03' else ACCENT, 6)
    tb, tf = textbox(s, M, 0.5, 8, 0.3)
    para(tf, kicker, 11, GOLD, True)
    tb, tf = textbox(s, M, 2.55, 9.0, 0.9)
    para(tf, title, 40, TEXT, True)
    tb, tf = textbox(s, M, 3.6, 8.5, 0.5)
    para(tf, subtitle, 17, MUTED)
    rect(s, M, 4.35, 2.2, 0.035, GOLD if num == '03' else ACCENT)
    tb, tf = textbox(s, M, SH - 0.46, 7.5, 0.24)
    para(tf, '元素周期表 PRO   ·   项目介绍', 9, MUTED)
    tb, tf = textbox(s, SW - M - 1.6, SH - 0.46, 1.6, 0.24)
    para(tf, '%02d / %02d' % (page, TOTAL), 10, MUTED, align=PP_ALIGN.RIGHT)
    # giant watermark number
    tb, tf = textbox(s, SW - 5.2, 1.1, 4.4, 3.2, MSO_ANCHOR.MIDDLE)
    para(tf, num, 190, RGBColor(0x16, 0x26, 0x44), True, align=PP_ALIGN.RIGHT)
    return s


def add_image_fit(slide, path, x, y, w, h):
    iw, ih = Image.open(path).size
    ar_img, ar_box = iw / ih, w / h
    pic = slide.shapes.add_picture(path, Inches(x), Inches(y), Inches(w), Inches(h))
    if ar_img > ar_box:
        c = (1 - ar_box / ar_img) / 2
        pic.crop_left = c
        pic.crop_right = c
    else:
        c = (1 - ar_img / ar_box) / 2
        pic.crop_top = c
        pic.crop_bottom = c
    return pic


def dot(slide, x, y, color=ACCENT, r=0.09):
    c = slide.shapes.add_shape(MSO_SHAPE.OVAL, Inches(x), Inches(y), Inches(r), Inches(r))
    c.fill.solid(); c.fill.fore_color.rgb = color
    c.line.fill.background(); c.shadow.inherit = False
    return c


# =====================================================================
# 1. COVER
# =====================================================================
s = prs.slides.add_slide(BLANK)
base(s)
add_image_fit(s, IMG, 6.55, 1.15, 6.35, 4.6)
rect(s, 6.55, 1.15, 6.35, 4.6, None, LINE, 1)
# left gradient veil
rect(s, 0, 0, 6.9, SH, BG, None, alpha=92)
glow(s, -2.5, 1.0, 6.0, ACCENT, 9)

tb, tf = textbox(s, M, 1.55, 6.0, 0.35)
para(tf, 'C++17  ×  QT 6   ·   OPEN SOURCE', 12, ACCENT, True)
tb, tf = textbox(s, M, 2.15, 6.4, 1.5)
para(tf, '元素周期表', 46, TEXT, True)
para(tf, 'Pro', 46, GOLD, True)
rect(s, M, 3.85, 1.6, 0.04, ACCENT)
tb, tf = textbox(s, M, 4.15, 6.0, 0.9)
para(tf, '专业 · 完整 · 现代化的\n跨平台元素周期表', 17, MUTED, line=1.35)
tb, tf = textbox(s, M, 6.35, 6.0, 0.4)
para(tf, '2026    /    MIT LICENSE    /    GITHUB', 10, MUTED)

# =====================================================================
# 2. CONTENTS
# =====================================================================
s = prs.slides.add_slide(BLANK)
base(s)
header(s, 'Contents', '本次介绍', 2)
items = [
    ('01', '项目概述', '我们要解决什么，产品定位与价值'),
    ('02', '功能特性', '数据、筛选、交互的完整能力'),
    ('03', '技术架构', '自绘引擎与模块化设计'),
    ('04', '性能优化', '极致流畅背后的实现细节'),
    ('05', '跨平台发布', 'Windows 与 Linux 原生交付'),
    ('06', '开源与获取', '仓库、Release 与安装方式'),
]
colw = 5.6
for i, (n, t, d) in enumerate(items):
    col, row = i // 3, i % 3
    x = M + col * (colw + 0.4)
    y = 2.05 + row * 1.45
    tb, tf = textbox(s, x, y, 0.9, 0.5)
    para(tf, n, 26, GOLD, True)
    tb, tf = textbox(s, x + 0.95, y + 0.02, colw - 1.0, 0.4)
    para(tf, t, 17, TEXT, True)
    tb, tf = textbox(s, x + 0.95, y + 0.48, colw - 1.0, 0.5)
    para(tf, d, 12, MUTED)
    if row < 2:
        rect(s, x, y + 1.2, colw, 0.01, LINE)

# =====================================================================
# 3. SECTION 01
# =====================================================================
section_slide('01', 'SECTION ONE', '项目概述', '一款从零手写的专业级元素周期表', 3)

# =====================================================================
# 4. PRODUCT VISION
# =====================================================================
s = prs.slides.add_slide(BLANK)
base(s)
header(s, 'Product Vision', '不只是查元素，更是专业级交互体验', 4)
tb, tf = textbox(s, M, 1.95, 5.55, 3.6)
para(tf, '这不是一个套用现成表格控件的普通工具。', 15, TEXT, True, after=14)
para(tf, '周期表网格、玻璃拟态背景、无边框标题栏，全部由 C++17 + Qt 6 Widgets 从零手写绘制。', 13, MUTED, line=1.5, after=12)
para(tf, '目标很明确：专业数据、现代视觉、丝滑交互，三者兼得。', 13, MUTED, line=1.5, after=12)
para(tf, '一次构建，Windows 与 Linux 双平台原生运行。', 13, MUTED, line=1.5)
rect(s, M, 5.5, 5.4, 0.012, LINE)
tb, tf = textbox(s, M, 5.72, 5.5, 0.6)
para(tf, '自绘而非堆控件，是性能与美观兼得的起点。', 12, ACCENT, True)
add_image_fit(s, IMG, 6.85, 2.0, 5.55, 3.9)
rect(s, 6.85, 2.0, 5.55, 3.9, None, LINE, 1)

# =====================================================================
# 5. FEATURES (6)
# =====================================================================
s = prs.slides.add_slide(BLANK)
base(s)
header(s, 'Features', '六大核心能力', 5)
feats = [
    ('01', '完整数据', '118 个元素，18 项专业属性字段'),
    ('02', '分类筛选', '10 大类别任意多选组合过滤'),
    ('03', '即时搜索', '符号 / 中英文名 / 原子序数，120ms 防抖'),
    ('04', '玻璃拟态 UI', '渐变光晕、圆角卡片、自绘标题栏'),
    ('05', '丝滑缩放', '拖动保玻璃质感，停手 180ms 精绘'),
    ('06', 'HiDPI 自适应', '1.0 / 1.25 / 1.5 / 2.0 倍全正确'),
]
cw2 = 5.65
for i, (n, t, d) in enumerate(feats):
    col, row = i % 2, i // 2
    x = M + col * (cw2 + 0.35)
    y = 1.95 + row * 1.5
    dot(s, x, y + 0.12, GOLD if col else ACCENT, 0.10)
    tb, tf = textbox(s, x + 0.28, y, cw2 - 0.3, 0.4)
    para(tf, '%s  %s' % (n, t), 16, TEXT, True)
    tb, tf = textbox(s, x + 0.28, y + 0.46, cw2 - 0.4, 0.6)
    para(tf, d, 12, MUTED, line=1.35)
    if row < 2:
        rect(s, x, y + 1.22, cw2 - 0.1, 0.01, LINE)

# =====================================================================
# 6. NUMBERS
# =====================================================================
s = prs.slides.add_slide(BLANK)
base(s)
header(s, 'At A Glance', '项目规模一览', 6)
nums = [('118', '个元素', ACCENT), ('10', '大类别', GOLD), ('18', '项属性', ACCENT), ('2', '个平台', GOLD)]
nw = CW / 4
for i, (v, label, c) in enumerate(nums):
    x = M + i * nw
    if i:
        rect(s, x - 0.2, 2.35, 0.01, 1.5, LINE)
    tb, tf = textbox(s, x, 2.2, nw - 0.3, 1.0)
    para(tf, v, 46, c, True)
    tb, tf = textbox(s, x, 3.25, nw - 0.3, 0.4)
    para(tf, label, 14, MUTED)
rect(s, M, 4.35, CW, 0.012, LINE)
tb, tf = textbox(s, M, 4.65, CW, 1.2)
para(tf, '•  覆盖镧系、锕系与全部超重元素（含扩展区生僻字）', 14, TEXT, after=10)
para(tf, '•  从数据检索到界面渲染，全部自研实现', 14, TEXT)

# =====================================================================
# 7. SECTION 02
# =====================================================================
section_slide('02', 'SECTION TWO', '技术架构', '自绘引擎与模块化设计', 7)

# =====================================================================
# 8. ARCHITECTURE
# =====================================================================
s = prs.slides.add_slide(BLANK)
base(s)
header(s, 'Architecture', '模块架构：各司其职，层层解耦', 8)

def node(x, y, w, h, text, fill, txt=TEXT, alpha=None):
    rect(s, x, y, w, h, fill, LINE, 1, True, alpha)
    tb, tf = textbox(s, x, y, w, h, MSO_ANCHOR.MIDDLE)
    p = tf.paragraphs[0]
    p.alignment = PP_ALIGN.CENTER
    p.line_spacing = 1.15
    parts = text.split('\n')
    for i, part in enumerate(parts):
        if i:
            p = tf.add_paragraph()
            p.alignment = PP_ALIGN.CENTER
            p.line_spacing = 1.15
        r = p.add_run()
        r.text = part
        set_font(r, CN, 11 if i == 0 else 10.5, True, txt)

def conn(x1, y1, x2, y2):
    c = s.shapes.add_connector(MSO_CONNECTOR.STRAIGHT, Inches(x1), Inches(y1), Inches(x2), Inches(y2))
    c.line.color.rgb = LINE
    c.line.width = Pt(1.5)
    ln = c.line._get_or_add_ln()
    end = etree.SubElement(ln, qn('a:tailEnd'))
    end.set('type', 'triangle')
    end.set('w', 'sm'); end.set('len', 'sm')
    return c

nw, nh = 2.7, 0.62
cx = M + CW / 2 - nw / 2
node(cx, 1.95, nw, nh, 'main.cpp\n入口 · Fusion 样式', SURF2, ACCENT)
node(cx, 2.95, nw, nh, 'MainWindow\n搜索 · 筛选 · 无边框', GOLD, BG)
node(M + 0.3, 4.05, nw, nh, 'PeriodicTableWidget\n自绘表格 · 命中网格', SURFACE)
node(cx, 4.05, nw, nh, 'ElementDetailPanel\n详情卡片 · Hero', SURFACE)
node(SW - M - nw - 0.3, 4.05, nw, nh, 'GlassStyle + TitleBar\n玻璃主题 · 标题栏', SURFACE)
node(cx, 5.2, nw, nh, 'ElementDatabase\n118 元素数据层', SURF2, ACCENT)
conn(cx + nw/2, 2.57, cx + nw/2, 2.92)
for tx in (M + 0.3 + nw/2, cx + nw/2, SW - M - 0.3 - nw/2):
    conn(cx + nw/2, 3.57, tx, 4.02)
conn(M + 0.3 + nw/2, 4.68, cx + nw/2 - 0.15, 5.17)
conn(cx + nw/2, 4.68, cx + nw/2, 5.17)

# =====================================================================
# 9. ZERO LATENCY
# =====================================================================
s = prs.slides.add_slide(BLANK)
base(s)
header(s, 'Zero Latency', '一次悬停，如何做到零延迟', 9)
steps = [
    ('1', 'O(1) 命中', '18×10 网格索引，不遍历 118 个元素'),
    ('2', '脏矩形刷新', '只重绘受影响区域，不重画整表'),
    ('3', '静态缓存', '背景与表格各缓存为 1:1 位图'),
    ('4', '120ms 防抖', '搜索延迟触发，避免全表扫描'),
]
nw = CW / 4
for i, (n, t, d) in enumerate(steps):
    x = M + i * nw
    c = s.shapes.add_shape(MSO_SHAPE.OVAL, Inches(x + 0.1), Inches(2.15), Inches(0.5), Inches(0.5))
    c.fill.solid(); c.fill.fore_color.rgb = ACCENT if i % 2 == 0 else GOLD
    c.line.fill.background(); c.shadow.inherit = False
    tf = c.text_frame; tf.word_wrap = False
    para(tf, n, 16, BG, True, align=PP_ALIGN.CENTER)
    tb, tf = textbox(s, x + 0.1, 2.85, nw - 0.4, 0.4)
    para(tf, t, 15, TEXT, True)
    tb, tf = textbox(s, x + 0.1, 3.35, nw - 0.45, 1.4)
    para(tf, d, 12, MUTED, line=1.4)
    if i < 3:
        ar = s.shapes.add_shape(MSO_SHAPE.CHEVRON, Inches(x + nw - 0.28), Inches(2.28), Inches(0.28), Inches(0.28))
        ar.fill.solid(); ar.fill.fore_color.rgb = LINE
        ar.line.fill.background(); ar.shadow.inherit = False
rect(s, M, 5.0, CW, 0.012, LINE)
tb, tf = textbox(s, M, 5.25, CW, 0.5)
para(tf, '四层优化叠加，实现无可感知的即时响应。', 13, ACCENT, True)

# =====================================================================
# 10. RESIZE
# =====================================================================
s = prs.slides.add_slide(BLANK)
base(s)
header(s, 'Smooth Resize', '缩放：鱼与熊掌兼得', 10)
bx = (CW - 0.5) / 2
for i, (head, pts, col) in enumerate([
    ('拖动过程中', ['整帧预合成玻璃画面', 'GPU 纹理拉伸，保持玻璃质感', '绝不退化为方格 / 纯色块'], ACCENT),
    ('停止 180ms 后', ['重建静态缓存位图', '恢复 1:1 精绘，锐利清晰', '脏区叠加，无白线残影'], GOLD),
]):
    x = M + i * (bx + 0.5)
    rect(s, x, 2.0, bx, 0.55, col, None, rounded=True)
    tb, tf = textbox(s, x + 0.25, 2.0, bx - 0.5, 0.55, MSO_ANCHOR.MIDDLE)
    para(tf, head, 16, BG, True)
    rect(s, x, 2.55, bx, 2.5, SURFACE, LINE, 1, True)
    tb, tf = textbox(s, x + 0.32, 2.85, bx - 0.64, 2.0)
    for p in pts:
        para(tf, '•  ' + p, 13, TEXT, after=16, line=1.3)

# =====================================================================
# 11. SECTION 03
# =====================================================================
section_slide('03', 'SECTION THREE', '跨平台与发布', '一套代码，双平台原生交付', 11)

# =====================================================================
# 12. DELIVERY
# =====================================================================
s = prs.slides.add_slide(BLANK)
base(s, warm=True)
header(s, 'Delivery', '三套发布形态，覆盖所有场景', 12)
deliv = [
    ('01', 'Windows 自包含包', '7z 解压即用，内置 Qt 运行库，已数字签名'),
    ('02', 'Linux .deb', 'apt install 直接安装，开始菜单可见'),
    ('03', 'Linux 免安装 tar', '自包含 Qt6 + 中文字体，解压即运行'),
]
bw = CW / 3
for i, (n, t, d) in enumerate(deliv):
    x = M + i * bw
    rect(s, x, 2.1, bw - 0.25, 3.5, SURFACE, LINE, 1, True)
    rect(s, x + 0.3, 2.45, 0.5, 0.04, GOLD)
    tb, tf = textbox(s, x + 0.3, 2.7, bw - 0.85, 0.4)
    para(tf, n, 24, GOLD, True)
    tb, tf = textbox(s, x + 0.3, 3.45, bw - 0.85, 0.7)
    para(tf, t, 16, TEXT, True)
    tb, tf = textbox(s, x + 0.3, 4.35, bw - 0.85, 1.0)
    para(tf, d, 12, MUTED, line=1.4)

# =====================================================================
# 13. LINUX READY
# =====================================================================
s = prs.slides.add_slide(BLANK)
base(s, warm=True)
header(s, 'Linux Ready', 'Linux 深度适配：真正一无所有也能跑', 13)
pts = [
    ('自包含运行', '内置 Qt6 动态库、X11 插件，59 个依赖全部打包，仅依赖 glibc/libstdc++'),
    ('中文字体完备', '内置 Noto Sans CJK SC 子集，覆盖超重元素全部 14 个扩展区生僻字'),
    ('纯净环境验证', '全新 Ubuntu 26.04 实测：apt 安装、运行、卸载全流程通过，无残留'),
    ('国产系统友好', '适配统信 UOS、Deepin、麒麟等 x86-64 发行版'),
]
for i, (h, d) in enumerate(pts):
    y = 2.0 + i * 1.1
    dot(s, M, y + 0.12, GOLD, 0.09)
    tb, tf = textbox(s, M + 0.3, y, 7.2, 0.4)
    para(tf, h, 15, TEXT, True)
    tb, tf = textbox(s, M + 0.3, y + 0.42, 7.4, 0.55)
    para(tf, d, 12, MUTED, line=1.3)
rect(s, SW - M - 3.9, 2.2, 3.6, 3.5, SURFACE, GOLD, 1.2, True)
tb, tf = textbox(s, SW - M - 3.9, 2.55, 3.6, 0.5, MSO_ANCHOR.MIDDLE)
para(tf, 'CLEAN ROOM', 11, GOLD, True, align=PP_ALIGN.CENTER)
tb, tf = textbox(s, SW - M - 3.9, 3.15, 3.6, 0.9, MSO_ANCHOR.MIDDLE)
para(tf, '验证通过', 30, TEXT, True, align=PP_ALIGN.CENTER)
rect(s, SW - M - 3.4, 4.2, 2.6, 0.012, LINE)
tb, tf = textbox(s, SW - M - 3.55, 4.45, 2.9, 1.0, MSO_ANCHOR.MIDDLE)
para(tf, '全新 Ubuntu 26.04\n安装 / 运行 / 卸载\n全流程通过', 12, MUTED, align=PP_ALIGN.CENTER, line=1.4)

# =====================================================================
# 14. INSTALL
# =====================================================================
s = prs.slides.add_slide(BLANK)
base(s)
header(s, 'Installation', '安装，简单到一行命令', 14)
rect(s, M, 1.95, 8.0, 4.5, SURFACE, LINE, 1, True)
rect(s, M, 1.95, 8.0, 0.4, SURF2, None, rounded=True)
for i, c in enumerate([RGBColor(0xFF,0x5F,0x57), RGBColor(0xFF,0xBD,0x2E), RGBColor(0x28,0xCA,0x40)]):
    dot(s, M + 0.25 + i * 0.28, 2.06, c, 0.13)
tb, tf = textbox(s, M + 1.2, 1.95, 6.6, 0.4, MSO_ANCHOR.MIDDLE)
para(tf, 'terminal', 11, MUTED, font=MONO)
code = (
    '# Linux — APT 安装（推荐）\n'
    'sudo apt install ./periodictable-pro_1.0.1_amd64.deb\n'
    'PeriodicTable              # 命令行启动\n\n'
    'sudo apt remove --purge periodictable-pro   # 卸载\n\n'
    '# Linux — 免安装版\n'
    'tar -xzf PeriodicTable-*-linux-x64.tar.gz\n'
    'cd PeriodicTable-*-linux-x64 && ./run.sh\n\n'
    '# Windows: 解压 7z，双击 PeriodicTable.exe'
)
tb, tf = textbox(s, M + 0.35, 2.55, 7.5, 3.8)
para(tf, code, 12, RGBColor(0xB8,0xD4,0xF0), font=MONO, line=1.28)
for i, (h, d) in enumerate([('零依赖', 'Qt 与字体全部内置'), ('CI 自动化', '打 tag 即自动构建发布')]):
    y = 2.3 + i * 1.9
    rect(s, SW - M - 3.5, y, 3.2, 1.5, SURFACE, LINE, 1, True)
    tb, tf = textbox(s, SW - M - 3.25, y + 0.25, 2.7, 0.4)
    para(tf, h, 15, ACCENT, True)
    tb, tf = textbox(s, SW - M - 3.25, y + 0.75, 2.7, 0.5)
    para(tf, d, 12, MUTED)

# =====================================================================
# 15. TAKEAWAYS
# =====================================================================
s = prs.slides.add_slide(BLANK)
base(s)
header(s, 'Takeaways', '三个 takeaway', 15)
take = [
    ('01', '专业完整', '118 元素 × 18 属性，超重元素中文名全覆盖', ACCENT),
    ('02', '体验极致', '自绘玻璃界面 + O(1) 命中 + 脏区渲染，悬停零延迟', GOLD),
    ('03', '开箱即用', 'Windows / Linux 自包含发布，apt 一行安装', ACCENT),
]
bw = CW / 3
for i, (n, t, d, c) in enumerate(take):
    x = M + i * bw
    tb, tf = textbox(s, x, 2.2, bw - 0.3, 0.9)
    para(tf, n, 50, c, True)
    rect(s, x, 3.25, 1.4, 0.035, c)
    tb, tf = textbox(s, x, 3.55, bw - 0.3, 0.5)
    para(tf, t, 18, TEXT, True)
    tb, tf = textbox(s, x, 4.25, bw - 0.5, 1.4)
    para(tf, d, 12, MUTED, line=1.45)
    if i < 2:
        rect(s, x + bw - 0.25, 2.3, 0.01, 3.3, LINE)

# =====================================================================
# 16. CLOSING
# =====================================================================
s = prs.slides.add_slide(BLANK)
base(s)
glow(s, SW - 5.5, SH - 5.5, 8.0, ACCENT, 8)
tb, tf = textbox(s, M, 2.35, 11.5, 1.0)
para(tf, '开源 · 免费 · 欢迎贡献', 40, TEXT, True)
rect(s, M, 3.6, 2.0, 0.04, GOLD)
tb, tf = textbox(s, M, 3.95, 11.5, 0.5)
para(tf, 'github.com/WallfacingLogic/PeriodicTable-Pro', 17, ACCENT)
tb, tf = textbox(s, M, 4.6, 11.5, 0.4)
para(tf, 'MIT License    /    Releases 页面可下载全部平台安装包', 12, MUTED)
tb, tf = textbox(s, M, SH - 0.46, 7.5, 0.24)
para(tf, '元素周期表 PRO   ·   项目介绍', 9, MUTED)

OUT = os.path.join(BASE, '周期性表Pro-企业级.pptx')
prs.save(OUT)
print('SAVED:', OUT, 'slides:', len(prs.slides._sldIdLst))
