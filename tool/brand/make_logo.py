"""Generates Kęsik logo SVG variants: a round 'bite' (disc with a bitten edge)
with a sprout inside."""
import sys, os
out = sys.argv[1]

# Three overlapping circles form the bite on the upper-right edge.
BITE = [(770, 250, 96), (860, 350, 92), (888, 480, 78)]

def mark(disc, sprout, bite_id):
    circles = "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="black"/>' for x, y, r in BITE)
    return f'''
  <mask id="{bite_id}" maskUnits="userSpaceOnUse" x="0" y="0" width="1024" height="1024">
    <rect width="1024" height="1024" fill="white"/>{circles}
  </mask>
  <circle cx="512" cy="512" r="380" fill="{disc}" mask="url(#{bite_id})"/>
  <g fill="{sprout}" transform="translate(490 548) scale(0.86) translate(-520 -500)">
    <path d="M500 700 C 496 610, 500 540, 520 470" stroke="{sprout}" stroke-width="34" stroke-linecap="round" fill="none"/>
    <path d="M512 520 C 430 540, 340 500, 318 400 C 412 372, 498 420, 512 520 Z"/>
    <path d="M522 470 C 540 370, 630 300, 742 318 C 728 430, 630 488, 522 470 Z"/>
  </g>'''

GRAD = '''<defs><linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
  <stop offset="0" stop-color="#3DD68C"/><stop offset="1" stop-color="#14804F"/>
</linearGradient></defs>'''

def svg(body, defs=""):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">{defs}{body}</svg>'

def scaled(s, body):
    return f'<g transform="translate(512 512) scale({s}) translate(-512 -512)">{body}</g>'

variants = {
    "icon": svg('<rect width="1024" height="1024" fill="url(#bg)"/>'
                + scaled(0.8, mark("#FFFFFF", "#1E9E62", "b1")), GRAD),
    "logo": svg('<rect width="1024" height="1024" rx="232" fill="url(#bg)"/>'
                + scaled(0.8, mark("#FFFFFF", "#1E9E62", "b2")), GRAD),
    "icon_foreground": svg(scaled(0.56, mark("#FFFFFF", "#1E9E62", "b3"))),
    "icon_background": svg('<rect width="1024" height="1024" fill="url(#bg)"/>', GRAD),
    "splash": svg(scaled(0.62, mark("#FFFFFF", "#1E9E62", "b4"))),
    "mark": svg(mark("#1E9E62", "#FFFFFF", "b5")),
}
for name, content in variants.items():
    with open(os.path.join(out, f"{name}.svg"), "w", encoding="utf-8") as f:
        f.write(content)
    with open(os.path.join(out, f"{name}.html"), "w", encoding="utf-8") as f:
        f.write('<!doctype html><html><head><style>html,body{margin:0;background:transparent}'
                'svg{display:block}</style></head><body>' + content + '</body></html>')
print("ok")
