#!/usr/bin/env python3
"""Checks that the iPhone app's text colors have enough contrast with their backgrounds.

Reads the colors straight from the Swift files, so it stays right when colors change:
  - every theme in ios/CareerPilot/Shared/Theme.swift, in light and dark mode
  - the interest tile colors in ios/CareerPilot/Interests/InterestCatalog.swift

WCAG 2.2 AA: normal text needs 4.5:1 (1.4.3); the edges of controls, like text boxes and chips,
need 3:1 (1.4.11). Exits with 1 if anything fails.
From the project folder:  python3 ios/scripts/check_contrast.py
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
THEME = (ROOT / "ios/CareerPilot/Shared/Theme.swift").read_text()
CATALOG = (ROOT / "ios/CareerPilot/Interests/InterestCatalog.swift").read_text()
MINIMUM = 4.5


def luminance(hex_color):
    channels = [((hex_color >> shift) & 255) / 255 for shift in (16, 8, 0)]
    linear = [c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4 for c in channels]
    return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]


def contrast(a, b):
    high, low = sorted([luminance(a), luminance(b)], reverse=True)
    return (high + 0.05) / (low + 0.05)


def pair(name):
    """A (light, dark) color from `static let name = Color(light: 0x..., dark: 0x...)`."""
    match = re.search(rf"static let {name} = Color\(light: (0x\w+), dark: (0x\w+)\)", THEME)
    return int(match.group(1), 16), int(match.group(2), 16)


def palettes():
    pattern = (r'ThemePalette\(id: "(\w+)".*?background: \((\w+), (\w+)\), card: \((\w+), (\w+)\),'
               r'\s*line: \((\w+), (\w+)\), agent: \((\w+), (\w+)\), agentSoft: \((\w+), (\w+)\),\s*solid: (\w+)\)')
    for m in re.finditer(pattern, THEME, re.S):
        v = [int(x, 16) for x in m.groups()[1:]]
        yield m.group(1), {"background": v[0:2], "card": v[2:4], "agent": v[6:8], "agentSoft": v[8:10], "solid": v[10]}


ink = (0x1B2230, 0xEEF0F4)        # ThemePalette default ink
ink2 = (0x59606E, 0xAAB0BD)       # ThemePalette default ink2
on_accent = (0xFFFFFF, 0x0E1118)  # ThemeColors.onAccent
kept, kept_soft = pair("kept"), pair("keptSoft")
awake, awake_soft = pair("awake"), pair("awakeSoft")
border = pair("border")
error = pair("error")
CONTROL_MINIMUM = 3.0

failures = []
checked = 0


def check(label, text, background, minimum=MINIMUM):
    global checked
    checked += 1
    ratio = contrast(text, background)
    if ratio < minimum:
        failures.append(f"{label}: {ratio:.2f}:1 (needs {minimum}:1)")


themes = list(palettes())
for theme, p in themes:
    for i, mode in enumerate(("light", "dark")):
        surfaces = {name: p[name][i] for name in ("background", "card", "agentSoft")}
        texts = {"ink": ink[i], "ink2": ink2[i], "agent": p["agent"][i], "kept": kept[i], "awake": awake[i],
                 "error": error[i]}
        for text_name, text in texts.items():
            for surface_name, surface in surfaces.items():
                check(f"{theme}/{mode} {text_name} on {surface_name}", text, surface)
        check(f"{theme}/{mode} onAccent on agent", on_accent[i], p["agent"][i])
        check(f"{theme}/{mode} white on solid", 0xFFFFFF, p["solid"])
        check(f"{theme}/{mode} kept on keptSoft", kept[i], kept_soft[i])
        check(f"{theme}/{mode} awake on awakeSoft", awake[i], awake_soft[i])
        check(f"{theme}/{mode} ink on keptSoft", ink[i], kept_soft[i])
        check(f"{theme}/{mode} ink on awakeSoft", ink[i], awake_soft[i])
        for surface_name, surface in surfaces.items():
            check(f"{theme}/{mode} control border on {surface_name}", border[i], surface, CONTROL_MINIMUM)

tiles = [int(x, 16) for x in re.findall(r"0x[0-9A-F]{6}", CATALOG.split("var tileColors")[1].split("}\n}")[0])]
for color in tiles:
    check(f"white on interest tile {color:#08x}", 0xFFFFFF, color)

print(f"Checked {checked} text/background pairs across {len(themes)} themes (light and dark) "
      f"and {len(tiles)} tile colors. Minimum: {MINIMUM}:1 for text, {CONTROL_MINIMUM}:1 for control edges.")
if failures:
    print(f"{len(failures)} below the minimum:")
    for line in failures:
        print("  " + line)
    sys.exit(1)
print("All pass.")
