; Mini calculator, Raspberry Pi 3 bare metal, 8 bits/pixel.
; shortcut: each operand is one digit 0-9, subtraction stops at 0,
; NOT flips the low 4 bits, upgrade when a second digit or a negative result is required.
;
; On-screen keypad. Both controls connect the GPIO pin to GND. Header pins:
;   pin 19 GPIO10  toggle: each flip moves to the next key
;   pin 21 GPIO9   button: press the highlighted key
;   pin 20 GND
; The screen shows the result above the keypad. Gray digit keys, orange
; operation keys. Logic row: & | ^ ~.

format binary as 'img'

BASE = $3F000000

org $8000
mov sp,$1000

; Pixel writes must reach RAM. A live data cache drops them after a moment.
mrc p15,0,r0,c1,c0,0
bic r0,r0,#1
bic r0,r0,#4
bic r0,r0,$1000
mcr p15,0,r0,c1,c0,0
mov r0,#0
mcr p15,0,r0,c7,c10,4

mrc p15,0,r0,c0,c0,5
ands r0,#3
bne CoreLoop

mov r0,BASE
bl FB_Init
mov r1,$FF
orr r1,$FF00
orr r1,$FF0000
orr r1,$3F000000
and r0,r1
str r0,[FB_POINTER]
mov r7,r0

; GPIO inputs with pull-ups.
mov r10,BASE
orr r10,$200000
ldr r0,[r10]
bic r0,r0,$38000000
str r0,[r10]
ldr r0,[r10,#4]
bic r0,r0,#7
str r0,[r10,#4]
mov r0,#2
str r0,[r10,#$94]
mov r0,#150
pud1:
  subs r0,#1
  bne pud1
mov r0,$200
orr r0,$400
str r0,[r10,#$98]
mov r0,#150
pud2:
  subs r0,#1
  bne pud2
mov r0,#0
str r0,[r10,#$94]
str r0,[r10,#$98]

mov r0,BASE
orr r0,$3000
ldr r5,[r0,#4]
mov r4,$100000
gpuwait:
  ldr r6,[r0,#4]
  sub r6,r6,r5
  cmp r6,r4
  bcc gpuwait

mov r0,r7
mov r8,SCREEN_X and $FF00
orr r8,SCREEN_X and $00FF
mov r9,SCREEN_Y
mul r8,r9,r8
mov r1,#0
cls:
  strb r1,[r0]
  add r0,#1
  subs r8,#1
  bne cls

mov r9,#0
mov r11,#0
mov r12,#0
ldr r4,[r10,#52]
str r4,[Prev]

run:
  ldr r4,[r10,#52]
  ldr r5,[Prev]
  str r4,[Prev]
  mov r8,#0

  eor r0,r5,r4
  tst r0,$400
  beq noTog
  ldr r0,[Sel]
  add r0,#1
  cmp r0,#20
  bne togOk
  mov r0,#0
togOk:
  str r0,[Sel]
  mov r8,#1
noTog:
  tst r5,$200
  beq noPress
  tst r4,$200
  bne noPress
  ldr r0,[Sel]
  mov r1,Keys and $FF
  orr r1,Keys and $FF00
  orr r1,Keys and $FF0000
  orr r1,Keys and $FF000000
  add r1,r0
  ldrb r0,[r1]
  bl press
  mov r8,#2
noPress:

  mov r2,Line and $FF
  orr r2,Line and $FF00
  orr r2,Line and $FF0000
  orr r2,Line and $FF000000
  add r0,r9,#$30
  strb r0,[r2]
  cmp r12,#0
  bne opSub
  mov r0,#$2B
  b opChar
opSub:
  cmp r12,#1
  bne opMul
  mov r0,#$2D
  b opChar
opMul:
  cmp r12,#2
  bne opDiv
  mov r0,#$2A
  b opChar
opDiv:
  cmp r12,#3
  bne opAnd
  mov r0,#$2F
  b opChar
opAnd:
  cmp r12,#4
  bne opOr
  mov r0,#$26
  b opChar
opOr:
  cmp r12,#5
  bne opXor
  mov r0,#$7C
  b opChar
opXor:
  cmp r12,#6
  bne opNot
  mov r0,#$5E
  b opChar
opNot:
  mov r0,#$7E
opChar:
  strb r0,[r2,#1]
  cmp r12,#7
  bne opB
  mov r0,#$20
  b opBset
opB:
  add r0,r11,#$30
opBset:
  strb r0,[r2,#2]
  mov r0,#$3D
  strb r0,[r2,#3]
  cmp r12,#0
  bne cSub
  add r0,r9,r11
  b cDec
cSub:
  cmp r12,#1
  bne cMul
  mov r0,#0
  cmp r9,r11
  bcc cDec
  sub r0,r9,r11
  b cDec
cMul:
  cmp r12,#2
  bne cDiv
  mul r0,r9,r11
  b cDec
cDiv:
  cmp r12,#3
  bne cAnd
  cmp r11,#0
  bne cDivOk
  mov r0,#$45
  strb r0,[r2,#4]
  strb r0,[r2,#5]
  b shown
cDivOk:
  mov r0,#0
  mov r1,r9
cDivLoop:
  cmp r1,r11
  bcc cDec
  sub r1,r1,r11
  add r0,#1
  b cDivLoop
cAnd:
  cmp r12,#4
  bne cOr
  and r0,r9,r11
  b cDec
cOr:
  cmp r12,#5
  bne cXor
  orr r0,r9,r11
  b cDec
cXor:
  cmp r12,#6
  bne cNot
  eor r0,r9,r11
  b cDec
cNot:
  eor r0,r9,#15
cDec:
  mov r1,#0
cTens:
  cmp r0,#10
  bcc cOnes
  sub r0,#10
  add r1,#1
  b cTens
cOnes:
  add r1,#$30
  add r0,#$30
  strb r1,[r2,#4]
  strb r0,[r2,#5]
shown:
  ; Repainting every pass blanks each key first, so the picture strobes.
  ldr r0,[Once]
  cmp r0,#0
  bne notFirst
  mov r0,#1
  str r0,[Once]
  push {r8}
  bl paint_all
  pop {r8}
  b afterPaint
notFirst:
  cmp r8,#0
  beq run
  push {r8}
  cmp r8,#1
  beq selOnly
  bl draw_line
selOnly:
  ldr r4,[Was]
  ldr r0,[Sel]
  cmp r4,r0
  beq sameSel
  mov r8,#0
  bl draw_key
  ldr r4,[Sel]
  mov r8,#1
  bl draw_key
  ldr r0,[Sel]
  str r0,[Was]
sameSel:
  pop {r8}
afterPaint:
  cmp r8,#0
  beq run
  mov r0,BASE
  orr r0,$3000
  ldr r5,[r0,#4]
  mov r4,$4000
  orr r4,$E20
bounce:
  ldr r6,[r0,#4]
  sub r6,r6,r5
  cmp r6,r4
  bcc bounce
  b run

CoreLoop:
  b CoreLoop

; r0 screen address, r1 font base, r5 ASCII. Draws a 16x16 character.
drawbig:
  mov r4,r5
  lsl r4,#6
  add r5,r1,r4
  mov r4,#8
drow:
  mov r6,#8
dcol:
  ldrb r3,[r5]
  add r5,#1
  cmp r3,#0
  beq dnext
  strb r3,[r0]
  strb r3,[r0,#1]
  add r0,SCREEN_X
  strb r3,[r0]
  strb r3,[r0,#1]
  sub r0,SCREEN_X
dnext:
  add r0,#2
  subs r6,#1
  bne dcol
  add r0,SCREEN_X
  add r0,SCREEN_X
  sub r0,#16
  subs r4,#1
  bne drow
  bx lr

; r0 = ASCII key. Digit goes to A until an operator is chosen, then to B.
press:
  push {lr}
  cmp r0,#$30
  bcc pressOp
  cmp r0,#$3A
  bcc isDigit
  b pressOp
isDigit:
  sub r0,#$30
  ldr r1,[Ph]
  cmp r1,#0
  bne pressB
  mov r9,r0
  b pressEnd
pressB:
  mov r11,r0
  b pressEnd
pressOp:
  cmp r0,#$2B
  bne pressMinus
  mov r12,#0
  b pressPhase
pressMinus:
  cmp r0,#$2D
  bne pressMul
  mov r12,#1
  b pressPhase
pressMul:
  cmp r0,#$2A
  bne pressDiv
  mov r12,#2
  b pressPhase
pressDiv:
  cmp r0,#$2F
  bne pressAnd
  mov r12,#3
  b pressPhase
pressAnd:
  cmp r0,#$26
  bne pressOr
  mov r12,#4
  b pressPhase
pressOr:
  cmp r0,#$7C
  bne pressXor
  mov r12,#5
  b pressPhase
pressXor:
  cmp r0,#$5E
  bne pressNot
  mov r12,#6
  b pressPhase
pressNot:
  cmp r0,#$7E
  bne pressC
  mov r12,#7
pressPhase:
  mov r1,#1
  str r1,[Ph]
  b pressEnd
pressC:
  cmp r0,#$43
  bne pressEq
  bl clear
  b pressEnd
pressEq:
  cmp r0,#$3D
  bne pressEnd
  mov r1,#0
  str r1,[Ph]
pressEnd:
  pop {lr}
  bx lr

clear:
  mov r9,#0
  mov r11,#0
  mov r12,#0
  mov r0,#0
  str r0,[Ph]
  bx lr

; r0 x, r1 y, r2 w, r3 h, r8 colour. Keeps the calculator registers.
fill:
  push {r0-r6,lr}
  mov r5,SCREEN_X
  mul r5,r1,r5
  add r5,r0
  add r5,r7
  mov r6,r3
fillRow:
  mov r1,r2
  mov r0,r5
fillCol:
  strb r8,[r0]
  add r0,#1
  subs r1,#1
  bne fillCol
  add r5,SCREEN_X
  subs r6,#1
  bne fillRow
  pop {r0-r6,lr}
  bx lr

; r0 x, r1 y, r5 ASCII.
putch:
  push {r0-r6,lr}
  mov r4,SCREEN_X
  mul r4,r1,r4
  add r4,r0
  add r4,r7
  mov r0,r4
  mov r1,Font and $FF
  orr r1,Font and $FF00
  orr r1,Font and $FF0000
  orr r1,Font and $FF000000
  bl drawbig
  pop {r0-r6,lr}
  bx lr

; Result line, 32px, above the keys. Line is A, op, B, '=', tens, ones.
draw_line:
  push {r4,r6,lr}
  mov r0,#256
  add r0,#24
  mov r1,#16
  mov r2,#192
  mov r3,#32
  mov r8,#0
  bl fill
  mov r6,Line and $FF
  orr r6,Line and $FF00
  orr r6,Line and $FF0000
  orr r6,Line and $FF000000
  mov r4,#0
expr:
  ldrb r5,[r6]
  add r6,#1
  mov r0,r4
  lsl r0,#5
  add r0,#256
  add r0,#24
  mov r1,#16
  bl puthuge
  add r4,#1
  cmp r4,#6
  bne expr
  pop {r4,r6,lr}
  bx lr

; r0 x, r1 y, r5 ASCII. Draws a 32x32 character.
puthuge:
  push {r0-r6,lr}
  mov r4,SCREEN_X
  mul r4,r1,r4
  add r4,r0
  add r4,r7
  mov r0,r4
  mov r1,Font and $FF
  orr r1,Font and $FF00
  orr r1,Font and $FF0000
  orr r1,Font and $FF000000
  bl drawhuge
  pop {r0-r6,lr}
  bx lr

; r0 screen address, r1 font base, r5 ASCII. One font pixel becomes 4x4.
drawhuge:
  mov r4,r5
  lsl r4,#6
  add r5,r1,r4
  mov r4,#8
hrow:
  mov r6,#8
hcol:
  ldrb r3,[r5]
  add r5,#1
  cmp r3,#0
  beq hskip
  mov r2,#4
hblock:
  strb r3,[r0]
  strb r3,[r0,#1]
  strb r3,[r0,#2]
  strb r3,[r0,#3]
  add r0,SCREEN_X
  subs r2,#1
  bne hblock
  sub r0,SCREEN_X
  sub r0,SCREEN_X
  sub r0,SCREEN_X
  sub r0,SCREEN_X
hskip:
  add r0,#4
  subs r6,#1
  bne hcol
  add r0,SCREEN_X
  add r0,SCREEN_X
  add r0,SCREEN_X
  add r0,SCREEN_X
  sub r0,#32
  subs r4,#1
  bne hrow
  bx lr

; r4 key index. r8 = 0 black edge, 1 white edge, 2 edge left as it is.
draw_key:
  push {r4-r6,lr}
  mov r6,r8
  mov r0,Pos and $FF
  orr r0,Pos and $FF00
  orr r0,Pos and $FF0000
  orr r0,Pos and $FF000000
  add r0,r4
  ldrb r1,[r0]
  and r5,r1,#3
  lsr r1,#4
  mov r0,r5
  mov r2,#80
  mul r0,r2,r0
  add r0,#168
  mov r2,r0
  mov r0,r1
  mov r3,#72
  mul r1,r3,r0
  add r1,#64
  mov r0,r2
  mov r2,#64
  mov r3,#64
  cmp r6,#2
  beq dkFace
  sub r0,#4
  sub r1,#4
  add r2,#8
  add r3,#8
  mov r8,r6
  bl fill
  add r0,#4
  add r1,#4
  sub r2,#8
  sub r3,#8
dkFace:
  mov r8,#2
  cmp r5,#3
  beq dkOrange
  cmp r4,#16
  bcc dkGray
dkOrange:
  mov r8,#3
dkGray:
  bl fill
  add r0,#24
  add r1,#24
  mov r5,Keys and $FF
  orr r5,Keys and $FF00
  orr r5,Keys and $FF0000
  orr r5,Keys and $FF000000
  add r5,r4
  ldrb r5,[r5]
  bl putch
  pop {r4-r6,lr}
  bx lr

paint_all:
  push {r4,lr}
  bl draw_line
  mov r4,#0
paLoop:
  mov r8,#2
  ldr r0,[Sel]
  cmp r4,r0
  bne paFace
  mov r8,#1
paFace:
  bl draw_key
  add r4,#1
  cmp r4,#20
  bne paLoop
  ldr r0,[Sel]
  str r0,[Was]
  pop {r4,lr}
  bx lr

include "FBinit8.asm"

align 4
Once:
  dw 0
Was:
  dw 0
Prev:
  dw 0
Sel:
  dw 0
Ph:
  dw 0
Line:
  db 0,0,0,0,0,0
  db 0,0
Keys:
  db $37,$38,$39,$2B
  db $34,$35,$36,$2D
  db $31,$32,$33,$2A
  db $30,$43,$3D,$2F
  db $26,$7C,$5E,$7E
Pos:
  db $00,$01,$02,$03
  db $10,$11,$12,$13
  db $20,$21,$22,$23
  db $30,$31,$32,$33
  db $40,$41,$42,$43

align 4
Font:
  include "Font8x8.asm"
