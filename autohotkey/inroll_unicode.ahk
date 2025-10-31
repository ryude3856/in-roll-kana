#Requires AutoHotkey v2.0
#UseHook true
SendMode "Input"

; 単打面
global normal := Map(
    "q", "へ",
    "w", "は",
    "e", "て",
    "r", ",",
    "t", "[",
    "y", "]",
    "u", "{BS}",
    "i", "ら",
    "o", "も",
    "p", "や",
    "a", "か",
    "s", "し",
    "d", "た",
    "f", "い",
    "g", "す",
    "h", "あ",
    "j", "う",
    "k", "と",
    "l", "こ",
    ";", "る",
    "z", "ひ",
    "x", "お",
    "c", "き",
    "v", "み",
    "b", "{Space}",
    "n", "く",
    "m", "ん",
    ",", "せ",
    ".", "ま",
    "/", "ろ"
)

; スペースシフト面
global spaceShifted := Map(
    "w", "り",
    "e", "に",
    "t", "{!}",
    "y", "?",
    "u", "ぬ",
    "i", "よ",
    "o", "ゆ",
    "p", "そ",
    "a", "の",
    "s", "れ",
    "d", "な",
    "f", "を",
    "g", ".",
    "h", ".",
    "j", "-",
    "k", "け",
    "l", "さ",
    ";", "つ",
    "z", "め",
    "x", "ち",
    "c", "わ",
    "v", "/",
    "b", "{Enter}",
    "n", "ね",
    "m", "む",
    ",", "え",
    ".", "ふ",
    "/", "ほ"
)

; 無変換シフト面
global leftShifted := Map(
    "q", "ぺ",
    "w", "ぱ",
    "y", "』",
    "u", "{Del}",
    "i", "ょ",
    "o", "ゅ",
    "p", "ゃ",
    "a", "ヵ",
    "h", "ぁ",
    "j", "ぅ",
    "k", "ど",
    "l", "ご",
    ";", "っ",
    "z", "ぴ",
    "x", "ぢ",
    "c", "ゎ",
    "n", "ぐ",
    ",", "ぜ",
    ".", "ぶ",
    "/", "ぼ"
)

; 変換シフト面
global rightShifted := Map(
    "q", "べ",
    "w", "ば",
    "e", "で",
    "t", "『",
    "p", "ぞ",
    "a", "が",
    "s", "じ",
    "d", "だ",
    "f", "ぃ",
    "g", "ず",
    "j", "ゔ",
    "k", "げ",
    "l", "ざ",
    ";", "づ",
    "z", "び",
    "x", "ぉ",
    "c", "ぎ",
    "v", "…",
    ",", "ぇ",
    ".", "ぷ",
    "/", "ぽ"
)

; 小指シフト面（編集レイヤー）
W::Home
E::Up
R::End
T::^t
Y::^y
U::^u
I::^i
O::^o
P::^p
A::^a
S::Left
D::Down
F::Right
H::BS
J::Space
K::+Left
L::+Right
Z::^z
X::^x
C::^c
V::^v
+Space::Enter

global curShift := 0 ; 0: unshifted, 1: space shifted, 2: left shifted, 3: right shifted

Space:: global curShift := 1
sc07B:: global curShift := 2 ; 無変換
sc079:: global curShift := 3 ; 変換
-::; ; 上書きしたセミコロンをハイフンの位置に移動
+-::= ; イコールは元あった位置のシフトで出せるようにすることで、全記号をカバーできる
; ハイフンとセミコロンの位置が変わっただけなので、Shiftキーを押しながらの記号類はそのまま

; IME ON / OFF 切替
; https://github.com/k-ayaki/IMEv2.ahk/blob/master/IMEv2.ahk
;-----------------------------------------------------------
; IMEの状態をセット
;   SetSts          1:ON / 0:OFF
;   WinTitle="A"    対象Window
;   戻り値          0:成功 / 0以外:失敗
;-----------------------------------------------------------
IME_SET(SetSts, WinTitle:="A")
{
    hwnd := WinExist(WinTitle)
    if  (WinActive(WinTitle))   {
        ptrSize := !A_PtrSize ? 4 : A_PtrSize
        cbSize := 4+4+(PtrSize*6)+16
        stGTI := Buffer(cbSize,0)
        NumPut("Uint", cbSize, stGTI.Ptr,0)   ;   DWORD   cbSize;
        hwnd := DllCall("GetGUIThreadInfo", "Uint",0, "Uint",stGTI.Ptr)
                 ? NumGet(stGTI.Ptr,8+PtrSize,"Uint") : hwnd
    }
    return DllCall("SendMessage"
          , "UInt", DllCall("imm32\ImmGetDefaultIMEWnd", "Uint",hwnd)
          , "UInt", 0x0283  ;Message : WM_IME_CONTROL
          ,  "Int", 0x006   ;wParam  : IMC_SETOPENSTATUS
          ,  "Int", SetSts) ;lParam  : 0 or 1
}

; shift + 無変換 -> IMEオフ
; キー置き換えもオフ
+sc07B::
{
    Suspend true
    global curShift := 0
    IME_SET(0)
}

; shift + 変換 -> IMEオン
; キー置き換えをオン
#SuspendExempt
+sc079::
{
    Suspend false
    global curShift := 0
    IME_SET(1)
}
#SuspendExempt false

for key, val in normal
    Hotkey(key, onKeydown)

onKeydown(key)
{
    global curShift
    table := Map()

    switch curShift {
        case 0: table := normal
        case 1: table := spaceShifted
        case 2: table := leftShifted
        case 3: table := rightShifted
    }

    if (table.Has(key))
        Send table[key]

    curShift := 0
}
