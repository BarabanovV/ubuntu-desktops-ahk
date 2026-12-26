#Requires AutoHotkey v2.0
#SingleInstance Force
#Include Atlas-Workspace-Wallpaper.ahk

A_IconTip := "Рабочие столы под курсором`nCtrl + Alt + ← / → — по кругу`nWin — общий обзор   •   Win + Ctrl + D — новый стол"
desktopKey := "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VirtualDesktops"
gesture := 0
pending := 0
switching := false
screen := ""
queuedScreen := ""
selected := Map()
homes := Map()
lastState := ""
OnMessage(DllCall("RegisterWindowMessageW", "Str", "PhoneBox.FocusWorkspace.v1", "UInt"), FocusWorkspace)
OnExit RestoreHomes
OnMessage(0x7E, DisplayChanged)
SetTimer WatchDisplays, 500
WatchDisplays()
SetTimer AtlasWallpaper, 1500
SetTimer KeepTaskbarAccessible, 350

; Keep the shell's auto-hide edge exposed on the monitor containing ChatGPT.
KeepTaskbarAccessible() {
    hwnd := DllCall("GetForegroundWindow", "Ptr")
    if !hwnd
        return
    try {
        if WinGetProcessName(hwnd) != "ChatGPT.exe" || WinGetClass(hwnd) != "Chrome_WidgetWin_1"
            return
        monitor := DllCall("MonitorFromWindow", "Ptr", hwnd, "UInt", 2, "Ptr")
        info := Buffer(40, 0)
        NumPut("UInt", info.Size, info)
        if !DllCall("GetMonitorInfoW", "Ptr", monitor, "Ptr", info)
            return
        rect := Buffer(16)
        if !DllCall("GetWindowRect", "Ptr", hwnd, "Ptr", rect)
            return
        loop 4 {
            offset := (A_Index - 1) * 4
            if NumGet(rect, offset, "Int") != NumGet(info, 4 + offset, "Int")
                return
        }
        ; Explorer can still suppress the taskbar on a marked edge-to-edge window.
        DllCall("SetPropW", "Ptr", hwnd, "Str", "NonRudeHWND", "Ptr", 1)
        width := NumGet(rect, 8, "Int") - NumGet(rect, 0, "Int")
        height := NumGet(rect, 12, "Int") - NumGet(rect, 4, "Int")
        DllCall("SetWindowPos", "Ptr", hwnd, "Ptr", 0, "Int", 0, "Int", 0,
            "Int", width, "Int", height - 2, "UInt", 0x16) ; NOMOVE | NOZORDER | NOACTIVATE
        static taskbar := 0
        if !taskbar {
            taskbar := ComObject("{56FDF344-FD6D-11D0-958A-006097C9A090}", "{602D4995-B13A-429B-A66E-1935E44F4317}")
            ComCall(3, taskbar)
        }
        ComCall(8, taskbar, "Ptr", hwnd, "Int", 0)
    }
}

; Leave AltGr and other Ctrl+Alt shortcuts available.
~*LControl::
~*RControl::
~*LAlt:: {
    global gesture, screen
    if gesture || !GetKeyState("Ctrl") || !GetKeyState("LAlt") || GetKeyState("Shift")
        return
    screen := PointerDisplay()
    keys := InputHook("V I1")
    keys.KeyOpt("{All}", "E")
    keys.KeyOpt("{Left}{Right}{LAlt}{LControl}{RControl}", "-E")
    keys.OnEnd := EndGesture
    gesture := {keys: keys, strip: 0}
    keys.Start()
    SetTimer ShowStrip, -200
}

~*LControl Up::
~*RControl Up::
~*LAlt Up::EndGesture()

EndGesture(source := 0) {
    global gesture
    Critical
    current := gesture
    if !current || (source && source != current.keys)
        return
    SetTimer ShowStrip, 0
    gesture := 0
    current.keys.Stop()
    if current.strip
        current.strip.Destroy()
}

GestureActive(current) {
    return current && current = gesture && current.keys.InProgress && !GetKeyState("Shift")
}

#HotIf GestureActive(gesture)
*Left::QueueSwitch(-1)
*Right::QueueSwitch(1)
#HotIf

Desktops() {
    ids := RegRead(desktopKey, "VirtualDesktopIDs", "")
    current := RegRead(desktopKey, "CurrentVirtualDesktop", "")
    ; AutoHotkey reads REG_BINARY as hex, with 32 characters per GUID.
    if StrLen(current) != 32 || Mod(StrLen(ids), 32)
        return 0
    offset := InStr(ids, current) - 1
    if offset < 0 || Mod(offset, 32)
        return 0
    return {ids: ids, count: StrLen(ids) // 32, index: offset // 32}
}

ShowStrip() {
    Critical
    current := gesture
    if !GestureActive(current)
        return
    desks := Desktops()
    if !desks
        return
    areas := Displays()
    if !areas.Has(screen)
        return
    area := areas[screen]
    desks.index := LocalIndex(desks, screen)
    ; A display change can end the gesture even inside a critical thread.
    ; Keep the new window private until every control is ready.
    panel := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000020 -DPIScale", "Ubuntu Desktop Indicator")
    try {
        if !DrawStrip(panel, desks, area, current) || !GestureActive(current)
            return
        previous := current.strip
        current.strip := panel
        if previous
            previous.Destroy()
    } finally {
        if current.strip != panel
            panel.Destroy()
    }
}

DrawStrip(strip, desks, area, current) {
    strip.BackColor := "202126"
    scale := MonitorGetPrimary() = area.n ? A_ScreenDPI / 96 : 1
    gap := Round(10 * scale)
    width := Round(58 * scale)
    height := Round(34 * scale)
    total := Min(desks.count, Max(1, (area.w - gap) // (width + gap)))
    first := Max(0, Min(desks.index - total // 2, desks.count - total))
    strip.SetFont("s11 w600", "Segoe UI")
    loop total {
        number := first + A_Index
        active := number = desks.index + 1
        x := gap + (A_Index - 1) * (width + gap)
        colors := active ? "BackgroundE95420 cFFFFFF" : "Background41444E cE5E7EB"
        strip.AddText("x" x " y" gap " w" width " h" height " Center +0x200 " colors, number)
        barX := x + width // 3
        barY := gap + height + Round(3 * scale)
        color := active ? "E95420" : "797E89"
        strip.AddText("x" barX " y" barY " w" width // 3 " h" Round(2 * scale) " Background" color)
    }
    w := total * (width + gap) + gap
    h := height + Round(2.5 * gap)
    left := area.x + (area.w - w) // 2
    top := area.y + Round(area.h * 0.82 - h / 2)
    if !GestureActive(current)
        return false
    strip.Show("NA x" left " y" top " w" w " h" h)
    WinSetRegion("0-0 W" w " H" h " R" gap "-" gap, strip.Hwnd)
    return true
}

QueueSwitch(step) {
    global pending, queuedScreen
    if queuedScreen != screen
        pending := 0
    queuedScreen := screen
    pending += step
    if !switching
        SetTimer SwitchDesktops, -1
}

SwitchDesktops() {
    global switching, pending
    switching := true
    try {
        while pending {
            Critical
            step := pending
            display := queuedScreen
            pending := 0
            desks := Desktops()
            areas := Displays()
            if !desks || !areas.Has(display)
                continue
            index := LocalIndex(desks, display)
            target := Mod(index + Mod(step, desks.count) + desks.count, desks.count)
            if target = index
                continue
            destination := DeskId(desks, target)
            if IsSecondary(display) {
                SyncWindows(desks, areas, DeskId(desks, desks.index))
                selected[display] := destination
                SyncWindows(desks, areas, DeskId(desks, desks.index))
            } else {
                if areas.Count > 1
                    SyncWindows(desks, areas, destination)
                Critical "Off"
                try {
                    JumpToDesktop(destination)
                    WaitForDesktop(desks, target)
                } catch {
                    WalkToDesktop(desks, target)
                }
                WatchDisplays(true)
            }
            if gesture {
                SetTimer ShowStrip, 0
                ShowStrip()
            }
        }
    } finally {
        switching := false
        if pending
            SetTimer SwitchDesktops, -1
    }
}

Displays() {
    DllCall("SetThreadDpiAwarenessContext", "ptr", -4)
    result := Map()
    loop MonitorGetCount() {
        MonitorGet A_Index, &l, &t, &r, &b
        result[MonitorGetName(A_Index)] := {n:A_Index, x:l, y:t, w:r-l, h:b-t}
    }
    return result
}

PointerDisplay() {
    areas := Displays()
    point := Buffer(8)
    DllCall("GetCursorPos", "ptr", point)
    x := NumGet(point, 0, "int"), y := NumGet(point, 4, "int")
    for name, a in areas
        if x >= a.x && x < a.x+a.w && y >= a.y && y < a.y+a.h
            return name
    return MonitorGetName(MonitorGetPrimary())
}

IsSecondary(name) {
    return name != MonitorGetName(MonitorGetPrimary()) && VerCompare(A_OSVersion, "10.0.26300") = 0
}

DeskId(d, i) => SubStr(d.ids, i*32+1, 32)

LocalIndex(d, name) {
    if IsSecondary(name) && selected.Has(name) {
        pos := InStr(d.ids, selected[name])-1
        if pos >= 0 && !Mod(pos, 32)
            return pos // 32
    }
    return d.index
}

DisplayChanged(*) {
    global pending
    pending := 0
    EndGesture()
    SetTimer WatchDisplays, -400
    SetTimer ResumeWatch, -900
}

ResumeWatch() {
    SetTimer WatchDisplays, 500
    WatchDisplays(true, false)
}

WatchDisplays(force := false, adopt := true) {
    global lastState
    if switching && !force
        return
    Critical
    try {
        d := Desktops()
        if !d
            return
        areas := Displays()
        state := d.ids "|" d.index "|" MonitorGetName(MonitorGetPrimary())
        for name, a in areas {
            state .= "|" name
            if IsSecondary(name) && (!selected.Has(name) || !InStr(d.ids, selected[name]))
                selected[name] := DeskId(d, d.index)
        }
        if force || state != lastState {
            if areas.Count > 1 || homes.Count
                SyncWindows(d, areas, DeskId(d, d.index), false, adopt && state = lastState)
            lastState := state
        }
    }
}

WindowDisplay(h) {
    monitor := DllCall("MonitorFromWindow", "ptr", h, "uint", 2, "ptr")
    info := Buffer(104, 0)
    NumPut("uint", 104, info)
    if !DllCall("GetMonitorInfoW", "ptr", monitor, "ptr", info)
        return ""
    return StrGet(info.Ptr+40, 32, "UTF-16")
}

WindowDesk(api, h) {
    guid := Buffer(16)
    ComCall(4, api, "ptr", h, "ptr", guid)
    id := ""
    loop 16
        id .= Format("{:02X}", NumGet(guid, A_Index-1, "uchar"))
    return id
}

MoveView(h, id) {
    shell := ComObject("{C2F03A33-21F5-47FA-B4BB-156362A2F239}", "{6D5140C1-7436-11CE-8034-00AA006009FA}")
    manager := ComObjQuery(shell, "{C5E0CDCA-7B6E-41B2-9FC4-D93975CC467B}", "{53F5CA0B-158F-4124-900C-057158060B27}")
    guid := Buffer(16)
    loop 16
        NumPut("uchar", Integer("0x" SubStr(id, 2*A_Index-1, 2)), guid, A_Index-1)
    ComCall(14, manager, "ptr", guid, "ptr*", &p := 0)
    desk := ComValue(13, p, 1)
    iid := "{1841C6D7-4F9D-42C0-AF41-8747538F10E5}"
    views := ComObjQuery(shell, iid, iid)
    ComCall(6, views, "ptr", h, "ptr*", &v := 0)
    view := ComValue(13, v, 1)
    ComCall(4, manager, "ptr", v, "ptr", p)
}

; Keep each secondary window's logical home. Swap only the two slots
; needed to expose its selected workspace on Explorer's global desktop.
SyncWindows(d, areas, current, reset := false, adopt := true) {
    if VerCompare(A_OSVersion, "10.0.26300") != 0
        return
    api := ComObject("{AA509086-5CA9-4C25-8F95-589D3C07B48A}", "{A5CD92FF-29BE-454C-8D04-D82879FB3F1B}")
    DetectHiddenWindows true
    for h in homes.Clone()
        if !DllCall("IsWindow", "ptr", h)
            homes.Delete(h)
    for h in WinGetList() {
        try {
            if !homes.Has(h) && (reset || !DllCall("IsWindowVisible", "ptr", h)
                || WinGetExStyle(h) & 0x80 || DllCall("GetWindow", "ptr", h, "uint", 4, "ptr")
                || WinGetClass(h) ~= "^(Progman|WorkerW|Shell_TrayWnd|Shell_SecondaryTrayWnd)$")
                continue
            name := WindowDisplay(h)
            secondary := !reset && areas.Has(name) && IsSecondary(name)
            if !secondary && !homes.Has(h)
                continue
            pid := WinGetPID(h)
            actual := WindowDesk(api, h)
            if !InStr(d.ids, actual)
                continue
            tracked := homes.Has(h) && homes[h].pid = pid && homes[h].physical = actual
            home := tracked ? homes[h].home : actual
            if !InStr(d.ids, home)
                home := actual
            if secondary {
                choice := DeskId(d, LocalIndex(d, name))
                if adopt && !tracked && actual = DeskId(d, d.index)
                    home := choice
                target := home = choice ? current : home = current ? choice : home
            } else {
                ; A manually dragged window stays on its new desktop.
                target := reset || (tracked && !areas.Has(homes[h].display)) || areas.Count = 1 ? home : actual
            }
            if target != actual
                MoveView(h, target)
            if secondary
                homes[h] := {pid:pid, home:home, physical:target, display:name}
            else if homes.Has(h)
                homes.Delete(h)
        }
    }
}

RestoreHomes(*) {
    Critical
    try {
        d := Desktops()
        if d && homes.Count
            SyncWindows(d, Displays(), DeskId(d, d.index), true)
    }
}

WaitForDesktop(desks, index) {
    expected := SubStr(desks.ids, index * 32 + 1, 32)
    deadline := A_TickCount + 500
    while RegRead(desktopKey, "CurrentVirtualDesktop", "") != expected {
        if A_TickCount >= deadline
            return false
        Sleep 15
    }
    return true
}

WalkToDesktop(desks, target) {
    direction := target > desks.index ? 1 : -1
    loop Abs(target - desks.index) {
        Send (direction > 0 ? "^#{Right}" : "^#{Left}")
        if !WaitForDesktop(desks, desks.index + A_Index * direction)
            break
    }
}

JumpToDesktop(hex) {
    ; Explorer's private interface, verified on Windows 11 build 26300.
    ; FindDesktop and SwitchDesktop jump across the boundary without visiting other desks.
    if VerCompare(A_OSVersion, "10.0.26300") != 0
        throw Error("Use native desktop shortcuts")
    shell := ComObject("{C2F03A33-21F5-47FA-B4BB-156362A2F239}", "{6D5140C1-7436-11CE-8034-00AA006009FA}")
    manager := ComObjQuery(shell, "{C5E0CDCA-7B6E-41B2-9FC4-D93975CC467B}", "{53F5CA0B-158F-4124-900C-057158060B27}")
    guid := Buffer(16)
    loop 16
        NumPut("UChar", Integer("0x" SubStr(hex, 2 * A_Index - 1, 2)), guid, A_Index - 1)
    ComCall(14, manager, "ptr", guid, "ptr*", &ptr := 0)
    desktop := ComValue(13, ptr, 1)
    canvases := AtlasWallpaper(manager, desktop)
    ComCall(9, manager, "ptr", ComObjValue(desktop))
    if canvases is Map
        SetTimer RestoreAtlasMonitors.Bind(canvases, hex), -250
}

; Keep Win shortcuts available and suppress Start on a solo tap.
~LWin:: {
    Send "{Blind}{vkE8}"
    chord := InputHook("V")
    chord.KeyOpt("{All}", "E")
    chord.Start()
    KeyWait "LWin", "L"
    chord.Stop()
    if chord.EndReason = "Stopped"
        Send "#{Tab}"
}

; PhoneBox supplies a window handle, never a cursor position or a desktop number.
FocusWorkspace(h, unused, *) {
    global switching
    Critical
    try {
        DetectHiddenWindows true
        if switching || !h || !DllCall("IsWindowVisible","ptr",h)
            return 0
        if !(WinGetProcessName(h) ~= "i)^(chrome|chatgpt|spotify|telegram)\.exe$")
            return 0
        d := Desktops(), areas := Displays(), name := WindowDisplay(h)
        if !d || !areas.Has(name) || VerCompare(A_OSVersion, "10.0.26300") != 0
            return 0
        api := ComObject("{AA509086-5CA9-4C25-8F95-589D3C07B48A}", "{A5CD92FF-29BE-454C-8D04-D82879FB3F1B}")
        target := WindowDesk(api,h)
        if !InStr(d.ids,target)
            return 0
        current := DeskId(d,d.index)
        if target = current
            return 1
        switching := true
        try {
            if IsSecondary(name) {
                SyncWindows(d,areas,current)
                selected[name] := homes.Has(h) ? homes[h].home : target
                SyncWindows(d,areas,current)
            } else {
                if areas.Count > 1
                    SyncWindows(d,areas,target)
                JumpToDesktop(target)
                WaitForDesktop(d,(InStr(d.ids,target)-1)//32)
            }
        } finally {
            switching := false
            WatchDisplays(true,false)
        }
        ComCall(3,api,"ptr",h,"int*",&ok := 0)
        return ok
    } catch {
        return 0
    }
}
