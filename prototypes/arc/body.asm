BasicUpstart2(start)
.label x=$02
.label y=$03
.label dir=$04
.label look=$05
.label src=$06
.label ptr=$08
.label tile=$0a
.label keys=$0b
.label tick=$0c
.label hp=$0d
.label ammo=$0e
.label cool=$0f
.label target=$10
.label bits=$11
.label dx=$12
.label dy=$13
.label warning=$14
.label strafe=$15
.label sub=$16
.label lives=$20
.label hud=$0400+880
*=$0810
start:
 sei
 cld
 ldx #255
 txs
 lda #$2f
 sta $00
 .if(FLASH){lda #$37}else{lda #$36}
 sta $01
 lda #$7f
 sta $dc0d
 sta $dd0d
 lda #0
 sta $d01a
 sta $d020
 sta $d021
 sta $d015
 sta $dc03
 sta tick
 sta cool
 sta bits
 sta warning
 sta $d010
 sta $d01b
 sta $d404
 lda #255
 sta $dc02
 lda #3
 sta $dd02
 sta $dd00
 lda #$1b
 sta $d011
 lda #$18
 sta $d016
 sta $d018
 lda #11
 sta $d022
 lda #0
 sta $d025
 lda #12
 sta $d023
 lda #1
 sta $d026
 lda #15
 sta $d418
 lda #5
 sta $d405
 lda #$87
 sta $d406
 ldx #0
!:
 .for(var i=0;i<4;i++){
 lda #0
 sta $0400+i*256,x
 lda #1
 sta $d800+i*256,x
 }
 inx
 bne !-
 ldx #39
!:
 lda status,x
 sta hud,x
 dex
 bpl !-
 lda #24
 sta x
 lda #88
 sta y
 lda #0
 sta dir
 lda #99
 sta hp
 lda #36
 sta ammo
 ldx #4
 lda #2
!:
 sta lives,x
 dex
 bpl !-
 lda #7
 sta $d01c
 lda #3
 sta $d01d
 sta $d017
 lda #160
 sta $07f8
 lda #161
 sta $07f9
 lda #162
 sta $07fa
 lda #8
 sta $d027
 lda #2
 sta $d028
 lda #7
 sta $d029
 lda #160
 sta $d000
 lda #172
 sta $d004
 lda #118
 sta $d005
 lda #$09
 sta $d40c
 lda #$85
 sta $d40d
 jsr locate
 jsr draw
 ldx #17
!:
 lda ready,x
 sta $0400+371,x
 lda #7
 sta $d800+371,x
 dex
 bpl !-
!:
 jsr input
 and #16
 beq !-
frame:
 jsr music
 jsr input
 jsr move
 jsr locate
 jsr draw
 jsr attack
 jsr panel
 inc tick
 lda hp
 beq lost
 lda x
 lsr
 lsr
 lsr
 lsr
 cmp #14
 bne wait
 lda y
 cmp #32
 bcs wait
 ldx #0
!:
 lda win,x
 sta $0400+371,x
 lda #5
 sta $d800+371,x
 inx
 cpx #18
 bne !-
 jmp end
lost:
 ldx #0
!:
 lda dead,x
 sta $0400+371,x
 lda #2
 sta $d800+371,x
 inx
 cpx #18
 bne !-
end:
 lda #0
 sta $d015
 sta $d404
 sta $d40b
!:
 jsr input
 and #16
 bne !-
!:
 jsr input
 and #16
 beq !-
 jmp start
wait:
 ldx #2
!loop:
 lda $d012
 cmp #200
 bne !loop-
!:
 lda $d012
 cmp #200
 beq !-
 dex
 bne !loop-
 jmp frame
input:
 lda #255
 sta $dc00
 lda $dc00
 eor #255
 and #31
 sta keys
 lda #$ef
 sta $dc00
 lda $dc01
 eor #255
 and #16
 sta strafe
 lda #$fd
 sta $dc00
 lda $dc01
 eor #255
 tax
 and #4
 ora keys
 sta keys
 txa
 and #2
 lsr
 ora keys
 sta keys
 txa
 and #32
 lsr
 lsr
 lsr
 lsr
 ora keys
 sta keys
 lda #$fb
 sta $dc00
 lda $dc01
 eor #255
 and #4
 asl
 ora keys
 sta keys
 lda #$7f
 sta $dc00
 lda $dc01
 eor #255
 and #16
 ora keys
 sta keys
 rts
move:
 lda strafe
 beq turn
 lda keys
 and #12
 beq forward
 cmp #4
 lda dir
 clc
 adc #32
 ldx keys
 pha
 txa
 and #4
 beq !+
 pla
 eor #64
 jmp run
!:
 pla
 jmp run
turn:
 lda keys
 and #4
 beq !+
 dec dir
 dec dir
!:
 lda keys
 and #8
 beq forward
 inc dir
 inc dir
forward:
 lda keys
 and #3
 beq done
 and #2
 beq !+
 lda dir
 eor #64
 jmp run
!:
 lda dir
run:
 and #127
 tax
 lda delta,x
 clc
 adc x
 sta dx
 lda delta+128,x
 clc
 adc y
 sta dy
 lda y
 and #$f0
 sta tile
 lda dx
 lsr
 lsr
 lsr
 lsr
 ora tile
 tax
 lda world,x
 beq !+
 lda dx
 sta x
!:
 lda dy
 and #$f0
 sta tile
 lda x
 lsr
 lsr
 lsr
 lsr
 ora tile
 tax
 lda world,x
 beq done
 lda dy
 sta y
done:
 rts
locate:
 lda y
 and #$f0
 sta tile
 lda x
 lsr
 lsr
 lsr
 lsr
 ora tile
 tax
 lda world,x
 sta tile
 lda y
 and #8
 lsr
 lsr
 sta sub
 lda x
 and #8
 lsr
 lsr
 lsr
 ora sub
 sta sub
 .if(FLASH){
 lda tile
 sta $de00
 lda y
 and #14
 asl
 asl
 sta look
 lda x
 and #14
 lsr
 ora look
 }else{
 lda tile
 sec
 sbc #1
 asl
 asl
 ora sub
 }
 lsr
 .if(FLASH){ora #128}else{clc;adc #$48}
 sta src+1
 .if(!FLASH){lda sub;lsr}
 lda #0
 ror
 sta src
 rts
draw:
 lda dir
 sec
 sbc #16
 sta look
 ldx #4
!loop:
 lda look
 and #127
 tay
 lda (src),y
 tay
 lda lo,y
 sta ptr
 lda hi,y
 sta ptr+1
 lda tint,y
 .for(var i=0;i<20;i++){sta $d800+40*i,x}
 ldy #0
 .for(var i=0;i<20;i++){
 lda (ptr),y
 sta $0400+40*i,x
 iny
 }
 inc look
 inx
 cpx #36
 beq !+
 jmp !loop-
!:
 rts
attack:
 lda #0
 sta $d020
 sta $d404
 lda #1
 sta $d015
 lda #255
 sta target
 lda tile
 sec
 sbc #1
 asl
 asl
 ora sub
 tax
 lda tlo,x
 sta ptr
 lda thi,x
 sta ptr+1
 ldy #4
scan:
 lda lives,y
 beq skip
 lda (ptr),y
 cmp #255
 beq skip
 sec
 sbc dir
 clc
 adc #16
 and #127
 cmp #32
 bcc found
skip:
 dey
 bpl scan
 lda #0
 sta warning
 jmp fire
found:
 sty target
 sta look
 lda tick
 lsr
 lsr
 and #15
 tax
 lda swing,x
 clc
 adc look
 and #31
 sta look
 asl
 asl
 asl
 clc
 adc #32
 sta $d002
 lda #0
 rol
 asl
 sta $d010
 lda tick
 and #7
 adc #108
 sta $d003
 lda #3
 sta $d015
 inc warning
 lda warning
 cmp #47
 bcc fire
 lda #7
 sta $d015
 lda look
 asl
 asl
 asl
 clc
 adc #44
 sta $d004
 lda warning
 asl
 adc #24
 sta $d005
 lda warning
 cmp #60
 bcc fire
 lda #0
 sta warning
 lda look
 cmp #11
 bcc fire
 cmp #22
 bcs fire
 lda #2
 sta $d020
 lda hp
 sec
 sbc #11
 sta hp
fire:
 lda #168
 sta $d001
 lda cool
 beq !+
 dec cool
 rts
!:
 lda keys
 and #16
 beq reload
 lda ammo
 beq reload
 dec ammo
 lda #4
 sta cool
 lda #157
 sta $d001
 lda #65
 sta $d401
 lda #$81
 sta $d404
 ldy target
 bmi donefire
 lda look
 cmp #12
 bcc donefire
 cmp #21
 bcs donefire
 ldx target
 dec lives,x
 bne donefire
 inc bits
 lda ammo
 clc
 adc #6
 sta ammo
donefire:
 rts
reload:
 lda ammo
 bne donefire
 lda tick
 and #31
 bne donefire
 lda #6
 sta ammo
 rts
panel:
 lda hp
 ldy #6
 jsr number
 lda ammo
 ldy #16
 jsr number
 lda bits
 ora #48
 sta hud+27
 lda #43
 sta $0400+379
 lda #7
 sta $d800+379
 rts
number:
 ldx #48
!:
 cmp #10
 bcc !+
 sbc #10
 inx
 bne !-
!:
 pha
 txa
 sta hud,y
 iny
 pla
 ora #48
 sta hud,y
 rts
.encoding "ascii"
music:
 lda tick
 and #3
 beq note
 cmp #3
 bne silent
 lda #$20
 sta $d40b
silent:
 rts
note:
 lda tick
 lsr
 lsr
 and #31
 tax
 lda riff,x
 sta $d408
 beq silent
 lda #$21
 sta $d40b
 rts
riff: .byte 5,0,5,10,5,6,0,5,8,0,8,12,8,10,6,0,5,5,0,10,5,6,5,0,4,8,0,6,4,0,3,4
swing: .byte 0,1,2,3,3,3,2,1,0,255,254,253,253,253,254,255
ready: .text " FIRE TO START    "
status: .text "  HP  99   AMMO 36   DRONES0/5  EXIT NE "
win: .text " CLEAR! FIRE AGAIN"
dead: .text " DOWN!  FIRE AGAIN"
*=$2000
.import binary "chars.bin"
*=$2800
.import binary "sprites.bin"
*=$2900
world: .import binary "world.bin"
delta: .import binary "delta.bin"
lo: .fill 256,<($3400+i*20)
hi: .fill 256,>($3400+i*20)
tint: .import binary "tint.bin"
tlo: .fill 256,<($1800+5*i)
thi: .fill 256,>($1800+5*i)
*=$1800
.import binary "target.bin"
*=$3400
.import binary "strips.bin"
.if(!FLASH){
*=$4800
.import binary "stock.bin"
}


