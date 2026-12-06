"""The LinkedIn cards. Edit the copy here and re-run:

    python3 -I marketing/generate_cards.py
"""
from PIL import Image, ImageDraw, ImageFont, ImageFilter

OUT = "marketing"
S, SS = 1200, 2
W = S * SS

LIGHT = dict(
    bg=(251, 243, 229), text=(46, 21, 32), muted=(110, 85, 96),
    accent=(122, 16, 53), glow=(244, 205, 198), hair=(234, 219, 207),
    chip=(255, 255, 255), cta_text=(255, 250, 242),
)
DARK = dict(
    bg=(26, 18, 22), text=(242, 230, 220), muted=(173, 152, 162),
    accent=(226, 105, 141), glow=(74, 39, 51), hair=(54, 42, 49),
    chip=(36, 26, 32), cta_text=(26, 18, 22),
)

CRIMSON, BURGUNDY, MAROON = (176, 26, 56), (122, 16, 53), (58, 15, 34)
BOLD = "/usr/share/fonts/opentype/urw-base35/NimbusSans-Bold.otf"
REG = "/usr/share/fonts/opentype/urw-base35/NimbusSans-Regular.otf"


def card(c, name):
    def f(p, px):
        return ImageFont.truetype(p, px * SS)

    def u(v):
        return int(v * SS)          # design units -> pixels

    img = Image.new("RGB", (W, W), c["bg"])
    for cx, cy, r, a in [(0.18, 0.18, 0.58, 0.30),
                         (0.95, 0.48, 0.52, 0.22),
                         (0.42, 1.00, 0.60, 0.16)]:
        layer = Image.new("RGB", (W, W), c["bg"])
        ImageDraw.Draw(layer).ellipse(
            [(cx - r) * W, (cy - r) * W, (cx + r) * W, (cy + r) * W],
            fill=c["glow"])
        img = Image.blend(img, layer, a)
    img = img.filter(ImageFilter.GaussianBlur(W * 0.10))
    d = ImageDraw.Draw(img)

    M = u(102)

    # ---- the mark, always in the brand gradient --------------------
    tile = u(126)
    grad = Image.new("RGB", (tile, tile))
    gd = ImageDraw.Draw(grad)
    for i in range(tile * 2):
        t = i / (tile * 2 - 1)
        a, b, k = (CRIMSON, BURGUNDY, t / 0.5) if t < 0.5 else \
                  (BURGUNDY, MAROON, (t - 0.5) / 0.5)
        gd.line([(i, 0), (0, i)],
                fill=tuple(int(a[j] + (b[j] - a[j]) * k) for j in range(3)),
                width=2)
    gd.text((tile / 2, tile / 2 - tile * 0.03), "W", font=f(BOLD, 66),
            fill=(255, 250, 242), anchor="mm")
    mask = Image.new("L", (tile, tile), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, tile - 1, tile - 1], radius=int(tile * 0.26), fill=255)
    img.paste(grad, (M, M), mask)
    d.text((M + tile + u(24), M + tile * 0.5), "Wisp",
           font=f(BOLD, 54), fill=c["text"], anchor="lm")

    # ---- the message -----------------------------------------------
    y = u(296)
    for line in ["Shared lists for the", "people you actually",
                 "share life with."]:
        d.text((M, y), line, font=f(BOLD, 86), fill=c["text"])
        y += u(104)

    y = u(648)
    for line in ["Group chats lose things. Notes apps are solo.",
                 "Project tools are overkill for a weekend away."]:
        d.text((M, y), line, font=f(REG, 38), fill=c["muted"])
        y += u(52)

    # ---- who it is for ----------------------------------------------
    y, x = u(798), M
    chip, h = f(BOLD, 31), u(62)
    for label in ["Trips", "Couples", "Parties", "Flatshares"]:
        tw = d.textbbox((0, 0), label, font=chip)[2]
        pad = u(22)
        d.rounded_rectangle([x, y, x + tw + pad * 2, y + h], radius=h // 2,
                            fill=c["chip"], outline=c["hair"], width=SS)
        d.text((x + pad, y + h / 2), label, font=chip,
               fill=c["accent"], anchor="lm")
        x += tw + pad * 2 + u(14)

    # ---- the ask ----------------------------------------------------
    top, bottom = u(918), u(1066)
    d.rounded_rectangle([M, top, W - M, bottom], radius=u(18),
                        fill=c["accent"])
    mid = (top + bottom) / 2
    d.text((W / 2, mid - u(27)), "Looking for early testers",
           font=f(BOLD, 48), fill=c["cta_text"], anchor="mm")
    d.text((W / 2, mid + u(31)),
           "Android · comment below and I'll send you the link",
           font=f(REG, 31), fill=c["cta_text"], anchor="mm")

    # ---- footer ------------------------------------------------------
    d.text((M, u(1130)), "Built with Flutter and Firebase",
           font=f(REG, 30), fill=c["muted"], anchor="lm")
    d.text((W - M, u(1130)), "vayne", font=f(BOLD, 30),
           fill=c["text"], anchor="rm")

    img.resize((S, S), Image.LANCZOS).save(f"{OUT}/{name}", "PNG")
    print("wrote", name)


card(LIGHT, "wisp_linkedin.png")
card(DARK, "wisp_linkedin_dark.png")
