#Requires AutoHotkey v2.0
#UseHook true
SendMode "Input"

; 単打面
global normal := Map(
    "q", "{^}",
    "w", "f",
    "e", "w",
    "r", "<",
    "t", "+[",
    "y", "+]",
    "u", "{BS}",
    "i", "o",
    "o", "m",
    "p", "7",
    "a", "t",
    "s", "d",
    "d", "q",
    "f", "e",
    "g", "r",
    "h", "3",
    "j", "4",
    "k", "s",
    "l", "b",
    ";", ".",
    "z", "v",
    "x", "6",
    "c", "g",
    "v", "n",
    "b", "{Space}",
    "n", "h",
    "m", "y",
    ",", "p",
    ".", "j",
    "/", "{sc073}"
)

; スペースシフト面
global spaceShifted := Map(
    "w", "l",
    "e", "i",
    "t", "！",
    "y", "？",
    "u", "1",
    "i", "9",
    "o", "8",
    "p", "c",
    "a", "k",
    "s", ";",
    "d", "u",
    "f", "+0",
    "g", ">",
    "h", ">",
    "j", "\",
    "k", ":",
    "l", "x",
    ";", "z",
    "z", "/",
    "x", "a",
    "c", "0",
    "v", "?",
    "b", "{Enter}",
    "n", ",",
    "m", "]",
    ",", "5",
    ".", "2",
    "/", "-"
)

; 無変換シフト面
global leftShifted := Map(
    "q", "{^}[",
    "w", "f[",
    "y", "』",
    "u", "{Del}",
    "i", ")",
    "o", "(",
    "p", "'",
    "a", "ヵ",
    "h", "+3",
    "j", "$",
    "k", "s@",
    "l", "b@",
    ";", "Z",
    "z", "v[",
    "x", "a@",
    "c", "ゎ",
    "n", "h@",
    ",", "p@",
    ".", "2@",
    "/", "-@"
)

; 変換シフト面
global rightShifted := Map(
    "q", "{^}@",
    "w", "f@",
    "e", "w@",
    "t", "『",
    "p", "c@",
    "a", "t@",
    "s", "d@",
    "d", "q@",
    "f", "E",
    "g", "r@",
    "j", "4@",
    "k", ":@",
    "l", "x@",
    ";", "z@",
    "z", "v@",
    "x", "&",
    "c", "g@",
    "v", "…",
    ",", "%",
    ".", "2[",
    "/", "-["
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
