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


def mix(a, b, k):
    k = max(0.0, min(1.0, k))
    pa = [int(a[i:i + 2], 16) for i in (1, 3, 5)]
    pb = [int(b[i:i + 2], 16) for i in (1, 3, 5)]
    return "#" + "".join(f"{round(x + (y - x) * k):02X}" for x, y in zip(pa, pb))


def zone(t):
    white, yellow, red = "#F4F6FA", "#FFC400", "#FF3B30"
    if t < 0.45:
        return white
    if t < 0.72:
        return mix(white, yellow, (t - 0.45) / 0.27)
    return mix(yellow, red, (t - 0.72) / 0.22)


def tach(x0, y_base, width, count, lit, h_min, h_max, gap):
    seg_w = (width - gap * (count - 1)) / count
    out = []
    for i in range(count):
        t = i / (count - 1)
        h = h_min + (h_max - h_min) * t
        x = x0 + i * (seg_w + gap)
        color = zone(t) if i < lit else ("#3A1715" if t > 0.8 else TICK_OFF)
        out.append(f'<rect x="{x:.1f}" y="{y_base - h:.1f}" width="{seg_w:.1f}" height="{h:.1f}" rx="7" fill="{color}"/>')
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
  </defs>
  <rect width="1024" height="1024" rx="{radius}" fill="url(#bg)"/>
  <rect x="122" y="170" width="780" height="684" rx="92" fill="url(#screen)" stroke="{BEZEL}" stroke-width="10"/>
  <g>
    {tach(196, 410, 632, 12, 11, 46, 150, 14)}
  </g>
  <g>
    {digits("88", 512, 470, 132, 250, 34, 40)}
  </g>
</svg>
"""


if __name__ == "__main__":
    open("app-icon.svg", "w").write(icon(False))
    open("logo.svg", "w").write(icon(True))
    print("wrote app-icon.svg and logo.svg")
