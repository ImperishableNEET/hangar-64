*=$1920
init:
 .if(FLASH){
 lda #$37
 sta $01
 lda #$87
 sta $de02
 }
 lda #48
 sta ammo
 lda #0
 sta timer
 sta $2f
 sta $30
 sta $31
 sta $33
 sta $35
 sta $36
 sta $d40b
 sta $d412
 lda #$2c
 sta $32
 lda #$4c
 sta $34
 lda #1
 sta $37
 sta $38
 lda #0
 sta foe
 sta strafe
 lda #$04
 sta $d40c
 sta $d413
 lda #$54
 sta $d40d
 sta $d414
 lda #$08
 sta $d410
 lda #<irq
 sta $0314
 lda #>irq
 sta $0315
 lda #245
 sta $d012
 lda #1
 sta $d019
 sta $d01a
 cli
 rts
irq:
 lda #1
 sta $d019
 jsr soundTick
 jsr latch
 jsr riff
 jsr lead
 jmp $ea81
.macro stream(base,src,delay,gate,sid,wave) {
 lda gate
 beq !tick+
 dec gate
 bne !tick+
 lda #wave
 sta sid+4
!tick:
 dec delay
 bne !end+
 ldy #0
 lda (src),y
 bne !token+
 sty src
 lda #>base
 sta src+1
 lda (src),y
!token:
 tax
 inc src
 bne !+
 inc src+1
!:
 lda base+820,x
 sta delay
 lda base+922,x
 sta gate
 beq !end+
 ldy base+718,x
 lda pitch,y
 sta sid
 lda pitch+45,y
 sta sid+1
 lda #(wave+1)
 sta sid+4
!end:
 rts
}
riff:
 :stream($2c00,$31,$37,$35,$d407,$20)
reward:
 lda ammo
 cmp #91
 bcs !+
 clc
 adc #8
 sta ammo
!:
 rts
ammoHud:
 lda ammo
 bne !+
 lda tick
 and #31
 bne !+
 lda #6
 sta ammo
!:
 ldx #3
!:
 lda ammotext,x
 sta hud+80+2,x
 dex
 bpl !-
 lda ammo
 ldy #88
 jmp number
patrol:
 lda tick
 and #3
 bne still
 inc foe
 ldx foe
 cpx #count
 bcc !+
 ldx #0
 stx foe
!:
 ldy foey,x
 lda rowslo,y
 sta row
 lda rowshi,y
 sta row+1
 ldy foex,x
 lda (row),y
 cmp #16
 bcc still
 sta temp
 lda facing,x
 beq west
 iny
 iny
west:
 dey
 lda (row),y
 bne bounce
 cpy px
 beq bounce
 lda temp
 sta (row),y
 tya
 pha
 ldy foex,x
 lda #0
 sta (row),y
 pla
 sta foex,x
 rts
bounce:
 lda facing,x
 eor #1
 sta facing,x
still:
 rts
facing: .fill 11,0
threat:
 lda timer
 bne flight
 lda seen
 beq quiet
 lda tick
 and #15
 bne quiet
 lda px
 sta oldx
 lda py
 sta oldy
 lda dir
 sta olddir
 jsr incomingSound
 lda #11
 sta timer
 rts
flight:
 dec timer
 beq land
 lda $d015
 ora #128
 sta $d015
 lda #173
 sta $07ff
 lda #7
 sta $d02e
 lda olddir
 sec
 sbc dir
 asl
 clc
 adc #172
 sta $d00e
 lda #165
 sec
 sbc timer
 ldx timer
!:
 sbc #4
 dex
 bne !-
 sta $d00f
quiet:
 rts
land:
 lda px
 cmp oldx
 bne quiet
 lda py
 cmp oldy
 bne quiet
 jmp damage
*=$2b40
.fill 21*3,i>=18 && i<39 ? (mod(i,3)==1 ? $ff : $55) : 0
*=$3900
efheight: .import binary "efheight.bin"
*=$1b00
banks: .byte 0,4,5,6,0,0,0,7,8
eflo: .fill 48,<(i*20)
efhi: .fill 48,>(i*20)
ulo: .fill 16,<($8000+i*960)
uhi: .fill 16,>($8000+i*960)




*=$3a00
latch:
 lda $dc00
 pha
 lda #255
 sta $dc00
 lda $dc00
 eor #255
 and #31
 ora $2f
 sta $2f
 pla
 sta $dc00
 rts
controls:
 jsr input
 sei
 ora $2f
 sta keys
 lda #0
 sta $2f
 sta $30
 cli
 lda strafe
 bne !+
 lda keys
 and #12
 sta $30
!:
 rts
shade:
 lda tint,y
 cpy #7
 bcs !+
 ldy dist
 cpy #17
 bcc !+
 lda #14
!:
 rts
nextcol:
 inc col
 lda $30
 bne !+
 rts
!:
 ldx col
 cpx #18
 bcc pair
 cpx #23
 bcs pair
 rts
pair:
 .for(var i=0;i<20;i++){
 lda $0400-1+i*40,x
 sta $0400+i*40,x
 lda $d800-1+i*40,x
 sta $d800+i*40,x
 }
 inc col
single:
 rts


*=$1b90
pitch: .import binary "pitch.bin"
*=$3b50
lead:
 :stream($4c00,$33,$38,$36,$d40e,$40)
