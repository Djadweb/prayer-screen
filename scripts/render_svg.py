#!/usr/bin/env python3
"""Generates logo.svg, icon.svg and wordmark.svg from the same geometry as render_assets.swift."""
import math

OUT = "assets/logo"

GOLD_STOPS = """
      <stop offset="0" stop-color="#F6D68E"/>
      <stop offset="0.55" stop-color="#E8B45A"/>
      <stop offset="1" stop-color="#C08A3E"/>"""


def star_points(cx, cy, outer, inner):
    pts = []
    for i in range(16):
        ang = math.radians(i * 22.5 - 90)
        r = outer if i % 2 == 0 else inner
        pts.append(f"{cx + math.cos(ang) * r:.2f},{cy + math.sin(ang) * r:.2f}")
    return " ".join(pts)


def mark_group(x=0, y=0, scale=1.0):
    return f"""  <g transform="translate({x} {y}) scale({scale})">
    <mask id="crescent" maskUnits="userSpaceOnUse" x="0" y="0" width="1024" height="1024">
      <circle cx="430" cy="555" r="300" fill="#fff"/>
      <circle cx="565" cy="425" r="318" fill="#000"/>
    </mask>
    <rect width="1024" height="1024" fill="url(#gold)" mask="url(#crescent)"/>
    <polygon points="{star_points(706, 296, 92, 42)}" fill="url(#gold)"/>
  </g>"""


def svg(width, height, body, defs):
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}" fill="none">
  <defs>{defs}
  </defs>
{body}
</svg>
"""


gold_def = f"""  <linearGradient id="gold" gradientUnits="userSpaceOnUse" x1="260" y1="760" x2="700" y2="300">{GOLD_STOPS}
  </linearGradient>"""

# Mark only.
with open(f"{OUT}/logo.svg", "w") as f:
    f.write(svg(1024, 1024, mark_group(), gold_def))

# App icon tile.
icon_defs = gold_def + f"""
  <linearGradient id="midnight" gradientUnits="userSpaceOnUse" x1="512" y1="108" x2="512" y2="932">
      <stop offset="0" stop-color="#0E1630"/>
      <stop offset="1" stop-color="#1B2450"/>
  </linearGradient>
  <radialGradient id="glow" gradientUnits="userSpaceOnUse" cx="520" cy="500" r="470">
      <stop offset="0" stop-color="#E8B45A" stop-opacity="0.16"/>
      <stop offset="1" stop-color="#E8B45A" stop-opacity="0"/>
  </radialGradient>
  <filter id="shadow" x="-20%" y="-20%" width="140%" height="140%">
      <feDropShadow dx="0" dy="14" stdDeviation="15" flood-color="#000" flood-opacity="0.38"/>
  </filter>"""
icon_body = f"""  <rect x="100" y="108" width="824" height="824" rx="185" fill="#0E1630" filter="url(#shadow)"/>
  <rect x="100" y="108" width="824" height="824" rx="185" fill="url(#midnight)"/>
  <rect x="100" y="108" width="824" height="824" rx="185" fill="url(#glow)"/>
  <rect x="101.5" y="109.5" width="821" height="821" rx="183.5" stroke="#F6D68E" stroke-opacity="0.18" stroke-width="3"/>
{mark_group(215.5, 151.5, 0.68)}"""
with open(f"{OUT}/icon.svg", "w") as f:
    f.write(svg(1024, 1024, icon_body, icon_defs))

# Wordmark.
wordmark = f"""<svg xmlns="http://www.w3.org/2000/svg" width="1520" height="330" viewBox="0 0 1520 330" fill="none">
  <defs>{gold_def}
  </defs>
{mark_group(-35.3, -84.8, 0.46)}
  <text x="470" y="130" font-family="'Avenir Next', Avenir, 'Segoe UI', sans-serif" font-size="150" font-weight="500" fill="#E8B45A">PrayerScreen</text>
  <text x="472" y="260" font-family="Amiri, 'Noto Naskh Arabic', serif" font-size="84" fill="#F6D68E" direction="rtl">وقت الصلاة</text>
</svg>
"""
with open(f"{OUT}/wordmark.svg", "w") as f:
    f.write(wordmark)
print("wrote SVGs")
