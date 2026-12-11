; Match Explorer's workspace wallpaper to Atlas's last completed monitor render.
AtlasWallpaper(manager := 0, target := 0) {
    static previous := "", folder := EnvGet("LOCALAPPDATA") "\WallpaperAtlas\desktop"
    if VerCompare(A_OSVersion, "10.0.26300") != 0
        return
    try {
        if !ProcessExist("AtlasOfImagesStartup.exe") && !ProcessExist("AtlasOfImages.exe")
            return
        slot := Trim(FileRead(folder "\active-slot", "UTF-8"))
        if !RegExMatch(slot, "^[01]$")
            return
        stamp := slot "|" FileGetTime(folder "\active-slot") "|" MonitorGetCount()
        if !target && previous = stamp
            return
        wp := ComObject("{C2CF3110-460E-4FC1-B9D0-8A1C0C9CC4BD}", "{B92B56A9-8B55-4E14-9A89-0199BBB6F93B}")
        canvases := Map(), common := "", shared := true
        ComCall(6, wp, "uint*", &count := 0)
        loop count {
            ComCall(5, wp, "uint", A_Index-1, "ptr*", &device := 0)
            try {
                rect := Buffer(16)
                if ComCall(7, wp, "ptr", device, "ptr", rect, "int") != 0
                    continue
                w := NumGet(rect,8,"int")-NumGet(rect,0,"int"), h := NumGet(rect,12,"int")-NumGet(rect,4,"int")
                if w <= 0 || h <= 0
                    continue
                name := StrGet(device)
                path := folder "\wallpaper-" slot "-" w "x" h ".jpg"
                if AtlasMonitorPath(wp, name) != path || !FileExist(path)
                    return
                canvases[name] := path
                if common && common != path
                    shared := false
                common := path
            } finally DllCall("ole32\CoTaskMemFree", "ptr", device)
        }
        if !common || canvases.Count != MonitorGetCount()
            return
        if !shared {
            previous := stamp
            return canvases
        }
        if target && previous = stamp {
            ComCall(6, target, "ptr*", &saved := 0)
            try {
                raw := DllCall("combase\WindowsGetStringRawBuffer", "ptr", saved, "ptr", 0, "ptr")
                if raw && StrGet(raw) = common
                    return
            } finally DllCall("combase\WindowsDeleteString", "ptr", saved)
        }
        if !manager {
            shell := ComObject("{C2F03A33-21F5-47FA-B4BB-156362A2F239}", "{6D5140C1-7436-11CE-8034-00AA006009FA}")
            manager := ComObjQuery(shell, "{C5E0CDCA-7B6E-41B2-9FC4-D93975CC467B}", "{53F5CA0B-158F-4124-900C-057158060B27}")
        }
        if DllCall("combase\WindowsCreateString","str",common,"uint",StrLen(common),"ptr*",&hs:=0) != 0
            return
        try {
            if target && previous = stamp
                ComCall(17, manager, "ptr", ComObjValue(target), "ptr", hs)
            else
                ComCall(18, manager, "ptr", hs)
            previous := stamp
        } finally DllCall("combase\WindowsDeleteString","ptr",hs)
    }
}

AtlasMonitorPath(wp, name) {
    ComCall(4, wp, "str", name, "ptr*", &value := 0)
    try return value ? StrGet(value) : ""
    finally DllCall("ole32\CoTaskMemFree", "ptr", value)
}

RestoreAtlasMonitors(canvases, target) {
    try {
        if RegRead(desktopKey, "CurrentVirtualDesktop", "") != target || MonitorGetCount() != canvases.Count
            return
        wp := ComObject("{C2CF3110-460E-4FC1-B9D0-8A1C0C9CC4BD}", "{B92B56A9-8B55-4E14-9A89-0199BBB6F93B}")
        folder := EnvGet("LOCALAPPDATA") "\WallpaperAtlas\desktop"
        slot := Trim(FileRead(folder "\active-slot", "UTF-8"))
        for device, path in canvases {
            if !InStr(path, folder "\wallpaper-" slot "-")
                return
            if AtlasMonitorPath(wp, device) != path
                ComCall(3, wp, "str", device, "str", path)
        }
    }
}
