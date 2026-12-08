#Requires AutoHotkey v2.0
#SingleInstance Force

A_IconTip := "Рабочие столы`nCtrl + Alt + ← / → — по кругу`nWin — обзор   •   Win + Ctrl + D — новый стол"
desktopKey := "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VirtualDesktops"
gesture := 0
strip := 0
pending := 0
switching := false
SetTimer KeepTaskbarAccessible, 350

; Let Explorer reveal the auto-hidden taskbar over a borderless ChatGPT window.
KeepTaskbarAccessible() {
    hwnd := DllCall("GetForegroundWindow", "ptr")
    if !hwnd || DllCall("GetPropW", "ptr", hwnd, "str", "NonRudeHWND", "ptr")
        return
    try {
        if WinGetProcessName(hwnd) != "ChatGPT.exe"
            return
        WinGetPos &x, &y, &w, &h, hwnd
        if x != 0 || y != 0 || w != A_ScreenWidth || h != A_ScreenHeight
            return
        taskbar := ComObject("{56FDF344-FD6D-11D0-958A-006097C9A090}", "{602D4995-B13A-429B-A66E-1935E44F4317}")
        ComCall(3, taskbar) ; ITaskbarList.HrInit
        if DllCall("SetPropW", "ptr", hwnd, "str", "NonRudeHWND", "ptr", 1)
            ComCall(8, taskbar, "ptr", hwnd, "int", 0) ; MarkFullscreenWindow(FALSE)
    }
}

; Leave AltGr and other Ctrl+Alt shortcuts available.
~*LControl::
~*RControl::
~*LAlt:: {
    global gesture
    if gesture || !GetKeyState("Ctrl") || !GetKeyState("LAlt") || GetKeyState("Shift")
        return
    gesture := InputHook("V I1")
    gesture.KeyOpt("{All}", "E")
    gesture.KeyOpt("{Left}{Right}{LAlt}{LControl}{RControl}", "-E")
    gesture.OnEnd := EndGesture
    gesture.Start()
    SetTimer ShowStrip, -200
}

~*LControl Up::
~*RControl Up::
~*LAlt Up::EndGesture()

EndGesture(source := 0) {
    global gesture, strip
    if !gesture || (source && source != gesture)
        return
    SetTimer ShowStrip, 0
    keys := gesture
    gesture := 0
    keys.Stop()
    if strip {
        strip.Destroy()
        strip := 0
    }
}

#HotIf gesture && gesture.InProgress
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
    global strip
    Critical
    desks := Desktops()
    if !gesture || !gesture.InProgress || !desks
        return
    if strip
        strip.Destroy()
    ; A non-activating tool window stays out of Alt+Tab.
    strip := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000020 -DPIScale", "Ubuntu Desktop Indicator")
    strip.BackColor := "202126"
    scale := A_ScreenDPI / 96
    gap := Round(10 * scale)
    width := Round(58 * scale)
    height := Round(34 * scale)
    total := Min(desks.count, Max(1, (A_ScreenWidth - gap) // (width + gap)))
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
    left := (A_ScreenWidth - w) // 2
    top := Round(A_ScreenHeight * 0.82 - h / 2)
    strip.Show("NA x" left " y" top " w" w " h" h)
    WinSetRegion("0-0 W" w " H" h " R" gap "-" gap, strip.Hwnd)
}

QueueSwitch(step) {
    global pending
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
            pending := 0
            Critical "Off"
            desks := Desktops()
            if !desks {
                Send (step > 0 ? "^#{Right}" : "^#{Left}")
                continue
            }
            target := Mod(desks.index + Mod(step, desks.count) + desks.count, desks.count)
            if target = desks.index
                continue
            try {
                JumpToDesktop(SubStr(desks.ids, target * 32 + 1, 32))
                WaitForDesktop(desks, target)
            } catch {
                WalkToDesktop(desks, target)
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
    ComCall(9, manager, "ptr", ComObjValue(desktop))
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
