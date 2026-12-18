from pathlib import Path
for n in ('stock','cart'):
 a=Path(n+'.asm').read_text().replace('.import source "engine.asm"',Path('engine.asm').read_text())
 a=a.replace(' jsr waitfire\nrestart:', ' jsr delay\nrestart:').replace(' jsr controls',' jsr playback')
 a+="""
*=$3ba0
delay:
 ldx #150
!:
 lda $d012
 bne !-
!:
 lda $d012
 beq !-
 dex
 bne delayloop
 lda #<seq
 sta playback+1
 lda #>seq
 sta playback+2
 rts
playback:
 lda seq
 sta keys
 and #12
 sta $30
 inc playback+1
 bne !+
 inc playback+2
!:
 rts
*=$3c00
seq: .import binary "demo.bin"
""".replace(' ldx #150',' ldx #150\ndelayloop:')
 Path(n+'demo.asm').write_text(a)
exec(Path('crt.py').read_text().replace('cart.prg','cartdemo.prg').replace('hangar.crt','demo.crt')) if Path('cartdemo.prg').exists() else None
