;FamiDriverCLI FCDSP v1.0.2

.importzp	Frags
.import		Device
.import		NoteN
.import		Volume
.import		Tone
.import		Freq_L
.import		Freq_H
.import		Freq_X
.import		ActTbl
.import		DpcmPlayingStart
.import		palette
.import		DspSongCount
.import		DspTitle
.ifdef N163
.import		N163ChCount
.import		N163FreqTbl_L
.import		N163FreqTbl_H
.import		TrackBank
.endif

.exportzp	CpuCtrL
.exportzp	CpuCtrH
.exportzp	CpuFrameL
.exportzp	CpuFrameH
.export 	dsp_init
.export 	dsp_main
.export 	dsp_write
.export		drop_inc
.export		dsp_song_start
.export		DspPlaying
.export		__c
.export		__cc
.export		__s
.export		__ss
.export		__m
.export		__mm

.include 	"drv.inc"


.zeropage

DspWork:	.res	10
DspChannel:	.res	1
CpuCtrL:	.res	1
CpuCtrH:	.res	1
; Shared by every pitch-to-note converter, indexed by track.
DspNoteFreqL:	.res	MAX_TRACK
DspNoteFreqH:	.res	MAX_TRACK
DspNoteOctave:	.res	MAX_TRACK
DspNoteNote:	.res	MAX_TRACK
DspNoteDevice:	.res	MAX_TRACK
.ifdef N163
DspNoteFreqX:	.res	MAX_TRACK
DspN163Phase:	.res	1
.endif

.bss

__c:		.res	1
__cc:		.res	1
__s:		.res	1
__ss:		.res	1
__m:		.res	1
__mm:		.res	1
DspPlaying:	.res	1		;0以外なら演奏時間を進める（NMIが参照）
SongText:	.res	7		;"001/003"
MinL:		.res	1		;曲開始後の残りCPU時間の最小値
MinH:		.res	1
MinSkip:	.res	1		;曲開始直後に最小値の計算から除くフレーム数

.zeropage

POctHead:		.res	3		;発音中は'O'、消音中は空白。表示はせず、状態の判定にだけ使う
POctave:		.res	3
PNote:			.res	3
PSharp:			.res	3
.ifdef FDS
PExpOctHead:	.res	1
PExpOctave:	.res	1
PExpNote:		.res	1
PExpSharp:		.res	1
.endif
PToneL:			.res	2
PToneR:			.res	2
PTone4:			.res	1
PVolume:		.res	2
ExpVolume:		.res	1

PAVolume:		.res	3

DropCtr:		.res	1
Drop1:			.res	1
Drop2:			.res	1
CpuFrameL:		.res	1
CpuFrameH:		.res	1
CpuL1:			.res	1
CpuL2:			.res	1
CpuH1:			.res	1
CpuH2:			.res	1
MinL1:			.res	1		;CpuL1からhex_textで書けるようにCpuH2の後に並べる
MinL2:			.res	1
MinH1:			.res	1
MinH2:			.res	1
CpuBar:			.res	1
PDpcmAddr:		.res	4
DspDirty:		.res	2

DMA = $0700

CH1 = 0
CH2 = CH1 + 20
CH3 = CH2 + 20
CH4 = CH3 + 4
CH5 = CH4 + 20
EXP1 = CH5 + 4
.if .defined(N163) .or .defined(VRC7)
CPU = EXP1 + 48
.else
CPU = EXP1 + 28
.endif

CH1KEY		=	DMA + 0
CH1VOL1		=	DMA + 4
CH1VOL2		=	DMA + 8
CH1VOL3		=	DMA + 12
CH1VOL4		=	DMA + 16

CH2KEY		=	DMA + CH2 + 0
CH2VOL1		=	DMA + CH2 + 4
CH2VOL2		=	DMA + CH2 + 8
CH2VOL3		=	DMA + CH2 + 12
CH2VOL4		=	DMA + CH2 + 16

CH3KEY		=	DMA + CH3 + 0

CH4KEY		=	DMA + CH4 + 0
CH4VOL1		=	DMA + CH4 + 4
CH4VOL2		=	DMA + CH4 + 8
CH4VOL3		=	DMA + CH4 + 12
CH4VOL4		=	DMA + CH4 + 16

CH5KEY		=	DMA + CH5 + 0

EXP1KEY = DMA + EXP1 + 0
EXP2KEY = DMA + EXP1 + 4
EXP3KEY = DMA + EXP1 + 8
.if .defined(N163) .or .defined(VRC7)
EXP4KEY = DMA + EXP1 + 12
EXP5KEY = DMA + EXP1 + 16
EXP6KEY = DMA + EXP1 + 20
EXP7KEY = DMA + EXP1 + 24
EXP8KEY = DMA + EXP1 + 28
EXPVOL1 = DMA + EXP1 + 32
EXPVOL2 = DMA + EXP1 + 36
EXPVOL3 = DMA + EXP1 + 40
EXPVOL4 = DMA + EXP1 + 44
.else
EXPVOL1 = DMA + EXP1 + 12
EXPVOL2 = DMA + EXP1 + 16
EXPVOL3 = DMA + EXP1 + 20
EXPVOL4 = DMA + EXP1 + 24
.endif

CPUREM = DMA + CPU

YPOS1 = $27
YPOS2 = $3f
YPOS3 = $57
YPOS4 = $87
YPOS5 = $9f
YPOS_EXP = $6f
YPOS_CPU = $b7

; bg.chr: $30-$6F hold the font for ASCII $20-$5F (tile = ASCII + $10).
TILE_FONT	= $10
TILE_0		= '0' + TILE_FONT
TILE_A		= 'A' + TILE_FONT
TILE_COLON	= ':' + TILE_FONT
TILE_MINUS	= '-' + TILE_FONT
TILE_SLASH	= '/' + TILE_FONT
TILE_SHARP	= '#' + TILE_FONT
TILE_OCTAVE	= 'O' + TILE_FONT
TILE_KEYS	= $70		;鍵盤21枚（$70-$84）
TILE_RULER	= $85		;ノイズ・DPCMの目盛り
TILE_MARK_SQ	= $86		;鍵盤の印（EとBの白鍵）
TILE_MARK	= $87		;鍵盤の印（白鍵）
TILE_MARK_HALF	= $88		;鍵盤の印（黒鍵）
TILE_MARK_RULER	= $89		;目盛りの印
TILE_BAND_TOP	= $a1		;上端に白線、残りはパレット0の色2（ヘッダ下の境界）
TILE_BAND_BOTTOM	= $a2	;下端に白線、残りはパレット0の色2（フッタ上の境界）
TILE_EXP	= $8a		;"EXP"（3枚）

TITLE_WIDTH	= DSP_TITLE_WIDTH

; Name table addresses of the text fields.
TITLE_ADDR	= $2046		;曲名（2行目）
SONG_ADDR	= $2086		;曲番号/曲数（4行目）
TIME_ADDR	= $2093		;演奏時間（4行目）
CPU_ADDR	= $2306		;"CPU CUR"と残りCPU時間（24行目）
CPU_BAR_ADDR	= $2314		;残りCPUバー（24行目）
CPU_BAR_LEN	= 9			;$100ごとに1マス。$800以上は全部埋まる
MIN_ADDR	= $2326		;"REM MIN"と残りCPU時間の最小値（25行目）
DROP_ADDR	= $2334		;"DROP"とドロップカウンタ（25行目）
HELP_ADDR	= $2366		;操作説明（27行目）

; ASCII text as font tiles.
.macro text str
	.repeat .strlen(str), i
	.byte	.strat(str, i) + TILE_FONT
	.endrepeat
.endmacro

.if .defined(N163) .or .defined(VRC7)
.segment "DSPCODE"
.else
.code
.endif

; Single-byte display units compare in place. A/X/Y are preserved.
; Flags are scratch, as with the former per-character helper.
.macro store_display target, flag_byte, mask
.local @done
		cmp target
		beq @done
		sta target
		pha
		lda DspDirty + flag_byte
		ora #mask
		sta DspDirty + flag_byte
		pla
@done:
.endmacro

note_dirty_bits:
	.byte	$01, $02, $04
duty_dirty_bits:
	.byte	$10, $20

; Y: base APU text row. A blank heading means all four cells are blank.
.proc clear_note_text
		lda POctHead, y
		cmp #$02
		beq @done
		lda #$02
		sta POctHead, y
		sta POctave, y
		sta PNote, y
		sta PSharp, y
		lda DspDirty
		ora note_dirty_bits, y
		sta DspDirty
	@done:
		rts
.endproc

; A: octave tile, DspWork+3: semitone. Temporary tiles use existing scratch RAM.
.proc make_note_text
		sta DspWork + 4
		ldy DspWork + 3
		lda charmap, y
		sta DspWork + 5
		lda halftone, y
		beq @natural
		lda #TILE_SHARP
		bne @sharp
	@natural:
		lda #$02
	@sharp:
		sta DspWork + 6
		rts
.endproc

; X: base APU text row. Compare the unit once and publish it as a whole.
.proc update_note_text
		jsr make_note_text
		lda #TILE_OCTAVE
		cmp POctHead, x
		bne @changed
		lda DspWork + 4
		cmp POctave, x
		bne @changed
		lda DspWork + 5
		cmp PNote, x
		bne @changed
		lda DspWork + 6
		cmp PSharp, x
		beq @done
	@changed:
		lda DspWork + 4
		sta POctave, x
		lda DspWork + 5
		sta PNote, x
		lda DspWork + 6
		sta PSharp, x
		lda #TILE_OCTAVE
		sta POctHead, x
		lda DspDirty
		ora note_dirty_bits, x
		sta DspDirty
	@done:
		rts
.endproc

; A: duty, Y: pulse row. Compare the two-cell unit before publishing it.
.proc update_duty_text
		and #$0f
		cmp #3
		beq @reverse
		clc
		adc #$2a
		cmp PToneL, y
		bne @normal_left
		lda PToneR, y
		cmp #$2e
		beq @done
		bne @normal_right
	@normal_left:
		sta PToneL, y
	@normal_right:
		lda #$2e
		sta PToneR, y
		bne @changed
	@reverse:
		lda #$2f
		cmp PToneL, y
		bne @reverse_left
		lda PToneR, y
		cmp #$2d
		beq @done
		bne @reverse_right
	@reverse_left:
		sta PToneL, y
	@reverse_right:
		lda #$2d
		sta PToneR, y
	@changed:
		lda DspDirty
		ora duty_dirty_bits, y
		sta DspDirty
	@done:
		rts
.endproc

.proc clear_dpcm_address
		lda PDpcmAddr
		cmp #$02
		beq @done
		lda #$02
		sta PDpcmAddr + 0
		sta PDpcmAddr + 1
		sta PDpcmAddr + 2
		sta PDpcmAddr + 3
		lda DspDirty + 1
		ora #$02
		sta DspDirty + 1
	@done:
		rts
.endproc

; $4012 maps to $C000 + value * $40. Digits come from HexDigits.
.proc update_dpcm_address
		lda DpcmPlayingStart
		sta DspWork + 7
		lsr
		lsr
		and #$0f
		tay
		lda HexDigits, y
		sta DspWork + 4
		lda DspWork + 7
		lsr
		lsr
		lsr
		lsr
		lsr
		lsr
		ora #$0c
		tay
		lda HexDigits, y
		sta DspWork + 5
		lda DspWork + 7
		asl
		asl
		and #$0c
		tay
		lda HexDigits, y
		sta DspWork + 6
		cmp PDpcmAddr + 2
		bne @changed
		lda DspWork + 4
		cmp PDpcmAddr + 1
		bne @changed
		lda DspWork + 5
		cmp PDpcmAddr + 0
		bne @changed
		lda #TILE_0
		cmp PDpcmAddr + 3
		beq @done
	@changed:
		lda DspWork + 4
		sta PDpcmAddr + 1
		lda DspWork + 5
		sta PDpcmAddr + 0
		lda DspWork + 6
		sta PDpcmAddr + 2
		lda #TILE_0
		sta PDpcmAddr + 3
		lda DspDirty + 1
		ora #$02
		sta DspDirty + 1
	@done:
		rts
.endproc

.proc update_drop_text
		lda DropCtr
		and #$0f
		tay
		lda HexDigits, y
		sta DspWork + 7
		lda DropCtr
		lsr
		lsr
		lsr
		lsr
		tay
		lda HexDigits, y
		ldy DspWork + 7
		cmp Drop1
		bne @changed
		cpy Drop2
		beq @done
	@changed:
		sta Drop1
		sty Drop2
		lda DspDirty + 1
		ora #$04
		sta DspDirty + 1
	@done:
		rts
.endproc

.ifdef FDS
.proc clear_fds_note_text
		lda PExpOctHead
		cmp #$02
		beq @done
		lda #$02
		sta PExpOctHead
		sta PExpOctave
		sta PExpNote
		sta PExpSharp
		lda DspDirty
		ora #$08
		sta DspDirty
	@done:
		rts
.endproc

.proc update_fds_note_text
		lda DspWork + 2
		bmi clear_fds_note_text
		clc
		adc #TILE_0
		jsr make_note_text
		lda #TILE_OCTAVE
		cmp PExpOctHead
		bne @changed
		lda DspWork + 4
		cmp PExpOctave
		bne @changed
		lda DspWork + 5
		cmp PExpNote
		bne @changed
		lda DspWork + 6
		cmp PExpSharp
		beq @done
	@changed:
		lda DspWork + 4
		sta PExpOctave
		lda DspWork + 5
		sta PExpNote
		lda DspWork + 6
		sta PExpSharp
		lda #TILE_OCTAVE
		sta PExpOctHead
		lda DspDirty
		ora #$08
		sta DspDirty
	@done:
		rts
.endproc
.endif

.proc dsp_main
	start:
	;----------------ch1----------------
	ch01:
		ldx ActTbl + DEV_2A03_SQR1
		bmi @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta CH1KEY + 0
		sta PAVolume + 0
		lda #YPOS1
		ldy #<(CH1VOL1 - DMA)
		jsr init_vol_bar
		ldy #0
		jsr clear_note_text
		jmp ch02
	;発音中の場合
	@keyon:
		jsr freq2note
		ldy #0
		jsr draw_note
	;音量バー
	@volume:
		lda Volume, x
		cmp PAVolume + 0
		beq @duty
		sta PAVolume + 0
		asl
		clc
		adc #$b8
		ldy #<(CH1VOL1 - DMA)
		jsr set_vol_bar
	;Duty
	@duty:
		lda Tone, x
		ldy #0
		jsr update_duty_text

	;----------------ch2----------------
	ch02:
		ldx ActTbl + DEV_2A03_SQR2
		bmi @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta CH2KEY + 0
		sta PAVolume + 1
		lda #$b8
		ldy #<(CH2VOL1 - DMA)
		jsr set_vol_bar
		ldy #1
		jsr clear_note_text
		jmp ch03
	;発音中の場合
	@keyon:
		jsr freq2note
		ldy #1
		jsr draw_note
	;音量バー
	@volume:
		lda Volume, x
		cmp PAVolume + 1
		beq @duty
		sta PAVolume + 1
		asl
		clc
		adc #$b8
		ldy #<(CH2VOL1 - DMA)
		jsr set_vol_bar
	;Duty
	@duty:
		lda Tone, x
		ldy #1
		jsr update_duty_text

	;----------------ch3----------------
	ch03:
		ldx ActTbl + DEV_2A03_TRI
		bmi @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta CH3KEY + 0
		lda PVolume + 0
		beq :+
		sec
		sbc #1
		store_display PVolume + 0, 0, $80
	:	ldy #2
		jsr clear_note_text
		jmp ch04
	;発音中の場合
	@keyon:
		jsr freq2note
		ldy #2
		jsr draw_note
	;音量バー
	@volume:
		lda #4
		store_display PVolume + 0, 0, $80

	;----------------ch4----------------
	ch04:
		ldx ActTbl + DEV_2A03_NOISE
		bmi @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta CH4KEY + 0
		sta PAVolume + 2
		lda #$b8
		ldy #<(CH4VOL1 - DMA)
		jsr set_vol_bar
		jmp ch05
	;発音中の場合
	@keyon:
		lda NoteN, x
		jsr pitch_key_x
		sta CH4KEY + 3
		lda #YPOS4 + 8
		sta CH4KEY + 0
	;音量バー
	@volume:
		lda Volume, x
		cmp PAVolume + 2
		beq @tone
		sta PAVolume + 2
		asl
		clc
		adc #$b8
		ldy #<(CH4VOL1 - DMA)
		jsr set_vol_bar
	;音色
	@tone:
		lda Tone, x
		and #$0f
		bne @p
		lda #'N' + TILE_FONT
		store_display PTone4, 0, $40
		jmp ch05
	@p:
		lda #'P' + TILE_FONT
		store_display PTone4, 0, $40
	
	;----------------ch5----------------
	ch05:
		ldx ActTbl + DEV_2A03_DPCM
		lda $4015
		and #%00010000					;DPCM再生bitを直接読む
		bne @keyon
		lda PVolume + 1
		beq :+
		sec
		sbc #1
		store_display PVolume + 1, 1, $01
	:	lda #$ff
		sta CH5KEY + 0
		jsr clear_dpcm_address
		jmp exp
	;発音中の場合
	@keyon:
		lda NoteN, x
		jsr pitch_key_x
		sta CH5KEY + 3
		lda #YPOS5 + 8
		sta CH5KEY + 0
	@volume:
		lda #4
		store_display PVolume + 1, 1, $01

		jsr update_dpcm_address

	exp:
.ifdef VRC6
	;---------------VRC6 ch1---------------
		ldx ActTbl + DEV_VRC6_SQR1
		bmi @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP1KEY + 0
		jmp vrc6_02
	;発音中の場合
	@keyon:
		jsr freq2note
		ldy #3
		jsr draw_note
	@volume:
		lda Volume, x
		sta ExpVolume
	;--------------VRC6 ch2--------------
	vrc6_02:
		ldx ActTbl + DEV_VRC6_SQR2
		bmi @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP2KEY + 0
		jmp vrc6_saw
	;発音中の場合
	@keyon:
		jsr freq2note
		ldy #4
		jsr draw_note
	@volume:
		lda Volume, x
		clc
		adc ExpVolume
		sta ExpVolume
		;--------------VRC6 saw--------------
	vrc6_saw:
		ldx ActTbl + DEV_VRC6_SAW
		bmi @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP3KEY + 0
		jmp @volume
	;発音中の場合
	@keyon:
		jsr freq2note_saw
		ldy #6
		jsr draw_note
		;--------------VRC6 Volume--------------
	@volume:
		lda Volume, x
		lsr
		clc
		adc ExpVolume
		lsr
		clc
		adc #$b8
		ldy #<(EXPVOL1 - DMA)
		jsr set_vol_bar
		lda #0
		sta ExpVolume
.endif

.ifdef MMC5
	;---------------MMC5 ch1---------------
		ldx ActTbl + DEV_MMC5_SQR1
		bmi @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP1KEY + 0
		jmp mmc5_02
	;発音中の場合
	@keyon:
		jsr freq2note
		ldy #3
		jsr draw_note
	@volume:
		lda Volume, x
		sta ExpVolume
	;--------------MMC5 ch2--------------
	mmc5_02:
		ldx ActTbl + DEV_MMC5_SQR2
		bmi @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP2KEY + 0
		jmp @sum_volume
	;発音中の場合
	@keyon:
		jsr freq2note
		ldy #4
		jsr draw_note
	@volume:
		lda Volume, x
		clc
		adc ExpVolume
		sta ExpVolume
		;--------------MMC5 Volume--------------
	@sum_volume:
		lda ExpVolume
		clc
		adc #$b8
		ldy #<(EXPVOL1 - DMA)
		jsr set_vol_bar
		lda #0
		sta ExpVolume
.endif

.ifdef SS5B
	;---------------SS5B ch1---------------
	ss5b_01:
		ldx ActTbl + DEV_SS5B_SQR1
		bmi @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP1KEY + 0
		jmp ss5b_02
	@keyon:
		jsr freq2note_ss5b
		ldy #3
		jsr draw_note
		lda Volume, x
		sta ExpVolume

	;---------------SS5B ch2---------------
	ss5b_02:
		ldx ActTbl + DEV_SS5B_SQR2
		bmi @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP2KEY + 0
		jmp ss5b_03
	@keyon:
		jsr freq2note_ss5b
		ldy #4
		jsr draw_note
		lda Volume, x
		clc
		adc ExpVolume
		sta ExpVolume

	;---------------SS5B ch3---------------
	ss5b_03:
		ldx ActTbl + DEV_SS5B_SQR3
		bmi @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP3KEY + 0
		jmp @sum_volume
	@keyon:
		jsr freq2note_ss5b
		ldy #5
		jsr draw_note
		lda Volume, x
		clc
		adc ExpVolume
		sta ExpVolume

	;---------------SS5B Volume---------------
	@sum_volume:
		lda ExpVolume
		lsr
		clc
		adc #$b8
		ldy #<(EXPVOL1 - DMA)
		jsr set_vol_bar
		lda #0
		sta ExpVolume
.endif

.ifdef VRC7
	;---------------VRC7 ch1-6---------------
		lda #0
		sta ExpVolume
		sta DspWork + 8
	@vrc7_loop:
		ldx DspWork + 8
		lda vrc7_dsp_channel, x
		sta DspWork + 9
		txa
		clc
		adc #DEV_VRC7_CH1
		tax
		lda ActTbl, x
		tax
		bmi @vrc7_keyoff
		lda Frags, x
		and #FRAG_IS_KEYON
		beq @vrc7_keyoff
		lda Volume, x
		beq @vrc7_keyoff
		jsr freq2note_vrc7
		ldy DspWork + 9
		jsr draw_note
		lda Volume, x
		clc
		adc ExpVolume
		sta ExpVolume
		jmp @vrc7_next
	@vrc7_keyoff:
		ldx DspWork + 9
		ldy note_oam_offset, x
		lda #$ff
		sta CH1KEY + 0, y
	@vrc7_next:
		inc DspWork + 8
		lda DspWork + 8
		cmp #6
		bcc @vrc7_loop

		lda ExpVolume
		lsr
		clc
		adc #$b8
		ldy #<(EXPVOL1 - DMA)
		jsr set_vol_bar
		lda #0
		sta ExpVolume
.endif

.ifdef N163
	;---------------N163 ch1---------------
		lda DspN163Phase
		clc
		adc #1
		and #3
		sta DspN163Phase
	n163_ch:
		lda #0
		sta ExpVolume
		pha					;チャンネル番号はスタックに置く（DspWork + 8/9はfreq2note_n163が使う）
	@loop:
		pla
		pha
		tay
		ldx ActTbl + DEV_N163_CH1, y
		bmi @keyoff
		lda Volume, x
		beq @keyoff
		jsr freq2note_n163
		pla
		pha
		tay
		lda n163_dsp_channel, y
		tay
		jsr draw_note
		lda Volume, x
		clc
		adc ExpVolume
		sta ExpVolume
		jmp @next
	@keyoff:
		lda n163_dsp_channel, y
		tax
		ldy note_oam_offset, x
		lda #$ff
		sta CH1KEY + 0, y
	@next:
		pla
		clc
		adc #1
		pha
		cmp #8
		bcc @loop
		pla

	;---------------N163 Volume---------------
	n163_sum_volume:
		lda ExpVolume
		ldy N163ChCount
		cpy #4
		bcc @write_volume
		lsr
		cpy #7
		bcc @write_volume
		lsr
	@write_volume:
		clc
		adc #$b8
		ldy #<(EXPVOL1 - DMA)
		jsr set_vol_bar
		lda #0
		sta ExpVolume
.endif

.ifdef FDS
	;---------------FDS---------------
		ldx ActTbl + DEV_FDS
		bmi @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP1KEY + 0
		jsr clear_fds_note_text
		lda #0
		jmp @sum_volume
	;発音中の場合
	@keyon:
		jsr freq2note_fds
		jsr update_fds_note_text
	@draw_note:
		ldy #3
		jsr draw_note
	@volume:
		lda Volume, x
		;--------------FDS Volume--------------
	@sum_volume:
		clc
		adc #$b8
		ldy #<(EXPVOL1 - DMA)
		jsr set_vol_bar
.endif

	cpu:
		;ドロップカウンタ表示
		jsr update_drop_text
		;残りCPU時間
		;上位バイト
		lda CpuFrameH
		ldx #CpuH1 - CpuL1
		jsr hex_text
		;下位バイト
		lda CpuFrameL
		ldx #0
		jsr hex_text
		;下位バイトバー位置
		lda CpuFrameH
		cmp #CPU_BAR_LEN - 1
		bcc @cpu_bar_position
		lda #CPU_BAR_LEN - 1
		store_display CpuBar, 1, $08
		lda #(CPU_BAR_ADDR & $1f) * 8 + (CPU_BAR_LEN - 1) * 8
		jmp @cpu_marker_position
	@cpu_bar_position:
		store_display CpuBar, 1, $08	;ここで保存しないとズレる
		asl
		asl
		asl
		sta DspWork
		lda CpuFrameL
		lsr
		lsr
		lsr
		lsr
		lsr
		clc
		adc DspWork
		clc
		adc #(CPU_BAR_ADDR & $1f) * 8
	@cpu_marker_position:
		sta CPUREM + 3
		lda #YPOS_CPU
		sta CPUREM + 0
		;曲開始後の最小値（開始直後のフレームは除く）
		lda MinSkip
		beq @minimum
		dec MinSkip
		rts
	@minimum:
		lda CpuFrameL
		cmp MinL
		lda CpuFrameH
		sbc MinH
		bcs end
		lda CpuFrameL
		ldx CpuFrameH
	end_min:
		sta MinL
		stx MinH
		ldx #MinL1 - CpuL1
		jsr hex_text
		lda MinH
		ldx #MinH1 - CpuL1
		jsr hex_text
		lda DspDirty + 1
		ora #$10
		sta DspDirty + 1
	end:
		rts
.endproc


; Aを16進2桁にしてCpuL1 + x（下位桁）とCpuL2 + x（上位桁）に書く
.proc hex_text
		pha
		and #$0f
		tay
		lda HexDigits, y
		sta CpuL1, x
		pla
		lsr
		lsr
		lsr
		lsr
		tay
		lda HexDigits, y
		sta CpuL2, x
		rts
.endproc

; 音量バー隠しスプライト4個を初期化する。A=Y座標 Y=1個目のDMA内オフセット
.proc init_vol_bar
		sta DMA + 0, y
		sta DMA + 4, y
		sta DMA + 8, y
		sta DMA + 12, y
		lda #$02
		sta DMA + 1, y
		sta DMA + 5, y
		sta DMA + 9, y
		sta DMA + 13, y
		lda #$b8
.endproc
		; そのままset_vol_barへ
; 音量バー隠しスプライト4個のX座標をAから8ずつずらして書く。Y=1個目のDMA内オフセット
.proc set_vol_bar
		sta DMA + 3, y
		clc
		adc #8
		sta DMA + 7, y
		clc
		adc #8
		sta DMA + 11, y
		clc
		adc #8
		sta DMA + 15, y
		rts
.endproc


; Convert a 4-bit period index to an X position on the descending pitch scale.
.proc pitch_key_x
		and #$0f
		eor #$0f
		asl
		asl
		asl
		clc
		adc #$58
		rts
.endproc


; Xのトラックを、Yの音程表示チャンネルへ描画する
.proc draw_note
		txa
		pha
		sty DspChannel

		ldx DspChannel
		lda DspWork + 2
		sec
		sbc note_octave_shift, x
		bmi @clamp_low
		sta DspWork
		lda DspWork + 3
		sta DspWork + 1
		jmp @set_key_y
	@clamp_low:
		lda #0
		sta DspWork
		sta DspWork + 1
		jmp @set_key_y

	@set_key_y:
		lda note_y, x
		ldy note_oam_offset, x
		sta CH1KEY + 0, y

		lda DspWork
		beq @lowest
		cmp #8
		bcc @position
		lda #147
		ldy #$0b
		jmp @write_position
	@position:
		tay
		lda note_octave_x, y
	@lowest:
		ldy DspWork + 1
	@write_position:
		clc
		adc #$30
		clc
		adc posmap, y
		ldx DspChannel
		ldy note_oam_offset, x
		sta CH1KEY + 3, y

		cpx #3
		bcs @note_shape
		lda DspWork
		clc
		adc #TILE_0
		jsr update_note_text

	@note_shape:
		lda DspWork + 3
		tay
		lda halftone, y
		bne @half
		lda DspWork + 3
		cmp #4
		beq @square
		cmp #11
		beq @square
		lda #TILE_MARK
		jmp @write_key
	@square:
		lda #TILE_MARK_SQ
	@write_key:
		ldy note_oam_offset, x
		sta CH1KEY + 1, y
		lda note_palette, x
		sta CH1KEY + 2, y
		jmp @end
	@half:
		ldy note_oam_offset, x
		lda #TILE_MARK_HALF
		sta CH1KEY + 1, y
		lda note_palette, x
		ora #%00000010
		sta CH1KEY + 2, y
	@end:
		pla
		tax
		rts
.endproc

note_oam_offset:
	.byte	CH1, CH2, CH3, EXP1, EXP1 + 4, EXP1 + 8, EXP1 + 8, EXP1 + 12
	.byte	EXP1 + 16, EXP1 + 20, EXP1 + 24, EXP1 + 28
note_y:
	.byte	YPOS1 + 8, YPOS2 + 8, YPOS3 + 8
	.byte	YPOS_EXP + 8, YPOS_EXP + 8, YPOS_EXP + 8, YPOS_EXP + 8
	.byte	YPOS_EXP + 8, YPOS_EXP + 8, YPOS_EXP + 8, YPOS_EXP + 8, YPOS_EXP + 8
note_octave_x:
	.byte	0, 21, 42, 63, 84, 105, 126, 147
note_octave_shift:
	.byte	0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0
note_palette:
	.byte	0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0
.ifdef N163
n163_dsp_channel:
	.byte	3, 4, 5, 7, 8, 9, 10, 11
.endif
.ifdef VRC7
vrc7_dsp_channel:
	.byte	3, 4, 5, 7, 8, 9
.endif


.proc dsp_write
.ifdef FDS
		; Reset the PPU address latch before writing through $2006/$2007.
		bit $2002
.endif
		;時間表示
		lda #>TIME_ADDR
		sta $2006
		lda #<TIME_ADDR
		sta $2006
		lda __mm
		sta $2007
		lda __m
		sta $2007
		lda #TILE_COLON
		sta $2007
		lda __ss
		sta $2007
		lda __s
		sta $2007
		lda #TILE_COLON
		sta $2007
		lda __cc
		sta $2007
		lda __c
		sta $2007
		;----------------ch1----------------
		lda DspDirty + 0
		and #$01
		beq @skip_note1
		lda #$20
		sta $2006
		lda #$d1
		sta $2006
		lda PNote + 0
		sta $2007
		lda PSharp + 0
		sta $2007
		lda POctave + 0
		sta $2007
		lda #$02
		sta $2007
	@skip_note1:
		lda DspDirty + 0
		and #$10
		beq @skip_duty1
		lda #$20
		sta $2006
		lda #$ce
		sta $2006
		lda PToneL + 0
		sta $2007
		lda PToneR + 0
		sta $2007
	@skip_duty1:
		;----------------ch2----------------
		lda DspDirty + 0
		and #$02
		beq @skip_note2
		lda #$21
		sta $2006
		lda #$31
		sta $2006
		lda PNote + 1
		sta $2007
		lda PSharp + 1
		sta $2007
		lda POctave + 1
		sta $2007
		lda #$02
		sta $2007
	@skip_note2:
		lda DspDirty + 0
		and #$20
		beq @skip_duty2
		lda #$21
		sta $2006
		lda #$2e
		sta $2006
		lda PToneL + 1
		sta $2007
		lda PToneR + 1
		sta $2007
	@skip_duty2:
		;----------------ch3----------------
		lda DspDirty + 0
		and #$04
		beq @skip_note3
		lda #$21
		sta $2006
		lda #$91
		sta $2006
		lda PNote + 2
		sta $2007
		lda PSharp + 2
		sta $2007
		lda POctave + 2
		sta $2007
		lda #$02
		sta $2007
	@skip_note3:
.ifdef FDS
		;----------------FDS----------------
		lda DspDirty + 0
		and #$08
		beq @skip_fds_note
		lda #$21
		sta $2006
		lda #$f1
		sta $2006
		lda PExpNote
		sta $2007
		lda PExpSharp
		sta $2007
		lda PExpOctave
		sta $2007
		lda #$02
		sta $2007
	@skip_fds_note:
.endif
		lda DspDirty + 0
		and #$80
		beq @skip_volume0
		lda #$21
		ldy #$97
		ldx PVolume + 0
		jsr write_volume_bar
	@skip_volume0:
		;----------------ch4----------------
		lda DspDirty + 0
		and #$40
		beq @skip_noise_tone
		lda #$22
		sta $2006
		lda #$4b
		sta $2006
		lda PTone4
		sta $2007
	@skip_noise_tone:
		;----------------ch5----------------
		lda DspDirty + 1
		and #$02
		beq @skip_dpcm_address
		lda #$22
		sta $2006
		lda #$ab
		sta $2006
		ldx #0
	@address:
		lda PDpcmAddr, x
		sta $2007
		inx
		cpx #4
		bcc @address
	@skip_dpcm_address:
		lda DspDirty + 1
		and #$01
		beq @skip_volume1
		lda #$22
		ldy #$b7
		ldx PVolume + 1
		jsr write_volume_bar
	@skip_volume1:
		;ドロップカウンタ表示
		lda DspDirty + 1
		and #$04
		beq @skip_drop
		lda #>(DROP_ADDR + 5)
		sta $2006
		lda #<(DROP_ADDR + 5)
		sta $2006
		lda Drop1
		sta $2007
		lda Drop2
		sta $2007
	@skip_drop:
		;曲番号/曲数
		lda DspDirty + 1
		and #$20
		beq @skip_song
		lda #>SONG_ADDR
		sta $2006
		lda #<SONG_ADDR
		sta $2006
		ldx #0
	@song:
		lda SongText, x
		sta $2007
		inx
		cpx #7
		bcc @song
	@skip_song:
		;残りCPU時間の最小値
		lda DspDirty + 1
		and #$10
		beq @skip_min
		lda #>(MIN_ADDR + 8)
		sta $2006
		lda #<(MIN_ADDR + 8)
		sta $2006
		lda MinH2
		sta $2007
		lda MinH1
		sta $2007
		lda MinL2
		sta $2007
		lda MinL1
		sta $2007
	@skip_min:
		;残りCPU時間
		lda #>(CPU_ADDR + 8)
		sta $2006
		lda #<(CPU_ADDR + 8)
		sta $2006
		lda CpuH2
		sta $2007
		lda CpuH1
		sta $2007
		lda CpuL2
		sta $2007
		lda CpuL1
		sta $2007
		;残りCPUバー
		lda DspDirty + 1
		and #$08
		beq @skip_cpu_bar
		lda #>CPU_BAR_ADDR
		sta $2006
		lda #<CPU_BAR_ADDR
		sta $2006
		ldx #0
	@cpu_bar:
		cpx CpuBar
		bcc @cpu_bar_fill
		beq @cpu_bar_fill
		lda #$02
		bne @cpu_bar_write
	@cpu_bar_fill:
		lda #$29
	@cpu_bar_write:
		sta $2007
		inx
		cpx #CPU_BAR_LEN
		bcc @cpu_bar
	@skip_cpu_bar:
	end:
		lda #0
		sta DspDirty
		sta DspDirty + 1
		; Align OAM before the NMI handler transfers sprites.
		sta $2003
		rts
.endproc


; A/Y: PPU address, X: number of filled tiles.
.proc write_volume_bar
		sta $2006
		sty $2006
		ldy #4
	@tile:
		lda #$02
		cpx #0
		beq @write
		lda #$29
		dex
	@write:
		sta $2007
		dey
		bne @tile
		rts
.endproc


; Static background packets: address high/low, count, then literal tiles.
; A count with bit 7 set repeats one tile; a zero address high ends the stream.
.proc init_ppu_blocks
		stx DspWork
		sta DspWork + 1
		ldy #0
	@block:
		jsr init_ppu_next
		beq @done
		sta $2006
		jsr init_ppu_next
		sta $2006
		jsr init_ppu_next
		tax
		bmi @repeat
	@literal:
		jsr init_ppu_next
		sta $2007
		dex
		bne @literal
		jmp @block
	@repeat:
		txa
		and #$7f
		tax
		jsr init_ppu_next
	@fill:
		sta $2007
		dex
		bne @fill
		jmp @block
	@done:
		ldy #0
		rts
.endproc

.proc init_ppu_next
		lda (DspWork), y
		iny
		bne :+
		inc DspWork + 1
	:	cmp #0
		rts
.endproc

init_background:
	.byte	$20, $00, $ff, $00
	.byte	$20, $7f, $a1, $00
	.byte	$20, $a0, $a0, TILE_BAND_TOP
	.byte	$20, $c0, $ff, $02
	.byte	$21, $1f, $ff, $02
	.byte	$21, $9e, $ff, $02
	.byte	$22, $1d, $ff, $02
	.byte	$22, $9c, $ff, $02
	.byte	$23, $1b, $a5, $02
	.byte	$23, $40, $a0, TILE_BAND_BOTTOM
	.byte	$23, $60, $e0, $00
	.byte	>TIME_ADDR, <TIME_ADDR, $08
	text	"00:00:00"
	.byte	$20, $c6, $08, $0b, $0c, $0d, $02, $16, $17, $18, $19
	.byte	$20, $ce, $88, $02
	.byte	$20, $d6, $01, $28
	.byte	$20, $d7, $84, $29
	.byte	$20, $d6, $01, $28
	.byte	$20, $e6, $15, $70, $71, $72, $73, $74, $75, $76, $77, $78, $79, $7a, $7b, $7c, $7d, $7e, $7f, $80, $81, $82, $83, $84
	.byte	$21, $26, $08, $0b, $0e, $0f, $02, $16, $17, $18, $19
	.byte	$21, $2e, $88, $02
	.byte	$21, $36, $01, $28
	.byte	$21, $37, $84, $29
	.byte	$21, $36, $01, $28
	.byte	$21, $46, $15, $70, $71, $72, $73, $74, $75, $76, $77, $78, $79, $7a, $7b, $7c, $7d, $7e, $7f, $80, $81, $82, $83, $84
	.byte	$21, $86, $0a, $0b, $10, $11, $02, $1a, $1b, $1c, $1d, $1e, $1f
	.byte	$21, $96, $01, $28
	.byte	$21, $a6, $15, $70, $71, $72, $73, $74, $75, $76, $77, $78, $79, $7a, $7b, $7c, $7d, $7e, $7f, $80, $81, $82, $83, $84
	.byte	$21, $e6, $04, $0b, TILE_EXP, TILE_EXP + 1, TILE_EXP + 2
	.byte	$22, $06, $15, $70, $71, $72, $73, $74, $75, $76, $77, $78, $79, $7a, $7b, $7c, $7d, $7e, $7f, $80, $81, $82, $83, $84
	.byte	$22, $46, $03, $0b, $12, $13
	.byte	$22, $56, $01, $28
	.byte	$22, $57, $84, $29
	.byte	$22, $66, $05, $20, $21, $22, $23, $02
	.byte	$22, $6b, $90, TILE_RULER
	.byte	$22, $a6, $03, $0b, $14, $15
	.byte	$22, $b6, $01, $28
	.byte	$22, $c6, $05, $24, $25, $26, $27, $02
	.byte	$22, $cb, $90, TILE_RULER
	.byte	>CPU_ADDR, <CPU_ADDR, $07
	text	"CPU CUR"
	.byte	>MIN_ADDR, <MIN_ADDR, $07
	text	"REM MIN"
	.byte	>DROP_ADDR, <DROP_ADDR, $04
	text	"DROP"
	.byte	>HELP_ADDR, <HELP_ADDR, $14
	text	"<>SONG A:PLAY B:STOP"
.ifdef VRC6
	.byte	$21, $ea, $03, $8d, $8e, $8f
	.byte	$21, $f6, $01, $28
	.byte	$21, $f7, $84, $29
.endif
.ifdef VRC7
	.byte	$21, $ea, $03, $9e, $9f, $a0
	.byte	$21, $f6, $01, $28
	.byte	$21, $f7, $84, $29
.endif
.ifdef MMC5
	.byte	$21, $ea, $04, $90, $91, $92, $93
	.byte	$21, $f6, $01, $28
	.byte	$21, $f7, $84, $29
.endif
.ifdef SS5B
	.byte	$21, $ea, $04, $94, $95, $96, $97
	.byte	$21, $f6, $01, $28
	.byte	$21, $f7, $84, $29
.endif
.ifdef N163
	.byte	$21, $ea, $03, $9b, $9c, $9d
	.byte	$21, $f6, $01, $28
	.byte	$21, $f7, $84, $29
.endif
.ifdef FDS
	.byte	$21, $ea, $03, $98, $99, $9a
	.byte	$21, $f6, $01, $28
	.byte	$21, $f7, $84, $29
.endif
	.byte	0

init_attributes:
	.byte	$23, $c0, $88, $00
	.byte	$23, $c8, $88, $50		;4-5行目はパレット0（ヘッダ）、6-7行目はパレット1
	.byte	$23, $d0, $92, $55
	.byte	$23, $e2, $01, $95
	.byte	$23, $e3, $84, $a5
	.byte	$23, $e7, $83, $55
	.byte	$23, $ea, $01, $99
	.byte	$23, $eb, $84, $aa
	.byte	$23, $ef, $81, $55
	.byte	$23, $f0, $88, $05		;24-25行目はパレット1、26-27行目はパレット0（フッタ）
	.byte	$23, $f8, $88, $00
	.byte	0

.proc dsp_init
		lda #$ff
		ldx #LAST_TRACK
	:	sta DspNoteDevice, x
		dex
		bpl :-
.ifdef N163
		lda #0
		sta DspN163Phase
.endif
		lda #$02
		sta PDpcmAddr + 0
		sta PDpcmAddr + 1
		sta PDpcmAddr + 2
		sta PDpcmAddr + 3
		;描画停止
		lda #$00
		sta $2000
		lda #$06
		sta $2001
		;転送先OAMアドレスに0を設定
		lda #$00
		sta $2003
		;スプライトDMAの初期化
		ldx #$00
	init:
		sta DMA, x
		dex
		bne init
		;スプライト非表示
		lda #$ff
		sta PAVolume + 0
		sta PAVolume + 1
		sta PAVolume + 2
		ldx #0
	inv:
		sta DMA, x
		inx
		inx
		inx
		inx
		bne inv
		;BG描画
		ldx #<init_background
		lda #>init_background
		jsr init_ppu_blocks
		;曲名（コンパイラが英大文字と記号に変換済み）
		lda #>TITLE_ADDR
		sta $2006
		lda #<TITLE_ADDR
		sta $2006
		ldx #0
	title:
		lda DspTitle, x
		clc
		adc #TILE_FONT
		sta $2007
		inx
		cpx #TITLE_WIDTH
		bcc title
		lda #$3f
		sta $2006
		lda #$00
		sta $2006
		ldx #$00
	pal:
		lda palette, x
		sta $2007
		inx
		cpx #$20
		bcc pal
		;属性設定
		ldx #<init_attributes
		lda #>init_attributes
		jsr init_ppu_blocks
	sprite:
		;非表示にするもの
		lda #$ff
		sta CH1KEY + 0
		sta CH2KEY + 0
		sta CH3KEY + 0
		sta CH4KEY + 0
		sta CH5KEY + 0

		;ch1
		lda #YPOS1
		ldy #<(CH1VOL1 - DMA)
		jsr init_vol_bar
		
		;ch2
		lda #YPOS2
		ldy #<(CH2VOL1 - DMA)
		jsr init_vol_bar
		
		;ch3
		;ch4
		lda #TILE_MARK_RULER
		sta CH4KEY + 1
		lda #YPOS4
		ldy #<(CH4VOL1 - DMA)
		jsr init_vol_bar
		
		;ch5
		lda #TILE_MARK_RULER
		sta CH5KEY + 1
		
		;cpu
		lda #$02
		sta CPUREM + 1
		lda #$00
		sta CPUREM + 2

.ifdef VRC6
		lda #$ff
		sta EXP1KEY + 0
		sta EXP2KEY + 0
		sta EXP3KEY + 0
		lda #YPOS_EXP
		ldy #<(EXPVOL1 - DMA)
		jsr init_vol_bar
		lda #%00000001
		sta EXP3KEY + 2
.endif

.ifdef VRC7
		lda #$ff
		sta EXP1KEY + 0
		sta EXP2KEY + 0
		sta EXP3KEY + 0
		sta EXP4KEY + 0
		sta EXP5KEY + 0
		sta EXP6KEY + 0
		lda #YPOS_EXP
		ldy #<(EXPVOL1 - DMA)
		jsr init_vol_bar
.endif

.ifdef MMC5
		lda #$ff
		sta EXP1KEY + 0
		sta EXP2KEY + 0
		lda #YPOS_EXP
		ldy #<(EXPVOL1 - DMA)
		jsr init_vol_bar
.endif

.ifdef SS5B
		lda #$ff
		sta EXP1KEY + 0
		sta EXP2KEY + 0
		sta EXP3KEY + 0
		lda #YPOS_EXP
		ldy #<(EXPVOL1 - DMA)
		jsr init_vol_bar
.endif

.ifdef FDS
		lda #$ff
		sta EXP1KEY + 0
		lda #YPOS_EXP
		ldy #<(EXPVOL1 - DMA)
		jsr init_vol_bar
.endif

.ifdef N163
		lda #$ff
		sta EXP1KEY + 0
		sta EXP2KEY + 0
		sta EXP3KEY + 0
		sta EXP4KEY + 0
		sta EXP5KEY + 0
		sta EXP6KEY + 0
		sta EXP7KEY + 0
		sta EXP8KEY + 0
		lda #YPOS_EXP
		ldy #<(EXPVOL1 - DMA)
		jsr init_vol_bar
.endif
		
		;BG書き換えの変数初期化
		lda #00
		sta PVolume + 0
		sta PVolume + 1
		
		lda #$02			;POctHead～PTone4は連続している
		ldx #PTone4 - POctHead
	:	sta POctHead, x
		dex
		bpl :-
		
		lda #$00
		sta DropCtr
		lda #$ff
		sta DspDirty
		sta DspDirty + 1
		
		;スプライト転送
		lda #$07
		sta $4014
		;スクロール値の設定
		lda #$00
		sta $2005
		sta $2005
		;描画開始（NMIは再生初期化完了後に有効化）
		sta $2000
		lda #$1e
		sta $2001
	rts
.endproc


.proc drop_inc
		inc DropCtr
		jsr update_drop_text
		lda #0
		sta CpuFrameL
		sta CpuFrameH
		store_display CpuBar, 1, $08
		lda #TILE_0
		sta CpuL1
		sta CpuL2
		sta CpuH1
		sta CpuH2
		lda #88
		sta CPUREM + 3
		;処理落ちしたフレームは空き時間0として最小値に含める
		lda MinSkip
		bne @done
		lda #0
		tax
		jmp dsp_main::end_min
	@done:
		rts
.endproc


; A: song number (0-based). Show "song/count" and restart the play time, the
; drop counter and the minimum remaining CPU time. The caller sets DspPlaying
; after the driver has accepted the song.
.proc dsp_song_start
		ldx #0
		stx DspPlaying			;リセット中はNMIで時間を進めない
		clc
		adc #1
		jsr put_dec3
		lda #TILE_SLASH
		sta SongText + 3
		lda DspSongCount
		ldx #4
		jsr put_dec3
		lda #TILE_0
		ldx #__mm - __c
	:	sta __c, x
		dex
		bpl :-
		lda #0
		sta DropCtr
		jsr update_drop_text
		lda #$ff
		sta MinL
		sta MinH
		lda #TILE_MINUS
		sta MinL1
		sta MinL2
		sta MinH1
		sta MinH2
		;開始したフレームと次のフレームは曲の初期化の時間を含むため除く
		lda #2
		sta MinSkip
		lda DspDirty + 1
		ora #$30
		sta DspDirty + 1
		rts
.endproc


; A: 0-255. Write three decimal digit tiles to SongText + X.
.proc put_dec3
		ldy #TILE_0 - 1
	@hundreds:
		iny
		sec
		sbc #100
		bcs @hundreds
		adc #100
		pha
		tya
		sta SongText, x
		pla
		ldy #TILE_0 - 1
	@tens:
		iny
		sec
		sbc #10
		bcs @tens
		adc #10 + TILE_0
		sta SongText + 2, x
		tya
		sta SongText + 1, x
		rts
.endproc


; A cache hit returns the two display values without entering the converter.
.proc note_cache_load
		lda DspNoteOctave, x
		sta DspWork + 2
		lda DspNoteNote, x
		sta DspWork + 3
		rts
.endproc

; Inputs have already been saved by the converter entry. Publish only its result.
.proc note_cache_result
		lda DspWork + 2
		sta DspNoteOctave, x
		lda DspWork + 3
		sta DspNoteNote, x
		rts
.endproc

; Read each period byte once for both comparison and conversion. Low-byte
; changes are common with pitch envelopes. Keep scratch/result RAM shared.
; On a miss, Y is zero and A/Z contain the original high period byte.
.macro begin_note_cache allow_zero
.local @calculate, @nonzero
		lda Freq_H, x
		sta DspWork + 1
		lda Freq_L, x
		sta DspWork
		cmp DspNoteFreqL, x
		bne @calculate
		lda DspWork + 1
		cmp DspNoteFreqH, x
		bne @calculate
		lda Device, x
		cmp DspNoteDevice, x
		bne @calculate
		jmp note_cache_load
	@calculate:
.if !allow_zero
		lda DspWork
		ora DspWork + 1
		bne @nonzero
		rts
	@nonzero:
.endif
		ldy #0
		lda Device, x
		sta DspNoteDevice, x
		lda DspWork
		sta DspNoteFreqL, x
		lda DspWork + 1
		sta DspNoteFreqH, x
.endmacro

.proc freq2note
		begin_note_cache 0
		bne @L
		lda DspWork
		cmp #$0d
		bcc @o9
		cmp #$1b
		bcc @o8
		bcs @L
	@o9:
		lda #9
		sta DspWork + 2
		lda DspWork
		asl
		clc
		adc #1
		sec
		sbc #$0d
		tay
		lda Freq_Note_H, y
		sta DspWork + 3
		jmp note_cache_result
	@o8:
		lda #8
		sta DspWork + 2
		lda DspWork
		sec
		sbc #$0d
		tay
		lda Freq_Note_H, y
		sta DspWork + 3
		jmp note_cache_result
	@L:
		lda DspWork + 1
		bne @E
		lda DspWork
		cmp #$36				;レジスタ値が$35(53)+1より小さくなるまでオクターブを上げる
		bcc next
	@E:
		lsr DspWork + 1
		ror DspWork
		iny
		jmp @L
	next:
		sty DspWork + 2			;7-上げた数がオクターブ
		lda #7
		sec
		sbc DspWork + 2
		sta DspWork + 2
		lda DspWork
		sec
		sbc #$1a				;レジスタ値1a(26)がo7bなのでそれを0とする
		tay
		lda Freq_Note, y
		sta DspWork + 3
		jmp note_cache_result
.endproc

.ifdef VRC6
.proc freq2note_saw
		begin_note_cache 0
		bne @L
		lda DspWork
		cmp #$10
		bcc @o9
		cmp #$20
		bcc @o8
		bcs @L
	@o9:
		lda #9
		sta DspWork + 2
		lda DspWork
		asl
		sec
		sbc #$10
		tay
		lda Freq_Note_Saw_H, y
		sta DspWork + 3
		jmp note_cache_result
	@o8:
		lda #8
		sta DspWork + 2
		lda DspWork
		sec
		sbc #$10
		tay
		lda Freq_Note_Saw_H, y
		sta DspWork + 3
		jmp note_cache_result
	@L:
		lda DspWork + 1
		bne @E
		lda DspWork
		cmp #$40				;レジスタ値が$40+2より小さくなるまでオクターブを上げる
		bcc next
	@E:
		lsr DspWork + 1
		ror DspWork
		iny
		jmp @L
	next:
		sty DspWork + 2			;7-上げた数がオクターブ
		lda #7
		sec
		sbc DspWork + 2
		sta DspWork + 2
		lda DspWork
		sec
		sbc #$1f				;レジスタ値$1fがo7bなのでそれを0とする
		tay
		lda Freq_Note_Saw, y
		sta DspWork + 3
		jmp note_cache_result
.endproc
.endif

.ifdef VRC7
.proc freq2note_vrc7
		begin_note_cache 1
		and #$0e
		lsr
		sta DspWork + 2
		ldy DspWork
		lda DspWork + 1
		lsr			; F-number bit 8 selects the second table page.
		bcc @low
		lda Freq_VRC7_Note + $100, y
		bmi @next_octave
		bpl @note
	@low:
		lda Freq_VRC7_Note, y
	@note:
		sta DspWork + 3
		jmp note_cache_result
	@next_octave:
		lda DspWork + 2
		cmp #7
		bcs @top_octave
		inc DspWork + 2
	@top_octave:
		lda #0
		beq @note
.endproc
.endif

.ifdef SS5B
.proc freq2note_ss5b
		begin_note_cache 0
		bne @L
		lda DspWork
		cmp #$1c
		bcs @L
		ldy #7
	@high:
		asl DspWork
		iny
		lda DspWork
		cmp #$1c
		bcc @high
		sty DspWork + 2
		sec
		sbc #$1c
		tay
		lda Freq_Note, y
		sta DspWork + 3
		jmp note_cache_result
	@L:
		lda DspWork + 1
		bne @E
		lda DspWork
		cmp #$37				;レジスタ値が$35(53)+2より小さくなるまでオクターブを上げる
		bcc next
	@E:
		lsr DspWork + 1
		ror DspWork
		iny
		jmp @L
	next:
		sty DspWork + 2			;7-上げた数がオクターブ
		lda #7
		sec
		sbc DspWork + 2
		sta DspWork + 2
		lda DspWork
		sec
		sbc #$1a				;レジスタ値$1aがo6bなのでそれを0とする
		tay
		lda Freq_Note, y
		sta DspWork + 3
		jmp note_cache_result
.endproc
.endif

.ifdef FDS
.proc freq2note_fds
		begin_note_cache 0
		bne @L
		lda DspWork
		cmp #$26					;オクターブ0未満は非表示
		bcs @L
		lda #$ff
		sta DspWork + 2
		lda #0
		sta DspWork + 3
		jmp note_cache_result
	@L:
		lda DspWork + 1
		bne @E
		lda DspWork
		cmp #$4a				;レジスタ値が$48+2より小さくなるまでオクターブを下げる
		bcc next
	@E:
		lsr DspWork + 1
		ror DspWork
		iny
		jmp @L
	next:
		sty DspWork + 2			;下げた数がオクターブ
		lda DspWork
		sec
		sbc #$26				;レジスタ値$26がo0cなのでそれを0とする
		tay
		lda Freq_Note_Fds, y
		sta DspWork + 3
		jmp note_cache_result
.endproc
.endif

.ifdef N163
.proc freq2note_n163
		lda Freq_L, x
		ora Freq_H, x
		ora Freq_X, x
		bne @start
		rts

	@start:
		lda Device, x
		cmp DspNoteDevice, x
		bne @calculate
		lda Frags, x
		and #FRAG_FREQ_TABLE_CHANGED
		bne @calculate
		lda Freq_X, x
		cmp DspNoteFreqX, x
		bne @changed
		lda Freq_H, x
		cmp DspNoteFreqH, x
		bne @changed
		lda Freq_L, x
		cmp DspNoteFreqL, x
		bne @changed
	@use_cache:
		jmp note_cache_load

	@changed:
		lda N163ChCount
		cmp #4
		bcc @calculate
		cmp #7
		bcs @spread_four_frames
		lda DspN163Phase
		and #1
		sta DspWork + 9
		lda Device, x
		sec
		sbc #DEV_N163_CH1
		and #1
		cmp DspWork + 9
		bne @use_cache
		beq @calculate

	@spread_four_frames:
		lda Device, x
		sec
		sbc #DEV_N163_CH1
		and #3
		cmp DspN163Phase
		bne @use_cache

	@calculate:
		lda Frags, x
		and #FRAG_FREQ_TABLE_CHANGED_CLR
		sta Frags, x
		lda Device, x
		sta DspNoteDevice, x
		lda Freq_L, x
		sta DspWork
		sta DspNoteFreqL, x
		lda Freq_H, x
		sta DspWork + 1
		sta DspNoteFreqH, x
		lda Freq_X, x
		sta DspWork + 2
		sta DspNoteFreqX, x

		lda TrackBank, x		;補正済み周波数表を含むトラックバンクを選択
		sta $e800
		lda N163FreqTbl_L, x
		sta DspWork + 5
		lda N163FreqTbl_H, x
		sta DspWork + 6
		jsr @load_next_c
		lda #8
		sta DspWork + 4

	@normalize_low:
		ldy #0
		jsr cmp_n163_freq_entry
		bcs @normalize_high
		asl DspWork
		rol DspWork + 1
		rol DspWork + 2
		dec DspWork + 4
		jmp @normalize_low

	@normalize_high:
		jsr cmp_n163_freq_limit
		bcc @find_note
		lsr DspWork + 2
		ror DspWork + 1
		ror DspWork
		inc DspWork + 4
		jmp @normalize_high

	@find_note:
		; Each record has 36 bytes of audio periods followed by 36 bytes of
		; midpoint boundaries. The compiler uses the same corrected periods.
		clc
		lda DspWork + 5
		adc #36
		sta DspWork + 5
		bcc :+
		inc DspWork + 6
	:	lda #0
		sta DspWork + 3		; low
		lda #12
		sta DspWork + 7		; high
	@binary_loop:
		lda DspWork + 3
		cmp DspWork + 7
		bcs @binary_done
		clc
		adc DspWork + 7
		lsr
		sta DspWork + 9		; mid
		asl
		clc
		adc DspWork + 9
		tay
		jsr cmp_n163_freq_entry
		bcc @binary_lower
		lda DspWork + 9
		clc
		adc #1
		sta DspWork + 3
		jmp @binary_loop
	@binary_lower:
		lda DspWork + 9
		sta DspWork + 7
		jmp @binary_loop
	@binary_done:
		lda DspWork + 3
		cmp #12
		bcc @done
		lda #0
		sta DspWork + 3
		inc DspWork + 4
	@done:
		lda DspWork + 4
		sta DspWork + 2
		jmp note_cache_result

	@load_next_c:
		ldy #0			;表先頭のCを2倍して次オクターブのCを作る
		lda (DspWork + 5), y
		asl
		sta DspWork + 7
		iny
		lda (DspWork + 5), y
		rol
		sta DspWork + 8
		iny
		lda (DspWork + 5), y
		rol
		sta DspWork + 9
		rts
.endproc

.proc cmp_n163_freq_entry
		iny
		iny
		lda DspWork + 2
		cmp (DspWork + 5), y
		bne @end
		dey
		lda DspWork + 1
		cmp (DspWork + 5), y
		bne @end
		dey
		lda DspWork
		cmp (DspWork + 5), y
	@end:
		rts
.endproc

.proc cmp_n163_freq_limit
		lda DspWork + 2
		cmp DspWork + 9
		bne @end
		lda DspWork + 1
		cmp DspWork + 8
		bne @end
		lda DspWork
		cmp DspWork + 7
	@end:
		rts
.endproc
.endif


;ノートナンバーを位置に変換するテーブル
HexDigits:
	text	"0123456789ABCDEF"

posmap:
	.byte	$00, $01, $03, $04, $06, $09, $0A, $0C, $0D, $0F, $10, $12

;ノートナンバーを文字に変換するテーブル
charmap:
	text	"CCDDEFFGGAAB"

;半音判別用のテーブル
halftone:
	.byte	0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 1, 0

;逆引きテーブル
;o7b~o7cまでのレジスタ値から音階を引ける
Freq_Note:
	.byte	$0b, $0b, $0a, $0a, $09, $09, $08, $08, $07, $07, $06, $06, $05, $05, $04, $04
	.byte	$03, $03, $03, $02, $02, $02, $01, $01, $01, $00, $00, $00

;o8-o9の短周期用逆引きテーブル
Freq_Note_H:
	.byte	$0b, $0a, $09, $08, $07, $06, $05, $04
	.byte	$04, $03, $02, $02, $01, $00, $00, $00

.ifdef VRC6
Freq_Note_Saw:
	.byte	$0b, $0b, $0a, $0a, $09, $09, $08, $08, $07, $07, $06, $06, $06, $05, $05, $04
	.byte	$04, $04, $04, $03, $03, $02, $02, $02, $01, $01, $01, $00, $00, $00, $00, $00

Freq_Note_Saw_H:
	.byte	$0b, $0a, $09, $08, $07, $06, $05, $05
	.byte	$04, $03, $03, $02, $01, $01, $00, $00
.endif

.ifdef VRC7
; One byte per 9-bit F-number. $80 denotes C in the next octave;
; other entries are semitones 0-11. Generate from the existing thresholds.
.align $100
Freq_VRC7_Note:
.repeat $200, f_number
.if f_number >= 335
	.byte	$80
.else
	.byte	(f_number >= 177) + (f_number >= 187) + (f_number >= 199) + (f_number >= 211) + (f_number >= 223) + (f_number >= 237) + (f_number >= 251) + (f_number >= 266) + (f_number >= 282) + (f_number >= 298) + (f_number >= 316)
.endif
.endrepeat
.assert <Freq_VRC7_Note = 0, error, "VRC7 note table must be page aligned"
.assert * - Freq_VRC7_Note = $200, error, "VRC7 note table must contain 512 entries"
.endif

;o0c~o0bまでのレジスタ値から音階を引ける
.ifdef FDS
Freq_Note_Fds:
	.byte	$00, $00, $01, $01, $02, $02, $02, $03, $03, $03, $04, $04, $04, $05, $05, $05
	.byte	$06, $06, $06, $07, $07, $07, $08, $08, $08, $08, $09, $09, $09, $09, $0a, $0a
	.byte	$0a, $0a, $0b, $0b
.endif
