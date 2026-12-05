# Ubuntu Desktops for Windows

Switch between Windows virtual desktops with Ubuntu-style shortcuts. Tap the left Windows key to see open windows and desktop thumbnails in Task View.

| Shortcut | Action |
| --- | --- |
| Ctrl + Alt + ← | Switch to the desktop on the left |
| Ctrl + Alt + → | Switch to the desktop on the right |
| Left Win alone | Open Task View |
| Ctrl + Esc | Open the Start menu |
| Win + Ctrl + D | Create a desktop |

Switching stops at the first or last desktop. Windows key combinations such as Win + E still work.

## Get started

1. Install [AutoHotkey v2](https://www.autohotkey.com/) on Windows 10 or 11.
2. [Download Ubuntu-Desktops.ahk](https://raw.githubusercontent.com/BarabanovV/ubuntu-desktops-ahk/main/Ubuntu-Desktops.ahk) and save it with the `.ahk` extension.
3. Double-click the script. If you have only one desktop, press **Win + Ctrl + D** to create another, then **Ctrl + Alt + ←** to switch back.

## Start at sign-in

Press **Win + R**, enter `shell:startup`, and place a shortcut to the script in the folder that opens. Keep the script in its original location so the shortcut can find it.

To stop the script, right-click its tray icon (tooltip: **Рабочие столы**) and select **Exit**. Remove the shortcut from the Startup folder to disable automatic launch.

## License

[MIT](LICENSE)
