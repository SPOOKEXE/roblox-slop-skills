# Builds a comparison board: one row per subject, one labelled panel per state or variant.
# Shows before and after, round-by-round progress, or variants side by side (flat vs smooth 60
# vs smooth 80) so the user and the critic compare the same view in one image.
#
# usage:
#   uv run --no-project --with pillow python compare-board.py board.png \
#     --title "trees: smoothing" \
#     --row "oak" "now (flat)=shots/oak_flat.png" "smooth 60=shots/oak_s60.png" "smooth 80=shots/oak_s80.png" \
#     --row "rock" "round 1=shots/rock_r1.png" "round 2=shots/rock_r2.png"
# every panel in a row is scaled to the same height; shots should come from the same shot list camera.

import argparse
from PIL import Image, ImageDraw, ImageFont

PANEL_H = 360  # panel image height in pixels
GAP = 12
LABEL_H = 34
BG = (0, 0, 0)
FG = (255, 255, 255)
DIM = (150, 150, 150)


def load_font(size: int):
    for name in ("DejaVuSans-Bold.ttf", "Arial Bold.ttf", "arialbd.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()


def parse_panel(spec: str):
    label, _, path = spec.partition("=")
    if not path:
        raise SystemExit(f"panel needs label=path, got: {spec}")
    img = Image.open(path).convert("RGB")
    scale = PANEL_H / img.height
    return label, img.resize((max(1, round(img.width * scale)), PANEL_H), Image.LANCZOS)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--title", default="")
    ap.add_argument("--row", nargs="+", action="append", required=True,
                    metavar="NAME LABEL=PATH", help="row name, then one label=path per panel")
    args = ap.parse_args()

    font, small = load_font(22), load_font(18)
    rows = [(r[0], [parse_panel(p) for p in r[1:]]) for r in args.row]
    width = GAP + max(sum(img.width + GAP for _, img in panels) for _, panels in rows)
    title_h = LABEL_H + GAP if args.title else 0
    row_h = LABEL_H * 2 + PANEL_H + GAP
    board = Image.new("RGB", (width, title_h + row_h * len(rows) + GAP), BG)
    d = ImageDraw.Draw(board)

    y = GAP
    if args.title:
        d.text((GAP, y), args.title, fill=FG, font=font)
        y += LABEL_H
    for name, panels in rows:
        d.text((GAP, y), name, fill=DIM, font=small)
        y += LABEL_H
        x = GAP
        for label, img in panels:
            d.text((x, y), label, fill=FG, font=font)
            board.paste(img, (x, y + LABEL_H))
            x += img.width + GAP
        y += LABEL_H + PANEL_H + GAP
    board.save(args.out)
    print(f"BOARD rows={len(rows)} panels={sum(len(p) for _, p in rows)} size={board.width}x{board.height} -> {args.out}")


if __name__ == "__main__":
    main()
