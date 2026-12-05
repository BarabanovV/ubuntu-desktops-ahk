#Requires AutoHotkey v2.0
#SingleInstance Force

A_IconTip := "Рабочие столы`nCtrl + Alt + ← / →   •   Win — обзор"

^!Left::Send "^#{Left}"
^!Right::Send "^#{Right}"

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
