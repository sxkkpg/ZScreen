import json, os, shutil

S = 'fill="none" stroke="#000" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"'
F = 'fill="#000"'

ICONS = {
    "home": f'<path {S} d="M4 15a8 8 0 1 1 16 0"/><path {S} d="M12 15l4-5"/><circle {F} cx="12" cy="15" r="1.6"/>',
    "mirror": f'<rect {S} x="3" y="6" width="13" height="10" rx="2"/><path {S} d="M8 19h12a1 1 0 0 0 1-1V9"/>',
    "settings": f'<path {S} d="M20.94 9.81 L20.94 14.19 L18.45 14.73 L18.49 14.63 L19.87 16.77 L16.77 19.87 L14.63 18.49 L14.73 18.45 L14.19 20.94 L9.81 20.94 L9.27 18.45 L9.37 18.49 L7.23 19.87 L4.13 16.77 L5.51 14.63 L5.55 14.73 L3.06 14.19 L3.06 9.81 L5.55 9.27 L5.51 9.37 L4.13 7.23 L7.23 4.13 L9.37 5.51 L9.27 5.55 L9.81 3.06 L14.19 3.06 L14.73 5.55 L14.63 5.51 L16.77 4.13 L19.87 7.23 L18.49 9.37 L18.45 9.27Z"/><circle {S} cx="12" cy="12" r="2.8"/>',
    "qr": f'<path {S} d="M4 8V5a1 1 0 0 1 1-1h3M16 4h3a1 1 0 0 1 1 1v3M20 16v3a1 1 0 0 1-1 1h-3M8 20H5a1 1 0 0 1-1-1v-3"/><rect {S} x="8" y="8" width="3" height="3"/><rect {S} x="13" y="13" width="3" height="3"/><path {S} d="M13 8h3v3M8 13v3h3"/>',
    "wifi": f'<path {S} d="M3 9.5a13 13 0 0 1 18 0M6 13a8.5 8.5 0 0 1 12 0M9 16.4a4 4 0 0 1 6 0"/><circle {F} cx="12" cy="19.4" r="1.3"/>',
    "copy": f'<rect {S} x="8" y="8" width="12" height="12" rx="2"/><path {S} d="M16 8V6a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h2"/>',
    "bolt": f'<path {S} d="M13 3L5 13.5h6L10 21l8-10.5h-6z"/>',
    "sun": f'<circle {S} cx="12" cy="12" r="4"/><path {S} d="M12 2.5v2M12 19.5v2M2.5 12h2M19.5 12h2M5.3 5.3l1.4 1.4M17.3 17.3l1.4 1.4M5.3 18.7l1.4-1.4M17.3 6.7l1.4-1.4"/>',
    "moon": f'<path {S} d="M20 14.5A8 8 0 0 1 9.5 4a8 8 0 1 0 10.5 10.5z"/>',
    "contrast": f'<circle {S} cx="12" cy="12" r="8.5"/><path {F} d="M12 3.5a8.5 8.5 0 0 1 0 17z"/>',
    "language": f'<path {S} d="M4 5h9M8.5 3v2M6 5c.8 3 3 5.5 6 7M11 5c-.8 3.2-3 6-6.5 7.5"/><path {S} d="M12.5 20l3.5-8 3.5 8M13.7 17.3h4.6"/>',
    "palette": f'<path {S} d="M12 3.5a8.5 8.5 0 0 0 0 17c1.2 0 1.8-.8 1.8-1.7 0-1.4-1.3-1.8-1.3-3 0-1 .8-1.8 1.8-1.8h2.2a3.8 3.8 0 0 0 3.8-3.8C20.3 6.8 16.6 3.5 12 3.5z"/><circle {F} cx="7.8" cy="11" r="1.2"/><circle {F} cx="10" cy="7.3" r="1.2"/><circle {F} cx="14.6" cy="7.5" r="1.2"/>',
    "gauge": f'<path {S} d="M3.5 16a8.5 8.5 0 1 1 17 0"/><path {S} d="M12 16l4.5-4.5"/><path {S} d="M7 16h-.5M17.5 16H17"/>',
    "picture": f'<rect {S} x="3" y="5" width="18" height="14" rx="2"/><path {S} d="M3 16l5-5 4 4 3-3 6 6"/><circle {S} cx="16" cy="9" r="1.4"/>',
    "font": f'<path {S} d="M4 19l5.5-14L15 19M6.2 14h6.6"/><path {S} d="M16 11.5a2.5 2.5 0 1 1 0 5 2.5 2.5 0 0 1 0-5zM18.5 11.5V19"/>',
    "network": f'<rect {S} x="9" y="3.5" width="6" height="5" rx="1"/><rect {S} x="3" y="15.5" width="6" height="5" rx="1"/><rect {S} x="15" y="15.5" width="6" height="5" rx="1"/><path {S} d="M12 8.5v3.5M6 15.5V12h12v3.5"/>',
    "log": f'<path {S} d="M6 3.5h8l4 4V20a.5.5 0 0 1-.5.5h-11A.5.5 0 0 1 6 20z"/><path {S} d="M9 11h6M9 14.5h6M9 18h3"/>',
    "reset": f'<path {S} d="M4.5 12a7.5 7.5 0 1 0 2.2-5.3"/><path {S} d="M4.5 4.5v4h4"/>',
    "help": f'<circle {S} cx="12" cy="12" r="8.5"/><path {S} d="M9.6 9.6a2.5 2.5 0 1 1 3.4 2.3c-.6.3-1 .8-1 1.5v.4"/><circle {F} cx="12" cy="16.8" r="1.1"/>',
    "info": f'<circle {S} cx="12" cy="12" r="8.5"/><path {S} d="M12 11v5.5"/><circle {F} cx="12" cy="7.8" r="1.1"/>',
    "sparkle": f'<path {S} d="M12 3.5l1.9 5.1 5.1 1.9-5.1 1.9-1.9 5.1-1.9-5.1-5.1-1.9 5.1-1.9z"/><path {S} d="M18.5 16.5l.7 1.8 1.8.7-1.8.7-.7 1.8-.7-1.8-1.8-.7 1.8-.7z"/>',
    "sliders": f'<path {S} d="M4 7h9M17 7h3M4 17h3M11 17h9"/><circle {S} cx="15" cy="7" r="2"/><circle {S} cx="9" cy="17" r="2"/>',
    "wand": f'<path {S} d="M4 20L15 9M13 7l4 4"/><path {S} d="M18 3.5v3M16.5 5h3M8 4v2M7 5h2"/>',
    "location": f'<path {S} d="M12 21s-6.5-6-6.5-11a6.5 6.5 0 0 1 13 0c0 5-6.5 11-6.5 11z"/><circle {S} cx="12" cy="10" r="2.4"/>',
    "circle": f'<circle {S} cx="12" cy="12" r="8.5"/>',
    "check": f'<path {S} d="M5 12.5l4.5 4.5L19 7.5"/>',
    "check-circle": f'<circle {S} cx="12" cy="12" r="8.5"/><path {S} d="M8 12.3l2.7 2.7L16 9.7"/>',
    "warning": f'<path {S} d="M10.3 4.5a2 2 0 0 1 3.4 0l7.2 12.6A2 2 0 0 1 19.2 20H4.8a2 2 0 0 1-1.7-2.9z"/><path {S} d="M12 9.5v4"/><circle {F} cx="12" cy="16.6" r="1.1"/>',
    "close": f'<path {S} d="M6 6l12 12M18 6L6 18"/>',
    "chevron": f'<path {S} d="M9.5 5.5L16 12l-6.5 6.5"/>',
    "stop": f'<rect {F} x="6" y="6" width="12" height="12" rx="2.5"/>',
    "play": f'<path {F} d="M8 5.3v13.4a1 1 0 0 0 1.5.9l10.6-6.7a1 1 0 0 0 0-1.8L9.5 4.4A1 1 0 0 0 8 5.3z"/>',
    "plus": f'<path {S} d="M12 5v14M5 12h14"/>',
    "trash": f'<path {S} d="M4.5 7h15M10 7V4.5h4V7M6.5 7l1 12.5a1 1 0 0 0 1 1h7a1 1 0 0 0 1-1L17.5 7"/>',
    "share": f'<path {S} d="M12 15V3.5M8 7.5l4-4 4 4"/><path {S} d="M7 11H6a1.5 1.5 0 0 0-1.5 1.5v6A1.5 1.5 0 0 0 6 20h12a1.5 1.5 0 0 0 1.5-1.5v-6A1.5 1.5 0 0 0 18 11h-1"/>',
    "code": f'<path {S} d="M8.5 7L3.5 12l5 5M15.5 7l5 5-5 5M13.5 4.5l-3 15"/>',
    "shield": f'<path {S} d="M12 3l7.5 3v5.5c0 4.6-3.2 8-7.5 9.5-4.3-1.5-7.5-4.9-7.5-9.5V6z"/><path {S} d="M8.8 12.2l2.2 2.2 4.2-4.4"/>',
    "map": f'<path {S} d="M3.5 6.5l5.5-2.5 6 2.5 5.5-2.5v13.5l-5.5 2.5-6-2.5-5.5 2.5z"/><path {S} d="M9 4v13.5M15 6.5V20"/>',
    "pulse": f'<path {S} d="M3 12h4l2-5.5 4 11 2-5.5h6"/>',
    "display": f'<rect {S} x="3" y="4.5" width="18" height="12" rx="2"/><path {S} d="M9 20h6M12 16.5V20"/>',
    "lock": f'<rect {S} x="5" y="10.5" width="14" height="10" rx="2"/><path {S} d="M8 10.5V8a4 4 0 0 1 8 0v2.5"/>',
    "camera": f'<path {S} d="M4.5 8h3l1.6-2.5h5.8L16.5 8h3a1 1 0 0 1 1 1v9.5a1 1 0 0 1-1 1h-15a1 1 0 0 1-1-1V9a1 1 0 0 1 1-1z"/><circle {S} cx="12" cy="13.5" r="3.5"/>',
    "link": f'<path {S} d="M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1"/><path {S} d="M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1"/>',
    "torch": f'<path {S} d="M8 3.5h8v4l-2 3.5v9.5h-4V11L8 7.5z"/><path {S} d="M8 7.5h8M12 13.5v2"/>',
    "broadcast": f'<circle {F} cx="12" cy="12" r="2"/><path {S} d="M8.2 8.2a5.4 5.4 0 0 0 0 7.6M15.8 8.2a5.4 5.4 0 0 1 0 7.6M5.4 5.4a9.3 9.3 0 0 0 0 13.2M18.6 5.4a9.3 9.3 0 0 1 0 13.2"/>',
    "pause": f'<circle {S} cx="12" cy="12" r="8.5"/><path {S} d="M10 9v6M14 9v6"/>',
    "calendar": f'<rect {S} x="3.5" y="5" width="17" height="15.5" rx="2"/><path {S} d="M3.5 9.5h17M8 3v4M16 3v4"/>',
    "phone": f'<rect {S} x="6.5" y="2.5" width="11" height="19" rx="2.5"/><path {S} d="M10.5 18.5h3"/>',
}

def battery(level, bolt=False):
    body = f'<rect {S} x="2.5" y="7" width="17" height="10" rx="2.5"/><path {S} d="M22 10.5v3"/>'
    if bolt:
        body += f'<path {F} d="M11.8 8.3L7.8 12.6h2.7l-.8 3.1 4-4.3H11z"/>'
    elif level > 0:
        w = 13 * level
        body += f'<rect {F} x="4.5" y="9" width="{w:.1f}" height="6" rx="1"/>'
    return body

for name, lv in [("battery-0", 0), ("battery-25", .25), ("battery-50", .5), ("battery-75", .75), ("battery-100", 1)]:
    ICONS[name] = battery(lv)
ICONS["battery-charging"] = battery(0, bolt=True)

def svg(inner):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 24 24">{inner}</svg>\n'

if __name__ == "__main__":
    here = os.path.dirname(os.path.abspath(__file__))
    assets = os.path.join(here, "..", "ios", "MotoLink", "Assets.xcassets")
    shutil.rmtree(os.path.join(assets, "Icons"), ignore_errors=True)
    names = sorted(ICONS)
    half = (len(names) + 1) // 2
    for group, chunk in (("Icons-A", names[:half]), ("Icons-B", names[half:])):
        xc = os.path.join(assets, group)
        shutil.rmtree(xc, ignore_errors=True)
        os.makedirs(xc)
        json.dump({"info": {"author": "xcode", "version": 1}, "properties": {"provides-namespace": False}},
                  open(os.path.join(xc, "Contents.json"), "w"), indent=2)
        for name in chunk:
            d = os.path.join(xc, f"i-{name}.imageset")
            os.makedirs(d)
            open(os.path.join(d, f"{name}.svg"), "w").write(svg(ICONS[name]))
            json.dump({
                "images": [{"filename": f"{name}.svg", "idiom": "universal"}],
                "info": {"author": "xcode", "version": 1},
                "properties": {"preserves-vector-representation": True, "template-rendering-intent": "template"},
            }, open(os.path.join(d, "Contents.json"), "w"), indent=2)
    print(len(ICONS), "icons")
