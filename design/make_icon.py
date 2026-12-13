SEGMENTS = {
    "0": "abcdef", "1": "bc", "2": "abdeg", "3": "abcdg", "4": "bcfg",
    "5": "acdfg", "6": "acdefg", "7": "abc", "8": "abcdefg", "9": "abcdfg",
}

BG_TOP = "#171B22"
BG_BOTTOM = "#0B0D11"
SCREEN = "#05070A"
BEZEL = "#262C36"
LIT = "#F5F7FA"
UNLIT = "#10141A"
ACCENT = "#FFB020"
TRACK = "#1A1F27"


def seven_seg(x, y, w, h, t, lit, skew=0.10):
    g = t * 0.16
    hh = h / 2

    def hseg(cx, cy, length):
        x0, x1 = cx + g, cx + length - g
        return [(x0, cy), (x0 + t / 2, cy - t / 2), (x1 - t / 2, cy - t / 2), (x1, cy),
                (x1 - t / 2, cy + t / 2), (x0 + t / 2, cy + t / 2)]

    def vseg(cx, cy, length):
        y0, y1 = cy + g, cy + length - g
        return [(cx, y0), (cx + t / 2, y0 + t / 2), (cx + t / 2, y1 - t / 2), (cx, y1),
                (cx - t / 2, y1 - t / 2), (cx - t / 2, y0 + t / 2)]

    segs = {
        "a": hseg(x + t / 2, y + t / 2, w - t), "g": hseg(x + t / 2, y + hh, w - t),
        "d": hseg(x + t / 2, y + h - t / 2, w - t),
        "f": vseg(x + t / 2, y + t / 2, hh - t / 2), "b": vseg(x + w - t / 2, y + t / 2, hh - t / 2),
        "e": vseg(x + t / 2, y + hh, hh - t / 2), "c": vseg(x + w - t / 2, y + hh, hh - t / 2),
    }
    out = []
    for name, pts in segs.items():
        p = " ".join(f"{px + skew * (y + h - py):.1f},{py:.1f}" for px, py in pts)
        out.append(f'<polygon points="{p}" fill="{LIT if name in lit else UNLIT}" stroke-linejoin="round"/>')
    return "\n    ".join(out)


def speed(text, cx, y, w, h, t, gap):
    total = len(text) * w + (len(text) - 1) * gap
    x = cx - total / 2
    return "\n    ".join(seven_seg(x + i * (w + gap), y, w, h, t, SEGMENTS[c]) for i, c in enumerate(text))


def icon(rounded_bg):
    radius = 230 if rounded_bg else 0
    digits = speed("60", 496, 300, 190, 330, 46, 52)
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="{BG_TOP}"/>
      <stop offset="1" stop-color="{BG_BOTTOM}"/>
    </linearGradient>
  </defs>
  <rect width="1024" height="1024" rx="{radius}" fill="url(#bg)"/>
  <rect x="152" y="196" width="720" height="632" rx="72" fill="{SCREEN}" stroke="{BEZEL}" stroke-width="10"/>
  <g>
    {digits}
  </g>
  <rect x="402" y="672" width="220" height="16" rx="8" fill="#5B6473"/>
  <rect x="252" y="736" width="520" height="22" rx="11" fill="{TRACK}"/>
  <rect x="252" y="736" width="312" height="22" rx="11" fill="{ACCENT}"/>
</svg>
"""


if __name__ == "__main__":
    open("app-icon.svg", "w").write(icon(False))
    open("logo.svg", "w").write(icon(True))
    print("wrote app-icon.svg and logo.svg")
