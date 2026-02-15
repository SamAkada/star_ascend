;; =============================================================================
;; STAR ASCEND - Famicom Vertical Scrolling Shooter
;; =============================================================================

; ---------------------------------------------------------------------------
; iNES Header
; ---------------------------------------------------------------------------
.segment "HEADER"
    .byte "NES", $1A        ; Magic number
    .byte $02               ; 32KB PRG-ROM (2 x 16KB)
    .byte $01               ; 8KB CHR-ROM
    .byte $00               ; Flags 6: Horizontal mirroring, Mapper 0 (NROM)
    .byte $00               ; Flags 7: Mapper 0
    .byte $00, $00, $00, $00, $00, $00, $00, $00  ; Padding

; ---------------------------------------------------------------------------
; Constants
; ---------------------------------------------------------------------------

; PPU registers
PPUCTRL   = $2000
PPUMASK   = $2001
PPUSTATUS = $2002
OAMADDR   = $2003
OAMDATA   = $2004
PPUSCROLL = $2005
PPUADDR   = $2006
PPUDATA   = $2007
OAMDMA    = $4014

; APU registers
SQ1_VOL   = $4000
SQ1_SWEEP = $4001
SQ1_LO    = $4002
SQ1_HI    = $4003
SQ2_VOL   = $4004
SQ2_SWEEP = $4005
SQ2_LO    = $4006
SQ2_HI    = $4007
TRI_LINEAR= $4008
TRI_LO    = $400A
TRI_HI    = $400B
NOISE_VOL = $400C
NOISE_LO  = $400E
NOISE_HI  = $400F
DMC_FREQ  = $4010
DMC_RAW   = $4011
DMC_START = $4012
DMC_LEN   = $4013
SND_CHN   = $4015
JOY1      = $4016
JOY2      = $4017

; Controller bits
BUTTON_A      = %10000000
BUTTON_B      = %01000000
BUTTON_SELECT = %00100000
BUTTON_START  = %00010000
BUTTON_UP     = %00001000
BUTTON_DOWN   = %00000100
BUTTON_LEFT   = %00000010
BUTTON_RIGHT  = %00000001

; Game states
STATE_TITLE    = 0
STATE_PLAY     = 1
STATE_PAUSE    = 2
STATE_GAMEOVER = 3
STATE_CLEAR    = 4
STATE_STAGING  = 5

; Sprite tile IDs (in pattern table 1, $1000-$1FFF)
TILE_PLAYER_TL = $00
TILE_PLAYER_TR = $01
TILE_PLAYER_BL = $02
TILE_PLAYER_BR = $03
TILE_BULLET    = $04
TILE_ENEMY1    = $05
TILE_ENEMY2    = $06
TILE_ENEMY_BIG_TL = $07
TILE_ENEMY_BIG_TR = $08
TILE_ENEMY_BIG_BL = $09
TILE_ENEMY_BIG_BR = $0A
TILE_EXPLODE1  = $0B
TILE_EXPLODE2  = $0C
TILE_EXPLODE3  = $0D
TILE_ENEMY_BULLET = $0E
TILE_ITEM_P    = $0F
TILE_BOMB_ICON = $10
TILE_PLAYER2_TL = $11
TILE_PLAYER2_TR = $12
TILE_PLAYER2_BL = $13
TILE_PLAYER2_BR = $14
TILE_BULLET_W1 = $15
TILE_BULLET_W2 = $16
TILE_SPR0      = $17

; Max counts
MAX_BULLETS    = 6
MAX_ENEMIES    = 8
MAX_ENEMY_BULLETS = 12
MAX_EFFECTS    = 8

; Player constants
PLAYER_SPEED   = 2
PLAYER_START_X = 120
PLAYER_START_Y = 200
PLAYER_MIN_X   = 8
PLAYER_MAX_X   = 238
PLAYER_MIN_Y   = 24
PLAYER_MAX_Y   = 224
INVINCIBLE_TIME = 180
SHOT_COOLDOWN  = 6
BULLET_SPEED   = 4
BOMB_FLASH_TIME = 8

; Enemy constants
ENEMY_BULLET_SPEED = 2

; ---------------------------------------------------------------------------
; Zero Page Variables
; ---------------------------------------------------------------------------
.segment "ZEROPAGE"

; Temp vars
tmp1:           .res 1
tmp2:           .res 1
tmp3:           .res 1
tmp4:           .res 1
tmp5:           .res 1
tmp6:           .res 1

; Frame counter
frame_count:    .res 1
nmi_ready:      .res 1

; Controller
pad1:           .res 1
pad1_prev:      .res 1
pad1_new:       .res 1

; Game state
game_state:     .res 1
stage_num:      .res 1
stage_timer:    .res 1
lives:          .res 1
bombs:          .res 1
power_level:    .res 1
boss_active:    .res 1

; Scroll
scroll_y:       .res 1
scroll_y_hi:    .res 1   ; high byte for nametable select
scroll_sub:     .res 1   ; sub-pixel scroll
scroll_pos:     .res 2   ; 16-bit scroll position for enemy spawn

; Player
player_x:       .res 1
player_y:       .res 1
player_state:   .res 1   ; 0=alive, 1=exploding, 2=dead
player_timer:   .res 1   ; invincibility / explosion timer
shot_timer:     .res 1   ; cooldown between shots
bomb_flash:     .res 1   ; bomb flash effect timer
player_anim:    .res 1   ; animation frame

; Player bullets: x, y, active (3 bytes each x MAX_BULLETS)
pbullet_x:      .res MAX_BULLETS
pbullet_y:      .res MAX_BULLETS
pbullet_active: .res MAX_BULLETS
pbullet_type:   .res MAX_BULLETS  ; 0=center, 1=left, 2=right

; Enemies: x, y, type, hp, state, timer, pattern, dir (8 bytes each x MAX_ENEMIES)
enemy_x:        .res MAX_ENEMIES
enemy_y:        .res MAX_ENEMIES
enemy_type:     .res MAX_ENEMIES   ; 0=inactive, 1=scout, 2=fighter, 3=bomber
enemy_hp:       .res MAX_ENEMIES
enemy_state:    .res MAX_ENEMIES
enemy_timer:    .res MAX_ENEMIES
enemy_pattern:  .res MAX_ENEMIES
enemy_dir:      .res MAX_ENEMIES

; Enemy bullets
ebullet_x:      .res MAX_ENEMY_BULLETS
ebullet_y:      .res MAX_ENEMY_BULLETS
ebullet_vx:     .res MAX_ENEMY_BULLETS  ; signed velocity
ebullet_vy:     .res MAX_ENEMY_BULLETS
ebullet_active: .res MAX_ENEMY_BULLETS

; Effects (explosions etc)
effect_x:       .res MAX_EFFECTS
effect_y:       .res MAX_EFFECTS
effect_timer:   .res MAX_EFFECTS

; Score (BCD, 4 bytes = 8 digits, we use 7)
score:          .res 4
hiscore:        .res 4
score_changed:  .res 1

; Sound
sfx_id:         .res 1
sfx_timer:      .res 1
sfx_sq2_timer:  .res 1
sfx_noise_timer:.res 1

; Enemy spawn
spawn_ptr:      .res 2   ; pointer into spawn table
spawn_scroll:   .res 1   ; next spawn scroll position

; OAM index
oam_index:      .res 1

; BG update queue
bg_update_flag: .res 1
bg_update_addr: .res 2
bg_update_len:  .res 1

; Title screen
title_blink:    .res 1

; Star positions for parallax
star_y:         .res 8

; Extend tracking
extend_next:    .res 2   ; next score for 1UP (BCD)

; Boss
boss_hp:        .res 1
boss_x:         .res 1
boss_y:         .res 1
boss_timer:     .res 1
boss_phase:     .res 1
boss_dir:       .res 1

; ---------------------------------------------------------------------------
; OAM Buffer (page 2)
; ---------------------------------------------------------------------------
.segment "OAM"
oam_buf:        .res 256

; ---------------------------------------------------------------------------
; BSS (RAM $0300+)
; ---------------------------------------------------------------------------
.segment "BSS"
bg_queue:       .res 64   ; BG tile update queue
nametable_buf:  .res 32   ; temp buffer for row updates

; ---------------------------------------------------------------------------
; CODE
; ---------------------------------------------------------------------------
.segment "CODE"

; ===== RESET =====
.proc reset
    sei
    cld
    ldx #$40
    stx JOY2           ; disable APU frame IRQ
    ldx #$FF
    txs
    inx                 ; X = 0
    stx PPUCTRL         ; disable NMI
    stx PPUMASK         ; disable rendering
    stx DMC_FREQ        ; disable DMC IRQs

    ; Wait for first VBlank
    bit PPUSTATUS
@vblank1:
    bit PPUSTATUS
    bpl @vblank1

    ; Clear RAM
    lda #$00
    ldx #$00
@clear_ram:
    sta $0000, x
    sta $0100, x
    sta $0300, x
    sta $0400, x
    sta $0500, x
    sta $0600, x
    sta $0700, x
    inx
    bne @clear_ram

    ; Init OAM buffer - hide all sprites (Y = $FE)
    lda #$FE
    ldx #$00
@clear_oam:
    sta $0200, x
    inx
    bne @clear_oam

    ; Wait for second VBlank
@vblank2:
    bit PPUSTATUS
    bpl @vblank2

    ; Initialize game
    jsr init_game

    ; Enable NMI and rendering
    lda #%10001000      ; NMI on, sprites from $1000, BG from $0000
    sta PPUCTRL
    lda #%00011110      ; Show BG and sprites
    sta PPUMASK

    ; Main loop
@mainloop:
    lda #$00
    sta nmi_ready
@wait_nmi:
    lda nmi_ready
    beq @wait_nmi

    ; Process frame
    jsr read_controller
    jsr game_update

    jmp @mainloop
.endproc

; ===== NMI Handler =====
.proc nmi
    pha
    txa
    pha
    tya
    pha

    ; OAM DMA
    lda #$00
    sta OAMADDR
    lda #$02
    sta OAMDMA

    ; Check for bomb flash
    lda bomb_flash
    beq @no_flash
    dec bomb_flash
    lda bomb_flash
    cmp #BOMB_FLASH_TIME/2
    bcc @flash_off
    ; White flash - set all palette to white
    lda PPUSTATUS
    lda #$3F
    sta PPUADDR
    lda #$00
    sta PPUADDR
    ldx #$00
@flash_loop:
    lda #$30            ; white
    sta PPUDATA
    inx
    cpx #$20
    bne @flash_loop
    jmp @scroll
@flash_off:
@no_flash:
    ; Update palette if needed
    lda score_changed
    beq @skip_palette
    lda #$00
    sta score_changed
@skip_palette:

    ; Restore normal palette every frame (in case flash was active)
    lda bomb_flash
    bne @scroll
    lda PPUSTATUS
    lda #$3F
    sta PPUADDR
    lda #$00
    sta PPUADDR
    ldx #$00
@pal_loop:
    lda palette_data, x
    sta PPUDATA
    inx
    cpx #$20
    bne @pal_loop

@scroll:
    ; Set scroll
    lda PPUSTATUS        ; reset latch
    lda #$00
    sta PPUSCROLL        ; X scroll = 0
    lda scroll_y
    sta PPUSCROLL        ; Y scroll

    ; Set PPUCTRL with nametable select
    lda #%10001000       ; NMI on, sprites $1000, BG $0000
    ora scroll_y_hi     ; nametable select bit (bit 1 for Y)
    sta PPUCTRL

    ; Signal main loop
    lda #$01
    sta nmi_ready

    ; Increment frame counter
    inc frame_count

    pla
    tay
    pla
    tax
    pla
    rti
.endproc

; ===== IRQ =====
.proc irq
    rti
.endproc

; ===== Init Game =====
.proc init_game
    ; Set initial game state
    lda #STATE_TITLE
    sta game_state

    ; Load palette
    jsr load_palette

    ; Draw title screen
    jsr draw_title_screen

    ; Init high score
    lda #$00
    sta hiscore
    sta hiscore+1
    sta hiscore+2
    sta hiscore+3

    ; Init stars
    ldx #$00
@init_stars:
    txa
    asl
    asl
    asl
    asl
    asl                 ; x * 32
    clc
    adc #30
    sta star_y, x
    inx
    cpx #8
    bne @init_stars

    rts
.endproc

; ===== Load Palette =====
.proc load_palette
    lda PPUSTATUS        ; reset latch
    lda #$3F
    sta PPUADDR
    lda #$00
    sta PPUADDR

    ldx #$00
@loop:
    lda palette_data, x
    sta PPUDATA
    inx
    cpx #$20
    bne @loop
    rts
.endproc

; ===== Read Controller =====
.proc read_controller
    ; Save previous state
    lda pad1
    sta pad1_prev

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
    sta pad1

    ; Compute newly pressed buttons
    lda pad1
    eor pad1_prev
    and pad1
    sta pad1_new
    rts
.endproc

; ===== Game Update =====
.proc game_update
    lda game_state
    cmp #STATE_TITLE
    beq @title
    cmp #STATE_PLAY
    beq @play
    cmp #STATE_PAUSE
    beq @pause
    cmp #STATE_GAMEOVER
    beq @gameover
    cmp #STATE_STAGING
    beq @staging
    rts

@title:
    jsr update_title
    rts
@play:
    jsr update_play
    rts
@pause:
    jsr update_pause
    rts
@gameover:
    jsr update_gameover
    rts
@staging:
    jsr update_staging
    rts
.endproc

; ===== Title Screen =====
.proc update_title
    ; Blink "PRESS START"
    inc title_blink

    ; Check START
    lda pad1_new
    and #BUTTON_START
    beq @no_start

    ; Start game
    jsr start_new_game
    rts

@no_start:
    ; Build OAM for title (just hide all sprites)
    jsr clear_oam
    rts
.endproc

; ===== Start New Game =====
.proc start_new_game
    ; Init player
    lda #PLAYER_START_X
    sta player_x
    lda #PLAYER_START_Y
    sta player_y
    lda #$00
    sta player_state
    sta player_timer
    sta shot_timer
    sta player_anim
    sta bomb_flash
    sta boss_active

    ; Init score
    lda #$00
    sta score
    sta score+1
    sta score+2
    sta score+3

    ; Lives and bombs
    lda #3
    sta lives
    sta bombs

    ; Power level
    lda #1
    sta power_level

    ; Stage
    lda #1
    sta stage_num

    ; Scroll
    lda #$00
    sta scroll_y
    sta scroll_y_hi
    sta scroll_sub
    sta scroll_pos
    sta scroll_pos+1

    ; Clear entities
    jsr clear_all_entities

    ; Extend
    lda #$50
    sta extend_next
    lda #$00
    sta extend_next+1

    ; Set up spawn pointer
    lda #<spawn_table_stage1
    sta spawn_ptr
    lda #>spawn_table_stage1
    sta spawn_ptr+1

    ; Read first spawn scroll position
    ldy #$00
    lda (spawn_ptr), y
    sta spawn_scroll

    ; Draw game screen
    jsr draw_game_screen

    ; Set state
    lda #STATE_STAGING
    sta game_state
    lda #120            ; 2 seconds
    sta stage_timer

    rts
.endproc

; ===== Stage Intro =====
.proc update_staging
    dec stage_timer
    bne @not_done

    ; Start gameplay
    lda #STATE_PLAY
    sta game_state
@not_done:
    jsr clear_oam
    rts
.endproc

; ===== Pause =====
.proc update_pause
    lda pad1_new
    and #BUTTON_START
    beq @no_unpause
    lda #STATE_PLAY
    sta game_state
@no_unpause:
    rts
.endproc

; ===== Game Over =====
.proc update_gameover
    jsr clear_oam

    lda pad1_new
    and #BUTTON_START
    beq @no_restart

    ; Back to title
    lda #STATE_TITLE
    sta game_state
    jsr draw_title_screen
@no_restart:
    rts
.endproc

; ===== Main Gameplay Update =====
.proc update_play
    ; Check pause
    lda pad1_new
    and #BUTTON_START
    beq @no_pause
    lda #STATE_PAUSE
    sta game_state
    rts
@no_pause:

    ; Update scroll
    jsr update_scroll

    ; Update player
    jsr update_player

    ; Update player bullets
    jsr update_player_bullets

    ; Check enemy spawns
    jsr check_enemy_spawn

    ; Update enemies
    jsr update_enemies

    ; Update enemy bullets
    jsr update_enemy_bullets

    ; Collision detection
    jsr check_collisions

    ; Update effects
    jsr update_effects

    ; Build OAM
    jsr build_oam

    ; Update stars (BG simulation with sprites)
    ; jsr update_stars  ; handled in build_oam

    rts
.endproc

; ===== Update Scroll =====
.proc update_scroll
    ; Don't scroll during boss
    lda boss_active
    bne @done

    ; Increment scroll (1 pixel per frame)
    lda scroll_y
    sec
    sbc #1              ; scroll up = decrease Y
    sta scroll_y

    ; Handle wrap-around at 240
    cmp #$FF
    bne @no_wrap
    lda #239
    sta scroll_y
    ; Toggle nametable
    lda scroll_y_hi
    eor #$02
    sta scroll_y_hi
@no_wrap:

    ; Update 16-bit scroll position
    inc scroll_pos
    bne @done
    inc scroll_pos+1

@done:
    rts
.endproc

; ===== Update Player =====
.proc update_player
    ; Check if dead/exploding
    lda player_state
    cmp #1
    bne @not_exploding
    jmp @exploding
@not_exploding:
    cmp #2
    bne @not_dead
    jmp @dead
@not_dead:

    ; Handle invincibility timer
    lda player_timer
    beq @no_timer
    dec player_timer
@no_timer:

    ; Movement
    lda pad1
    and #BUTTON_UP
    beq @no_up
    lda player_y
    cmp #PLAYER_MIN_Y
    bcc @no_up
    sec
    sbc #PLAYER_SPEED
    sta player_y
@no_up:

    lda pad1
    and #BUTTON_DOWN
    beq @no_down
    lda player_y
    cmp #PLAYER_MAX_Y
    bcs @no_down
    clc
    adc #PLAYER_SPEED
    sta player_y
@no_down:

    lda pad1
    and #BUTTON_LEFT
    beq @no_left
    lda player_x
    cmp #PLAYER_MIN_X
    bcc @no_left
    sec
    sbc #PLAYER_SPEED
    sta player_x
@no_left:

    lda pad1
    and #BUTTON_RIGHT
    beq @no_right
    lda player_x
    cmp #PLAYER_MAX_X
    bcs @no_right
    clc
    adc #PLAYER_SPEED
    sta player_x
@no_right:

    ; Shooting
    lda shot_timer
    beq @can_shoot
    dec shot_timer
    jmp @no_shoot
@can_shoot:
    lda pad1
    and #BUTTON_A
    beq @no_shoot
    jsr fire_bullet
    lda #SHOT_COOLDOWN
    sta shot_timer
    ; Play shoot SFX
    lda #1
    sta sfx_id
    jsr play_sfx
@no_shoot:

    ; Bomb
    lda pad1_new
    and #BUTTON_B
    beq @no_bomb
    lda bombs
    beq @no_bomb
    jsr use_bomb
@no_bomb:

    ; Animation
    inc player_anim
    rts

@exploding:
    dec player_timer
    bne @still_exploding
    ; Check lives
    dec lives
    bmi @game_over      ; lives went negative
    ; Respawn
    lda #PLAYER_START_X
    sta player_x
    lda #PLAYER_START_Y
    sta player_y
    lda #$00
    sta player_state
    lda #INVINCIBLE_TIME
    sta player_timer
    ; Decrease power level
    lda power_level
    cmp #1
    beq @no_power_dec
    dec power_level
@no_power_dec:
    rts

@still_exploding:
    rts

@dead:
    rts

@game_over:
    lda #$00
    sta lives
    lda #STATE_GAMEOVER
    sta game_state
    jsr draw_gameover_screen
    rts
.endproc

; ===== Fire Bullet =====
.proc fire_bullet
    ; Find free bullet slot
    ldx #$00
@find_slot:
    lda pbullet_active, x
    beq @found
    inx
    cpx #MAX_BULLETS
    bne @find_slot
    rts                 ; no free slot

@found:
    ; Center bullet
    lda #$01
    sta pbullet_active, x
    lda #$00
    sta pbullet_type, x
    lda player_x
    sta pbullet_x, x
    lda player_y
    sec
    sbc #$08
    sta pbullet_y, x

    ; Check power level for wide shot
    lda power_level
    cmp #2
    bcc @done           ; level 1, single shot only

    ; Fire left bullet
    jsr @find_next_slot
    bcs @done           ; no slot
    lda #$01
    sta pbullet_active, x
    sta pbullet_type, x ; type 1 = left
    lda player_x
    sec
    sbc #6
    sta pbullet_x, x
    lda player_y
    sec
    sbc #4
    sta pbullet_y, x

    ; Fire right bullet
    jsr @find_next_slot
    bcs @done           ; no slot
    lda #$01
    sta pbullet_active, x
    lda #$02
    sta pbullet_type, x ; type 2 = right
    lda player_x
    clc
    adc #6
    sta pbullet_x, x
    lda player_y
    sec
    sbc #4
    sta pbullet_y, x

@done:
    rts

@find_next_slot:
    ldx #$00
@fns_loop:
    lda pbullet_active, x
    beq @fns_found
    inx
    cpx #MAX_BULLETS
    bne @fns_loop
    sec                 ; not found
    rts
@fns_found:
    clc                 ; found
    rts
.endproc

; ===== Use Bomb =====
.proc use_bomb
    dec bombs

    ; Flash effect
    lda #BOMB_FLASH_TIME
    sta bomb_flash

    ; Kill all enemy bullets
    ldx #$00
@clear_ebullets:
    lda #$00
    sta ebullet_active, x
    inx
    cpx #MAX_ENEMY_BULLETS
    bne @clear_ebullets

    ; Damage all enemies
    ldx #$00
@damage_enemies:
    lda enemy_type, x
    beq @next_enemy
    ; Deal 3 damage to each enemy
    lda enemy_hp, x
    sec
    sbc #3
    bcc @kill_enemy
    beq @kill_enemy
    sta enemy_hp, x
    jmp @next_enemy
@kill_enemy:
    jsr kill_enemy_x
@next_enemy:
    inx
    cpx #MAX_ENEMIES
    bne @damage_enemies

    ; Damage boss if active
    lda boss_active
    beq @no_boss
    lda boss_hp
    sec
    sbc #5
    bcc @boss_dead
    beq @boss_dead
    sta boss_hp
    jmp @no_boss
@boss_dead:
    lda #$00
    sta boss_active
    sta boss_hp
    ; Add score
    lda #$00
    sta tmp1
    lda #$10            ; 10000 BCD
    sta tmp2
    jsr add_score_bcd
@no_boss:

    ; Play bomb SFX
    lda #5
    sta sfx_id
    jsr play_sfx

    rts
.endproc

; ===== Update Player Bullets =====
.proc update_player_bullets
    ldx #$00
@loop:
    lda pbullet_active, x
    beq @next

    ; Move up
    lda pbullet_y, x
    sec
    sbc #BULLET_SPEED
    sta pbullet_y, x

    ; Check if off screen
    cmp #$04
    bcs @next
    lda #$00
    sta pbullet_active, x

@next:
    inx
    cpx #MAX_BULLETS
    bne @loop
    rts
.endproc

; ===== Check Enemy Spawn =====
.proc check_enemy_spawn
    lda boss_active
    bne @done

@check_loop:
    ; Compare scroll position with next spawn time
    lda scroll_pos
    cmp spawn_scroll
    bcc @done           ; not time yet

    ; Check for end marker
    lda spawn_scroll
    cmp #$FF
    bne @do_spawn

    ; Stage end -> boss
    lda #$01
    sta boss_active
    lda #80             ; boss HP
    sta boss_hp
    lda #120
    sta boss_x
    lda #40
    sta boss_y
    lda #$00
    sta boss_timer
    sta boss_phase
    sta boss_dir
    jmp @done

@do_spawn:
    ; Read spawn entry
    ldy #$01
    lda (spawn_ptr), y  ; enemy type
    sta tmp1
    iny
    lda (spawn_ptr), y  ; X position
    sta tmp2
    iny
    lda (spawn_ptr), y  ; Y position
    sta tmp3
    iny
    lda (spawn_ptr), y  ; pattern
    sta tmp4

    ; Find free enemy slot
    jsr spawn_enemy

    ; Advance pointer (5 bytes per entry)
    lda spawn_ptr
    clc
    adc #5
    sta spawn_ptr
    lda spawn_ptr+1
    adc #$00
    sta spawn_ptr+1

    ; Read next spawn scroll position
    ldy #$00
    lda (spawn_ptr), y
    sta spawn_scroll

    jmp @check_loop

@done:
    rts
.endproc

; ===== Spawn Enemy =====
.proc spawn_enemy
    ; tmp1=type, tmp2=x, tmp3=y, tmp4=pattern
    ldx #$00
@find:
    lda enemy_type, x
    beq @found
    inx
    cpx #MAX_ENEMIES
    bne @find
    rts                 ; no free slot

@found:
    lda tmp1
    sta enemy_type, x
    lda tmp2
    sta enemy_x, x
    lda tmp3
    sta enemy_y, x
    lda tmp4
    sta enemy_pattern, x
    lda #$00
    sta enemy_state, x
    sta enemy_timer, x
    sta enemy_dir, x

    ; Set HP based on type
    lda tmp1
    cmp #1              ; scout
    bne @not_scout
    lda #1
    jmp @set_hp
@not_scout:
    cmp #2              ; fighter
    bne @not_fighter
    lda #1
    jmp @set_hp
@not_fighter:
    cmp #3              ; bomber
    bne @not_bomber
    lda #3
    jmp @set_hp
@not_bomber:
    lda #2              ; default
@set_hp:
    sta enemy_hp, x
    rts
.endproc

; ===== Update Enemies =====
.proc update_enemies
    ; Update boss first
    lda boss_active
    beq @no_boss
    jsr update_boss
@no_boss:

    ldx #$00
@loop:
    lda enemy_type, x
    beq @next

    ; Move enemy based on type/pattern
    jsr move_enemy

    ; Check if off screen (below)
    lda enemy_y, x
    cmp #240
    bcc @on_screen
    ; Deactivate
    lda #$00
    sta enemy_type, x
    jmp @next

@on_screen:
    ; Enemy shooting (fighters and bombers)
    lda enemy_type, x
    cmp #2
    bcc @next           ; scouts don't shoot
    inc enemy_timer, x
    lda enemy_timer, x
    and #$3F            ; shoot every 64 frames
    bne @next
    jsr enemy_fire

@next:
    inx
    cpx #MAX_ENEMIES
    bne @loop
    rts
.endproc

; ===== Move Enemy =====
.proc move_enemy
    ; Pattern-based movement
    lda enemy_pattern, x
    cmp #0              ; straight down
    beq @pattern0
    cmp #1              ; sine wave
    beq @pattern1
    cmp #2              ; swoop from left
    beq @pattern2
    cmp #3              ; swoop from right
    beq @pattern3
    jmp @pattern0       ; default

@pattern0:
    ; Straight down
    lda enemy_y, x
    clc
    adc #1
    sta enemy_y, x
    rts

@pattern1:
    ; Down + sine wave (simplified: zigzag)
    lda enemy_y, x
    clc
    adc #1
    sta enemy_y, x

    inc enemy_state, x
    lda enemy_state, x
    and #$1F
    cmp #$10
    bcc @sine_right
    ; Move left
    lda enemy_x, x
    sec
    sbc #1
    sta enemy_x, x
    rts
@sine_right:
    lda enemy_x, x
    clc
    adc #1
    sta enemy_x, x
    rts

@pattern2:
    ; Diagonal from left, then straight down
    lda enemy_y, x
    clc
    adc #1
    sta enemy_y, x
    lda enemy_state, x
    cmp #30
    bcs @p2_straight
    inc enemy_state, x
    lda enemy_x, x
    clc
    adc #1
    sta enemy_x, x
@p2_straight:
    rts

@pattern3:
    ; Diagonal from right, then straight down
    lda enemy_y, x
    clc
    adc #1
    sta enemy_y, x
    lda enemy_state, x
    cmp #30
    bcs @p3_straight
    inc enemy_state, x
    lda enemy_x, x
    sec
    sbc #1
    sta enemy_x, x
@p3_straight:
    rts
.endproc

; ===== Enemy Fire =====
.proc enemy_fire
    ; Find free enemy bullet slot
    stx tmp5            ; save enemy index
    ldx #$00
@find:
    lda ebullet_active, x
    beq @found
    inx
    cpx #MAX_ENEMY_BULLETS
    bne @find
    ldx tmp5
    rts                 ; no slot

@found:
    lda #$01
    sta ebullet_active, x

    ; Set position from enemy
    ldy tmp5
    lda enemy_x, y
    sta ebullet_x, x
    lda enemy_y, y
    clc
    adc #8
    sta ebullet_y, x

    ; Aim at player (simplified: just go down, slightly toward player)
    lda #$00
    sta ebullet_vx, x
    lda #ENEMY_BULLET_SPEED
    sta ebullet_vy, x

    ; Simple aim: if player is left, vx = -1, right = +1
    lda enemy_x, y
    cmp player_x
    beq @aim_done
    bcs @aim_left
    lda #$01
    sta ebullet_vx, x
    jmp @aim_done
@aim_left:
    lda #$FF            ; -1
    sta ebullet_vx, x
@aim_done:
    ldx tmp5            ; restore enemy index
    rts
.endproc

; ===== Update Boss =====
.proc update_boss
    lda boss_active
    beq @done

    inc boss_timer

    ; Move boss left/right
    lda boss_dir
    bne @move_left
    ; Move right
    lda boss_x
    clc
    adc #1
    sta boss_x
    cmp #200
    bcc @move_done
    lda #1
    sta boss_dir
    jmp @move_done
@move_left:
    lda boss_x
    sec
    sbc #1
    sta boss_x
    cmp #40
    bcs @move_done
    lda #0
    sta boss_dir
@move_done:

    ; Boss shooting
    lda boss_timer
    and #$1F            ; every 32 frames
    bne @done

    ; Fire 3 bullets
    jsr boss_fire

@done:
    rts
.endproc

; ===== Boss Fire =====
.proc boss_fire
    ; Fire center bullet
    ldx #$00
@find1:
    lda ebullet_active, x
    beq @found1
    inx
    cpx #MAX_ENEMY_BULLETS
    bne @find1
    rts
@found1:
    lda #$01
    sta ebullet_active, x
    lda boss_x
    sta ebullet_x, x
    lda boss_y
    clc
    adc #32
    sta ebullet_y, x
    lda #$00
    sta ebullet_vx, x
    lda #3
    sta ebullet_vy, x

    ; Fire left bullet
    inx
    cpx #MAX_ENEMY_BULLETS
    bcs @done
    lda ebullet_active, x
    bne @done
    lda #$01
    sta ebullet_active, x
    lda boss_x
    sec
    sbc #10
    sta ebullet_x, x
    lda boss_y
    clc
    adc #28
    sta ebullet_y, x
    lda #$FF            ; -1
    sta ebullet_vx, x
    lda #2
    sta ebullet_vy, x

    ; Fire right bullet
    inx
    cpx #MAX_ENEMY_BULLETS
    bcs @done
    lda ebullet_active, x
    bne @done
    lda #$01
    sta ebullet_active, x
    lda boss_x
    clc
    adc #10
    sta ebullet_x, x
    lda boss_y
    clc
    adc #28
    sta ebullet_y, x
    lda #$01
    sta ebullet_vx, x
    lda #2
    sta ebullet_vy, x

@done:
    rts
.endproc

; ===== Update Enemy Bullets =====
.proc update_enemy_bullets
    ldx #$00
@loop:
    lda ebullet_active, x
    beq @next

    ; Move X (signed)
    lda ebullet_vx, x
    bmi @neg_vx
    ; Positive VX
    clc
    adc ebullet_x, x
    sta ebullet_x, x
    jmp @move_y
@neg_vx:
    clc
    adc ebullet_x, x
    sta ebullet_x, x
    ; Check underflow (went past left)
    cmp #$F0
    bcc @move_y
    lda #$00
    sta ebullet_active, x
    jmp @next

@move_y:
    lda ebullet_y, x
    clc
    adc ebullet_vy, x
    sta ebullet_y, x

    ; Check bounds
    cmp #240
    bcc @next
    lda #$00
    sta ebullet_active, x

@next:
    inx
    cpx #MAX_ENEMY_BULLETS
    bne @loop
    rts
.endproc

; ===== Check Collisions =====
.proc check_collisions
    ; Skip if player is dead/exploding
    lda player_state
    bne @skip_player_hit

    ; 1. Player bullets vs enemies
    jsr collision_pbullets_enemies

    ; 2. Player bullets vs boss
    lda boss_active
    beq @no_boss_col
    jsr collision_pbullets_boss
@no_boss_col:

    ; 3. Enemy bullets vs player (only if not invincible)
    lda player_timer
    bne @skip_player_hit
    jsr collision_ebullets_player

    ; 4. Enemy body vs player
    lda player_timer
    bne @skip_player_hit
    jsr collision_enemies_player

@skip_player_hit:
    rts
.endproc

; ===== Collision: Player Bullets vs Enemies =====
.proc collision_pbullets_enemies
    ldx #$00            ; bullet index
@bullet_loop:
    lda pbullet_active, x
    beq @next_bullet

    ldy #$00            ; enemy index
@enemy_loop:
    lda enemy_type, y
    beq @next_enemy

    ; AABB check
    ; |bx - ex| < 8 AND |by - ey| < 8
    lda pbullet_x, x
    sec
    sbc enemy_x, y
    bcs @pos_dx
    eor #$FF
    clc
    adc #$01
@pos_dx:
    cmp #10
    bcs @next_enemy

    lda pbullet_y, x
    sec
    sbc enemy_y, y
    bcs @pos_dy
    eor #$FF
    clc
    adc #$01
@pos_dy:
    cmp #10
    bcs @next_enemy

    ; Hit! Deactivate bullet
    lda #$00
    sta pbullet_active, x

    ; Damage enemy
    lda enemy_hp, y
    sec
    sbc #1
    sta enemy_hp, y
    bne @enemy_alive

    ; Enemy destroyed
    stx tmp6
    tya
    tax
    jsr kill_enemy_x
    ldx tmp6
    jmp @next_bullet    ; bullet used up

@enemy_alive:
    ; Hit SFX
    lda #1
    sta sfx_id
    jsr play_sfx
    jmp @next_bullet

@next_enemy:
    iny
    cpy #MAX_ENEMIES
    bne @enemy_loop

@next_bullet:
    inx
    cpx #MAX_BULLETS
    bne @bullet_loop
    rts
.endproc

; ===== Collision: Player Bullets vs Boss =====
.proc collision_pbullets_boss
    ldx #$00
@loop:
    lda pbullet_active, x
    beq @next

    ; AABB with boss (larger hitbox: 24x32)
    lda pbullet_x, x
    sec
    sbc boss_x
    bcs @pos_dx
    eor #$FF
    clc
    adc #$01
@pos_dx:
    cmp #20
    bcs @next

    lda pbullet_y, x
    sec
    sbc boss_y
    bcs @pos_dy
    eor #$FF
    clc
    adc #$01
@pos_dy:
    cmp #24
    bcs @next

    ; Hit boss
    lda #$00
    sta pbullet_active, x
    dec boss_hp
    bne @boss_alive

    ; Boss destroyed!
    lda #$00
    sta boss_active
    ; Spawn explosion effects
    jsr spawn_effect_at_boss
    ; Add score (10000 in BCD = $01 $00 $00)
    lda #$00
    sta tmp1
    lda #$00
    sta tmp2
    lda #$01
    jsr add_score_raw
    ; Play SFX
    lda #6
    sta sfx_id
    jsr play_sfx
    ; Clear stage
    lda #STATE_CLEAR
    sta game_state
    lda #180
    sta stage_timer
    rts

@boss_alive:
    ; Hit SFX
    lda #1
    sta sfx_id
    jsr play_sfx

@next:
    inx
    cpx #MAX_BULLETS
    bne @loop
    rts
.endproc

; ===== Collision: Enemy Bullets vs Player =====
.proc collision_ebullets_player
    ldx #$00
@loop:
    lda ebullet_active, x
    beq @next

    ; AABB (player hitbox 8x8)
    lda ebullet_x, x
    sec
    sbc player_x
    bcs @pos_dx
    eor #$FF
    clc
    adc #$01
@pos_dx:
    cmp #6
    bcs @next

    lda ebullet_y, x
    sec
    sbc player_y
    bcs @pos_dy
    eor #$FF
    clc
    adc #$01
@pos_dy:
    cmp #6
    bcs @next

    ; Hit player!
    lda #$00
    sta ebullet_active, x
    jsr player_hit
    rts

@next:
    inx
    cpx #MAX_ENEMY_BULLETS
    bne @loop
    rts
.endproc

; ===== Collision: Enemies vs Player =====
.proc collision_enemies_player
    ldx #$00
@loop:
    lda enemy_type, x
    beq @next

    lda enemy_x, x
    sec
    sbc player_x
    bcs @pos_dx
    eor #$FF
    clc
    adc #$01
@pos_dx:
    cmp #10
    bcs @next

    lda enemy_y, x
    sec
    sbc player_y
    bcs @pos_dy
    eor #$FF
    clc
    adc #$01
@pos_dy:
    cmp #10
    bcs @next

    ; Hit! Kill enemy and player
    jsr kill_enemy_x
    jsr player_hit
    rts

@next:
    inx
    cpx #MAX_ENEMIES
    bne @loop
    rts
.endproc

; ===== Player Hit =====
.proc player_hit
    lda #1              ; exploding state
    sta player_state
    lda #60             ; explosion duration
    sta player_timer
    ; Spawn explosion effect at player
    jsr spawn_effect_at_player
    ; SFX
    lda #3
    sta sfx_id
    jsr play_sfx
    rts
.endproc

; ===== Kill Enemy (index in X) =====
.proc kill_enemy_x
    ; Add score based on type
    lda enemy_type, x
    cmp #1
    bne @not_scout
    ; 100 points (BCD: $01 $00)
    lda #$00
    sta tmp1
    lda #$01
    sta tmp2
    jsr add_score_bcd
    jmp @spawn_effect
@not_scout:
    cmp #2
    bne @not_fighter
    ; 200 points
    lda #$00
    sta tmp1
    lda #$02
    sta tmp2
    jsr add_score_bcd
    jmp @spawn_effect
@not_fighter:
    ; 500 points
    lda #$00
    sta tmp1
    lda #$05
    sta tmp2
    jsr add_score_bcd

@spawn_effect:
    ; Spawn explosion
    lda enemy_x, x
    sta tmp3
    lda enemy_y, x
    sta tmp4
    jsr spawn_effect_at_tmp34

    ; Deactivate enemy
    lda #$00
    sta enemy_type, x

    ; SFX
    lda #2
    sta sfx_id
    jsr play_sfx
    rts
.endproc

; ===== Add Score (BCD) =====
; tmp1 = low BCD byte, tmp2 = high BCD byte (e.g., $05 $00 = 500)
.proc add_score_bcd
    sed
    lda score
    clc
    adc tmp1
    sta score
    lda score+1
    adc tmp2
    sta score+1
    lda score+2
    adc #$00
    sta score+2
    lda score+3
    adc #$00
    sta score+3
    cld

    lda #$01
    sta score_changed
    rts
.endproc

; ===== Add Score Raw (for large amounts) =====
; A = score+2, tmp2 = score+1, tmp1 = score+0
.proc add_score_raw
    sta tmp3
    sed
    lda score
    clc
    adc tmp1
    sta score
    lda score+1
    adc tmp2
    sta score+1
    lda score+2
    adc tmp3
    sta score+2
    lda score+3
    adc #$00
    sta score+3
    cld

    lda #$01
    sta score_changed
    rts
.endproc

; ===== Spawn Effect =====
.proc spawn_effect_at_player
    lda player_x
    sta tmp3
    lda player_y
    sta tmp4
    jmp spawn_effect_at_tmp34
.endproc

.proc spawn_effect_at_boss
    lda boss_x
    sta tmp3
    lda boss_y
    clc
    adc #16
    sta tmp4
    jmp spawn_effect_at_tmp34
.endproc

.proc spawn_effect_at_tmp34
    ; tmp3=x, tmp4=y
    ldx #$00
@find:
    lda effect_timer, x
    beq @found
    inx
    cpx #MAX_EFFECTS
    bne @find
    rts
@found:
    lda tmp3
    sta effect_x, x
    lda tmp4
    sta effect_y, x
    lda #16             ; 16 frames of explosion
    sta effect_timer, x
    rts
.endproc

; ===== Update Effects =====
.proc update_effects
    ldx #$00
@loop:
    lda effect_timer, x
    beq @next
    dec effect_timer, x
@next:
    inx
    cpx #MAX_EFFECTS
    bne @loop
    rts
.endproc

; ===== Clear OAM =====
.proc clear_oam
    lda #$FE
    ldx #$00
@loop:
    sta oam_buf, x
    inx
    bne @loop
    rts
.endproc

; ===== Build OAM =====
.proc build_oam
    jsr clear_oam

    lda #$00
    sta oam_index

    ; Draw player (if alive or invincible flashing)
    lda player_state
    cmp #1
    bne @not_exploding_oam
    jmp @draw_explosion_player
@not_exploding_oam:
    cmp #2
    bne @not_dead_oam
    jmp @skip_player
@not_dead_oam:

    ; If invincible, flash (skip every other frame)
    lda player_timer
    beq @draw_player
    lda frame_count
    and #$02
    bne @not_dead_oam2
    jmp @draw_player
@not_dead_oam2:
    jmp @skip_player

@draw_player:
    ; 2x2 sprite (16x16)
    ldx oam_index

    ; Top-left
    lda player_y
    sec
    sbc #8
    sta oam_buf, x      ; Y
    lda player_anim
    and #$08
    beq @anim_frame1
    lda #TILE_PLAYER2_TL
    jmp @set_tl
@anim_frame1:
    lda #TILE_PLAYER_TL
@set_tl:
    sta oam_buf+1, x    ; tile
    lda #$00             ; palette 0, no flip
    sta oam_buf+2, x    ; attributes
    lda player_x
    sec
    sbc #8
    sta oam_buf+3, x    ; X

    ; Top-right
    lda player_y
    sec
    sbc #8
    sta oam_buf+4, x
    lda player_anim
    and #$08
    beq @anim_frame1_tr
    lda #TILE_PLAYER2_TR
    jmp @set_tr
@anim_frame1_tr:
    lda #TILE_PLAYER_TR
@set_tr:
    sta oam_buf+5, x
    lda #$00
    sta oam_buf+6, x
    lda player_x
    sta oam_buf+7, x

    ; Bottom-left
    lda player_y
    sta oam_buf+8, x
    lda player_anim
    and #$08
    beq @anim_frame1_bl
    lda #TILE_PLAYER2_BL
    jmp @set_bl
@anim_frame1_bl:
    lda #TILE_PLAYER_BL
@set_bl:
    sta oam_buf+9, x
    lda #$00
    sta oam_buf+10, x
    lda player_x
    sec
    sbc #8
    sta oam_buf+11, x

    ; Bottom-right
    lda player_y
    sta oam_buf+12, x
    lda player_anim
    and #$08
    beq @anim_frame1_br
    lda #TILE_PLAYER2_BR
    jmp @set_br
@anim_frame1_br:
    lda #TILE_PLAYER_BR
@set_br:
    sta oam_buf+13, x
    lda #$00
    sta oam_buf+14, x
    lda player_x
    sta oam_buf+15, x

    txa
    clc
    adc #16
    sta oam_index
    jmp @skip_player

@draw_explosion_player:
    ; Draw explosion sprite at player position
    ldx oam_index
    lda player_y
    sec
    sbc #4
    sta oam_buf, x
    lda player_timer
    cmp #40
    bcs @exp_frame1
    cmp #20
    bcs @exp_frame2
    lda #TILE_EXPLODE3
    jmp @exp_set
@exp_frame1:
    lda #TILE_EXPLODE1
    jmp @exp_set
@exp_frame2:
    lda #TILE_EXPLODE2
@exp_set:
    sta oam_buf+1, x
    lda #$01             ; palette 1 (red)
    sta oam_buf+2, x
    lda player_x
    sec
    sbc #4
    sta oam_buf+3, x
    txa
    clc
    adc #4
    sta oam_index

@skip_player:

    ; Draw player bullets
    ldx #$00
@bullet_loop:
    lda pbullet_active, x
    beq @next_bullet

    ldy oam_index
    lda pbullet_y, x
    sec
    sbc #4
    sta oam_buf, y
    lda #TILE_BULLET
    sta oam_buf+1, y
    lda #$02             ; palette 2 (yellow)
    sta oam_buf+2, y
    lda pbullet_x, x
    sec
    sbc #4
    sta oam_buf+3, y

    tya
    clc
    adc #4
    sta oam_index

@next_bullet:
    inx
    cpx #MAX_BULLETS
    bne @bullet_loop

    ; Draw enemies
    ldx #$00
@enemy_loop:
    lda enemy_type, x
    beq @next_enemy

    ldy oam_index
    cpy #$F0             ; safety check
    bcs @enemy_done

    lda enemy_y, x
    sec
    sbc #4
    sta oam_buf, y

    ; Choose tile based on type
    lda enemy_type, x
    cmp #1
    bne @not_scout_spr
    lda #TILE_ENEMY1
    jmp @set_enemy_tile
@not_scout_spr:
    cmp #2
    bne @not_fighter_spr
    lda #TILE_ENEMY2
    jmp @set_enemy_tile
@not_fighter_spr:
    lda #TILE_ENEMY_BIG_TL

@set_enemy_tile:
    sta oam_buf+1, y
    lda #$01             ; palette 1 (red)
    sta oam_buf+2, y
    lda enemy_x, x
    sec
    sbc #4
    sta oam_buf+3, y

    tya
    clc
    adc #4
    sta oam_index

    ; For bomber (type 3), draw additional sprites
    lda enemy_type, x
    cmp #3
    bne @next_enemy
    ldy oam_index
    cpy #$F0
    bcs @next_enemy

    lda enemy_y, x
    sec
    sbc #4
    sta oam_buf, y
    lda #TILE_ENEMY_BIG_TR
    sta oam_buf+1, y
    lda #$01
    sta oam_buf+2, y
    lda enemy_x, x
    clc
    adc #4
    sta oam_buf+3, y

    tya
    clc
    adc #4
    sta oam_index

@next_enemy:
    inx
    cpx #MAX_ENEMIES
    bne @enemy_loop
@enemy_done:

    ; Draw boss
    lda boss_active
    beq @no_boss

    ldy oam_index
    ; Boss is 4 sprites (2x2)
    ; TL
    lda boss_y
    sta oam_buf, y
    lda #TILE_ENEMY_BIG_TL
    sta oam_buf+1, y
    lda #$01
    sta oam_buf+2, y
    lda boss_x
    sec
    sbc #8
    sta oam_buf+3, y
    ; TR
    lda boss_y
    sta oam_buf+4, y
    lda #TILE_ENEMY_BIG_TR
    sta oam_buf+5, y
    lda #$01
    sta oam_buf+6, y
    lda boss_x
    sta oam_buf+7, y
    ; BL
    lda boss_y
    clc
    adc #8
    sta oam_buf+8, y
    lda #TILE_ENEMY_BIG_BL
    sta oam_buf+9, y
    lda #$01
    sta oam_buf+10, y
    lda boss_x
    sec
    sbc #8
    sta oam_buf+11, y
    ; BR
    lda boss_y
    clc
    adc #8
    sta oam_buf+12, y
    lda #TILE_ENEMY_BIG_BR
    sta oam_buf+13, y
    lda #$01
    sta oam_buf+14, y
    lda boss_x
    sta oam_buf+15, y

    tya
    clc
    adc #16
    sta oam_index
@no_boss:

    ; Draw enemy bullets
    ldx #$00
@ebullet_loop:
    lda ebullet_active, x
    beq @next_ebullet

    ldy oam_index
    cpy #$F0
    bcs @ebullet_done

    lda ebullet_y, x
    sec
    sbc #4
    sta oam_buf, y
    lda #TILE_ENEMY_BULLET
    sta oam_buf+1, y
    lda #$02             ; palette 2
    sta oam_buf+2, y
    lda ebullet_x, x
    sec
    sbc #4
    sta oam_buf+3, y

    tya
    clc
    adc #4
    sta oam_index

@next_ebullet:
    inx
    cpx #MAX_ENEMY_BULLETS
    bne @ebullet_loop
@ebullet_done:

    ; Draw effects (explosions)
    ldx #$00
@effect_loop:
    lda effect_timer, x
    beq @next_effect

    ldy oam_index
    cpy #$F0
    bcs @effect_done

    lda effect_y, x
    sec
    sbc #4
    sta oam_buf, y

    ; Choose explosion frame based on timer
    lda effect_timer, x
    cmp #12
    bcs @eff_f1
    cmp #8
    bcs @eff_f2
    lda #TILE_EXPLODE3
    jmp @eff_set
@eff_f1:
    lda #TILE_EXPLODE1
    jmp @eff_set
@eff_f2:
    lda #TILE_EXPLODE2
@eff_set:
    sta oam_buf+1, y
    lda #$01             ; palette 1 (red/orange)
    sta oam_buf+2, y
    lda effect_x, x
    sec
    sbc #4
    sta oam_buf+3, y

    tya
    clc
    adc #4
    sta oam_index

@next_effect:
    inx
    cpx #MAX_EFFECTS
    bne @effect_loop
@effect_done:

    rts
.endproc

; ===== Clear All Entities =====
.proc clear_all_entities
    ldx #$00
    lda #$00
@loop:
    sta pbullet_active, x
    sta enemy_type, x
    sta ebullet_active, x
    sta effect_timer, x
    inx
    cpx #MAX_ENEMY_BULLETS  ; largest array
    bne @loop
    rts
.endproc

; ===== Play SFX =====
.proc play_sfx
    lda sfx_id
    cmp #1              ; shoot
    beq @sfx_shoot
    cmp #2              ; enemy explode
    beq @sfx_explode
    cmp #3              ; player hit
    beq @sfx_player_hit
    cmp #5              ; bomb
    beq @sfx_bomb
    cmp #6              ; boss explode
    beq @sfx_boss_explode
    rts

@sfx_shoot:
    ; Short high beep on sq2
    lda #%10111111       ; duty 10, length counter disable, vol 15
    sta SQ2_VOL
    lda #$00
    sta SQ2_SWEEP
    lda #$80            ; low freq
    sta SQ2_LO
    lda #%00001000
    sta SQ2_HI
    lda #4
    sta sfx_sq2_timer
    rts

@sfx_explode:
    ; Noise burst
    lda #%00111100       ; length counter disable, vol 12
    sta NOISE_VOL
    lda #$04            ; noise period
    sta NOISE_LO
    lda #%00000000
    sta NOISE_HI
    lda #8
    sta sfx_noise_timer
    rts

@sfx_player_hit:
    ; Long noise + sq2
    lda #%00111111       ; vol 15
    sta NOISE_VOL
    lda #$06
    sta NOISE_LO
    lda #%00000000
    sta NOISE_HI
    lda #20
    sta sfx_noise_timer
    ; Falling tone on sq2
    lda #%10111111
    sta SQ2_VOL
    lda #$00
    sta SQ2_SWEEP
    lda #$40
    sta SQ2_LO
    lda #%00001010
    sta SQ2_HI
    lda #20
    sta sfx_sq2_timer
    rts

@sfx_bomb:
    ; Big noise explosion
    lda #%00111111       ; vol 15
    sta NOISE_VOL
    lda #$03
    sta NOISE_LO
    lda #%00000000
    sta NOISE_HI
    lda #30
    sta sfx_noise_timer
    rts

@sfx_boss_explode:
    ; Long dramatic explosion
    lda #%00111111
    sta NOISE_VOL
    lda #$05
    sta NOISE_LO
    lda #%00000000
    sta NOISE_HI
    lda #60
    sta sfx_noise_timer
    ; sq2 falling
    lda #%10111111
    sta SQ2_VOL
    lda #$00
    sta SQ2_SWEEP
    lda #$00
    sta SQ2_LO
    lda #%00001100
    sta SQ2_HI
    lda #60
    sta sfx_sq2_timer
    rts
.endproc

; ===== Draw Title Screen =====
.proc draw_title_screen
    ; Disable rendering
    lda #$00
    sta PPUMASK

    ; Clear nametable 0
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$00
    sta PPUADDR

    lda #$00
    ldx #$00
    ldy #4              ; 4 x 256 = 1024 bytes
@clear_nt:
    sta PPUDATA
    inx
    bne @clear_nt
    dey
    bne @clear_nt

    ; Write "STAR ASCEND" at row 8 (offset = $2000 + 8*32 + 10 = $210A)
    lda PPUSTATUS
    lda #$21
    sta PPUADDR
    lda #$0A
    sta PPUADDR

    ldx #$00
@title_loop:
    lda title_text, x
    cmp #$FF
    beq @title_done
    sta PPUDATA
    inx
    jmp @title_loop
@title_done:

    ; Write "PRESS START" at row 16 (offset = $2000 + 16*32 + 10 = $220A)
    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$0A
    sta PPUADDR

    ldx #$00
@start_loop:
    lda press_start_text, x
    cmp #$FF
    beq @start_done
    sta PPUDATA
    inx
    jmp @start_loop
@start_done:

    ; Write copyright
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$04
    sta PPUADDR

    ldx #$00
@copy_loop:
    lda copyright_text, x
    cmp #$FF
    beq @copy_done
    sta PPUDATA
    inx
    jmp @copy_loop
@copy_done:

    ; Reset scroll
    lda #$00
    sta scroll_y
    sta scroll_y_hi
    lda PPUSTATUS
    lda #$00
    sta PPUSCROLL
    sta PPUSCROLL

    ; Enable rendering
    lda #%10001000
    sta PPUCTRL
    lda #%00011110
    sta PPUMASK

    rts
.endproc

; ===== Draw Game Screen =====
.proc draw_game_screen
    ; Disable rendering
    lda #$00
    sta PPUMASK

    ; Clear nametable 0
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$00
    sta PPUADDR

    lda #$00
    ldx #$00
    ldy #4
@clear_nt:
    sta PPUDATA
    inx
    bne @clear_nt
    dey
    bne @clear_nt

    ; Clear nametable 2 ($2800)
    lda PPUSTATUS
    lda #$28
    sta PPUADDR
    lda #$00
    sta PPUADDR

    lda #$00
    ldx #$00
    ldy #4
@clear_nt2:
    sta PPUDATA
    inx
    bne @clear_nt2
    dey
    bne @clear_nt2

    ; Draw status bar at top of nametable 0
    ; Row 0: "SCORE 0000000  HI 0000000"
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$01
    sta PPUADDR

    ; "SCORE "
    ldx #$00
@score_label:
    lda score_label_text, x
    cmp #$FF
    beq @score_label_done
    sta PPUDATA
    inx
    jmp @score_label
@score_label_done:

    ; Score digits (7 zeros)
    lda #$30             ; '0' tile
    sta PPUDATA
    sta PPUDATA
    sta PPUDATA
    sta PPUDATA
    sta PPUDATA
    sta PPUDATA
    sta PPUDATA

    ; "  HI "
    lda #$00
    sta PPUDATA
    sta PPUDATA
    lda #$18             ; H
    sta PPUDATA
    lda #$19             ; I
    sta PPUDATA
    lda #$00
    sta PPUDATA

    ; Hi score digits
    lda #$30
    sta PPUDATA
    sta PPUDATA
    sta PPUDATA
    sta PPUDATA
    sta PPUDATA
    sta PPUDATA
    sta PPUDATA

    ; Row 1: Lives and Bombs info
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$21
    sta PPUADDR

    ; Lives display: show star icons for lives
    ldx lives
    beq @no_lives_display
@lives_icon:
    lda #$2A             ; '*' tile
    sta PPUDATA
    dex
    bne @lives_icon
@no_lives_display:

    ; Add some scatter stars to make space feel alive
    ; Write a few star tiles at random positions in the nametable
    ; Row 6
    lda PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$D5
    sta PPUADDR
    lda #$2E             ; '.' = small star tile
    sta PPUDATA

    lda PPUSTATUS
    lda #$21
    sta PPUADDR
    lda #$43
    sta PPUADDR
    lda #$2E
    sta PPUDATA

    lda PPUSTATUS
    lda #$21
    sta PPUADDR
    lda #$98
    sta PPUADDR
    lda #$2E
    sta PPUDATA

    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$15
    sta PPUADDR
    lda #$2E
    sta PPUDATA

    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$67
    sta PPUADDR
    lda #$2E
    sta PPUDATA

    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$BA
    sta PPUADDR
    lda #$2E
    sta PPUDATA

    lda PPUSTATUS
    lda #$21
    sta PPUADDR
    lda #$0A
    sta PPUADDR
    lda #$2E
    sta PPUDATA

    lda PPUSTATUS
    lda #$21
    sta PPUADDR
    lda #$D2
    sta PPUADDR
    lda #$2E
    sta PPUDATA

    ; Set attribute table for top 2 rows to use palette 3 (text)
    lda PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$C0
    sta PPUADDR
    lda #$FF             ; palette 3 for all
    ldx #8               ; 8 bytes = top 4 tile rows (2 attribute rows)
@attr_loop:
    sta PPUDATA
    dex
    bne @attr_loop

    ; Reset scroll
    lda #$00
    sta scroll_y
    sta scroll_y_hi

    ; Enable rendering
    lda #%10001000
    sta PPUCTRL
    lda #%00011110
    sta PPUMASK

    rts
.endproc

; ===== Draw Game Over Screen =====
.proc draw_gameover_screen
    ; We'll just write GAME OVER text to the nametable
    ; Disable rendering briefly
    lda #$00
    sta PPUMASK

    ; Write "GAME OVER" at center of screen
    lda PPUSTATUS
    lda #$21
    sta PPUADDR
    lda #$CC
    sta PPUADDR

    ldx #$00
@go_loop:
    lda gameover_text, x
    cmp #$FF
    beq @go_done
    sta PPUDATA
    inx
    jmp @go_loop
@go_done:

    ; "PRESS START"
    lda PPUSTATUS
    lda #$22
    sta PPUADDR
    lda #$4B
    sta PPUADDR

    ldx #$00
@ps_loop:
    lda press_start_text, x
    cmp #$FF
    beq @ps_done
    sta PPUDATA
    inx
    jmp @ps_loop
@ps_done:

    ; Re-enable rendering
    lda #%10001000
    sta PPUCTRL
    lda #%00011110
    sta PPUMASK

    rts
.endproc

; ===== Vectors =====
.segment "VECTORS"
    .word nmi
    .word reset
    .word irq

; ---------------------------------------------------------------------------
; RODATA
; ---------------------------------------------------------------------------
.segment "RODATA"

; Palette data (32 bytes: 16 BG + 16 sprite)
palette_data:
    ; BG palettes
    .byte $0F, $01, $11, $30    ; palette 0: space (black, dark blue, blue, white)
    .byte $0F, $07, $17, $27    ; palette 1: terrain (black, dark brown, brown, orange)
    .byte $0F, $0C, $1C, $2C    ; palette 2: mech (black, dark green, green, lt green)
    .byte $0F, $00, $10, $30    ; palette 3: UI text (black, dk gray, gray, white)
    ; Sprite palettes
    .byte $0F, $11, $21, $30    ; palette 0: player (black, blue, lt blue, white)
    .byte $0F, $06, $16, $27    ; palette 1: enemies (black, dk red, red, orange)
    .byte $0F, $08, $28, $30    ; palette 2: bullets (black, dk yellow, yellow, white)
    .byte $0F, $0A, $1A, $30    ; palette 3: items (black, dk green, green, white)

; Text data (using tile indices - ASCII-like mapping where 'A'=$11, '0'=$30, ' '=$00)
; Our font tiles: $00=blank, $10='0'..$19='9', $1A='A'..=$33='Z', $2E='.', $2A='*'
; Actually let's use simple direct mapping where tiles match ASCII offset
; Tile $00 = blank
; Tiles $30-$39 = digits 0-9
; Tiles $41-$5A = A-Z (but we only have room for limited chars)
; Let's simplify: use tiles where index = character
; We'll define our font at CHR positions that make sense

; Using our CHR layout:
; $00 = blank/space
; $01-$1A = A-Z (1=A, 2=B, etc.)
; $1B-$24 = 0-9 (mapped)
; Actually let's use a simpler approach:
; Tile 0 = blank
; Tiles for letters: just map directly

; For simplicity, let's define our char mapping:
; ' ' = $00
; 'A'-'Z' = $01-$1A
; '0'-'9' = $1B-$24
; '*' = $25
; '.' = $26
; ':' = $27
; '-' = $28

; Title text: "STAR ASCEND"
title_text:
    .byte $13, $14, $01, $12  ; STAR
    .byte $00                  ; space (blank tile)
    .byte $01, $13, $03, $05, $0E, $04 ; ASCEND
    .byte $FF                  ; terminator

; "PRESS START"
press_start_text:
    .byte $10, $12, $05, $13, $13  ; PRESS
    .byte $00                       ; space (blank tile)
    .byte $13, $14, $01, $12, $14  ; START
    .byte $FF                       ; terminator

; "GAME OVER"
gameover_text:
    .byte $07, $01, $0D, $05  ; GAME
    .byte $00                  ; space (blank tile)
    .byte $0F, $16, $05, $12  ; OVER
    .byte $FF                  ; terminator

; "SCORE "
score_label_text:
    .byte $13, $03, $0F, $12, $05, $00  ; SCORE + space
    .byte $FF                            ; terminator

; Copyright
copyright_text:
    .byte $00, $00, $00, $00
    .byte $13, $14, $01, $12  ; STAR
    .byte $00
    .byte $01, $13, $03, $05, $0E, $04 ; ASCEND
    .byte $00, $00
    .byte $1B+2, $1B+0, $1B+2, $1B+6  ; 2026
    .byte $FF                  ; terminator

; H and I tiles for "HI"
; H = $08, I = $09

; ===== Enemy Spawn Tables =====
; Format: scroll_pos(1), type(1), x(1), y(1), pattern(1)
; Terminated with $FF

spawn_table_stage1:
    ; Early scouts
    .byte 30,  1, 60,  0, 0     ; scout at scroll 30, straight down
    .byte 30,  1, 100, 0, 0
    .byte 30,  1, 140, 0, 0
    .byte 60,  1, 40,  0, 1     ; scouts with sine
    .byte 60,  1, 80,  0, 1
    .byte 60,  1, 120, 0, 1
    .byte 60,  1, 160, 0, 1
    .byte 90,  1, 200, 0, 0
    .byte 90,  1, 180, 0, 0
    .byte 90,  2, 120, 0, 0     ; fighter
    .byte 120, 1, 30,  0, 2     ; swoop from left
    .byte 120, 1, 30,  0, 2
    .byte 120, 1, 220, 0, 3     ; swoop from right
    .byte 120, 1, 220, 0, 3
    .byte 150, 2, 80,  0, 1     ; fighters with sine
    .byte 150, 2, 160, 0, 1
    .byte 180, 1, 50,  0, 0
    .byte 180, 1, 100, 0, 0
    .byte 180, 1, 150, 0, 0
    .byte 180, 1, 200, 0, 0
    .byte 210, 3, 120, 0, 0     ; bomber
    .byte 210, 2, 60,  0, 1
    .byte 210, 2, 180, 0, 1
    .byte 240, 1, 40,  0, 2
    .byte 240, 1, 60,  0, 2
    .byte 240, 1, 200, 0, 3
    .byte 240, 1, 180, 0, 3
    .byte $FF                    ; boss trigger

; ---------------------------------------------------------------------------
; CHR-ROM Data
; ---------------------------------------------------------------------------
.segment "CHARS"

; ==========================================================================
; BG Pattern Table ($0000-$0FFF) - 256 tiles
; ==========================================================================

; Tile $00: Blank/Space
.byte $00,$00,$00,$00,$00,$00,$00,$00  ; plane 0
.byte $00,$00,$00,$00,$00,$00,$00,$00  ; plane 1

; Tile $01: A
.byte %00011000, %00100100, %01000010, %01000010, %01111110, %01000010, %01000010, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $02: B
.byte %01111100, %01000010, %01000010, %01111100, %01000010, %01000010, %01111100, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $03: C
.byte %00111100, %01000010, %01000000, %01000000, %01000000, %01000010, %00111100, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $04: D
.byte %01111000, %01000100, %01000010, %01000010, %01000010, %01000100, %01111000, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $05: E
.byte %01111110, %01000000, %01000000, %01111100, %01000000, %01000000, %01111110, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $06: F
.byte %01111110, %01000000, %01000000, %01111100, %01000000, %01000000, %01000000, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $07: G
.byte %00111100, %01000010, %01000000, %01001110, %01000010, %01000010, %00111100, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $08: H
.byte %01000010, %01000010, %01000010, %01111110, %01000010, %01000010, %01000010, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $09: I
.byte %00111110, %00001000, %00001000, %00001000, %00001000, %00001000, %00111110, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $0A: J
.byte %00011110, %00000100, %00000100, %00000100, %00000100, %01000100, %00111000, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $0B: K
.byte %01000010, %01000100, %01001000, %01110000, %01001000, %01000100, %01000010, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $0C: L
.byte %01000000, %01000000, %01000000, %01000000, %01000000, %01000000, %01111110, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $0D: M
.byte %01000010, %01100110, %01011010, %01000010, %01000010, %01000010, %01000010, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $0E: N
.byte %01000010, %01100010, %01010010, %01001010, %01000110, %01000010, %01000010, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $0F: O
.byte %00111100, %01000010, %01000010, %01000010, %01000010, %01000010, %00111100, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $10: P
.byte %01111100, %01000010, %01000010, %01111100, %01000000, %01000000, %01000000, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $11: Q
.byte %00111100, %01000010, %01000010, %01000010, %01001010, %01000100, %00111010, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $12: R
.byte %01111100, %01000010, %01000010, %01111100, %01001000, %01000100, %01000010, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $13: S
.byte %00111100, %01000010, %01000000, %00111100, %00000010, %01000010, %00111100, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $14: T
.byte %01111110, %00011000, %00011000, %00011000, %00011000, %00011000, %00011000, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $15: U
.byte %01000010, %01000010, %01000010, %01000010, %01000010, %01000010, %00111100, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $16: V
.byte %01000010, %01000010, %01000010, %01000010, %01000010, %00100100, %00011000, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $17: W
.byte %01000010, %01000010, %01000010, %01000010, %01011010, %01100110, %01000010, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $18: X
.byte %01000010, %00100100, %00011000, %00011000, %00011000, %00100100, %01000010, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $19: Y
.byte %01000010, %01000010, %00100100, %00011000, %00011000, %00011000, %00011000, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $1A: Z
.byte %01111110, %00000010, %00000100, %00011000, %00100000, %01000000, %01111110, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $1B: 0
.byte %00111100, %01000010, %01000110, %01001010, %01010010, %01100010, %00111100, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $1C: 1
.byte %00011000, %00111000, %00011000, %00011000, %00011000, %00011000, %01111110, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $1D: 2
.byte %00111100, %01000010, %00000010, %00001100, %00110000, %01000000, %01111110, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $1E: 3
.byte %00111100, %01000010, %00000010, %00011100, %00000010, %01000010, %00111100, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $1F: 4
.byte %00001100, %00010100, %00100100, %01000100, %01111110, %00000100, %00000100, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $20: 5
.byte %01111110, %01000000, %01111100, %00000010, %00000010, %01000010, %00111100, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $21: 6
.byte %00111100, %01000010, %01000000, %01111100, %01000010, %01000010, %00111100, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $22: 7
.byte %01111110, %00000010, %00000100, %00001000, %00010000, %00010000, %00010000, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $23: 8
.byte %00111100, %01000010, %01000010, %00111100, %01000010, %01000010, %00111100, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $24: 9
.byte %00111100, %01000010, %01000010, %00111110, %00000010, %01000010, %00111100, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $25: * (star/life icon)
.byte %00000000, %00001000, %00101010, %00011100, %00101010, %00001000, %00000000, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $26: . (small dot/star for background)
.byte %00000000, %00000000, %00000000, %00011000, %00011000, %00000000, %00000000, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $27: : (colon)
.byte %00000000, %00011000, %00011000, %00000000, %00011000, %00011000, %00000000, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $28: - (dash)
.byte %00000000, %00000000, %00000000, %01111110, %00000000, %00000000, %00000000, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $29: ! (exclamation)
.byte %00011000, %00011000, %00011000, %00011000, %00011000, %00000000, %00011000, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Tile $2A: * (used for lives display)
.byte %00000000, %00001000, %00101010, %00011100, %00101010, %00001000, %00000000, %00000000
.byte %00000000, %00001000, %00101010, %00011100, %00101010, %00001000, %00000000, %00000000

; Tile $2B-$2D: unused
.byte $00,$00,$00,$00,$00,$00,$00,$00, $00,$00,$00,$00,$00,$00,$00,$00
.byte $00,$00,$00,$00,$00,$00,$00,$00, $00,$00,$00,$00,$00,$00,$00,$00
.byte $00,$00,$00,$00,$00,$00,$00,$00, $00,$00,$00,$00,$00,$00,$00,$00

; Tile $2E: small star (.) for BG
.byte %00000000, %00000000, %00000000, %00001000, %00000000, %00000000, %00000000, %00000000
.byte %00000000, %00000000, %00000000, %00001000, %00000000, %00000000, %00000000, %00000000

; Tile $2F: medium star
.byte %00000000, %00000000, %00001000, %00011100, %00001000, %00000000, %00000000, %00000000
.byte %00000000, %00000000, %00000000, %00001000, %00000000, %00000000, %00000000, %00000000

; Tile $30-$39: digits 0-9 with color (using both planes for palette 3 = white)
; $30 = 0
.byte %00111100, %01000010, %01000110, %01001010, %01010010, %01100010, %00111100, %00000000
.byte %00111100, %01000010, %01000110, %01001010, %01010010, %01100010, %00111100, %00000000
; $31 = 1
.byte %00011000, %00111000, %00011000, %00011000, %00011000, %00011000, %01111110, %00000000
.byte %00011000, %00111000, %00011000, %00011000, %00011000, %00011000, %01111110, %00000000
; $32 = 2
.byte %00111100, %01000010, %00000010, %00001100, %00110000, %01000000, %01111110, %00000000
.byte %00111100, %01000010, %00000010, %00001100, %00110000, %01000000, %01111110, %00000000
; $33 = 3
.byte %00111100, %01000010, %00000010, %00011100, %00000010, %01000010, %00111100, %00000000
.byte %00111100, %01000010, %00000010, %00011100, %00000010, %01000010, %00111100, %00000000
; $34 = 4
.byte %00001100, %00010100, %00100100, %01000100, %01111110, %00000100, %00000100, %00000000
.byte %00001100, %00010100, %00100100, %01000100, %01111110, %00000100, %00000100, %00000000
; $35 = 5
.byte %01111110, %01000000, %01111100, %00000010, %00000010, %01000010, %00111100, %00000000
.byte %01111110, %01000000, %01111100, %00000010, %00000010, %01000010, %00111100, %00000000
; $36 = 6
.byte %00111100, %01000010, %01000000, %01111100, %01000010, %01000010, %00111100, %00000000
.byte %00111100, %01000010, %01000000, %01111100, %01000010, %01000010, %00111100, %00000000
; $37 = 7
.byte %01111110, %00000010, %00000100, %00001000, %00010000, %00010000, %00010000, %00000000
.byte %01111110, %00000010, %00000100, %00001000, %00010000, %00010000, %00010000, %00000000
; $38 = 8
.byte %00111100, %01000010, %01000010, %00111100, %01000010, %01000010, %00111100, %00000000
.byte %00111100, %01000010, %01000010, %00111100, %01000010, %01000010, %00111100, %00000000
; $39 = 9
.byte %00111100, %01000010, %01000010, %00111110, %00000010, %01000010, %00111100, %00000000
.byte %00111100, %01000010, %01000010, %00111110, %00000010, %01000010, %00111100, %00000000

; Fill remaining BG tiles ($3A-$FF) with blank
.repeat 198
    .byte $00,$00,$00,$00,$00,$00,$00,$00
    .byte $00,$00,$00,$00,$00,$00,$00,$00
.endrepeat

; ==========================================================================
; Sprite Pattern Table ($1000-$1FFF) - 256 tiles
; ==========================================================================

; Tile $00: Player top-left
.byte %00000110, %00001110, %00001110, %00011110, %00011110, %00111110, %00110110, %00100010
.byte %00000000, %00000110, %00000110, %00001110, %00001110, %00000110, %00001110, %00011100

; Tile $01: Player top-right
.byte %01100000, %01110000, %01110000, %01111000, %01111000, %01111100, %01101100, %01000100
.byte %00000000, %01100000, %01100000, %01110000, %01110000, %01100000, %01110000, %00111000

; Tile $02: Player bottom-left
.byte %00100010, %00110010, %00111110, %00011100, %00011100, %00001000, %00001000, %00000000
.byte %00011100, %00001110, %00000010, %00001100, %00001100, %00001000, %00000000, %00000000

; Tile $03: Player bottom-right
.byte %01000100, %01001100, %01111100, %00111000, %00111000, %00010000, %00010000, %00000000
.byte %00111000, %01110000, %01000000, %00110000, %00110000, %00010000, %00000000, %00000000

; Tile $04: Bullet (8x8 vertical line/energy shot)
.byte %00011000, %00011000, %00111100, %00111100, %00111100, %00111100, %00011000, %00011000
.byte %00000000, %00011000, %00011000, %00111100, %00111100, %00011000, %00011000, %00000000

; Tile $05: Enemy Scout (8x8 small ship)
.byte %00011000, %00111100, %01111110, %11111111, %01100110, %01000010, %00000000, %00000000
.byte %00000000, %00011000, %00111100, %01100110, %00011000, %00100100, %00000000, %00000000

; Tile $06: Enemy Fighter (8x8 aggressive ship)
.byte %01000010, %11100111, %01111110, %00111100, %01111110, %01100110, %01000010, %00000000
.byte %00000000, %01000010, %00111100, %01111110, %00111100, %00100100, %00100100, %00000000

; Tile $07: Enemy Big TL (boss/bomber top-left)
.byte %00000011, %00001111, %00011111, %00111111, %00111111, %01111111, %01111100, %01111000
.byte %00000000, %00000011, %00001110, %00011100, %00110000, %01100010, %01100110, %01101100

; Tile $08: Enemy Big TR (boss/bomber top-right)
.byte %11000000, %11110000, %11111000, %11111100, %11111100, %11111110, %00111110, %00011110
.byte %00000000, %11000000, %01110000, %00111000, %00001100, %01000110, %01100110, %00110110

; Tile $09: Enemy Big BL (boss/bomber bottom-left)
.byte %01111000, %01111100, %00111111, %00111111, %00011111, %00001111, %00000011, %00000000
.byte %01101100, %01100110, %00110000, %00011100, %00001110, %00000011, %00000000, %00000000

; Tile $0A: Enemy Big BR (boss/bomber bottom-right)
.byte %00011110, %00111110, %11111100, %11111100, %11111000, %11110000, %11000000, %00000000
.byte %00110110, %01100110, %00001100, %00111000, %01110000, %11000000, %00000000, %00000000

; Tile $0B: Explosion frame 1
.byte %00000000, %00100100, %00011000, %01111110, %00011000, %00100100, %00000000, %00000000
.byte %00000000, %00000000, %00100100, %00011000, %00100100, %00000000, %00000000, %00000000

; Tile $0C: Explosion frame 2
.byte %01000010, %00100100, %10011001, %01000010, %10011001, %00100100, %01000010, %00000000
.byte %00000000, %01000010, %00100100, %10011001, %00100100, %01000010, %00000000, %00000000

; Tile $0D: Explosion frame 3
.byte %10000001, %00000000, %01000010, %00000000, %01000010, %00000000, %10000001, %00000000
.byte %00000000, %10000001, %00000000, %01000010, %00000000, %10000001, %00000000, %00000000

; Tile $0E: Enemy bullet
.byte %00000000, %00011000, %00111100, %00111100, %00111100, %00111100, %00011000, %00000000
.byte %00000000, %00000000, %00011000, %00100100, %00100100, %00011000, %00000000, %00000000

; Tile $0F: Item P (power up)
.byte %01111100, %01000010, %01000010, %01111100, %01000000, %01000000, %01000000, %00000000
.byte %00000000, %00111100, %00111100, %00000000, %00111000, %00111000, %00000000, %00000000

; Tile $10: Bomb icon
.byte %00011000, %00011000, %00111100, %01111110, %01111110, %01111110, %00111100, %00000000
.byte %00000000, %00011000, %00100100, %01000010, %01000010, %01000010, %00100100, %00000000

; Tile $11-$14: Player frame 2 (engine glow variant)
; Tile $11: Player2 TL
.byte %00000110, %00001110, %00001110, %00011110, %00011110, %00111110, %00110110, %00100010
.byte %00000000, %00000110, %00000110, %00001110, %00001110, %00000110, %00001110, %00011100

; Tile $12: Player2 TR
.byte %01100000, %01110000, %01110000, %01111000, %01111000, %01111100, %01101100, %01000100
.byte %00000000, %01100000, %01100000, %01110000, %01110000, %01100000, %01110000, %00111000

; Tile $13: Player2 BL
.byte %00100010, %00110010, %00111110, %00011100, %00011100, %00011000, %00111100, %00011000
.byte %00011100, %00001110, %00000010, %00001100, %00001100, %00001000, %00011000, %00000000

; Tile $14: Player2 BR
.byte %01000100, %01001100, %01111100, %00111000, %00111000, %00011000, %00111100, %00011000
.byte %00111000, %01110000, %01000000, %00110000, %00110000, %00010000, %00011000, %00000000

; Tile $15: Wide bullet left
.byte %00010000, %00011000, %00011100, %00011100, %00011100, %00011100, %00011000, %00010000
.byte %00000000, %00010000, %00001000, %00011000, %00011000, %00001000, %00010000, %00000000

; Tile $16: Wide bullet right
.byte %00001000, %00011000, %00111000, %00111000, %00111000, %00111000, %00011000, %00001000
.byte %00000000, %00001000, %00010000, %00011000, %00011000, %00010000, %00001000, %00000000

; Tile $17: Sprite 0 hit pixel
.byte %10000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000
.byte %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000

; Fill remaining sprite tiles with blank ($18-$FF = 232 tiles)
.repeat 232
    .byte $00,$00,$00,$00,$00,$00,$00,$00
    .byte $00,$00,$00,$00,$00,$00,$00,$00
.endrepeat
