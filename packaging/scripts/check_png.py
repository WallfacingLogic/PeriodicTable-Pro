import sys
from PIL import Image
from collections import Counter

for path in sys.argv[1:]:
    im = Image.open(path).convert('RGB')
    w, h = im.size
    px = list(im.getdata())
    cnt = Counter(px)
    uniq = len(cnt)
    top = cnt.most_common(4)
    # 非背景像素比例（背景取出现最多的颜色）
    bg, bgn = top[0]
    nonbg = 1.0 - bgn / len(px)
    # 采样网格，检查是否有结构（分隔为 16 列）
    cols = []
    for i in range(16):
        x = int(w * (i + 0.5) / 16)
        col = [im.getpixel((x, int(h * (j + 0.5) / 12))) for j in range(12)]
        cols.append(len(set(col)))
    print(f"{path}")
    print(f"  size={w}x{h} 唯一色={uniq} 背景={bg} 占比={bgn/len(px):.1%} 非背景={nonbg:.1%}")
    print(f"  主色: {[(c, f'{n/len(px):.1%}') for c, n in top[1:4]]}")
    print(f"  垂直采样丰富度: {cols}")
