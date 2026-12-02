"""ワールドごとの見た目の見比べ（docs/images/biomes/contact-sheet.png）を、10 枚の画面から作る。

    python3 tools/biome_contact_sheet.py [画面のフォルダ] [出力.png]

スマートフォンの縦の画面で見やすいように、2 列 × 5 行に並べ、ワールドの名前を大きく入れる。
画面は tools/capture_biomes.gd で撮る（docs/adr/0026）。
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
WORLDS = [
    ("w1", "W1 草原"),
    ("w2", "W2 砂漠（砂岩の谷）"),
    ("w3", "W3 海（南の島）"),
    ("w4", "W4 森"),
    ("w5", "W5 花畑"),
    ("w6", "W6 雪の峰"),
    ("w7", "W7 雲と虹"),
    ("o1", "O1 からくり工房"),
    ("o2", "O2 星の夜"),
    ("o3", "O3 ひみつの温室"),
]
TILE = (600, 338)
LABEL = 56
GAP = 10
COLUMNS = 2
BACK = (250, 246, 238)
INK = (77, 58, 44)


def main():
    src = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "docs/images/biomes"
    out = Path(sys.argv[2]) if len(sys.argv) > 2 else src / "contact-sheet.png"
    font = ImageFont.truetype(str(ROOT / "assets/fonts/ZenMaruGothic-Bold.ttf"), 34)
    rows = (len(WORLDS) + COLUMNS - 1) // COLUMNS
    width = COLUMNS * TILE[0] + (COLUMNS + 1) * GAP
    height = rows * (TILE[1] + LABEL) + (rows + 1) * GAP
    sheet = Image.new("RGB", (width, height), BACK)
    draw = ImageDraw.Draw(sheet)
    for i, (key, name) in enumerate(WORLDS):
        col, row = i % COLUMNS, i // COLUMNS
        x = GAP + col * (TILE[0] + GAP)
        y = GAP + row * (TILE[1] + LABEL + GAP)
        shot = Image.open(src / f"stage-{key}.png").convert("RGB")
        # 16:9 のまま縮める（真ん中を少し切って、島が大きく見えるようにする）
        w, h = shot.size
        crop = (int(w * 0.06), int(h * 0.06), int(w * 0.94), int(h * 0.94))
        shot = shot.crop(crop).resize(TILE, Image.LANCZOS)
        sheet.paste(shot, (x, y + LABEL))
        draw.text((x + 8, y + 8), name, font=font, fill=INK)
    sheet.save(out)
    print(f"wrote {out} ({width}x{height})")


if __name__ == "__main__":
    main()
