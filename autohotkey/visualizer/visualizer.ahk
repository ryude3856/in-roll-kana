#Requires AutoHotkey v2.0
SendLevel 1

; === 設定 ===
showsStats := true ; 打鍵統計を下部に表示するかどうか
realTimeStats := false ; 打鍵統計を逐次更新するかどうか（ちらつく）
resetKey := "Esc" ; 打鍵統計リセットキー
getStatKey := "End" ; 打鍵統計表示キー

keyWidth := 40
shiftKeyWidth := 60
keyHeight := 40
keySpacing := 5

xOffset := 10
yOffset := 10
maxRowWidth := 0
charOffset := 15 ; シフト文字位置調整量

fadeoutTime := 300 ; 打鍵後文字色点灯時間（ミリ秒）
fps := 30 ; 文字色消灯アニメーション FPS
dt := 1000 // fps ; 1 フレームあたりのミリ秒

; stats
global allPressed := 0 ; 総打鍵数
global allInput := 0 ; 入力文字数

global leftShifted := 0 ; 左シフト打鍵数
global centerShifted := 0 ; 中シフト打鍵数
global rightShifted := 0 ; 右シフト打鍵数
global allShifted := 0 ; シフト打鍵数

global bsPressed := 0 ; Backspace打鍵数
global spPressed := 0 ; Space打鍵数
global entPressed := 0 ; Enter打鍵数
global otherPressed := 0 ; その他打鍵数

global charPressed := 0 ; その他を除いた打鍵数
global inputEfficiency := 0.0 ; 入力効率（打鍵数 / かな文字数）

; スタッツリセット
resetStats(key)
{
    global allPressed := 0
    global allInput := 0
    global leftShifted := 0
    global centerShifted := 0
    global rightShifted := 0
    global allShifted := 0
    global bsPressed := 0
    global spPressed := 0
    global entPressed := 0
    global otherPressed := 0
    global charPressed := 0
    global inputEfficiency := 0.0
    if realTimeStats {
        updateStats()
    } else {
        statsString.Text := ""
    }
}
Hotkey("~" . resetKey, resetStats)

; 単打 BS と Enter でもスタッツ更新
backspace(key)
{
    global allPressed += 1
    global otherPressed += 1
    global bsPressed += 1
    if realTimeStats
        updateStats()
}
Hotkey("~BS", backspace)

enter(key)
{
    global allPressed += 1
    global otherPressed += 1
    global entPressed += 1
    if realTimeStats
        updateStats()
}
Hotkey("~Enter", enter)

; スタッツ手動表示
getStat(key)
{
    updateStats()
}
Hotkey("~" . getStatKey, getStat)

; UI
global defaultFrames := Map() ; 未打鍵キー外枠（灰）
global redFrames := Map() ; アンシフトキー外枠（赤）
global greenFrames := Map() ; サイドシフトキー外枠（緑）
global blueFrames := Map() ; センターシフトキー外枠（青）

global backs := Map() ; キー背景

global fadeoutTick := Map() ; ハイライト終了時刻
fadeoutTick.Default := -1 ; curFrame が -1 のときはフェードなし（未打鍵）

global mainBlack := Map() ; 単打文字（黒）
global mainRed := Map() ; 単打文字ハイライト（赤）
global subGray := Map() ; シフト文字（灰）
global subBlue := Map() ; シフト文字センターハイライト（青）
global mainGreen := Map() ; 逆サイドシフトハイライト（緑）
global subGreen := Map() ; 同サイドシフトハイライト（緑）

; === GUI作成 ===
window := Gui("+AlwaysOnTop +ToolWindow", "KeyVisualizer")
window.BackColor := "gray"
window.SetFont("s12 Bold", "Consolas")

; --- 背景用の透明レイヤーを追加（マウスドラッグ用） ---
bgWidth := 10 * keyWidth + 9 * keySpacing + shiftKeyWidth + xOffset
bgHeight := 4 * keyHeight + 3 * keySpacing + xOffset
if (showsStats) {
    bgHeight += keySpacing * 2 + keyHeight // 2 * 4
}

bgLayer := window.Add("Text", Format("x0 y0 w{} h{} BackgroundTrans", bgWidth, bgHeight), "")
bgLayer.OnEvent("Click", StartDrag)

StartDrag(*) {
    PostMessage 0xA1, 2  ; WM_NCLBUTTONDOWN + HTCAPTION
}

; キー配列
layout := [
    ["Q","W","E","R","T","Y","U","I","O","P"],
    ["A","S","D","F","G","H","J","K","L", ";"],
    ["ls","Z","X","C","V","B","N","M", ",", ".", "/"],
    ["mu", "Space", "he"]
]

global main := 1
global center := 2
global opposite := 3
global same := 4

; キー表記
global char := Map()
char["Q"] := ["へ", "", "べ", "ぺ"]
char["W"] := ["は", "り", "ば", "ぱ"]
char["E"] := ["て", "に", "で", ""]
char["R"] := ["、", "", "", ""]
char["T"] := ["「", "！", "『", ""]
char["Y"] := ["」", "？", "』", ""]
char["U"] := ["BS", "ぬ", "", ""]
char["I"] := ["ら", "よ", "ょ", ""]
char["O"] := ["も", "ゆ", "ゅ", ""]
char["P"] := ["や", "そ", "ゃ", "ぞ"]
char["A"] := ["か", "の", "が", "ヵ"]
char["S"] := ["し", "れ", "じ", ""]
char["D"] := ["た", "な", "だ", ""]
char["F"] := ["い", "を", "ぃ", ""]
char["G"] := ["す", "。", "ず", ""]
char["H"] := ["あ", "。", "ぁ", ""]
char["J"] := ["う", "ー", "ぅ", "ヴ"]
char["K"] := ["と", "け", "ど", "げ"]
char["L"] := ["こ", "さ", "ご", "ざ"]
char[";"] := ["る", "つ", "っ", "づ"]
char["Z"] := ["ひ", "め", "び", "ぴ"]
char["X"] := ["お", "ち", "ぉ", "ぢ"]
char["C"] := ["き", "わ", "ぎ", "ゎ"]
char["V"] := ["み", "・", "…", ""]
char["B"] := ["空白", "↲", "", ""]
char["N"] := ["く", "ね", "ぐ", ""]
char["M"] := ["ん", "む", "", ""]
char[","] := ["せ", "え", "ぜ", "ぇ"]
char["."] := ["ま", "ふ", "ぶ", "ぷ"]
char["/"] := ["ろ", "ほ", "ぼ", "ぽ"]
char["mu"] := ["", "", "", ""]
char["Space"] := ["", "", "", ""]
char["he"] := ["", "", "", ""]
char["ls"] := ["", "", "", ""]

; キーサイド登録
global left := 2
global right := 3
global sideOf := Map(
    "Q", left,
    "W", left,
    "E", left,
    "R", left,
    "T", left,
    "Y", right,
    "U", right,
    "I", right,
    "O", right,
    "P", right,
    "A", left,
    "S", left,
    "D", left,
    "F", left,
    "G", left,
    "H", right,
    "J", right,
    "K", right,
    "L", right,
    ";", right,
    "Z", left,
    "X", left,
    "C", left,
    "V", left,
    "B", left,
    "N", right,
    "M", right,
    ",", right,
    ".", right,
    "/", right
)

for rowIndex, rowArr in layout {
    ; === 段ずれ＆スペース中央寄せ ===
    if (rowIndex = 4) {
        totalWidth := keyWidth * 5
        x := xOffset + shiftKeyWidth + keyWidth * 2 + keySpacing * 3
    } else if (rowIndex = 1) {
        x:= xOffset + shiftKeyWidth - keyWidth * 0.75 + keySpacing // 2
    } else if (rowIndex = 2) {
        x := xOffset + shiftKeyWidth - keyWidth // 2 + keySpacing // 2
    } else if (rowIndex = 3) {
        x := xOffset
    } else {
        x := xOffset
    }

    y := yOffset + (rowIndex - 1) * (keyHeight + keySpacing)
    rowWidth := 0

    for key in rowArr {
        if (key = "Space") {
            w := keyWidth * 3 + keySpacing * 2
        } else if (key = "ls") { 
            w := shiftKeyWidth
        } else {
            w := keyWidth
        }

        ; キー外枠
        defaultFrames[key] := window.AddText(Format("x{} y{} w{} h{} Background{}", x, y, w, keyHeight, "f0f0f0"), "")
        redFrames[key] := window.AddText(Format("x{} y{} w{} h{} Background{}", x, y, w, keyHeight, "e61919"), "")
        greenFrames[key] := window.AddText(Format("x{} y{} w{} h{} Background{}", x, y, w, keyHeight, "1ba737"), "")
        blueFrames[key] := window.AddText(Format("x{} y{} w{} h{} Background{}", x, y, w, keyHeight, "127dca"), "")
        redFrames[key].Visible := false
        greenFrames[key].Visible := false
        blueFrames[key].Visible := false

        ; キー背景
        backs[key] := window.AddProgress(Format("x{} y{} w{} h{} c{}", x + 3, y + 3, w - 6, keyHeight - 6, "f0f0f0"), 100)
        
        ; キー内部文字
        charSize := keyHeight // 2
        formatStr := "x{} y{} w{} h{} c{} BackgroundTrans Center"
        ; 単打（左上・黒）
        mainBlack[key] := window.AddText(Format(formatStr, x + 3, y + 3, charSize, charSize, "Black"), char[key][main])
        ; mainBlack[key].Visible := false
        ; シフト（右下・灰）
        subGray[key] := window.AddText(Format(formatStr, x + 3 + charOffset, y + 3 + charOffset, charSize, charSize, "808080"), char[key][center])
        ; subGray[key].Visible := false
        ; 単打押下（左上・赤）
        mainRed[key] := window.AddText(Format(formatStr, x + 3, y + 3, charSize, charSize, "e61919"), char[key][main])
        mainRed[key].Visible := false
        ; シフト押下（右下・青）
        subBlue[key] := window.AddText(Format(formatStr, x + 3 + charOffset, y + 3 + charOffset, charSize, charSize, "127dca"), char[key][center])
        subBlue[key].Visible := false
        ; 逆サイドシフト押下（左上・緑）
        mainGreen[key] := window.AddText(Format(formatStr, x + 3, y + 3, charSize, charSize, "1ba737"), char[key][opposite])
        mainGreen[key].Visible := false
        ; 同サイドシフト押下（右下・青）
        subGreen[key] := window.AddText(Format(formatStr, x + 3 + charOffset, y + 3 + charOffset, charSize, charSize, "1ba737"), char[key][same])
        subGreen[key].Visible := false

        ; 「濁音・小書き」と「シフト」の表示
        if (key == "mu" || key == "he") {
            window.AddText(Format(formatStr, x, y + 1, charSize * 2, charSize * 2, "1ba737"), "濁音`n小")
        } else if (key == "Space") {
            window.AddText(Format(formatStr, x + 3 + w // 2 - charSize * 1.5, y + 3 + charOffset // 2, charSize * 3, charSize, "127dca"), "シフト")
        }

        x += w + keySpacing
        rowWidth += w + keySpacing
    }

    maxRowWidth := Max(maxRowWidth, rowWidth)
}

; スタッツ表示
global statsString := false
if (showsStats) {
    y += keyHeight + keySpacing * 2
    formatStr := "x{} y{} w{} h{} c{} Backgroundf0f0f0"
    statsString := window.AddText(format(formatStr, xOffset, y, maxRowWidth - xOffset, charSize * 4, "Black"), "")
}

; 強制再描画
WinSetRedraw(Hwnd) {
    DllCall("RedrawWindow", "UInt", Hwnd, "UInt", 0, "UInt", 0, "UInt", 0x101)
}

; スタッツ更新
updateStats()
{
    ; ウィンドウ再描画抑制用メッセージ
    global WM_SETREDRAW := 0xB
    ; ウィンドウの描画を停止
    SendMessage(WM_SETREDRAW, false, 0, window.Hwnd)

    t := "入力文字数: {:3}　総打鍵数: {:3}`n　内シフト打鍵数: {:3}（左: {:3}　中: {:3}　右: {:3}）`n　内その他打鍵数: {:3}（BS: {:3}　Space: {:3}　Enter: {:3}）`nその他を除いた打鍵数: {:3}　入力効率: {:4.2f}（打/字）"
    statsString.Text := format(t, allInput, allPressed, allShifted, leftShifted, centerShifted, rightShifted, otherPressed, bsPressed, spPressed, entPressed, charPressed, inputEfficiency)
    
    ; GUIウィンドウの描画を再開
    SendMessage(WM_SETREDRAW, true, 0, window.Hwnd)
    WinSetRedraw(window.Hwnd)
}

; 入力文字ハイライトリセット
resetHighlight(key)
{
    mainBlack[key].Visible := true
    mainRed[key].Visible := false
    mainGreen[key].Visible := false

    subGray[key].Visible := true
    subBlue[key].Visible := false
    subGreen[key].Visible := false
}

; 入力文字ハイライト
highlight(key, text)
{
    resetHighlight(key)

    if (text == mainRed || text == mainGreen) {
        mainBlack[key].Visible := false
        text[key].Visible := true
    } else {
        subGray[key].Visible := false
        text[key].Visible := true
    }
}

; --- ウィンドウ表示 ---
window.Show("x100 y100")

; === キーフック設定 ===
HotIf (*) => true
allKeys := "ABCDEFGHIJKLMNOPQRSTUVWXYZ;,./"

Loop Parse, allKeys {
    key := A_LoopField
    Hotkey("~*" key, keyDown)
    Hotkey("~*" key " up", keyUp)
}

Hotkey("~*Space", keyDown)
Hotkey("~*Space up", keyUp)
Hotkey("~*LShift", keyDown)
Hotkey("~*LShift up", keyUp)
Hotkey("~*sc07B", keyDown)
Hotkey("~*sc07B up", keyUp)
Hotkey("~*sc079", keyDown)
Hotkey("~*sc079 up", keyUp)

global shiftKeysMap := Map(
    "LShift", "ls",
    "sc07B", "mu",
    "sc079", "he"
)

global curShift := 0 ; 0: unshifted, 1: space shifted, 2: left shifted, 3: right shifted

keyDown(key)
{
    global curShift, shiftKeysMap, redFrames, blueFrames, greenFrames
    global allInput, allPressed, leftShifted, centerShifted, rightShifted, allShifted, bsPressed, spPressed, entPressed, otherPressed, charPressed, inputEfficiency

    keyName := SubStr(key, 3) ; "~*"を除去

    if (shiftKeysMap.Has(keyName))
        keyName := shiftKeysMap[keyName]

    ; ハイライト消去時間設定
    fadeoutTick[keyName] := A_TickCount + fadeoutTime

    ; キー枠および入力文字ハイライト、背景色指定、スタッツ更新
    if (keyName == "Space") {
        blueFrames["Space"].Visible := true
        curShift := 1
        return
    } else if (keyName == "mu") {
        greenFrames["mu"].Visible := true
        curShift := 2
        return
    } else if (keyName == "he") {
        greenFrames["he"].Visible := true
        curShift := 3
        return
    } else if (keyName == "ls") {
        redFrames["ls"].Visible := true
        return
    } else if (curShift == 0) {
        redFrames[keyName].Visible := true
        highlight(keyName, mainRed)
        
        if (keyName == "U") {
            ; BS押下
            allPressed += 1
            otherPressed += 1
            bsPressed += 1
        } else if (keyName == "B") {
            ; Space押下
            allPressed += 1
            otherPressed += 1
            spPressed += 1
        } else {
            ; 単打文字押下
            allInput += 1
            allPressed += 1
            charPressed += 1
        }
    } else if (curShift == 1) {
        blueFrames[keyName].Visible := true
        highlight(keyName, subBlue)

        if (keyName == "B") {
            ; Enter押下
            allPressed += 2
            otherPressed += 2
            entPressed += 2
        } else {
            ; センターシフト文字押下
            allInput += 1
            allPressed += 2
            charPressed += 2
            allShifted += 1
            centerShifted += 1
        }
    } else if (curShift >= 2) {
        greenFrames[keyName].Visible := true
        if (sideOf[keyName] == curShift) {
            ; 同サイドシフト
            highlight(keyName, subGreen)
        } else {
            ; 逆サイドシフト
            highlight(keyName, mainGreen)
        }

        ; 濁音・小書きシフト文字押下
        allInput += 1
        allPressed += 2
        charPressed += 2
        allShifted += 1
        if (curShift == 2) {
            leftShifted += 1
        } else {
            rightShifted += 1
        }
    }

    curShift := 0

    if (allInput > 0)
        inputEfficiency := charPressed / allInput
    if (realTimeStats)
        updateStats()

}

keyUp(key)
{
    keyName := SubStr(SubStr(key, 3), 1, -3) ; 先頭の "~*" と末尾の " up" を除去

    if (shiftKeysMap.Has(keyName))
        keyName := shiftKeysMap[keyName]
    
    ; キー枠を灰色に戻す
    redFrames[keyName].Visible := false
    greenFrames[keyName].Visible := false
    blueFrames[keyName].Visible := false
}

global keyNames := []
for , row in layout {
    for key in row {
        keyNames.Push(key)
    }
}

; キー文字色消灯判定
mainLoop()
{
    for key in keyNames {
        limit := fadeoutTick[key]
        if limit == -1
            continue

        if A_TickCount > limit {
            resetHighlight(key)
            fadeoutTick[key] := -1
        }
    }
}

SetTimer(mainLoop, dt)
if (realTimeStats)
    updateStats()

window.OnEvent("Close", (*) => ExitApp(0))
