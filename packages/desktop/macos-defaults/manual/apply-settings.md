---
id: macos-settings-by-hand
title: Apply the macOS settings that need sudo or a permission
after: files
requires: [logout]
---

1. Sleep timers: `sudo pmset -b displaysleep 15 sleep 15; sudo pmset -c displaysleep 30 sleep 30`
2. Turn Spotlight indexing off (Raycast replaces it): `sudo mdutil -a -i off; sudo mdutil -a -E`
3. Hotkeys without a logout: `/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u`
4. Pointer, in System Settings > Accessibility > Display: size about 1.75x, white fill, black outline.
