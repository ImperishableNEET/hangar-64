from pathlib import Path
a=Path('hangar.asm').read_text()
a=a.replace(' jsr waitfire\nrestart:', ''' ldx #120
titlewait:
 lda $d012
 bne titlewait
!:
 lda $d012
 beq !-
 dex
 bne titlewait
restart:''')
a=a.replace(' jsr automap\n jsr input',' jsr automap\n jsr playback').replace('stop:\n','stop:\n lda #0\n sta $d015\n sta $d404\n jmp *\n')
a=a.replace('*=$2000','''*=$1d00
playback:
 lda sequence
 sta keys
 inc playback+1
 bne !+
 inc playback+2
!:
 rts
sequence:
.import binary "demo.bin"
*=$2000''')
a=a.replace(' jmp *\n',' jsr waitfire\n jmp start\n').replace('playback:\n lda sequence','playback:\n lda sequence')
a=a.replace('start:\n sei','start:\n sei\n lda #<sequence\n sta playback+1\n lda #>sequence\n sta playback+2')
a=a.replace(' jsr waitfire\n jmp start',' jsr waitfire\n ldx #$ff\n txs\n jmp start')
Path('demo.asm').write_text(a)
