// SID voice 1, once per raster frame. Only the IRQ writes active effects.
// A new effect always gets a release interval before the next attack.
*=$1c00
pending: .byte 0
cursor: .byte 0
priority: .byte 0
resetSound:
 lda #0
 sta pending
 sta cursor
 sta priority
 sta $d404
 sta $d400
 sta $d405
 sta $d417
 lda #$f1
 sta $d406
 lda #$08
 sta $d403
 rts
doorSound:
 lda #5
 bne request
pickupSound:
 lda #6
 bne request
hurtSound:
 lda #4
 bne request
incomingSound:
 lda #1
 bne request
shotSound:
 lda gun
 beq !+
 lda #3
 bne request
!:
 lda #2
request:
 cmp pending
 bcc !+
 sta pending
!:
 rts
soundTick:
 ldx pending
 beq advance
 lda #0
 sta pending
 cpx priority
 bcc advance
 stx priority
 lda starts,x
 sta cursor
 lda #0
 sta $d404
 rts
advance:
 ldx cursor
 beq finished
 lda scores,x
 beq off
 sta $d401
 inx
 lda scores,x
 sta $d404
 inx
 stx cursor
 rts
off:
 sta $d404
 sta cursor
 sta priority
finished:
 rts
starts: .byte 0,bolt-scores,pistol-scores,shotgun-scores,pain-scores,doorfx-scores,item-scores
// High frequency byte followed by waveform and gate, zero terminates.
scores: .byte 0
bolt: .byte 28,$21,24,$21,20,$21,16,$21,12,$21,8,$21,5,$21,0
pistol: .byte 176,$81,102,$81,48,$81,18,$81,10,$81,5,$81,3,$81,2,$80,0
shotgun: .byte 231,$81,184,$81,120,$81,82,$81,54,$81,32,$81,22,$81,15,$81,9,$81,5,$81,3,$80,2,$80,0,0
pain: .byte 14,$41,12,$41,10,$41,8,$41,7,$41,6,$41,5,$41,4,$41,3,$40,0
doorfx: .byte 96,$81,46,$81,14,$81,6,$21,7,$21,8,$21,9,$21,10,$21,11,$21,12,$21,13,$21,14,$21,15,$21,16,$21,17,$21,18,$21,42,$81,21,$81,7,$81,0
item: .byte 26,$41,26,$41,26,$41,33,$41,33,$41,33,$41,39,$41,39,$41,39,$41,52,$41,52,$41,52,$41,52,$40,0
