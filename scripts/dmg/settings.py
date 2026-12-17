# dmgbuild settings for the AgentSignal installer window. scripts/make-dmg.sh runs:
#   dmgbuild -s scripts/dmg/settings.py "AgentSignal" build/AgentSignal.dmg
# scripts/dmg/make-background.py draws the background; the window size and icon spots below match it.
files = ["build/AgentSignal.app"]
symlinks = {"Applications": "/Applications"}
# No hide_extensions: it stores a Finder flag on the app that breaks strict signature checks. Finder hides ".app" anyway.
icon = "build/AgentSignal.app/Contents/Resources/AppIcon.icns"
background = "scripts/dmg/background.png"   # dmgbuild adds background@2x.png for Retina screens
window_rect = ((200, 120), (640, 420))
icon_size = 128
text_size = 14
icon_locations = {"AgentSignal.app": (170, 140), "Applications": (470, 140)}
