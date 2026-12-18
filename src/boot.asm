*=$e000
reset:
 sei
 ldx #255
 txs
 lda #$2f
 sta $00
 lda #$37
 sta $01
 lda #0
 sta $d011
 ldx #0
!:
 lda copy,x
 sta $0200,x
 inx
 bne !-
 jmp $0200
copy:
.pseudopc $0200 {
 lda #1
 sta $03
 sta $de00
 lda #$87
 sta $de02
 ldx #0
 lda #8
 sta to+2
 lda #$88
 sta from+2
 ldy #56
 jmp loop
nextbank:
 ldy #64
loop:
from:
 lda $8000,x
to:
 sta $0800,x
 inx
 bne loop
 inc from+2
 inc to+2
 dey
 bne loop
 inc $03
 lda $03
 cmp #4
 beq finish
 sta $de00
 lda #$80
 sta from+2
 jmp nextbank
finish:
 lda #$84
 sta $de02
 jmp $0810
}
*=$fffa
.word reset,reset,reset



