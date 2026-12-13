import math

SEGMENTS = {
    "0": "abcdef", "1": "bc", "2": "abdeg", "3": "abcdg", "4": "bcfg",
    "5": "acdfg", "6": "acdefg", "7": "abc", "8": "abcdefg", "9": "abcdfg",
}

BG_TOP = "#161A21"
BG_BOTTOM = "#090B0E"
SCREEN_TOP = "#0B0E13"
SCREEN_BOTTOM = "#040507"
BEZEL = "#252B35"
LIT = "#F4F6FA"
ACCENT_A = "#FFB020"
ACCENT_B = "#FF5A2E"
TICK_OFF = "#1B2029"
REDLINE = "#FF3B30"
REDLINE_OFF = "#3A1715"


def seven_seg(x, y, w, h, t, lit, skew=0.08):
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
        if name not in lit:
            continue
        p = " ".join(f"{px + skew * (y + h - py):.1f},{py:.1f}" for px, py in pts)
        out.append(f'<polygon points="{p}" fill="{LIT}"/>')
    return "\n    ".join(out)


def digits(text, cx, y, w, h, t, gap):
    total = len(text) * w + (len(text) - 1) * gap
    x = cx - total / 2 - 0.04 * h
    return "\n    ".join(seven_seg(x + i * (w + gap), y, w, h, t, SEGMENTS[c]) for i, c in enumerate(text))


def gauge(cx, cy, r, count, lit):
    start, end = 210.0, -30.0
    out = []
    for i in range(count):
        t = i / (count - 1)
        a = math.radians(start + (end - start) * t)
        r0, r1 = r - 64, r
        x0, y0 = cx + math.cos(a) * r0, cy - math.sin(a) * r0
        x1, y1 = cx + math.cos(a) * r1, cy - math.sin(a) * r1
        red = i >= count - 3
        if i < lit:
            color = REDLINE if red else "url(#hot)"
        else:
            color = REDLINE_OFF if red else TICK_OFF
        out.append(f'<line x1="{x0:.1f}" y1="{y0:.1f}" x2="{x1:.1f}" y2="{y1:.1f}" stroke="{color}" '
                   f'stroke-width="34" stroke-linecap="round"/>')
    return "\n    ".join(out)


def icon(rounded):
    radius = 230 if rounded else 0
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="{BG_TOP}"/>
      <stop offset="1" stop-color="{BG_BOTTOM}"/>
    </linearGradient>
    <linearGradient id="screen" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="{SCREEN_TOP}"/>
      <stop offset="1" stop-color="{SCREEN_BOTTOM}"/>
    </linearGradient>
    <linearGradient id="hot" gradientUnits="userSpaceOnUse" x1="200" y1="0" x2="824" y2="0">
      <stop offset="0" stop-color="{ACCENT_A}"/>
      <stop offset="1" stop-color="{ACCENT_B}"/>
    </linearGradient>
  </defs>
  <rect width="1024" height="1024" rx="{radius}" fill="url(#bg)"/>
  <rect x="132" y="150" width="760" height="724" rx="96" fill="url(#screen)" stroke="{BEZEL}" stroke-width="10"/>
  <g>
    {gauge(512, 560, 330, 13, 11)}
  </g>
  <g>
    {digits("88", 512, 470, 118, 210, 30, 34)}
  </g>
  <rect x="432" y="742" width="160" height="16" rx="8" fill="#4A525F"/>
</svg>
"""


if __name__ == "__main__":
    open("app-icon.svg", "w").write(icon(False))
    open("logo.svg", "w").write(icon(True))
    print("wrote app-icon.svg and logo.svg")
