
	.export		_main
	.export		_init
	.export		_play
	.export		bgm_00

	.import		drv_init
	.import		drv_sndreq
	.import		drv_main
	.import		DrvBankedMode
	.import		_DPCMinfo
	.import		_BGM0
	
	.include	"drv.inc"


; ------------------------------------------------------------------------
; play
; ------------------------------------------------------------------------

.rodata

;Address of BGM Sequence
bgm_00:		.addr	_BGM0

; ------------------------------------------------------------------------
; main
; ------------------------------------------------------------------------
.segment	"MAIN"

.proc	_main

	jsr _init
	
	lda	#%10101000
	sta	$2000

;Wait_Next_Flame:
;	jmp	Wait_Next_Flame
	rts

.endproc

.proc _init
	pha
	asl				; Select the song's two 4KB banks at $A000-$BFFF.
	clc
	adc	#2
	sta	$5ffa
	adc	#1		; C is clear: the bank number is small.
	sta	$5ffb
	jsr drv_init
	.ifndef FLAT_TRACK_DATA
	lda #1
	sta DrvBankedMode
	.endif
	
	pla
	tay
	lda	bgm_00
	ldx	bgm_00 + 1
	jmp	drv_sndreq
.endproc

.proc	_play
	jmp	drv_main
.endproc
