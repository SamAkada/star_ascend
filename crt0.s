;; =============================================================================
;; crt0.s - NES startup, NMI/IRQ handlers, and vectors for CC65
;; =============================================================================

.export __STARTUP__ : absolute = 1

.import _main
.import _nmi_handler
.import _ppu_update_pending
.import _frame_count
.import _pad1, _pad1_prev, _pad1_new
.import _scroll_y, _scroll_y_hi
.import _game_state
.import _bomb_flash
.import initlib, copydata
.import __RAM_START__, __RAM_SIZE__
.importzp sp

.export _wait_nmi
.export _ppu_oam_dma
.export _ppu_set_scroll

; OAM buffer at $0200
OAM_BUF = $0200

; PPU registers
PPUCTRL   = $2000
PPUMASK   = $2001
PPUSTATUS = $2002
OAMADDR   = $2003
PPUSCROLL = $2005
PPUADDR   = $2006
PPUDATA   = $2007
OAMDMA    = $4014
JOY1      = $4016
JOY2      = $4017

; Game states
STATE_PLAY = 1

.segment "HEADER"
    .byte "NES", $1A        ; Magic number
    .byte $02               ; 32KB PRG-ROM
    .byte $01               ; 8KB CHR-ROM
    .byte $00               ; Flags 6: Horizontal mirroring, NROM
    .byte $00               ; Flags 7
    .byte $00,$00,$00,$00,$00,$00,$00,$00

; ---------------------------------------------------------------------------
; Zero page - CC65 needs some space for internal use
; ---------------------------------------------------------------------------
.segment "ZEROPAGE"
nmi_ready:  .res 1

; ---------------------------------------------------------------------------
; CODE
; ---------------------------------------------------------------------------
.segment "STARTUP"

; ===== RESET handler =====
reset:
    sei
    cld
    ldx #$40
    stx JOY2
    ldx #$FF
    txs
    inx                     ; X = 0
    stx PPUCTRL
    stx PPUMASK
    stx $4010               ; DMC off

    ; Wait VBlank 1
    bit PPUSTATUS
@vb1:
    bit PPUSTATUS
    bpl @vb1

    ; Clear RAM ($0000-$07FF)
    lda #$00
    ldx #$00
@clr:
    sta $0000, x
    sta $0100, x
    sta $0200, x
    sta $0300, x
    sta $0400, x
    sta $0500, x
    sta $0600, x
    sta $0700, x
    inx
    bne @clr

    ; Hide all sprites
    lda #$FE
    ldx #$00
@clr_oam:
    sta OAM_BUF, x
    inx
    bne @clr_oam

    ; Wait VBlank 2
@vb2:
    bit PPUSTATUS
    bpl @vb2

    ; CC65 runtime init: set software stack pointer to top of RAM
    lda #<(__RAM_START__ + __RAM_SIZE__)
    sta sp
    lda #>(__RAM_START__ + __RAM_SIZE__)
    sta sp+1

    jsr copydata
    jsr initlib

    jmp _main

; ===== NMI handler =====
nmi:
    pha
    txa
    pha
    tya
    pha

    ; OAM DMA
    lda #$00
    sta OAMADDR
    lda #>OAM_BUF
    sta OAMDMA

    ; Call C-side NMI handler (palette updates, BG updates, etc.)
    jsr _nmi_handler

    ; Set scroll for status bar first (0, 0)
    ; The actual game scroll will be set via sprite 0 hit in the main loop
    lda PPUSTATUS
    lda #$00
    sta PPUSCROLL           ; X scroll = 0
    sta PPUSCROLL           ; Y scroll = 0

    ; PPUCTRL: NMI on, sprites $1000, BG $0000, nametable 0
    lda #%10001000
    sta PPUCTRL

    ; Signal main loop
    lda #$01
    sta nmi_ready

    inc _frame_count

    pla
    tay
    pla
    tax
    pla
    rti

; ===== IRQ handler =====
irq:
    rti

; ===== wait_nmi - wait for next NMI and handle sprite 0 split =====
.proc _wait_nmi
    lda #$00
    sta nmi_ready
@wait:
    lda nmi_ready
    beq @wait

    ; Read controller
    jsr read_controller

    ; If not in gameplay state, skip sprite 0 split
    lda _game_state
    cmp #STATE_PLAY
    bne @done

    ; === Sprite 0 hit scroll split ===
    ; Wait for sprite 0 flag to clear (start of new frame)
@wait_clear:
    bit PPUSTATUS
    bvs @wait_clear

    ; Wait for sprite 0 hit
@wait_hit:
    bit PPUSTATUS
    bvc @wait_hit

    ; Small delay for HBlank timing
    ldx #2
@delay:
    dex
    bne @delay

    ; Now set the game scroll
    lda PPUSTATUS           ; reset latch
    lda #$00
    sta PPUSCROLL           ; X = 0
    lda _scroll_y
    sta PPUSCROLL           ; Y = game scroll

    lda #%10001000
    ora _scroll_y_hi        ; nametable select
    sta PPUCTRL

@done:
    rts
.endproc

; ===== ppu_oam_dma - trigger OAM DMA (called from C if needed) =====
.proc _ppu_oam_dma
    lda #$00
    sta OAMADDR
    lda #>OAM_BUF
    sta OAMDMA
    rts
.endproc

; ===== ppu_set_scroll - set scroll position (for non-split screens) =====
; void ppu_set_scroll(void);
.proc _ppu_set_scroll
    lda PPUSTATUS
    lda #$00
    sta PPUSCROLL
    lda _scroll_y
    sta PPUSCROLL
    lda #%10001000
    ora _scroll_y_hi
    sta PPUCTRL
    rts
.endproc

; ===== Read Controller =====
.proc read_controller
    ; Save previous
    lda _pad1
    sta _pad1_prev

    ; Strobe
    lda #$01
    sta JOY1
    lda #$00
    sta JOY1

    ; Read 8 buttons
    ldx #$08
    lda #$00
@loop:
    pha
    lda JOY1
    and #$03
    cmp #$01
    pla
    rol
    dex
    bne @loop
    sta _pad1

    ; Newly pressed
    eor _pad1_prev
    and _pad1
    sta _pad1_new
    rts
.endproc

; ===== Vectors =====
.segment "VECTORS"
    .word nmi
    .word reset
    .word irq
