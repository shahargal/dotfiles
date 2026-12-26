---
id: rex-themes
title: Import and select the Rex themes
after: files
---

Rex keeps imported themes in its own preferences, not in files. From this package's folder:

    for t in themes/*; do rex do client.theme.import path="$PWD/$t"; done
    rex do client.setting.themes.dark.palette value="Ofirkai"
    rex do client.setting.interface.appearance.style value=classic
    rex do client.setting.interface.appearance.tint value=true
    rex do client.setting.themes.light.palette value="Catppuccin Latte"
