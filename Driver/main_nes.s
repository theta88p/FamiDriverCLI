.exportzp	MainExecFrag
.export		_main
.export		_init
.export		_play
.export		DspSongCount
.export		DspTitle

.importzp	CpuCtrL
.importzp	CpuCtrH
.importzp	CpuFrameL
.importzp	CpuFrameH
.importzp	Frags
.import		DrvFrags
.import		Volume
.import		HEnvReg
.import		drv_init
.import		drv_sndreq
.import		drv_main
.import		dsp_main
.import		DPCMinfo
.import		BGM0
.import		dsp_init
.import		dsp_song_start
.import		DspPlaying
.import		drop_inc

.include	"drv.inc"

.zeropage

MainExecFrag:	.res	1
MainExecFrame:	.res	1
DspSong:		.res	1	;演奏中の曲番号
PadHeld:		.res	1	;前のフレームで押されていたボタン
PadWork:		.res	2

; ------------------------------------------------------------------------
; play
; ------------------------------------------------------------------------

.rodata

;Address of BGM Sequence
bgm_00:		.addr	BGM0

; ------------------------------------------------------------------------
; main
; ------------------------------------------------------------------------
.code

.byte	"DRFM  "

; The compiler finds this block by its signature and writes the song count,
; the title (DSP_TITLE_WIDTH bytes of ASCII $20-$5F) and the song to play first.
.byte	"DRFMDSP", 0
DspSongCount:
	.byte	1
DspTitle:
	.res	DSP_TITLE_WIDTH, ' '
DspStartSong:
	.byte	0

.proc	_main
		jsr _init

		lda	#%10000000
		sta	$2000

		jmp @count
	@loop:
		tax
		sec
		sbc MainExecFrame
		stx MainExecFrame
		cmp #1
		beq @driver
		jsr drop_inc
		lda #0
		sta CpuCtrL
		sta CpuCtrH
		lda DrvFrags
		and #DRV_IS_FREE
		bne @run
		jmp @count
	@driver:
		lda DrvFrags
		and #DRV_IS_FREE
		bne @exec
		jsr drop_inc
		lda #0
		sta CpuCtrL
		sta CpuCtrH
		jmp @count
	@exec:
		lda CpuCtrL
		sta CpuFrameL
		lda CpuCtrH
		sta CpuFrameH
	@run:
		lda #0
		sta CpuCtrL
		sta CpuCtrH
		jsr drv_main
		jsr check_song_end
		jsr dsp_main
		jsr read_input
		bcs @resync
		lda MainExecFrag
		cmp MainExecFrame
		beq @count
		sta MainExecFrame
		jsr drop_inc
		lda #0
		sta CpuCtrL
		sta CpuCtrH
	@count:
		lda MainExecFrag
		cmp MainExecFrame
		bne @loop
		inc CpuCtrL
		bne @count
		inc CpuCtrH
		jmp	@count
	;曲を切り替えたフレームは処理落ちに数えない
	@resync:
		lda MainExecFrag
		sta MainExecFrame
		lda #0
		sta CpuCtrL
		sta CpuCtrH
		jmp @count
.endproc

.proc _init
	pha
	jsr dsp_init
	jsr drv_init
	lda #0
	sta MainExecFrag
	sta MainExecFrame
	sta CpuCtrL
	sta CpuCtrH
	sta CpuFrameL
	sta CpuFrameH
	lda #$ff			;起動時に押されていたボタンは無視する
	sta PadHeld

	pla
	lda DspStartSong	;途中から再生する曲があれば、その曲から始める
	jmp play_song
.endproc

; A: song number. Silence the current song before requesting the new one, so
; that devices the new song does not use stop as well.
.proc change_song
		pha
		jsr stop_song
		jsr drv_main		;音量0を各音源へ書き込む
		jsr drv_init
		pla
.endproc
		; そのままplay_songへ
; A: song number.
.proc play_song
		sta DspSong
		jsr dsp_song_start
		ldy DspSong
		lda	bgm_00
		ldx	bgm_00 + 1
		jsr	drv_sndreq
		lda #1
		sta DspPlaying
		rts
.endproc

; Mute every track. The driver keeps running and writes volume 0 to the
; devices the tracks were using; the display shows them as key off.
.proc stop_song
		lda #0
		sta DspPlaying
		ldx #LAST_TRACK
	@track:
		lda #0
		sta Volume, x
		lda #FRAG_END
		sta Frags, x
		lda #%00110000		;ハードウェアエンベロープを外して音量0を書かせる
		sta HEnvReg, x
		dex
		bpl @track
		lda #%00001111		;DPCMを止める
		sta $4015
		rts
.endproc

; The play time stops when every track has ended.
.proc check_song_end
		ldx #LAST_TRACK
	@track:
		lda Frags, x
		bpl @playing
		dex
		bpl @track
		inx
		stx DspPlaying
	@playing:
		rts
.endproc

; Right/Left: next/previous song. A or Start: play from the top. B: stop.
; Returns C=1 when a song was started.
.proc read_input
		jsr read_pad
		tay
		lda PadHeld
		eor #$ff
		sty PadHeld
		sta PadWork
		tya
		and PadWork			;今回押されたボタン
		ldx DspSong
		lsr
		bcs @next			;右
		lsr
		bcs @previous		;左
		lsr
		lsr
		lsr
		bcs @play			;スタート
		lsr
		lsr
		bcs @stop			;B
		lsr
		bcs @play			;A
		rts
	@next:
		inx
		cpx DspSongCount
		bcc @play
		ldx #0
		beq @play
	@previous:
		txa
		bne :+
		ldx DspSongCount
	:	dex
	@play:
		txa
		jsr change_song
		sec
		rts
	@stop:
		jsr stop_song
		clc
		rts
.endproc

; Read controller 1 until two reads agree (DPCM fetches can corrupt a read).
; Returns A = A, B, Select, Start, Up, Down, Left, Right from bit 7 to bit 0.
.proc read_pad
		jsr read_pad_once
	@retry:
		sta PadWork
		jsr read_pad_once
		cmp PadWork
		bne @retry
		rts
.endproc

.proc read_pad_once
		ldx #1
		stx $4016
		dex
		stx $4016
		ldx #8
	@bit:
		lda $4016
		and #%00000011		;Famicom: bit 1 is the expansion controller
		cmp #1
		rol PadWork + 1
		dex
		bne @bit
		lda PadWork + 1
		rts
.endproc

.proc	_play
	jmp	drv_main
.endproc
