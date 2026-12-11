# Ubuntu Desktops for Windows

Hold **Ctrl + Left Alt** for a moment to see a compact row of numbered desktops near the bottom of the screen. The current desktop is orange. Your active window keeps focus until you switch.

| Shortcut | Action |
| --- | --- |
| Ctrl + Left Alt + ← | Switch immediately to the previous desktop, wrapping from first to last |
| Ctrl + Left Alt + → | Switch immediately to the next desktop, wrapping from last to first |
| Left Win alone | Open Windows Task View with full desktop previews |
| Ctrl + Esc | Open the Start menu |
| Win + Ctrl + D | Create a desktop |

Keep holding **Ctrl + Left Alt** and tap either arrow repeatedly to move through desktops. Release either modifier to hide the strip. Right Alt stays available for AltGr, and Windows shortcuts such as Win + E still work.

On Windows 11 build 26300, the script uses Explorer’s internal interface to jump directly between desktops. On other builds it uses Windows shortcuts and may pass through intermediate desktops when wrapping.

## Switch by monitor

Move the pointer to a monitor and hold **Ctrl + Left Alt**. The numbered strip appears on that monitor without a click. The arrow keys keep targeting that screen until you release a modifier. To change screens, release the keys, move the pointer and hold them again.

**Independent switching is experimental and enabled on Windows 11 build 26300 only.** In extended display mode, each monitor remembers its own selection from the same list of desktops. For example, you can leave a video on Desktop 2 on the secondary screen while switching the primary screen between Desktops 1 and 3. Other Windows builds still show the strip under the pointer, but switching affects all screens together.

Windows Task View and desktop creation remain global. The script moves secondary windows between Windows desktops to keep the selected group visible. Task View can therefore show temporary window assignments. Some windows, including elevated apps and tool windows, may stay outside this arrangement.

When you disconnect a display with **Win + P**, the script tries to return its windows to their original Windows desktops. When you extend again, it reuses the saved selection if Windows reports the same display name during this session. Windows handles physical window placement. To restore desktop assignments before stopping the script, use **Exit** in the tray menu.

## Get started

1. Install [AutoHotkey v2](https://www.autohotkey.com/) on Windows 10 or 11.
2. [Download the repository ZIP](https://github.com/BarabanovV/ubuntu-desktops-ahk/archive/refs/heads/main.zip) and extract it. Keep `Ubuntu-Desktops.ahk` and `Atlas-Workspace-Wallpaper.ahk` together when installing or updating.
3. Double-click `Ubuntu-Desktops.ahk`. If you have only one desktop, press **Win + Ctrl + D** to create another, then **Ctrl + Left Alt + ←** to switch back.

## Wallpaper Atlas

On Windows 11 build 26300, the switcher checks the wallpaper that Wallpaper Atlas applied to each monitor. When Atlas finishes rendering a new image, the switcher updates Explorer’s virtual desktop wallpaper and checks it again before a shortcut switches desktops. Atlas starts through its own Windows startup setting.

Switching forward and back after an automatic wallpaper change has been verified across five desktops on one active 4K monitor. Restoring different images on two active monitors still needs a live test.

## Switch apps from PhoneBox

On Windows 11 build 26300, the [PhoneBox app buttons](https://github.com/BarabanovV/workstation-setup/tree/main/phonebox/windows#home-controls) use the target window’s monitor. Keyboard shortcuts still follow the pointer.

Update both scripts and restart `Ubuntu-Desktops.ahk`. When the target is on another desktop, `Toggle-AppWindow.ahk` posts the window handle via `PhoneBox.FocusWorkspace.v1`. For a primary screen target, the helper keeps the secondary windows visible while jumping directly to the destination. For a secondary screen target, it changes only that monitor’s selection.

## Switch desktops from the taskbar

To jump to an open window on another desktop, enable this optional Windows 11 setting.

1. Open **Settings → System → Multitasking** and expand **Desktops**.
2. Set **On the taskbar, show all the open windows** to **On all desktops**.

For example, if Chrome is open on Desktop 2, click its taskbar icon from Desktop 1 to switch to that window. If several windows are open, select the one you want from the previews.

This setting applies to all apps. You can keep **Alt + Tab** limited to the current desktop. [Microsoft’s guide to multiple desktops](https://support.microsoft.com/en-us/windows/experience/configure-multiple-desktops-in-windows)

## Auto-hidden taskbar in ChatGPT

When the foreground ChatGPT window covers its monitor edge to edge, the script leaves two pixels free at the bottom and clears Explorer’s fullscreen flag. Move the pointer to the bottom edge to reveal the taskbar, then move away to hide it. This also lets [PhoneBox Android Mouse](https://github.com/BarabanovV/workstation-setup/tree/main/phonebox/windows#android-mouse-over-usb) recognize the desktop edge in its entry zone.

## Start at sign-in

For a combined sign-in task with configurable window placement, see [Restore windows at sign-in](https://github.com/BarabanovV/workstation-setup/tree/main/windows/desktop-layout). Choose one startup method to avoid duplicate launches.

For the desktop switcher alone, press **Win + R**, enter `shell:startup`, and place a shortcut to the script in the folder that opens. Keep the script in its original location so the shortcut can find it.

To stop the script, right-click its tray icon (**Рабочие столы под курсором**) and select **Exit**. Remove the shortcut from the Startup folder to disable automatic launch.

## License

[MIT](LICENSE)
