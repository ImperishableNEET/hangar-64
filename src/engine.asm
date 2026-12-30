BasicUpstart2(start)
.label ammo=$26
.label strafe=$27
.label timer=$28
.label oldx=$29
.label oldy=$2a
.label foe=$2b
.label song=$2c
.label phase=$2d
.label olddir=$2e
.label px=$02
.label py=$03
.label fx=$04
.label fy=$05
.label dir=$06
.label rx=$07
.label ry=$08
.label tx=$09
.label ty=$0a
.label row=$0b
.label ptr=$0d
.label col=$0f
.label dist=$10
.label side=$11
.label tile=$12
.label floor=$13
.label aim=$14
.label action=$15
.label ax=$16
.label ay=$17
.label keys=$18
.label hp=$19
.label kills=$1a
.label gun=$1b
.label tick=$1c
.label cool=$1d
.label hurt=$1e
.label mask=$1f
.label slots=$20
.label temp=$21
.label seen=$22
.label closest=$23
.label last=$24
.label terrain=$25
.label map=$4000
.label hud=$0400+22*40
*=$0810
start:
 sei
 cld
 ldx #255
 txs
 lda #3
 sta $dd02
 lda #0
 sta $d01a
 lda #$36
 sta $01
 lda #$7f
 sta $dc0d
 sta $dd0d
 lda #0
 sta $d020
 sta $d021
 sta $d015
 sta $dc03
 lda #255
 sta $dc02
 lda #$0b
 sta $d011
 ldx #0
!loop:
 .for (var i=0;i<4;i++) {
 lda $9000+i*256,x
 sta $d800+i*256,x
 }
 inx
 bne !loop-
 lda #$01
 sta $dd00
 lda #$38
 sta $d018
 lda #$18
 sta $d016
 lda #$3b
 sta $d011
 jsr waitfire
restart:
 sei
 ldx #255
 txs
 .if(FLASH){
 lda #$84
 sta $de02
 lda #$36
 sta $01
 }
 lda #$0b
 sta $d011
 ldx #0
!loop:
 .for (var i=0;i<12;i++) {
 lda $9400+i*256,x
 sta map+i*256,x
 }
 .for (var i=0;i<4;i++) {
 lda #0
 sta $0400+i*256,x
 lda #15
 sta $d800+i*256,x
 }
 inx
 bne !loop-
 lda #3
 sta $dd00
 lda #$18
 sta $d018
 lda #11
 sta $d022
 lda #11
 sta $d025
 lda #12
 sta $d023
 lda #15
 sta $d026
 lda #$ff
 sta $d01c
 lda #3
 sta $d01d
 sta $d017
 sta $d015
 lda #0
 sta $d010
 sta $d01b
 sta gun
 sta kills
 sta tick
 sta cool
 sta hurt
 sta pickupTime
 ldx #0
!:
 lda $bf40,x
 sta $c500,x
 inx
 cpx #192
 bne !-
 jsr buildPair
 jsr invalidate
 lda #255
 sta lastFace
 ldx #count-1
!:
 lda firstx,x
 sta foex,x
 lda originalkind,x
 sta kind,x
 dex
 bpl !-
 lda #100
 sta hp
 lda #9
 sta px
 lda #25
 sta py
 lda #128
 sta fx
 sta fy
 lda #192
 sta dir
 lda #136
 sta $d000
 lda #184
 sta $d002
 lda #8
 sta $d027
 sta $d028
 lda #172
 sta $d004
 lda #221
 sta $d005
 lda #168
 sta $07fa
 lda #10
 sta $d029
 ldx #39
!loop:
 lda status,x
 sta hud,x
 lda #7
 sta $d800+880,x
 lda #1
 sta $d800+920,x
 sta $d800+960,x
 sta $d800+840,x
 dex
 bpl !loop-
 jsr initAmmo
 lda #15
 sta $d418
 jsr resetSound
 lda #$1b
 sta $d011
 jsr init
frame:
 inc tick
 jsr patrol
 lda #0
 sta $d020
 jsr pace
 jsr viewChanged
 bne redraw
 jmp displayActors
redraw:
 lda #0
 sta action
 sta aim
 lda #255
 sta closest
 ldx #count-1
!loop:
 sta left,x
 dex
 bpl !loop-
 jsr here
 sta terrain
 lda #4
 sta col
ray:
 ldx col
 lda angle,x
 clc
 adc dir
 tax
 // Patch the four fixed-point increments once per ray.
 lda dx,x
 sta stepXlo+1
 lda signx,x
 sta stepXhi+1
 lda dy,x
 sta stepYlo+1
 lda signy,x
 sta stepYhi+1
 lda fx
 sta rx
 lda fy
 sta ry
 ldx px
 ldy py
 sty ty
 lda rowslo,y
 sta row
 lda rowshi,y
 sta row+1
 lda #0
 sta dist
 sta floor
 sta last
step:
 inc dist
 stx side
 lda rx
 clc
stepXlo:
 adc #0
 sta rx
 txa
stepXhi:
 adc #0
 tax
 lda ry
 clc
stepYlo:
 adc #0
 sta ry
 lda ty
stepYhi:
 adc #0
 cmp ty
 bne newRow
 cpx side
 bne lookup
 lda dist
 cmp #1
 bne step
 beq lookup
newRow:
 sta ty
 tay
 lda rowslo,y
 sta row
 lda rowshi,y
 sta row+1
lookup:
 txa
 tay
 lda (row),y
 beq step
 stx tx
 cmp #9
 bcc hit
 cmp #16
 bcs enemy
 cmp #9
 beq !+
 cmp #12
 beq !+
 ldy dist
 cpy #6
 bcs step
!:
 ldy dist
 cpy #11
 bcs step
 sta floor
 jmp step
enemy:
 ldy last
 bne step
 sta last
 stx temp
 and #15
 tax
 lda left,x
 cmp #255
 bne !+
 lda col
 sta left,x
 lda dist
 sta depth,x
!:
 lda col
 sta right,x
 cmp #17
 bcc !+
 cmp #23
 bcs !+
 lda dist
 cmp closest
 bcs !+
 sta closest
 txa
 ora #16
 sta aim
!:
 ldx temp
 jmp step
hit:
 sta tile
 ldx col
 cpx #19
 bne !+
 ldy dist
 cpy #6
 bcs !+
 sta action
 lda tx
 sta ax
 lda ty
 sta ay
!:
 lda tx
 cmp side
 beq !+
 lda ry
 jmp u
!:
 lda rx
u:
.if(FLASH){
 lsr
 lsr
 lsr
 lsr
 tax
 ldy tile
 lda banks,y
 sta $de00
 ldy dist
 lda efheight,y
 tay
 lda eflo,y
 clc
 adc ulo,x
 sta ptr
 lda efhi,y
 adc uhi,x
 sta ptr+1
}else{
 lsr
 lsr
 lsr
 lsr
 lsr
 ldy tile
 ora base,y
 tax
 ldy dist
 lda height,y
 tay
 lda offset,y
 clc
 adc stripslo,x
 sta ptr
 lda stripshi,x
 adc #0
 sta ptr+1
 }
 jsr drawStrip
 lda col
 cmp #36
 beq !+
 jmp ray
!:
 lda #237
 sta $0400+379
 lda #1
 ldx aim
 beq !+
 lda #2
!:
 sta $d800+379
 // The crosshair is reapplied after every render, even on a cache hit.
displayActors:
 lda #0
 sta seen
 jsr actors
 jsr threat
 jsr automap
 jsr controls
 jsr update
 jsr panel
 lda hp
 beq died
 jmp frame
died:
 ldx #0
!:
 lda dead,x
 beq stop
 sta $0400+366,x
 lda #2
 sta $d800+366,x
 inx
 bne !-
won:
 ldx #0
!:
 lda win,x
 beq stop
 sta $0400+365,x
 lda #7
 sta $d800+365,x
 inx
 bne !-
stop:
 sei
 lda #0
 sta $d40b
 sta $d412
 sta $d404
 lda #4
 sta $d015
!:
 jsr input
 and #16
 bne !-
 jsr waitfire
 jmp restart
waitfire:
 jsr input
 and #16
 beq waitfire
 rts
input:
 lda #$7f
 sta $dc00
 lda $dc01
 eor #255
 and #4
 sta strafe
 lda #255
 sta $dc00
 lda $dc00
 eor #255
 and #31
 sta keys
 lda #$fd
 sta $dc00
 lda $dc01
 eor #255
 and #$26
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
actors:
 lda #7
 sta mask
 lda #3
 sta $d01d
 sta $d017
 lda #0
 sta $d010
 lda #3
 sta slots
 ldx #count-1
next:
 lda left,x
 cmp #255
 bne !+
 jmp skip
!:
 lda depth,x
 cmp #25
 bcc !+
 jmp skip
!:
 inc seen
 stx $3b
 ldy slots
 cpy #7
 bcc !+
 jmp skip
!:
 lda bits,y
 ora mask
 sta mask
 jsr enemyPose
 sta $07f8,y
 lda #10
 sta $d027,y
 cpx $3c
 bne !+
 lda timer
 cmp #8
 bcc !+
 lda #7
 sta $d027,y
!:
 lda depth,x
 cmp #8
 bcs !+
 lda bits,y
 ora $d017
 sta $d017
 ora $d01d
 sta $d01d
!:
 tya
 asl
 tay
 lda left,x
 clc
 adc right,x
 asl
 asl
 php
 clc
 adc #16
 sta $d000,y
 bcs high
 plp
 bcc ypos
 php
high:
 plp
 ldy slots
 lda bits,y
 ora $d010
 sta $d010
 tya
 asl
 tay
ypos:
 lda depth,x
 cmp #8
 lda #109
 bcc !+
 lda #120
!:
 sta $d001,y
 inc slots
skip:
 dex
 bmi !+
 jmp next
!:
 lda mask
 sta $d015
 rts
here:
 ldy py
 lda rowslo,y
 sta row
 lda rowshi,y
 sta row+1
 ldy px
 lda (row),y
 rts
update:
 lda cool
 beq !+
 dec cool
!:
 lda keys
 and #16
 beq move
 lda action
 cmp #8
 bne !+
 jmp won
!:
 cmp #7
 bne shoot
 ldy ay
 lda rowslo,y
 sta row
 lda rowshi,y
 sta row+1
 ldy ax
 lda #0
 sta (row),y
 jsr dirty
 jsr doorSound
 jmp move
shoot:
 lda cool
 bne move
 lda ammo
 beq move
 dec ammo
 lda #3
 sta cool
 jsr shotSound
 lda aim
 beq move
 and #15
 tax
 lda kind,x
 beq kill
 lda gun
 bne kill
 dec kind,x
 jmp move
kill:
 ldy foey,x
 lda rowslo,y
 sta row
 lda rowshi,y
 sta row+1
 ldy foex,x
 lda #0
 sta (row),y
 jsr dirty
 inc kills
 jsr reward
move:
 lda strafe
 beq normal
 lda keys
 and #12
 beq normal
 lda dir
 clc
 adc #64
 ldx keys
 sta temp
 txa
 and #4
 beq !+
 lda temp
 eor #128
 sta temp
!:
 ldx temp
 jmp walking
normal:
 lda keys
 and #4
 beq !+
 lda dir
 sec
 sbc #4
 sta dir
!:
 lda keys
 and #8
 beq !+
 lda dir
 clc
 adc #4
 sta dir
!:
 lda keys
 and #3
 beq pickup
 ldx dir
 and #2
 beq !+
 txa
 eor #128
 tax
!:
walking:
 lda px
 pha
 lda fx
 pha
 clc
 adc walkx,x
 sta fx
 lda px
 adc signx,x
 sta px
 jsr check
 bcs !+
 pla
 sta fx
 pla
 sta px
 jmp walky
!:
 pla
 pla
walky:
 lda py
 pha
 lda fy
 pha
 clc
 adc walkyinc,x
 sta fy
 lda py
 adc signy,x
 sta py
 jsr check
 bcs !+
 pla
 sta fy
 pla
 sta py
 jmp pickup
!:
 pla
 pla
pickup:
 jsr here
 cmp #11
 bne !+
 lda #2
 sta gun
 bne take
!:
 cmp #10
 bne danger
 lda #100
 sta hp
take:
 lda #16
 sta pickupTime
 lda #0
 sta (row),y
 jsr dirty
 jsr pickupSound
danger:
 lda tick
 and #7
 bne done
 lda terrain
 cmp #9
 beq damage
 jmp done
damage:
 lda #7
 sta hurt
 jsr hurtSound
 lda hp
 beq done
 lda #2
 sta $d020
 lda hp
 sec
 sbc #5
 sta hp
done:
 rts
check:
 jsr here
 beq clear
 cmp #9
 rts
clear:
 sec
 rts
panel:
 jsr face
 jsr ammoHud
 lda gun
 clc
 adc #160
 sta $07f8
 adc #1
 sta $07f9
 lda #168
 ldx cool
 cpx #3
 bne !+
 lda gun
 clc
 adc #169
 sta $07f8
 adc #1
 sta $07f9
 lda #158
!:
 sta $d001
 sta $d003
 jmp updateHud
drawSingle:
 .for(var i=0;i<20;i++){
 lda (ptr),y
 sta $0400+i*40,x
 iny
 }
 rts
fillColumn:
 .for(var i=0;i<20;i++){
 sta $d800+i*40,x
 }
 rts
overlays:
 ldy floor
 bne !+
 jmp nofloor
!:
 cpy #10
 bne !+
 lda #10
 bne acidcolor
!:
 cpy #11
 bne !+
 lda #15
 bne acidcolor
!:
 cpy #9
 beq acid
 lda #14
 bne acidcolor
acid:
 lda #13
acidcolor:
 sta temp
 .for(var i=11;i<20;i++){
 lda $0400+i*40,x
 cmp #4
 bcs !skip+
 lda #236
 sta $0400+i*40,x
 lda temp
 sta $d800+i*40,x
!skip:
 }
!:

nofloor:
 jmp lights
*=$bfa4
.pseudopc $c564 {
updateHud:
 jsr hudChanged
 bne !+
 rts
!:
 lda #194
 sta hud+10
 lda hp
 cmp #100
 bne !+
 lda #222
 sta hud+10
 lda #0
!:
 ldy #11
 jsr number
 lda kills
 ldy #33
 jsr number
 lda #194
 ldx #7
!:
 sta hud+80+16,x
 dex
 bpl !-
 lda action
 cmp #7
 beq showdoor
 cmp #8
 beq showexit
 rts
showdoor:
 ldx #3
!:
 lda door,x
 sta hud+80+18,x
 dex
 bpl !-
 rts
showexit:
 ldx #3
!:
 lda exitmsg,x
 sta hud+80+18,x
 dex
 bpl !-
 rts
}
*=$1000
.import binary "automap.bin"
*=$1800
automap:
 lda #$ef
 sta $dc00
 lda $dc01
 and #16
 beq showmap
 rts
showmap:
 lda #0
 sta $d015
 ldx #0
!:
 .for(var i=0;i<4;i++) {
 lda $d800+i*256,x
 sta $c000+i*256,x
 lda $0400+i*256,x
 sta $c800+i*256,x
 lda $1000+i*256,x
 sta $0400+i*256,x
 lda $1400+i*256,x
 sta $d800+i*256,x
 }
 inx
 bne !-
 lda py
 lsr
 tax
 lda maplo,x
 sta ptr
 lda maphi,x
 sta ptr+1
 lda px
 lsr
 tay
 lda #4
 sta (ptr),y
!:
 lda $dc01
 and #16
 beq !-
 ldx #0
!:
 .for(var i=0;i<4;i++) {
 lda $c000+i*256,x
 sta $d800+i*256,x
 lda $c800+i*256,x
 sta $0400+i*256,x
 }
 inx
 bne !-
 lda mask
 sta $d015
 rts
maplo: .fill 24,<($d800+46+i*40)
maphi: .fill 24,>($d800+46+i*40)
*=$3d00
// Both targets use the source column for the lamp mask.
lights:
 ldy col
 lda $0428,x
 cmp #254
 bne !+
 cpy #9
 bcc !+
 cpy #15
 bcc lamp
 cpy #25
 bcc !+
 cpy #31
 bcs !+
lamp:
 lda #255
 sta $0428,x
!:
 lda $04c8,x
 cmp #254
 bne !+
 cpy #16
 bcc !+
 cpy #24
 bcs !+
 lda #255
 sta $04c8,x
!:
 rts
.import source "extras.asm"
*=$2000
.import binary "chars.bin"
*=$2760
.byte $ff,$ff,$ff,$ff,$ff,$ff,$ff,$55
.byte $08,$08,$00,$63,$00,$08,$08,$00
.import binary "glyphs.bin"
.byte $55,0,0,0,0,0,0,0
.byte $55,$55,$aa,$aa,$aa,$aa,$55,$55
*=$2800
.import binary "sprites.bin"
*=$2c00
.import binary "track1.bin"
*=$4c00
.import binary "track2.bin"
*=$3000
.import source "tables.asm"
signx: .fill 256, cos(i*PI/128)<-0.0078125 ? 255 : 0
signy: .fill 256, sin(i*PI/128)<-0.0078125 ? 255 : 0
rowslo: .fill 48, <(map+i*64)
rowshi: .fill 48, >(map+i*64)
stripslo: .fill 48, <($5000+i*320)
stripshi: .fill 48, >($5000+i*320)
offset: .fill 16,i*20
base: .byte 0,0,8,16,0,0,0,24,32
tint: .byte 0,15,10,11,0,0,0,15,13
bits: .byte 1,2,4,8,16,32,64,128
left: .fill count,0
right: .fill count,0
depth: .fill count,0
firstx: .byte 28,28,38,9,42,46,39,36,44,40,40
*=$5000
.import binary "strips.bin"
*=$8c00
.import binary "screen.bin"
*=$9000
.import binary "color.bin"
*=$9400
.import binary "map.bin"
*=$a000
.import binary "title.bin"






.import source "effects.asm"

// Face library resides under the VIC character ROM. Copy only when the
// expression changes, keeping sprite 2 at $2a00 throughout.
*=$1d20
pickupTime: .byte 0
lastFace: .byte 255
glance: .byte 0,1,0,0,2,0,1,2
face:
 lda hp
 bne !+
 lda #8
 bne show
!:
 lda hurt
 beq !+
 dec hurt
 lda #4
 bne show
!:
 lda pickupTime
 beq !+
 dec pickupTime
 lda #5
 bne show
!:
 lda cool
 beq !+
 lda #3
 bne show
!:
 lda hp
 cmp #25
 bcs !+
 lda #7
 bne show
!:
 cmp #60
 bcs !+
 lda #6
 bne show
!:
 lda tick
 lsr
 lsr
 lsr
 and #7
 tax
 lda glance,x
show:
 cmp lastFace
 beq unchanged
 sta lastFace
 tax
 lda faceLow,x
 sta ptr
 lda faceHigh,x
 sta ptr+1
 lda faceColor,x
 sta $d029
 ldy #62
!:
 lda (ptr),y
 sta $2a00,y
 dey
 bpl !-
unchanged:
 rts
faceLow: .fill 9,<(faces+i*64)
faceHigh: .fill 9,>(faces+i*64)
faceColor: .byte 10,10,10,10,2,10,10,2,2
*=$1dc0
faces: .import binary "faces.bin"


*=$1ae6
number:
 ldx #221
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
 clc
 adc #221
 sta hud,y
 rts
