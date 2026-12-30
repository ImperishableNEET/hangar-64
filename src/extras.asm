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
 sta $39
 sta $3a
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
 inc $39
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
 lda ammo
 cmp lastAmmo
 beq !+
 sta lastAmmo
 ldy #88
 jmp number
!:
 rts
initAmmo:
 ldx #3
!:
 lda ammotext,x
 sta hud+80+2,x
 dex
 bpl !-
 rts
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
 jmp dirty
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
 lda $3b
 sta $3c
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
// Expand the assembled single-column rows into RAM once at restart.
// LDA (ptr),Y / STA screen,X / INY gains STA screen+1,X per row.
// Screen row starts are multiples of eight, so +1 cannot cross a page.
.label drawPair=$c600
buildPair:
 ldx #0
 ldy #0
!row:
 lda #5
 sta temp
!copy:
 lda drawSingle,x
 sta drawPair,y
 inx
 iny
 dec temp
 bne !copy-
 lda #$9d
 sta drawPair,y
 lda drawPair-2,y
 clc
 adc #1
 sta drawPair+1,y
 lda drawPair-1,y
 sta drawPair+2,y
 lda #$c8
 sta drawPair+3,y
 tya
 clc
 adc #4
 tay
 inx
 cpx #20*6
 bne !row-
 lda #$60
 sta drawPair,y
 rts

// The strip pointer is only unique within a material bank. Preserve
// all three parts, floor override and the final shade for each source.
// Bit 7 of the shade marks a paired draw. Its second slot is invalid.
.label cachedLo=$cc00
.label cachedHi=$cc40
.label cachedTile=$cc80
.label cachedFloor=$ccc0
.label paired=row
.label shadeKey=row+1
drawStrip:
 ldx col
 lda $30
 beq !+
 cpx #18
 bcc !pair+
 cpx #22
 bcs !pair+
 lda #0
 beq !+
!pair:
 lda #128
!:
 sta paired
 ldy tile
 jsr shade
 ora paired
 sta shadeKey
 cmp colors,x
 bne fillTint
 lda ptr
 cmp cachedLo,x
 bne changedStrip
 lda ptr+1
 cmp cachedHi,x
 bne changedStrip
 lda tile
 cmp cachedTile,x
 bne changedStrip
 lda floor
 cmp cachedFloor,x
 beq advanceStrip
changedStrip:
 // A different wall can expose pixels covered by the old floor.
 lda cachedFloor,x
 beq writeStrip
fillTint:
 lda shadeKey
 sta colors,x
 and #15
 jsr fillColumn
 bit paired
 bpl writeStrip
 inx
 jsr fillColumn
 lda #255
 sta colors,x
 dex
writeStrip:
 lda ptr
 sta cachedLo,x
 lda ptr+1
 sta cachedHi,x
 lda tile
 sta cachedTile,x
 lda floor
 sta cachedFloor,x
 ldy #0
 bit paired
 bmi !pair+
 jsr drawSingle
 jsr overlays
 jmp advanceStrip
!pair:
 jsr drawPair
 jsr overlays
 inx
 jsr overlays
advanceStrip:
 inc col
 bit paired
 bpl !+
 inc col
!:
 rts

*=$1b90
pitch: .import binary "pitch.bin"
*=$3b50
lead:
 :stream($4c00,$33,$38,$36,$d40e,$40)

// Cache routines in the unused tail of the title bitmap.
*=$bf40
.pseudopc $c500 {
 .label colors=$c400
 .label lastAmmo=colors+40
 .label lastHealth=colors+41
 .label lastKills=colors+42
 .label lastAction=colors+43
 .label view=colors+44
invalidate:
 lda #255
 ldx #49
!:
 sta colors,x
 dex
 bpl !-
 rts
dirty:
 lda #255
 sta view
 rts
// Only px, py, fx, fy and dir are persistent. rx is ray scratch.
viewChanged:
 lda $30
 cmp view+6
 bne changed
 ldx #4
!:
 lda px,x
 cmp view,x
 bne changed
 dex
 bpl !-
 lda #0
 rts
changed:
 lda $30
 sta view+6
 ldx #4
!:
 lda px,x
 sta view,x
 dex
 bpl !-
 lda #1
 rts
hudChanged:
 lda hp
 cmp lastHealth
 bne redrawHud
 lda kills
 cmp lastKills
 bne redrawHud
 lda action
 cmp lastAction
 bne redrawHud
 rts
redrawHud:
 lda hp
 sta lastHealth
 lda kills
 sta lastKills
 lda action
 sta lastAction
 lda #1
 rts

}
*=$2b80
.import binary "walk.bin"
*=$3c00
.import binary "motion.bin"
*=$3ba0
enemyPose:
 cpx $3c
 bne walkingPose
 lda timer
 cmp #7
 bcs attacking
 cmp #4
 bcs windup
walkingPose:
 txa
 asl
 clc
 adc tick
 lsr
 lsr
 and #3
 beq idle
 cmp #2
 beq stride
 lda #174
 bne pose
stride:
 lda #240
 bne pose
windup:
 lda #242
 bne pose
attacking:
 lda #166
 bne pose
idle:
 lda #164
pose:
 clc
 adc kind,x
 rts
pace:
 // Limit cached views to one update per two raster interrupts.
 lda $d01a
 and #1
 beq readyFrame
waitFrame:
 lda $39
 sec
 sbc $3a
 cmp #2
 bcc waitFrame
readyFrame:
 lda $39
 sta $3a
 rts
