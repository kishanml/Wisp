"""The LinkedIn carousel for Wisp: five portrait slides and a PDF of them.

    python3 -I marketing/generate_carousel.py

LinkedIn shows an uploaded PDF as a swipeable post, one page per slide.
The PNGs are the same slides, for posting single images instead.

Laid out for the phone, because that is where most people will see it:

  * 4:5 portrait (1080 x 1350). A document post is shown at the shape
    of its pages, so a portrait page fills more of the feed than a
    square one, and leaves room for bigger screenshots.
  * Type sized for a ~390pt-wide phone. Everything here is drawn on a
    1200 x 1500 design grid; on a phone that grid shrinks to about a
    third, so body copy is never set below 34 (about 11pt on screen)
    and headlines are 58 and up.
  * Few words per slide. A slide that needs reading closely gets
    swiped past.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = Path(__file__).resolve().parent
OUT = HERE / "linkedin"

DW, DH = 1200, 1500      # design grid
OUT_SIZE = (1080, 1350)  # what LinkedIn gets
SS = 2                   # supersampling
W, H = DW * SS, DH * SS

BG = (251, 243, 229)
TEXT = (46, 21, 32)
MUTED = (110, 85, 96)
ACCENT = (122, 16, 53)
GLOW = (244, 205, 198)
HAIR = (234, 219, 207)
CHIP = (255, 255, 255)
CRIMSON, BURGUNDY, MAROON = (176, 26, 56), (122, 16, 53), (58, 15, 34)

BOLD = "/usr/share/fonts/opentype/urw-base35/NimbusSans-Bold.otf"
REG = "/usr/share/fonts/opentype/urw-base35/NimbusSans-Regular.otf"
TOTAL = 5

M = 96  # the margin everything hangs off, in design units


def font(path, px):
    return ImageFont.truetype(path, int(px * SS))


def u(v):
    """Design units to pixels."""
    return int(v * SS)


def canvas():
    img = Image.new("RGB", (W, H), BG)
    for cx, cy, r, a in [(0.15, 0.10, 0.55, 0.30), (0.98, 0.48, 0.50, 0.20),
                         (0.40, 1.02, 0.60, 0.14)]:
        layer = Image.new("RGB", (W, H), BG)
        ImageDraw.Draw(layer).ellipse(
            [(cx - r) * W, (cy - r) * H, (cx + r) * W, (cy + r) * H],
            fill=GLOW)
        img = Image.blend(img, layer, a)
    return img.filter(ImageFilter.GaussianBlur(W * 0.10))


def brand_tile(size):
    tile = Image.new("RGB", (size, size))
    d = ImageDraw.Draw(tile)
    for i in range(size * 2):
        t = i / (size * 2 - 1)
        a, b, k = ((CRIMSON, BURGUNDY, t / 0.5) if t < 0.5
                   else (BURGUNDY, MAROON, (t - 0.5) / 0.5))
        d.line([(i, 0), (0, i)],
               fill=tuple(int(a[j] + (b[j] - a[j]) * k) for j in range(3)),
               width=2)
    d.text((size / 2, size / 2 - size * 0.03), "W",
           font=ImageFont.truetype(BOLD, int(size * 0.52)),
           fill=(255, 250, 242), anchor="mm")
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, size - 1, size - 1], radius=int(size * 0.26), fill=255)
    return tile, mask


def header(img, d, n):
    tile, mask = brand_tile(u(72))
    img.paste(tile, (u(M), u(M)), mask)
    d.text((u(M + 72 + 18), u(M + 36)), "Wisp", font=font(BOLD, 40),
           fill=TEXT, anchor="lm")
    d.text((u(DW - M), u(M + 36)), f"{n} / {TOTAL}", font=font(REG, 32),
           fill=MUTED, anchor="rm")


def footer(d):
    d.line([(u(M), u(1398)), (u(DW - M), u(1398))], fill=HAIR, width=SS)
    d.text((u(M), u(1442)), "Built with Flutter and Firebase",
           font=font(REG, 30), fill=MUTED, anchor="lm")
    d.text((u(DW - M), u(1442)), "vayne", font=font(BOLD, 32), fill=TEXT,
           anchor="rm")


def wrap(d, text, fnt, width):
    """Word-wraps [text] to [width] pixels."""
    out, line = [], ""
    for word in text.split():
        trial = f"{line} {word}".strip()
        if d.textlength(trial, font=fnt) <= width:
            line = trial
        else:
            out.append(line)
            line = word
    if line:
        out.append(line)
    return out


def kicker(d, y, text):
    d.text((u(M), u(y)), text.upper(), font=font(BOLD, 30), fill=ACCENT)


def lines(d, y, texts, size, gap, color=TEXT, bold=True, x=M):
    f = font(BOLD if bold else REG, size)
    for text in texts:
        d.text((u(x), u(y)), text, font=f, fill=color)
        y += gap
    return y


def phone(shot_path, width):
    """A screenshot in a simple rounded phone frame, [width] in pixels."""
    shot = Image.open(shot_path).convert("RGB")
    h = int(shot.height * width / shot.width)
    shot = shot.resize((width, h), Image.LANCZOS)
    bezel, radius = u(12), u(40)
    frame = Image.new("RGBA", (width + 2 * bezel, h + 2 * bezel), (0, 0, 0, 0))
    ImageDraw.Draw(frame).rounded_rectangle(
        [0, 0, frame.width - 1, frame.height - 1], radius=radius + bezel,
        fill=(30, 22, 26, 255))
    mask = Image.new("L", shot.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, shot.width - 1, shot.height - 1], radius=radius, fill=255)
    frame.paste(shot, (bezel, bezel), mask)
    return frame


def place_phone(img, frame, x, top):
    """Drops [frame] onto [img] with a soft shadow. Returns the new image."""
    rgba = img.convert("RGBA")
    shadow = Image.new("RGBA", rgba.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        [x + u(8), top + u(18), x + frame.width + u(8),
         top + frame.height + u(18)], radius=u(52), fill=(46, 21, 32, 64))
    rgba = Image.alpha_composite(
        rgba, shadow.filter(ImageFilter.GaussianBlur(u(22))))
    rgba.alpha_composite(frame, (x, top))
    return rgba.convert("RGB")


# ------------------------------------------------------------- the slides

def slide_cover():
    """The hook. Most people decide on this slide whether to swipe."""
    img = canvas()
    d = ImageDraw.Draw(img)
    header(img, d, 1)

    y = lines(d, 310, ["Our trip plans", "kept getting lost",
                       "in the group chat."], size=94, gap=108)
    y += 36
    y = lines(d, y, ["So I built an app for my", "friends and my partner."],
              size=46, gap=62, color=MUTED, bold=False)

    # What goes in it.
    y += 64
    x, h, chip_f = u(M), u(76), font(BOLD, 34)
    for label in ["Trip plans", "Wishlists", "Watchlists", "Just notes"]:
        tw = d.textlength(label, font=chip_f)
        pad = u(26)
        if x + tw + 2 * pad > u(DW - M):  # wrap the chips
            x, y = u(M), y + 96
        d.rounded_rectangle([x, u(y), x + tw + 2 * pad, u(y) + h],
                            radius=h // 2, fill=CHIP, outline=HAIR, width=SS)
        d.text((x + pad, u(y) + h / 2), label, font=chip_f, fill=ACCENT,
               anchor="lm")
        x += tw + 2 * pad + u(16)

    # A nudge to keep going, where the thumb is.
    d.text((u(M), u(1306)), "Not for sale. Just for us.", font=font(REG, 36),
           fill=TEXT, anchor="lm")
    d.text((u(DW - M), u(1306)), "Swipe  →", font=font(BOLD, 38),
           fill=ACCENT, anchor="rm")
    footer(d)
    return img


def slide_why():
    img = canvas()
    d = ImageDraw.Draw(img)
    header(img, d, 2)
    kicker(d, 268, "Why I built it")
    y = lines(d, 316, ["Plans kept changing.", "Nothing kept up."],
              size=78, gap=92)
    y += 56
    lead_f, body_f = font(BOLD, 46), font(REG, 38)
    for lead, body in [
        ("The Google Doc never matched the plan.",
         "Friends changed their minds. The doc didn’t."),
        ("Wishlists got lost in the chat.",
         "Films, places, gift ideas — buried."),
        ("Nobody knew who was booking what.",
         "Now every task has a name on it."),
        ("Recommendations disappeared.",
         "Now they’re saved with the map link."),
    ]:
        for line in wrap(d, lead, lead_f, u(DW - 2 * M)):
            d.text((u(M), u(y)), line, font=lead_f, fill=TEXT)
            y += 58
        y += 4
        for line in wrap(d, body, body_f, u(DW - 2 * M)):
            d.text((u(M), u(y)), line, font=body_f, fill=MUTED)
            y += 50
        y += 82
    footer(d)
    return img


def slide_screens(n, kick, heading, shots):
    """Two real screens side by side, each named underneath."""
    img = canvas()
    d = ImageDraw.Draw(img)
    header(img, d, n)
    kicker(d, 250, kick)
    for i, text in enumerate(wrap(d, heading, font(BOLD, 58), u(DW - 2 * M))):
        d.text((u(M), u(292 + i * 70)), text, font=font(BOLD, 58), fill=TEXT)

    frames = [phone(OUT / path, u(400)) for path, _ in shots]
    gap = u(64)
    x = (W - (sum(f.width for f in frames) + gap)) // 2
    top = u(400)
    for frame, (_, caption) in zip(frames, shots):
        img = place_phone(img, frame, x, top)
        d = ImageDraw.Draw(img)
        d.text((x + frame.width / 2, top + frame.height + u(46)), caption,
               font=font(BOLD, 36), fill=TEXT, anchor="mm")
        x += frame.width + gap
    footer(d)
    return img


def slide_groups():
    """The close: every kind of list, and how getting in works."""
    img = canvas()
    d = ImageDraw.Draw(img)
    header(img, d, 5)
    kicker(d, 250, "All of it, in one place")
    lines(d, 292, ["A trip, a trek, us,", "and lists just for me."],
          size=58, gap=70)

    frame = phone(OUT / "shot_groups_light.jpg", u(400))
    top = u(468)
    img = place_phone(img, frame, u(M), top)
    d = ImageDraw.Draw(img)

    x = M + 400 + 24 + 54
    col = DW - M - x
    y = 520
    lead_f, body_f = font(BOLD, 42), font(REG, 35)
    for n, (lead, body) in enumerate([
        ("Sign in with Google.", "No sign-up form. No password to forget."),
        ("Join with a code.", "The only way in, so it stays private."),
        ("Nothing goes missing.", "Every plan and wishlist, on everyone’s "
                                  "phone."),
    ], start=1):
        d.text((u(x), u(y)), f"{n}", font=font(BOLD, 42), fill=ACCENT)
        tx, tw = x + 44, col - 44
        for line in wrap(d, lead, lead_f, u(tw)):
            d.text((u(tx), u(y)), line, font=lead_f, fill=TEXT)
            y += 54
        y += 6
        for line in wrap(d, body, body_f, u(tw)):
            d.text((u(tx), u(y)), line, font=body_f, fill=MUTED)
            y += 46
        y += 60

    # Under the steps: how to get it. The tester link goes out one DM
    # at a time (Firebase App Distribution), which keeps it to people
    # who actually want it.
    y += 10
    d.line([(u(tx - 44), u(y)), (u(DW - M), u(y))], fill=HAIR, width=SS)
    y += 34
    d.text((u(x), u(y)), "Want to try it?", font=font(BOLD, 40),
           fill=ACCENT)
    y += 54
    d.text((u(x), u(y)), "DM me for a tester link.", font=font(BOLD, 34),
           fill=TEXT)
    footer(d)
    return img


def main():
    OUT.mkdir(exist_ok=True)
    slides = [
        ("1-hook", slide_cover()),
        ("2-why", slide_why()),
        ("3-trip", slide_screens(
            3, "One trip, every list", "From Pune to the beach, and back.",
            [("shot_itinerary_light.jpg", "Itinerary from Pune"),
             ("shot_food_dark.jpg", "Foods to try")])),
        ("4-wishlists", slide_screens(
            4, "And everything we want", "Places to see, things to bring home.",
            [("shot_places_dark.jpg", "Places must visit"),
             ("shot_buy_light.jpg", "Items to buy")])),
        ("5-groups", slide_groups()),
    ]
    # Slides from earlier versions, so nothing stale sits beside these.
    for old in ["wisp-3-screens.png", "wisp-4-learned.png",
                "wisp-5-learned.png"]:
        (OUT / old).unlink(missing_ok=True)

    finals = []
    for name, img in slides:
        final = img.resize(OUT_SIZE, Image.LANCZOS)
        final.save(OUT / f"wisp-{name}.png", "PNG")
        finals.append(final)
        print("wrote", f"linkedin/wisp-{name}.png", final.size)
    finals[0].save(OUT / "wisp-carousel.pdf", "PDF", resolution=144,
                   save_all=True, append_images=finals[1:])
    print("wrote linkedin/wisp-carousel.pdf")


if __name__ == "__main__":
    main()
