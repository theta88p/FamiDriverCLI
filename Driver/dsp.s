;FamiDriverCLI FCDSP v1.0.2

.importzp	Frags
.import		DrvFrags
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

.zeropage

POctHead:		.res	3
POctave:		.res	3
PNote:			.res	3
PSharp:			.res	3
.ifdef FDS
PExpOctHead:	.res	1
PExpOctave:	.res	1
PExpNote:		.res	1
PExpSharp:		.res	1
.endif
PToneL:			.res	3
PToneR:			.res	3
PTone4:			.res	1
PVolume:		.res	2
ExpVolume:		.res	1

PAVolume:		.res	4

DropCtr:		.res	1
Drop1:			.res	1
Drop2:			.res	1
CpuFrameL:		.res	1
CpuFrameH:		.res	1
CpuL1:			.res	1
CpuL2:			.res	1
CpuH1:			.res	1
CpuH2:			.res	1
CpuBar:			.res	1
PDpcmAddr:		.res	4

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
YPOS_CPU = $bf

.if .defined(N163) .or .defined(VRC7)
.segment "DSPCODE"
.else
.code
.endif

.proc dsp_main
	start:
	;----------------ch1----------------
	ch01:
		ldx #DEV_2A03_SQR1
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta CH1KEY + 0
		sta PAVolume + 0
		lda #$b8
		sta CH1VOL1 + 3
		lda #$c0
		sta CH1VOL2 + 3
		lda #$c8
		sta CH1VOL3 + 3
		lda #$d0
		sta CH1VOL4 + 3
		lda #YPOS1
		sta CH1VOL1 + 0
		sta CH1VOL2 + 0
		sta CH1VOL3 + 0
		sta CH1VOL4 + 0
		lda #$02
		sta POctHead + 0
		sta POctave + 0
		sta PNote + 0
		sta PSharp + 0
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
		sta CH1VOL1 + 3		;音量バー隠しのスプライト位置1
		clc
		adc #8
		sta CH1VOL2 + 3		;音量バー隠しのスプライト位置2
		clc
		adc #8
		sta CH1VOL3 + 3		;音量バー隠しのスプライト位置3
		clc
		adc #8
		sta CH1VOL4 + 3		;音量バー隠しのスプライト位置4
	;Duty
	@duty:
		lda Tone, x
		and #$0f
		cmp #3
		beq @rev
		clc
		adc #$2a
		sta PToneL + 0
		lda #$2e
		sta PToneR + 0
		jmp ch02
	@rev:
		clc
		adc #$2a
		sta PToneR + 0
		lda #$2f
		sta PToneL + 0

	;----------------ch2----------------
	ch02:
		ldx #DEV_2A03_SQR2
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta CH2KEY + 0
		sta PAVolume + 1
		lda #$b8
		sta CH2VOL1 + 3
		lda #$c0
		sta CH2VOL2 + 3
		lda #$c8
		sta CH2VOL3 + 3
		lda #$d0
		sta CH2VOL4 + 3
		lda #$02
		sta POctHead + 1
		sta POctave + 1
		sta PNote + 1
		sta PSharp + 1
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
		sta CH2VOL1 + 3		;音量バー隠しのスプライト位置1
		clc
		adc #8
		sta CH2VOL2 + 3		;音量バー隠しのスプライト位置2
		clc
		adc #8
		sta CH2VOL3 + 3		;音量バー隠しのスプライト位置3
		clc
		adc #8
		sta CH2VOL4 + 3		;音量バー隠しのスプライト位置4
	;Duty
	@duty:
		lda Tone, x
		and #$0f
		cmp #3
		beq @rev
		clc
		adc #$2a
		sta PToneL + 1
		lda #$2e
		sta PToneR + 1
		jmp ch03
	@rev:
		clc
		adc #$2a
		sta PToneR + 1
		lda #$2f
		sta PToneL + 1

	;----------------ch3----------------
	ch03:
		ldx #DEV_2A03_TRI
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta CH3KEY + 0
		lda PVolume + 0
		beq :+
		dec PVolume + 0
	:	lda #$02
		sta POctHead + 2
		sta POctave + 2
		sta PNote + 2
		sta PSharp + 2
		jmp ch04
	;発音中の場合
	@keyon:
		jsr freq2note
		ldy #2
		jsr draw_note
	;音量バー
	@volume:
		lda #4
		sta PVolume + 0

	;----------------ch4----------------
	ch04:
		ldx #DEV_2A03_NOISE
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta CH4KEY + 0
		sta PAVolume + 3
		lda #$b8
		sta CH4VOL1 + 3
		lda #$c0
		sta CH4VOL2 + 3
		lda #$c8
		sta CH4VOL3 + 3
		lda #$d0
		sta CH4VOL4 + 3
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
		cmp PAVolume + 3
		beq @tone
		sta PAVolume + 3
		asl
		clc
		adc #$b8
		sta CH4VOL1 + 3		;音量バー隠しのスプライト位置1
		clc
		adc #8
		sta CH4VOL2 + 3		;音量バー隠しのスプライト位置2
		clc
		adc #8
		sta CH4VOL3 + 3		;音量バー隠しのスプライト位置3
		clc
		adc #8
		sta CH4VOL4 + 3		;音量バー隠しのスプライト位置4
	;音色
	@tone:
		lda Tone, x
		and #$0f
		bne @p
		lda #$41
		sta PTone4
		jmp ch05
	@p:
		lda #$43
		sta PTone4
	
	;----------------ch5----------------
	ch05:
		ldx #DEV_2A03_DPCM
		lda ActTbl, x
		tax
		lda $4015
		and #%00010000					;DPCM再生bitを直接読む
		bne @keyon
		lda PVolume + 1
		beq :+
		dec PVolume + 1
	:	lda #$ff
		sta CH5KEY + 0
		lda #$02
		sta PDpcmAddr + 0
		sta PDpcmAddr + 1
		sta PDpcmAddr + 2
		sta PDpcmAddr + 3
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
		sta PVolume + 1

		; Convert the $4012 value to a CPU address ($C000 + value * $40).
		lda DpcmPlayingStart
		lsr
		lsr
		tay
		and #$0f
		tax
		lda HexDigits, x
		sta PDpcmAddr + 1
		tya
		lsr
		lsr
		lsr
		lsr
		ora #$0c
		tax
		lda HexDigits, x
		sta PDpcmAddr + 0
		lda DpcmPlayingStart
		asl
		asl
		and #$0c
		tax
		lda HexDigits, x
		sta PDpcmAddr + 2
		lda HexDigits
		sta PDpcmAddr + 3

	exp:
.ifdef VRC6
	;---------------VRC6 ch1---------------
		ldx #DEV_VRC6_SQR1
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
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
		ldx #DEV_VRC6_SQR2
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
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
		ldx #DEV_VRC6_SAW
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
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
		sta EXPVOL1 + 3		;音量バー隠しのスプライト位置1
		clc
		adc #8
		sta EXPVOL2 + 3		;音量バー隠しのスプライト位置2
		clc
		adc #8
		sta EXPVOL3 + 3		;音量バー隠しのスプライト位置3
		clc
		adc #8
		sta EXPVOL4 + 3		;音量バー隠しのスプライト位置4
		lda #0
		sta ExpVolume
.endif

.ifdef MMC5
	;---------------MMC5 ch1---------------
		ldx #DEV_MMC5_SQR1
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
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
		ldx #DEV_MMC5_SQR2
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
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
		sta EXPVOL1 + 3		;音量バー隠しのスプライト位置1
		clc
		adc #8
		sta EXPVOL2 + 3		;音量バー隠しのスプライト位置2
		clc
		adc #8
		sta EXPVOL3 + 3		;音量バー隠しのスプライト位置3
		clc
		adc #8
		sta EXPVOL4 + 3		;音量バー隠しのスプライト位置4
		lda #0
		sta ExpVolume
.endif

.ifdef SS5B
	;---------------SS5B ch1---------------
	ss5b_01:
		ldx #DEV_SS5B_SQR1
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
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
		ldx #DEV_SS5B_SQR2
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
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
		ldx #DEV_SS5B_SQR3
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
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
		sta EXPVOL1 + 3
		clc
		adc #8
		sta EXPVOL2 + 3
		clc
		adc #8
		sta EXPVOL3 + 3
		clc
		adc #8
		sta EXPVOL4 + 3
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
		cmp #$ff
		beq @vrc7_keyoff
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
		sta EXPVOL1 + 3
		clc
		adc #8
		sta EXPVOL2 + 3
		clc
		adc #8
		sta EXPVOL3 + 3
		clc
		adc #8
		sta EXPVOL4 + 3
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
	n163_01:
		ldx #DEV_N163_CH1
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP1KEY + 0
		jmp n163_02
	@keyon:
		jsr freq2note_n163
		ldy #3
		jsr draw_note
		lda Volume, x
		sta ExpVolume

	;---------------N163 ch2---------------
	n163_02:
		ldx #DEV_N163_CH2
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP2KEY + 0
		jmp n163_03
	@keyon:
		jsr freq2note_n163
		ldy #4
		jsr draw_note
		lda Volume, x
		clc
		adc ExpVolume
		sta ExpVolume

	;---------------N163 ch3---------------
	n163_03:
		ldx #DEV_N163_CH3
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP3KEY + 0
		jmp n163_04
	@keyon:
		jsr freq2note_n163
		ldy #5
		jsr draw_note
		lda Volume, x
		clc
		adc ExpVolume
		sta ExpVolume

	;---------------N163 ch4---------------
	n163_04:
		ldx #DEV_N163_CH4
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP4KEY + 0
		jmp n163_05
	@keyon:
		jsr freq2note_n163
		ldy #7
		jsr draw_note
		lda Volume, x
		clc
		adc ExpVolume
		sta ExpVolume

	;---------------N163 ch5---------------
	n163_05:
		ldx #DEV_N163_CH5
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP5KEY + 0
		jmp n163_06
	@keyon:
		jsr freq2note_n163
		ldy #8
		jsr draw_note
		lda Volume, x
		clc
		adc ExpVolume
		sta ExpVolume

	;---------------N163 ch6---------------
	n163_06:
		ldx #DEV_N163_CH6
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP6KEY + 0
		jmp n163_07
	@keyon:
		jsr freq2note_n163
		ldy #9
		jsr draw_note
		lda Volume, x
		clc
		adc ExpVolume
		sta ExpVolume

	;---------------N163 ch7---------------
	n163_07:
		ldx #DEV_N163_CH7
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP7KEY + 0
		jmp n163_08
	@keyon:
		jsr freq2note_n163
		ldy #10
		jsr draw_note
		lda Volume, x
		clc
		adc ExpVolume
		sta ExpVolume

	;---------------N163 ch8---------------
	n163_08:
		ldx #DEV_N163_CH8
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP8KEY + 0
		jmp n163_sum_volume
	@keyon:
		jsr freq2note_n163
		ldy #11
		jsr draw_note
		lda Volume, x
		clc
		adc ExpVolume
		sta ExpVolume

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
		sta EXPVOL1 + 3
		clc
		adc #8
		sta EXPVOL2 + 3
		clc
		adc #8
		sta EXPVOL3 + 3
		clc
		adc #8
		sta EXPVOL4 + 3
		lda #0
		sta ExpVolume
.endif

.ifdef FDS
	;---------------FDS---------------
		ldx #DEV_FDS
		lda ActTbl, x
		tax
		cmp #$ff
		beq @keyoff
		lda Volume, x
		bne @keyon
	@keyoff:
		lda #$ff
		sta EXP1KEY + 0
		lda #$02
		sta PExpOctHead
		sta PExpOctave
		sta PExpNote
		sta PExpSharp
		lda #0
		jmp @sum_volume
	;発音中の場合
	@keyon:
		jsr freq2note_fds
		lda DspWork + 2
		bmi @blank_note
		clc
		adc #$30
		sta PExpOctave
		ldy DspWork + 3
		lda charmap, y
		sta PExpNote
		lda halftone, y
		beq @natural_note
		lda #$45
		bne @write_sharp
	@natural_note:
		lda #$02
	@write_sharp:
		sta PExpSharp
		lda #$42
		sta PExpOctHead
		jmp @draw_note
	@blank_note:
		lda #$02
		sta PExpOctHead
		sta PExpOctave
		sta PExpNote
		sta PExpSharp
	@draw_note:
		ldy #3
		jsr draw_note
	@volume:
		lda Volume, x
		;--------------FDS Volume--------------
	@sum_volume:
		clc
		adc #$b8
		sta EXPVOL1 + 3		;音量バー隠しのスプライト位置1
		clc
		adc #8
		sta EXPVOL2 + 3		;音量バー隠しのスプライト位置2
		clc
		adc #8
		sta EXPVOL3 + 3		;音量バー隠しのスプライト位置3
		clc
		adc #8
		sta EXPVOL4 + 3		;音量バー隠しのスプライト位置4
.endif

	cpu:
		;ドロップカウンタ表示
		lda DropCtr
		lsr
		lsr
		lsr
		lsr
		tax
		lda HexDigits, x
		sta Drop1
		lda DropCtr
		and #%00001111
		tax
		lda HexDigits, x
		sta Drop2
		;残りCPU時間
		;上位バイト
		lda CpuFrameH
		lsr
		lsr
		lsr
		lsr
		tax
		lda HexDigits, x
		sta CpuH2
		lda #%00001111
		and CpuFrameH
		tax
		lda HexDigits, x
		sta CpuH1
		;下位バイト
		lda CpuFrameL
		lsr
		lsr
		lsr
		lsr
		tax
		lda HexDigits, x
		sta CpuL2
		lda #%00001111
		and CpuFrameL
		tax
		lda HexDigits, x
		sta CpuL1
		;下位バイトバー位置
		lda CpuFrameH
		cmp #$10
		bcc @cpu_bar_position
		lda #$10
		sta CpuBar
		lda #88 + 16 * 8
		jmp @cpu_marker_position
	@cpu_bar_position:
		sta CpuBar	;ここで保存しないとズレる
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
		adc #88
	@cpu_marker_position:
		sta CPUREM + 3
		lda #YPOS_CPU
		sta CPUREM + 0
	end:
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
		adc #$30
		sta POctave, x
		ldy DspWork + 3
		lda charmap, y
		sta PNote, x
		lda #$42
		sta POctHead, x

	@note_shape:
		lda DspWork + 3
		tay
		lda halftone, y
		bne @half
		lda #$02
		cpx #3
		bcs :+
		sta PSharp, x
	:	lda DspWork + 3
		cmp #4
		beq @square
		cmp #11
		beq @square
		lda #$5d
		jmp @write_key
	@square:
		lda #$5c
	@write_key:
		ldy note_oam_offset, x
		sta CH1KEY + 1, y
		lda note_palette, x
		sta CH1KEY + 2, y
		jmp @end
	@half:
		lda #$45
		cpx #3
		bcs :+
		sta PSharp, x
	:	ldy note_oam_offset, x
		lda #$5e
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
		lda #$20
		sta $2006
		lda #$73
		sta $2006
		lda __mm
		sta $2007
		lda __m
		sta $2007
		lda #$44
		sta $2007
		lda __ss
		sta $2007
		lda __s
		sta $2007
		lda #$44
		sta $2007
		lda __cc
		sta $2007
		lda __c
		sta $2007
		;----------------ch1----------------
		lda #$20
		sta $2006
		lda #$d1
		sta $2006
		lda POctHead + 0
		sta $2007
		lda POctave + 0
		sta $2007
		lda PNote + 0
		sta $2007
		lda PSharp + 0
		sta $2007
		lda #$20
		sta $2006
		lda #$ce
		sta $2006
		lda PToneL + 0
		sta $2007
		lda PToneR + 0
		sta $2007
		;----------------ch2----------------
		lda #$21
		sta $2006
		lda #$31
		sta $2006
		lda POctHead + 1
		sta $2007
		lda POctave + 1
		sta $2007
		lda PNote + 1
		sta $2007
		lda PSharp + 1
		sta $2007
		lda #$21
		sta $2006
		lda #$2e
		sta $2006
		lda PToneL + 1
		sta $2007
		lda PToneR + 1
		sta $2007
		;----------------ch3----------------
		lda #$21
		sta $2006
		lda #$91
		sta $2006
		lda POctHead + 2
		sta $2007
		lda POctave + 2
		sta $2007
		lda PNote + 2
		sta $2007
		lda PSharp + 2
		sta $2007
.ifdef FDS
		;----------------FDS----------------
		lda #$21
		sta $2006
		lda #$f1
		sta $2006
		lda PExpOctHead
		sta $2007
		lda PExpOctave
		sta $2007
		lda PExpNote
		sta $2007
		lda PExpSharp
		sta $2007
.endif
		lda #$21
		ldy #$97
		ldx PVolume + 0
		jsr write_volume_bar
		;----------------ch4----------------
		lda #$22
		sta $2006
		lda #$4b
		sta $2006
		lda PTone4
		sta $2007
		;----------------ch5----------------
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
		lda #$22
		ldy #$b7
		ldx PVolume + 1
		jsr write_volume_bar
		;ドロップカウンタ表示
		lda #$23
		sta $2006
		lda #$07
		sta $2006
		lda Drop1
		sta $2007
		lda Drop2
		sta $2007
		;残りCPU時間
		lda #$23
		sta $2006
		lda #$26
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
		lda #$23
		sta $2006
		lda #$2b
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
		cpx #$11
		bcc @cpu_bar
	end:
		; Align OAM before the NMI handler transfers sprites.
		lda #0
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
		lda #$30
		sta __c
		sta __cc
		sta __s
		sta __ss
		sta __m
		sta __mm
		lda #$02
		sta PDpcmAddr + 0
		sta PDpcmAddr + 1
		sta PDpcmAddr + 2
		sta PDpcmAddr + 3
		ldx #2
	:	sta POctave, x
		dex
		bpl :-
		;描画停止
		lda #$00
		sta $2000
		lda #$06
		sta $2001
		;転送先OAMアドレスに0を設定
		lda #$00
		sta $2003
		;スプライトDMAの初期化
		lda #$00
		ldx #$00
	init:
		sta DMA, x
		dex
		bne init
		;スプライト非表示
		lda #$ff
		sta PAVolume + 0
		sta PAVolume + 1
		sta PAVolume + 3
		ldx #0
	inv:
		sta DMA, x
		inx
		inx
		inx
		inx
		bne inv
		;BG描画
		lda #$20
		sta $2006
		lda #$00
		sta $2006
		ldx #$80
	black1:
		sta $2007
		dex
		bne black1
		lda #$0a
		ldx #$20
	border1:
		sta $2007
		dex
		bne border1
		lda #$02
		ldy #$16
	blue1:
		ldx #$20
	blue2:
		sta $2007
		dex
		bne blue2
		dey
		bne blue1
		lda #$03
		ldx #$20
	border2:
		sta $2007
		dex
		bne border2
		lda #$00
		ldx #$40
	black2:
		sta $2007
		dex
		bne black2
		;FCDSP
		lda #$20
		sta $2006
		lda #$66
		sta $2006
		ldx #$04
	fcdsp:
		stx $2007
		inx
		cpx #$0a
		bcc fcdsp
		;:
		lda #$20
		sta $2006
		lda #$73
		sta $2006
		lda #$30
		sta $2007
		sta $2007
		lda #$3a
		sta $2007
		lda #$30
		sta $2007
		sta $2007
		lda #$3a
		sta $2007
		lda #$30
		sta $2007
		sta $2007
		;ch01
		lda #$20
		sta $2006
		lda #$c6
		sta $2006
		ldx #$0b
	:	stx $2007
		inx
		cpx #$0e
		bcc :-
		jsr pulse
		lda #$20
		sta $2006
		lda #$d6
		sta $2006
		lda #$28
		sta $2007
		lda #$20
		sta $2006
		lda #$e6
		sta $2006
		jsr key
		;ch02
		lda #$21
		sta $2006
		lda #$26
		sta $2006
		lda #$0b
		sta $2007
		lda #$0e
		sta $2007
		lda #$0f
		sta $2007
		jsr pulse
		lda #$21
		sta $2006
		lda #$36
		sta $2006
		lda #$28
		sta $2007
		lda #$21
		sta $2006
		lda #$46
		sta $2006
		jsr key
		;ch03
		lda #$21
		sta $2006
		lda #$86
		sta $2006
		lda #$0b
		sta $2007
		lda #$10
		sta $2007
		lda #$11
		sta $2007
		lda #$02
		sta $2007
		ldx #$1a
	@L2:
		stx $2007
		inx
		cpx #$20
		bcc @L2
		lda #$21
		sta $2006
		lda #$96
		sta $2006
		lda #$28
		sta $2007
		lda #$21
		sta $2006
		lda #$a6
		sta $2006
		jsr key
		;chEXP
		lda #$21
		sta $2006
		lda #$e6
		sta $2006
		lda #$0b
		sta $2007
		lda #$60
		sta $2007
		lda #$61
		sta $2007
		lda #$62
		sta $2007

.ifdef VRC6
		lda #$63
		sta $2007
		lda #$64
		sta $2007
		lda #$65
		sta $2007
		lda #$21
		sta $2006
		lda #$f6
		sta $2006
		lda #$28
		sta $2007
		lda #$29
		sta $2007
		sta $2007
		sta $2007
		sta $2007
.endif

.ifdef VRC7
		lda #$76
		sta $2007
		lda #$77
		sta $2007
		lda #$78
		sta $2007
		lda #$21
		sta $2006
		lda #$f6
		sta $2006
		lda #$28
		sta $2007
		lda #$29
		sta $2007
		sta $2007
		sta $2007
		sta $2007
.endif

.ifdef MMC5
		lda #$66
		sta $2007
		lda #$67
		sta $2007
		lda #$68
		sta $2007
		lda #$69
		sta $2007
		lda #$21
		sta $2006
		lda #$f6
		sta $2006
		lda #$28
		sta $2007
		lda #$29
		sta $2007
		sta $2007
		sta $2007
		sta $2007
.endif

.ifdef SS5B
		lda #$6a
		sta $2007
		lda #$6b
		sta $2007
		lda #$6c
		sta $2007
		lda #$6d
		sta $2007
		lda #$21
		sta $2006
		lda #$f6
		sta $2006
		lda #$28
		sta $2007
		lda #$29
		sta $2007
		sta $2007
		sta $2007
		sta $2007
.endif

.ifdef FDS
		lda #$70
		sta $2007
		lda #$71
		sta $2007
		lda #$72
		sta $2007
		lda #$21
		sta $2006
		lda #$f6
		sta $2006
		lda #$28
		sta $2007
		lda #$29
		sta $2007
		sta $2007
		sta $2007
		sta $2007
.endif

.ifdef N163
		lda #$73
		sta $2007
		lda #$74
		sta $2007
		lda #$75
		sta $2007
		lda #$21
		sta $2006
		lda #$f6
		sta $2006
		lda #$28
		sta $2007
		lda #$29
		sta $2007
		sta $2007
		sta $2007
		sta $2007
.endif

		lda #$22
		sta $2006
		lda #$06
		sta $2006
		jsr key
		;ch04
		lda #$22
		sta $2006
		lda #$46
		sta $2006
		lda #$0b
		sta $2007
		lda #$12
		sta $2007
		lda #$13
		sta $2007
		lda #$22
		sta $2006
		lda #$56
		sta $2006
		lda #$28
		sta $2007
		lda #$29
		sta $2007
		sta $2007
		sta $2007
		sta $2007
		lda #$22
		sta $2006
		lda #$66
		sta $2006
		ldx #$20
	@L3:
		stx $2007
		inx
		cpx #$24
		bcc @L3
		lda #$02
		sta $2007
		lda #$5b
		ldx #$10
	@L4:
		sta $2007
		dex
		bne @L4
		;ch05
		lda #$22
		sta $2006
		lda #$a6
		sta $2006
		lda #$0b
		sta $2007
		lda #$14
		sta $2007
		lda #$15
		sta $2007
		lda #$22
		sta $2006
		lda #$b6
		sta $2006
		lda #$28
		sta $2007
		lda #$22
		sta $2006
		lda #$c6
		sta $2006
		ldx #$24
	@L5:
		stx $2007
		inx
		cpx #$28
		bcc @L5
		lda #$02
		sta $2007
		lda #$5b
		ldx #$10
	@L6:
		sta $2007
		dex
		bne @L6
		;cpu
		lda #$23
		sta $2006
		lda #$06
		sta $2006
		lda #$3d
		sta $2007

		;パレット設定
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
		lda #$23
		sta $2006
		lda #$c0
		sta $2006
		lda #$00
		ldx #8
	attr:
		sta $2007
		dex
		bne attr
		lda #$55
		ldx #$18
	:	sta $2007
		dex
		bne :-
		lda #$55
		sta $2007
		sta $2007
		lda #$95
		sta $2007
		lda #$a5
		sta $2007
		sta $2007
		sta $2007
		sta $2007
		lda #$55
		sta $2007
		sta $2007
		sta $2007
		lda #$99
		sta $2007
		lda #$aa
		sta $2007
		sta $2007
		sta $2007
		sta $2007
		lda #$55
		ldx #$09
	:	sta $2007
		dex
		bne :-
		;スプライト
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
		sta CH1VOL1 + 0
		sta CH1VOL2 + 0
		sta CH1VOL3 + 0
		sta CH1VOL4 + 0
		
		lda #$02
		sta CH1VOL1 + 1
		sta CH1VOL2 + 1
		sta CH1VOL3 + 1
		sta CH1VOL4 + 1
		
		lda #$b8
		sta CH1VOL1 + 3
		lda #$c0
		sta CH1VOL2 + 3
		lda #$c8
		sta CH1VOL3 + 3
		lda #$d0
		sta CH1VOL4 + 3
		
		;ch2
		lda #YPOS2
		sta CH2VOL1 + 0
		sta CH2VOL2 + 0
		sta CH2VOL3 + 0
		sta CH2VOL4 + 0
		
		lda #$02
		sta CH2VOL1 + 1
		sta CH2VOL2 + 1
		sta CH2VOL3 + 1
		sta CH2VOL4 + 1
		
		lda #$b8
		sta CH2VOL1 + 3
		lda #$c0
		sta CH2VOL2 + 3
		lda #$c8
		sta CH2VOL3 + 3
		lda #$d0
		sta CH2VOL4 + 3
		
		;ch3
		;ch4
		lda #YPOS4
		sta CH4VOL1 + 0
		sta CH4VOL2 + 0
		sta CH4VOL3 + 0
		sta CH4VOL4 + 0
		
		lda #$5f
		sta CH4KEY + 1
		lda #$02
		sta CH4VOL1 + 1
		sta CH4VOL2 + 1
		sta CH4VOL3 + 1
		sta CH4VOL4 + 1
		
		lda #$b8
		sta CH4VOL1 + 3
		lda #$c0
		sta CH4VOL2 + 3
		lda #$c8
		sta CH4VOL3 + 3
		lda #$d0
		sta CH4VOL4 + 3
		
		;ch5
		lda #$5f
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
		sta EXPVOL1 + 0
		sta EXPVOL2 + 0
		sta EXPVOL3 + 0
		sta EXPVOL4 + 0
		lda #$02
		sta EXPVOL1 + 1
		sta EXPVOL2 + 1
		sta EXPVOL3 + 1
		sta EXPVOL4 + 1
		lda #$b8
		sta EXPVOL1 + 3
		lda #$c0
		sta EXPVOL2 + 3
		lda #$c8
		sta EXPVOL3 + 3
		lda #$d0
		sta EXPVOL4 + 3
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
		sta EXPVOL1 + 0
		sta EXPVOL2 + 0
		sta EXPVOL3 + 0
		sta EXPVOL4 + 0
		lda #$02
		sta EXPVOL1 + 1
		sta EXPVOL2 + 1
		sta EXPVOL3 + 1
		sta EXPVOL4 + 1
		lda #$b8
		sta EXPVOL1 + 3
		lda #$c0
		sta EXPVOL2 + 3
		lda #$c8
		sta EXPVOL3 + 3
		lda #$d0
		sta EXPVOL4 + 3
.endif

.ifdef MMC5
		lda #$ff
		sta EXP1KEY + 0
		sta EXP2KEY + 0
		lda #YPOS_EXP
		sta EXPVOL1 + 0
		sta EXPVOL2 + 0
		sta EXPVOL3 + 0
		sta EXPVOL4 + 0
		lda #$02
		sta EXPVOL1 + 1
		sta EXPVOL2 + 1
		sta EXPVOL3 + 1
		sta EXPVOL4 + 1
		lda #$b8
		sta EXPVOL1 + 3
		lda #$c0
		sta EXPVOL2 + 3
		lda #$c8
		sta EXPVOL3 + 3
		lda #$d0
		sta EXPVOL4 + 3
.endif

.ifdef SS5B
		lda #$ff
		sta EXP1KEY + 0
		sta EXP2KEY + 0
		sta EXP3KEY + 0
		lda #YPOS_EXP
		sta EXPVOL1 + 0
		sta EXPVOL2 + 0
		sta EXPVOL3 + 0
		sta EXPVOL4 + 0
		lda #$02
		sta EXPVOL1 + 1
		sta EXPVOL2 + 1
		sta EXPVOL3 + 1
		sta EXPVOL4 + 1
		lda #$b8
		sta EXPVOL1 + 3
		lda #$c0
		sta EXPVOL2 + 3
		lda #$c8
		sta EXPVOL3 + 3
		lda #$d0
		sta EXPVOL4 + 3
.endif

.ifdef FDS
		lda #$ff
		sta EXP1KEY + 0
		lda #$02
		sta PExpOctHead
		sta PExpOctave
		sta PExpNote
		sta PExpSharp
		lda #YPOS_EXP
		sta EXPVOL1 + 0
		sta EXPVOL2 + 0
		sta EXPVOL3 + 0
		sta EXPVOL4 + 0
		lda #$02
		sta EXPVOL1 + 1
		sta EXPVOL2 + 1
		sta EXPVOL3 + 1
		sta EXPVOL4 + 1
		lda #$b8
		sta EXPVOL1 + 3
		lda #$c0
		sta EXPVOL2 + 3
		lda #$c8
		sta EXPVOL3 + 3
		lda #$d0
		sta EXPVOL4 + 3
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
		sta EXPVOL1 + 0
		sta EXPVOL2 + 0
		sta EXPVOL3 + 0
		sta EXPVOL4 + 0
		lda #$02
		sta EXPVOL1 + 1
		sta EXPVOL2 + 1
		sta EXPVOL3 + 1
		sta EXPVOL4 + 1
		lda #$b8
		sta EXPVOL1 + 3
		lda #$c0
		sta EXPVOL2 + 3
		lda #$c8
		sta EXPVOL3 + 3
		lda #$d0
		sta EXPVOL4 + 3
.endif
		
		;BG書き換えの変数初期化
		lda #00
		sta PVolume + 0
		sta PVolume + 1
		
		lda #$02
		sta POctHead + 0
		sta POctHead + 1
		sta POctHead + 2
		
		sta POctave + 0
		sta POctave + 1
		sta POctave + 2

		
		sta PToneL + 0
		sta PToneL + 1
		sta PToneR + 0
		sta PToneR + 1
		sta PTone4
		
		sta PNote + 0
		sta PNote + 1
		sta PNote + 2
		
		sta PSharp + 0
		sta PSharp + 1
		sta PSharp + 2
		
		lda #$00
		sta DropCtr
		
		;スプライト転送
		lda #$07
		sta $4014
		;スクロール値の設定
		lda #$00
		sta $2005
		lda #$00
		sta $2005
		;描画開始（NMIは再生初期化完了後に有効化）
		lda #$00
		sta $2000
		lda #$1e
		sta $2001
	rts
.endproc


.proc drop_inc
		inc DropCtr
		lda DropCtr
		lsr
		lsr
		lsr
		lsr
		tax
		lda HexDigits, x
		sta Drop1
		lda DropCtr
		and #%00001111
		tax
		lda HexDigits, x
		sta Drop2
		lda #0
		sta CpuFrameL
		sta CpuFrameH
		sta CpuBar
		lda #$30
		sta CpuL1
		sta CpuL2
		sta CpuH1
		sta CpuH2
		lda #88
		sta CPUREM + 3
		rts
.endproc

.proc pulse
		lda #$02
		sta $2007
		ldx #$16
	:	stx $2007
		inx
		cpx #$1a
		bcc :-
		ldx #$08
		lda #$02
	:	sta $2007
		dex
		bne :-
		lda #$28
		sta $2007
		lda #$29
		sta $2007
		sta $2007
		sta $2007
		sta $2007
		rts
.endproc

.proc key
		ldx #$46
	:	stx $2007
		inx
		cpx #$5b
		bcc :-
		rts
.endproc

;a % DspWork
.proc rem
		ldx #0
	:	cmp DspWork
		bcc end
		sec
		sbc DspWork
		inx
		jmp :-
	end:
		rts
.endproc


; Carry set when this track still uses the same converter and period.
.proc note_cache_check
		lda Device, x
		cmp DspNoteDevice, x
		bne @miss
		lda Freq_H, x
		cmp DspNoteFreqH, x
		bne @miss
		lda Freq_L, x
		cmp DspNoteFreqL, x
		bne @miss
		sec
		rts
	@miss:
		clc
		rts
.endproc

.proc note_cache_load
		lda DspNoteOctave, x
		sta DspWork + 2
		lda DspNoteNote, x
		sta DspWork + 3
		rts
.endproc

.proc note_cache_store
		lda Device, x
		sta DspNoteDevice, x
		lda Freq_L, x
		sta DspNoteFreqL, x
		lda Freq_H, x
		sta DspNoteFreqH, x
.ifdef N163
		lda Freq_X, x
		sta DspNoteFreqX, x
.endif
		lda DspWork + 2
		sta DspNoteOctave, x
		lda DspWork + 3
		sta DspNoteNote, x
		rts
.endproc

; Zero periods leave the existing work values untouched, as before.
; VRC7 also has a defined conversion for a zero F-number.
.macro cached_note name, converter, allow_zero
.proc name
		jsr note_cache_check
		bcc @calculate
		jmp note_cache_load
	@calculate:
		jsr converter
.if !allow_zero
		lda Freq_L, x
		ora Freq_H, x
		beq @done
.endif
		jmp note_cache_store
.if !allow_zero
	@done:
		rts
.endif
.endproc
.endmacro

cached_note freq2note, calc_freq2note, 0
.ifdef VRC6
cached_note freq2note_saw, calc_freq2note_saw, 0
.endif
.ifdef VRC7
cached_note freq2note_vrc7, calc_freq2note_vrc7, 1
.endif
.ifdef SS5B
cached_note freq2note_ss5b, calc_freq2note_ss5b, 0
.endif
.ifdef FDS
cached_note freq2note_fds, calc_freq2note_fds, 0
.endif

.proc calc_freq2note
		lda Freq_L, x
		bne start
		lda Freq_H, x
		bne start
		rts
	start:
		ldy #0
		lda Freq_L, x
		sta DspWork
		lda Freq_H, x
		sta DspWork + 1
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
		rts
	@o8:
		lda #8
		sta DspWork + 2
		lda DspWork
		sec
		sbc #$0d
		tay
		lda Freq_Note_H, y
		sta DspWork + 3
		rts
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
		rts
.endproc

.ifdef VRC6
.proc calc_freq2note_saw
		lda Freq_L, x
		bne start
		lda Freq_H, x
		bne start
		rts
	start:
		ldy #0
		lda Freq_L, x
		sta DspWork
		lda Freq_H, x
		sta DspWork + 1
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
		rts
	@o8:
		lda #8
		sta DspWork + 2
		lda DspWork
		sec
		sbc #$10
		tay
		lda Freq_Note_Saw_H, y
		sta DspWork + 3
		rts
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
		rts
.endproc
.endif

.ifdef VRC7
.proc calc_freq2note_vrc7
		lda Freq_H, x
		and #$0e
		lsr
		sta DspWork + 2
		lda Freq_L, x
		sta DspWork
		lda Freq_H, x
		and #$01
		sta DspWork + 1
		lda #0
		sta DspWork + 3
		ldy #0
	@threshold:
		lda DspWork + 1
		cmp Freq_VRC7_Mid + 1, y
		bcc @found
		bne @next
		lda DspWork
		cmp Freq_VRC7_Mid, y
		bcc @found
	@next:
		iny
		iny
		inc DspWork + 3
		lda DspWork + 3
		cmp #12
		bcc @threshold
		lda #0
		sta DspWork + 3
		lda DspWork + 2
		cmp #7
		bcs @found
		inc DspWork + 2
	@found:
		rts
.endproc
.endif

.ifdef SS5B
.proc calc_freq2note_ss5b
		lda Freq_L, x
		bne start
		lda Freq_H, x
		bne start
		rts
	start:
		ldy #0
		lda Freq_L, x
		sta DspWork
		lda Freq_H, x
		sta DspWork + 1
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
		rts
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
		rts
.endproc
.endif

.ifdef FDS
.proc calc_freq2note_fds
		lda Freq_L, x
		bne start
		lda Freq_H, x
		bne start
		rts
	start:
		ldy #0
		lda Freq_L, x
		sta DspWork
		lda Freq_H, x
		sta DspWork + 1
		bne @L
		lda DspWork
		cmp #$26					;オクターブ0未満は非表示
		bcs @L
		lda #$ff
		sta DspWork + 2
		lda #0
		sta DspWork + 3
		rts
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
		rts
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
		lda Freq_L, x
		sta DspWork
		lda Freq_H, x
		sta DspWork + 1
		lda Freq_X, x
		sta DspWork + 2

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
		jsr cmp_n163_freq_base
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
		lda #0			;補正済み12音表を二分探索する
		sta DspWork + 3		;low
		lda #12
		sta DspWork + 7		;high
	@binary_loop:
		lda DspWork + 3
		cmp DspWork + 7
		bcs @binary_done
		clc
		adc DspWork + 7
		lsr
		sta DspWork + 9		;mid
		asl
		clc
		adc DspWork + 9
		tay
		jsr cmp_n163_freq_base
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
		dec DspWork + 3		;low - 1が直下の音名

		lda DspWork + 3		;次の音との中点を作る
		cmp #11
		beq @next_octave_c
		clc
		adc #1
		sta DspWork + 9
		asl
		clc
		adc DspWork + 9
		tay
		lda (DspWork + 5), y
		sta DspWork + 7
		iny
		lda (DspWork + 5), y
		sta DspWork + 8
		iny
		lda (DspWork + 5), y
		sta DspWork + 9
		jmp @add_current_note
	@next_octave_c:
		jsr @load_next_c
	@add_current_note:
		lda DspWork + 3
		asl
		clc
		adc DspWork + 3
		tay
		clc
		lda DspWork + 7
		adc (DspWork + 5), y
		sta DspWork + 7
		iny
		lda DspWork + 8
		adc (DspWork + 5), y
		sta DspWork + 8
		iny
		lda DspWork + 9
		adc (DspWork + 5), y
		sta DspWork + 9
		lsr DspWork + 9
		ror DspWork + 8
		ror DspWork + 7
		jsr cmp_n163_freq_limit
		bcc @done
		inc DspWork + 3
		lda DspWork + 3
		cmp #12
		bcc @done
		lda #0
		sta DspWork + 3
		inc DspWork + 4
	@done:
		lda DspWork + 4
		sta DspWork + 2
		jmp note_cache_store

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

.proc cmp_n163_freq_base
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
	.byte	"0123456789", $3a, $3b, $3c, $3d, $3e, $3f

posmap:
	.byte	$00, $01, $03, $04, $06, $09, $0A, $0C, $0D, $0F, $10, $12

;ノートナンバーを文字に変換するテーブル
charmap:
	.byte	$3c, $3c, $3d, $3d, $3e, $3f, $3f, $40, $40, $3a, $3a, $3b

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
Freq_VRC7_Mid:
	.word	177, 187, 199, 211, 223, 237
	.word	251, 266, 282, 298, 316, 335
.endif

;o0c~o0bまでのレジスタ値から音階を引ける
.ifdef FDS
Freq_Note_Fds:
	.byte	$00, $00, $01, $01, $02, $02, $02, $03, $03, $03, $04, $04, $04, $05, $05, $05
	.byte	$06, $06, $06, $07, $07, $07, $08, $08, $08, $08, $09, $09, $09, $09, $0a, $0a
	.byte	$0a, $0a, $0b, $0b
.endif
