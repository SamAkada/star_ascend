/* ==========================================================================
 * STAR ASCEND - Famicom Vertical Scrolling Shooter
 * CC65 C implementation
 * ========================================================================== */

/* ---- PPU registers ---- */
#define PPUCTRL   (*(volatile unsigned char *)0x2000)
#define PPUMASK   (*(volatile unsigned char *)0x2001)
#define PPUSTATUS (*(volatile unsigned char *)0x2002)
#define OAMADDR   (*(volatile unsigned char *)0x2003)
#define PPUSCROLL (*(volatile unsigned char *)0x2005)
#define PPUADDR   (*(volatile unsigned char *)0x2006)
#define PPUDATA   (*(volatile unsigned char *)0x2007)
#define OAMDMA    (*(volatile unsigned char *)0x4014)

/* ---- APU registers ---- */
#define SQ1_VOL   (*(volatile unsigned char *)0x4000)
#define SQ1_SWEEP (*(volatile unsigned char *)0x4001)
#define SQ1_LO    (*(volatile unsigned char *)0x4002)
#define SQ1_HI    (*(volatile unsigned char *)0x4003)
#define SQ2_VOL   (*(volatile unsigned char *)0x4004)
#define SQ2_SWEEP (*(volatile unsigned char *)0x4005)
#define SQ2_LO    (*(volatile unsigned char *)0x4006)
#define SQ2_HI    (*(volatile unsigned char *)0x4007)
#define TRI_LINEAR (*(volatile unsigned char *)0x4008)
#define TRI_LO    (*(volatile unsigned char *)0x400A)
#define TRI_HI    (*(volatile unsigned char *)0x400B)
#define NOISE_VOL (*(volatile unsigned char *)0x400C)
#define NOISE_LO  (*(volatile unsigned char *)0x400E)
#define NOISE_HI  (*(volatile unsigned char *)0x400F)
#define SND_CHN   (*(volatile unsigned char *)0x4015)

/* ---- Controller bits ---- */
#define BTN_A      0x80
#define BTN_B      0x40
#define BTN_SELECT 0x20
#define BTN_START  0x10
#define BTN_UP     0x08
#define BTN_DOWN   0x04
#define BTN_LEFT   0x02
#define BTN_RIGHT  0x01

/* ---- Game states ---- */
#define STATE_TITLE    0
#define STATE_PLAY     1
#define STATE_PAUSE    2
#define STATE_GAMEOVER 3
#define STATE_CLEAR    4
#define STATE_STAGING  5

/* ---- Sprite tile IDs (pattern table $1000) ---- */
#define TILE_PLAYER_TL   0x00
#define TILE_PLAYER_TR   0x01
#define TILE_PLAYER_BL   0x02
#define TILE_PLAYER_BR   0x03
#define TILE_BULLET      0x04
#define TILE_ENEMY1      0x05
#define TILE_ENEMY2      0x06
#define TILE_ENEMY_BIG_TL 0x07
#define TILE_ENEMY_BIG_TR 0x08
#define TILE_ENEMY_BIG_BL 0x09
#define TILE_ENEMY_BIG_BR 0x0A
#define TILE_EXPLODE1    0x0B
#define TILE_EXPLODE2    0x0C
#define TILE_EXPLODE3    0x0D
#define TILE_ENEMY_BULLET 0x0E
#define TILE_ITEM_P      0x0F
#define TILE_BOMB_ICON   0x10
#define TILE_PLAYER2_TL  0x11
#define TILE_PLAYER2_TR  0x12
#define TILE_PLAYER2_BL  0x13
#define TILE_PLAYER2_BR  0x14
#define TILE_BULLET_W1   0x15
#define TILE_BULLET_W2   0x16
#define TILE_SPR0        0x17
#define TILE_BOSS_TL     0x18
#define TILE_BOSS_TC     0x19
#define TILE_BOSS_ML     0x1A
#define TILE_BOSS_MC     0x1B
#define TILE_BOSS_BL     0x1C
#define TILE_BOSS_BC     0x1D

/* ---- BG tile IDs ---- */
#define BG_BLANK   0x00
#define BG_STAR    0x2A  /* life icon, both planes */
#define BG_DOT     0x2E  /* small star */
#define BG_DASH    0x28  /* dash for separator */
#define BG_SPR0    0x2B  /* sprite 0 BG marker (single pixel at top-left) */
#define BG_DIGIT0  0x30  /* '0' digit (white, both planes) */

/* ---- Constants ---- */
#define MAX_BULLETS       6
#define MAX_ENEMIES       8
#define MAX_ENEMY_BULLETS 12
#define MAX_EFFECTS       8

#define PLAYER_SPEED      4
#define PLAYER_START_X    120
#define PLAYER_START_Y    200
#define PLAYER_MIN_X      8
#define PLAYER_MAX_X      238
#define PLAYER_MIN_Y      24
#define PLAYER_MAX_Y      224
#define INVINCIBLE_TIME   180
#define SHOT_COOLDOWN     4
#define BULLET_SPEED      6
#define BOMB_FLASH_TIME   8
#define ENEMY_BULLET_SPEED 4

/* ---- OAM buffer (page-aligned at $0200, set by linker) ---- */
#define OAM ((unsigned char *)0x0200)

/* ---- Globals (exported to assembly) ---- */
unsigned char frame_count;
unsigned char pad1, pad1_prev, pad1_new;
unsigned char game_state;
unsigned char scroll_y, scroll_y_hi;
unsigned char bomb_flash;
unsigned char ppu_update_pending;

/* ---- Game variables ---- */
static unsigned char stage_num;
static unsigned char stage_timer;
static unsigned char lives;
static unsigned char bombs;
static unsigned char power_level;
static unsigned char boss_active;
/* scroll_sub reserved for future sub-pixel scrolling */
static unsigned int  scroll_pos;

/* Player */
static unsigned char player_x, player_y;
static unsigned char player_state;  /* 0=alive, 1=exploding, 2=dead */
static unsigned char player_timer;
static unsigned char shot_timer;
static unsigned char player_anim;

/* Player bullets */
static unsigned char pbullet_x[MAX_BULLETS];
static unsigned char pbullet_y[MAX_BULLETS];
static unsigned char pbullet_active[MAX_BULLETS];
static unsigned char pbullet_type[MAX_BULLETS]; /* 0=center, 1=left, 2=right */

/* Enemies */
static unsigned char enemy_x[MAX_ENEMIES];
static unsigned char enemy_y[MAX_ENEMIES];
static unsigned char enemy_type[MAX_ENEMIES];  /* 0=inactive, 1=scout, 2=fighter, 3=bomber */
static unsigned char enemy_hp[MAX_ENEMIES];
static unsigned char enemy_state[MAX_ENEMIES];
static unsigned char enemy_timer[MAX_ENEMIES];
static unsigned char enemy_pattern[MAX_ENEMIES];
static unsigned char enemy_dir[MAX_ENEMIES];

/* Enemy bullets */
static unsigned char ebullet_x[MAX_ENEMY_BULLETS];
static unsigned char ebullet_y[MAX_ENEMY_BULLETS];
static signed char   ebullet_vx[MAX_ENEMY_BULLETS];
static signed char   ebullet_vy[MAX_ENEMY_BULLETS];
static unsigned char ebullet_active[MAX_ENEMY_BULLETS];

/* Effects */
static unsigned char effect_x[MAX_EFFECTS];
static unsigned char effect_y[MAX_EFFECTS];
static unsigned char effect_timer[MAX_EFFECTS];

/* Score */

/* Sound */
static unsigned char sfx_id;
static unsigned char sfx_timer;

/* Enemy spawn */
static const unsigned char *spawn_ptr;
static unsigned char spawn_scroll;

/* OAM index */
static unsigned char oam_idx;

/* Title */
static unsigned char title_blink;

/* Boss */
static unsigned char boss_hp, boss_x, boss_y;
static unsigned char boss_timer, boss_phase, boss_dir;

/* Extend tracking */
static unsigned int extend_next;

/* ---- Sine table for enemy movement ---- */
static const signed char sine_table[32] = {
     0,  3,  6,  9, 12, 14, 15, 16,
    16, 16, 15, 14, 12,  9,  6,  3,
     0, -3, -6, -9,-12,-14,-15,-16,
   -16,-16,-15,-14,-12, -9, -6, -3
};

/* ---- Enemy spawn table ---- */
static const unsigned char spawn_table_stage1[] = {
    /* scroll_pos, type, x, y, pattern */
     30, 1,  60, 0, 0,
     30, 1, 100, 0, 0,
     30, 1, 140, 0, 0,
     60, 1,  40, 0, 1,
     60, 1,  80, 0, 1,
     60, 1, 120, 0, 1,
     60, 1, 160, 0, 1,
     90, 1, 200, 0, 0,
     90, 1, 180, 0, 0,
     90, 2, 120, 0, 0,
    120, 1,  30, 0, 2,
    120, 1,  30, 0, 2,
    120, 1, 220, 0, 3,
    120, 1, 220, 0, 3,
    150, 2,  80, 0, 1,
    150, 2, 160, 0, 1,
    180, 1,  50, 0, 0,
    180, 1, 100, 0, 0,
    180, 1, 150, 0, 0,
    180, 1, 200, 0, 0,
    210, 3, 120, 0, 0,
    210, 2,  60, 0, 1,
    210, 2, 180, 0, 1,
    240, 1,  40, 0, 2,
    240, 1,  60, 0, 2,
    240, 1, 200, 0, 3,
    240, 1, 180, 0, 3,
    0xFF  /* boss trigger */
};

/* ---- Text data (tile IDs, $FF terminated) ---- */
/* A=$01..Z=$1A, 0-9=$30-$39 (white), space=$00 */
static const unsigned char text_title[]       = {0x13,0x14,0x01,0x12,0x00,0x01,0x13,0x03,0x05,0x0E,0x04, 0xFF};
static const unsigned char text_press_start[] = {0x10,0x12,0x05,0x13,0x13,0x00,0x13,0x14,0x01,0x12,0x14, 0xFF};
static const unsigned char text_gameover[]    = {0x07,0x01,0x0D,0x05,0x00,0x0F,0x16,0x05,0x12, 0xFF};
static const unsigned char text_score[]       = {0x13,0x03,0x0F,0x12,0x05,0x00, 0xFF};
static const unsigned char text_copyright[]   = {0x00,0x00,0x00,0x00,0x13,0x14,0x01,0x12,0x00,
                                                  0x01,0x13,0x03,0x05,0x0E,0x04,0x00,0x00,
                                                  0x1D,0x1B,0x1D,0x21, 0xFF}; /* 2026 */

/* ---- Palette data ---- */
static const unsigned char palette_data[32] = {
    /* BG */
    0x0F,0x01,0x11,0x30,  /* space: black, dk blue, blue, white */
    0x0F,0x07,0x17,0x27,  /* terrain */
    0x0F,0x0C,0x1C,0x2C,  /* mech */
    0x0F,0x00,0x10,0x30,  /* UI text */
    /* Sprites */
    0x0F,0x11,0x21,0x30,  /* player */
    0x0F,0x06,0x16,0x27,  /* enemies */
    0x0F,0x08,0x28,0x30,  /* bullets */
    0x0F,0x0A,0x1A,0x30   /* items */
};

/* ---- Assembly-provided functions ---- */
extern void __fastcall__ wait_nmi(void);
extern void __fastcall__ ppu_oam_dma(void);
extern void __fastcall__ ppu_set_scroll(void);

/* ===========================================================================
 * PPU utility functions
 * =========================================================================== */

static void ppu_off(void)
{
    PPUCTRL = 0x00;  /* disable NMI */
    PPUMASK = 0x00;  /* disable rendering */
}

static void ppu_on(void)
{
    PPUCTRL = 0x88;  /* NMI on, sprites $1000, BG $0000 */
    PPUMASK = 0x1E;  /* show BG + sprites */
}

static void ppu_addr(unsigned int addr)
{
    (void)PPUSTATUS;         /* reset latch */
    PPUADDR = (unsigned char)(addr >> 8);
    PPUADDR = (unsigned char)(addr);
}

static void ppu_fill(unsigned int addr, unsigned char val, unsigned int len)
{
    ppu_addr(addr);
    while (len--) {
        PPUDATA = val;
    }
}

static void ppu_write_string(unsigned int addr, const unsigned char *str)
{
    ppu_addr(addr);
    while (*str != 0xFF) {
        PPUDATA = *str++;
    }
}

static void ppu_load_palette(void)
{
    unsigned char i;
    ppu_addr(0x3F00);
    for (i = 0; i < 32; ++i) {
        PPUDATA = palette_data[i];
    }
}

/* ===========================================================================
 * OAM utility
 * =========================================================================== */

static void oam_clear(void)
{
    unsigned char i;
    for (i = 0; i < 64; ++i) {
        OAM[i << 2] = 0xFE;  /* hide all sprites */
    }
    oam_idx = 0;
}

/* Add one 8x8 sprite to OAM buffer. Returns next index. */
static void oam_spr(unsigned char x, unsigned char y,
                     unsigned char tile, unsigned char attr)
{
    unsigned char i = oam_idx;
    unsigned char off;
    if (i >= 64) return;
    off = i << 2;
    OAM[off]     = y;
    OAM[off + 1] = tile;
    OAM[off + 2] = attr;
    OAM[off + 3] = x;
    oam_idx = i + 1;
}

/* ===========================================================================
 * Sound (minimal SFX)
 * =========================================================================== */

static void sound_init(void)
{
    SND_CHN = 0x0F;  /* enable Sq1, Sq2, Tri, Noise */
    sfx_timer = 0;
}

static void play_sfx(unsigned char id)
{
    sfx_id = id;
    switch (id) {
    case 1:  /* shoot */
        SQ2_VOL   = 0x81;
        SQ2_SWEEP = 0x00;
        SQ2_LO    = 0x40;
        SQ2_HI    = 0x28;
        sfx_timer = 4;
        break;
    case 2:  /* enemy hit */
        NOISE_VOL = 0x83;
        NOISE_LO  = 0x04;
        NOISE_HI  = 0x28;
        sfx_timer = 4;
        break;
    case 3:  /* explosion */
        NOISE_VOL = 0x8F;
        NOISE_LO  = 0x06;
        NOISE_HI  = 0x28;
        sfx_timer = 15;
        break;
    case 4:  /* player hit */
        SQ2_VOL   = 0x8F;
        SQ2_SWEEP = 0x00;
        SQ2_LO    = 0x00;
        SQ2_HI    = 0x2B;
        NOISE_VOL = 0x8F;
        NOISE_LO  = 0x08;
        NOISE_HI  = 0x28;
        sfx_timer = 20;
        break;
    }
}

static void update_sfx(void)
{
    if (sfx_timer) {
        --sfx_timer;
        if (sfx_timer == 0) {
            SQ2_VOL   = 0x00;
            NOISE_VOL = 0x00;
        }
    }
}

/* ===========================================================================
 * Score (BCD arithmetic)
 * =========================================================================== */

static unsigned long score_val;
static unsigned long hiscore_val;

static void add_score_val(unsigned int points)
{
    score_val += points;
    if (score_val > 9999999UL) score_val = 9999999UL;
    if (score_val > hiscore_val) hiscore_val = score_val;
}

/* Convert score to digit tiles for display (EXPENSIVE - call from main loop only) */
static void score_to_tiles(unsigned long val, unsigned char *buf)
{
    unsigned char i;
    for (i = 7; i > 0; --i) {
        buf[i - 1] = BG_DIGIT0 + (unsigned char)(val % 10);
        val /= 10;
    }
}

/* ===========================================================================
 * Entity management
 * =========================================================================== */

static void clear_all_entities(void)
{
    unsigned char i;
    for (i = 0; i < MAX_BULLETS; ++i) pbullet_active[i] = 0;
    for (i = 0; i < MAX_ENEMIES; ++i) enemy_type[i] = 0;
    for (i = 0; i < MAX_ENEMY_BULLETS; ++i) ebullet_active[i] = 0;
    for (i = 0; i < MAX_EFFECTS; ++i) effect_timer[i] = 0;
    boss_active = 0;
}

/* ===========================================================================
 * Draw screens (with rendering off)
 * =========================================================================== */

static void draw_title_screen(void)
{
    ppu_off();
    ppu_fill(0x2000, BG_BLANK, 1024);  /* clear nametable 0 */

    /* "STAR ASCEND" at row 8, col 10 */
    ppu_write_string(0x2000 + 8 * 32 + 10, text_title);
    /* "PRESS START" at row 16, col 10 */
    ppu_write_string(0x2000 + 16 * 32 + 10, text_press_start);
    /* copyright at row 23, col 4 */
    ppu_write_string(0x2000 + 23 * 32 + 4, text_copyright);

    scroll_y = 0;
    scroll_y_hi = 0;
    (void)PPUSTATUS;
    PPUSCROLL = 0;
    PPUSCROLL = 0;
    ppu_on();
}

static void draw_game_screen(void)
{
    unsigned char i;

    ppu_off();

    /* Clear both nametables */
    ppu_fill(0x2000, BG_BLANK, 1024);
    ppu_fill(0x2800, BG_BLANK, 1024);

    /* Row 0: "SCORE 0000000  HI 0000000" */
    ppu_write_string(0x2001, text_score);
    ppu_addr(0x2001 + 6);  /* after "SCORE " */
    for (i = 0; i < 7; ++i) PPUDATA = BG_DIGIT0;
    ppu_addr(0x2001 + 6 + 7 + 2);  /* gap, then HI */
    PPUDATA = 0x08;  /* H */
    PPUDATA = 0x09;  /* I */
    PPUDATA = BG_BLANK;
    for (i = 0; i < 7; ++i) PPUDATA = BG_DIGIT0;

    /* Row 1: lives as star icons + bomb count */
    ppu_addr(0x2021);
    for (i = 0; i < lives && i < 9; ++i) {
        PPUDATA = BG_STAR;
    }

    /* Sprite 0 BG marker at row 2, col 31 for hit detection at scanline 16 */
    ppu_addr(0x205F);
    PPUDATA = BG_SPR0;

    /* Scatter a few background stars */
    ppu_addr(0x20D5); PPUDATA = BG_DOT;
    ppu_addr(0x2143); PPUDATA = BG_DOT;
    ppu_addr(0x2198); PPUDATA = BG_DOT;
    ppu_addr(0x2215); PPUDATA = BG_DOT;
    ppu_addr(0x2267); PPUDATA = BG_DOT;
    ppu_addr(0x22BA); PPUDATA = BG_DOT;
    ppu_addr(0x210A); PPUDATA = BG_DOT;
    ppu_addr(0x21D2); PPUDATA = BG_DOT;

    /* Attribute table: top 2 rows = palette 3 (UI text) */
    ppu_addr(0x23C0);
    for (i = 0; i < 8; ++i) PPUDATA = 0xFF;

    /* Reset scroll */
    scroll_y = 0;
    scroll_y_hi = 0;
    (void)PPUSTATUS;
    PPUSCROLL = 0;
    PPUSCROLL = 0;
    ppu_on();
}

static void draw_gameover_screen(void)
{
    ppu_off();
    ppu_fill(0x2000, BG_BLANK, 1024);

    /* "GAME OVER" at row 12, col 11 */
    ppu_write_string(0x2000 + 12 * 32 + 11, text_gameover);
    /* "PRESS START" at row 16, col 10 */
    ppu_write_string(0x2000 + 16 * 32 + 10, text_press_start);

    scroll_y = 0;
    scroll_y_hi = 0;
    (void)PPUSTATUS;
    PPUSCROLL = 0;
    PPUSCROLL = 0;
    ppu_on();
}

/* ===========================================================================
 * Update score display (VBlank-safe: called from NMI handler)
 * =========================================================================== */

/* Pre-computed tile buffers (filled in main loop, copied to PPU in NMI) */
static unsigned char score_tiles[7];
static unsigned char hiscore_tiles[7];
static unsigned char score_dirty;

/* Called from main loop to pre-compute score display tiles */
static void prepare_score_display(void)
{
    score_to_tiles(score_val, score_tiles);
    score_to_tiles(hiscore_val, hiscore_tiles);
    score_dirty = 1;
}

/* Called from NMI - just copies pre-computed tiles to PPU (fast) */
static void update_score_display(void)
{
    unsigned char i;
    if (!score_dirty) return;
    score_dirty = 0;

    ppu_addr(0x2007);
    for (i = 0; i < 7; ++i) PPUDATA = score_tiles[i];

    ppu_addr(0x2013);
    for (i = 0; i < 7; ++i) PPUDATA = hiscore_tiles[i];
}

/* ===========================================================================
 * NMI handler (called from assembly)
 * =========================================================================== */

static unsigned char palette_dirty;
static unsigned char lives_dirty;
static unsigned char lives_display;

void nmi_handler(void)
{
    /* Bomb flash effect */
    if (bomb_flash) {
        --bomb_flash;
        if (bomb_flash >= BOMB_FLASH_TIME / 2) {
            /* White flash */
            unsigned char i;
            ppu_addr(0x3F00);
            for (i = 0; i < 32; ++i) PPUDATA = 0x30;
            return;
        }
        /* Flash ending, need palette restore */
        if (bomb_flash == 0) palette_dirty = 1;
    }

    /* Only reload palette when actually needed */
    if (palette_dirty) {
        palette_dirty = 0;
        ppu_load_palette();
    }

    /* Update score display during VBlank (only in gameplay) */
    if (game_state == STATE_PLAY) {
        update_score_display();

        /* Update lives display */
        if (lives_dirty) {
            unsigned char j;
            lives_dirty = 0;
            ppu_addr(0x2021);
            for (j = 0; j < 9; ++j) {
                PPUDATA = (j < lives_display) ? BG_STAR : BG_BLANK;
            }
        }
    }
}

/* ===========================================================================
 * Game logic: Player
 * =========================================================================== */

static void fire_bullet(void)
{
    unsigned char i;

    /* Find free slot for center bullet */
    for (i = 0; i < MAX_BULLETS; ++i) {
        if (!pbullet_active[i]) break;
    }
    if (i >= MAX_BULLETS) return;

    pbullet_active[i] = 1;
    pbullet_type[i] = 0;
    pbullet_x[i] = player_x;
    pbullet_y[i] = player_y - 8;

    /* Wide shot for power level >= 2 */
    if (power_level >= 2) {
        unsigned char j;
        /* Left bullet */
        for (j = 0; j < MAX_BULLETS; ++j) {
            if (!pbullet_active[j]) break;
        }
        if (j < MAX_BULLETS) {
            pbullet_active[j] = 1;
            pbullet_type[j] = 1;
            pbullet_x[j] = player_x - 6;
            pbullet_y[j] = player_y - 4;
        }
        /* Right bullet */
        for (j = 0; j < MAX_BULLETS; ++j) {
            if (!pbullet_active[j]) break;
        }
        if (j < MAX_BULLETS) {
            pbullet_active[j] = 1;
            pbullet_type[j] = 2;
            pbullet_x[j] = player_x + 6;
            pbullet_y[j] = player_y - 4;
        }
    }
}

static void spawn_effect(unsigned char x, unsigned char y)
{
    unsigned char i;
    for (i = 0; i < MAX_EFFECTS; ++i) {
        if (!effect_timer[i]) {
            effect_x[i] = x;
            effect_y[i] = y;
            effect_timer[i] = 12;
            return;
        }
    }
}

static void kill_enemy(unsigned char idx)
{
    spawn_effect(enemy_x[idx], enemy_y[idx]);

    switch (enemy_type[idx]) {
    case 1: add_score_val(100); break;
    case 2: add_score_val(200); break;
    case 3: add_score_val(500); break;
    }

    enemy_type[idx] = 0;
    play_sfx(3);
}

static void use_bomb(void)
{
    unsigned char i;

    --bombs;
    bomb_flash = BOMB_FLASH_TIME;

    /* Kill all enemy bullets */
    for (i = 0; i < MAX_ENEMY_BULLETS; ++i) ebullet_active[i] = 0;

    /* Damage all enemies */
    for (i = 0; i < MAX_ENEMIES; ++i) {
        if (!enemy_type[i]) continue;
        if (enemy_hp[i] <= 3) {
            kill_enemy(i);
        } else {
            enemy_hp[i] -= 3;
        }
    }

    /* Damage boss */
    if (boss_active) {
        if (boss_hp <= 3) {
            boss_active = 0;
            spawn_effect(boss_x, boss_y);
            add_score_val(10000);
            game_state = STATE_CLEAR;
            stage_timer = 0;
        } else {
            boss_hp -= 3;
        }
    }
}

static void player_die(void)
{
    player_state = 1;  /* exploding */
    player_timer = 30;
    play_sfx(4);
    spawn_effect(player_x, player_y);
}

static void update_player(void)
{
    if (player_state == 1) {
        /* Exploding */
        if (--player_timer == 0) {
            if (lives == 0) {
                game_state = STATE_GAMEOVER;
                draw_gameover_screen();
                return;
            }
            --lives;
            lives_display = lives;
            lives_dirty = 1;
            player_x = PLAYER_START_X;
            player_y = PLAYER_START_Y;
            player_state = 0;
            player_timer = INVINCIBLE_TIME;
            if (power_level > 1) --power_level;
        }
        return;
    }
    if (player_state == 2) return;  /* dead */

    /* Invincibility countdown */
    if (player_timer) --player_timer;

    /* Movement with clamping */
    if (pad1 & BTN_UP) {
        if (player_y > PLAYER_MIN_Y + PLAYER_SPEED) player_y -= PLAYER_SPEED;
        else player_y = PLAYER_MIN_Y;
    }
    if (pad1 & BTN_DOWN) {
        if (player_y < PLAYER_MAX_Y - PLAYER_SPEED) player_y += PLAYER_SPEED;
        else player_y = PLAYER_MAX_Y;
    }
    if (pad1 & BTN_LEFT) {
        if (player_x > PLAYER_MIN_X + PLAYER_SPEED) player_x -= PLAYER_SPEED;
        else player_x = PLAYER_MIN_X;
    }
    if (pad1 & BTN_RIGHT) {
        if (player_x < PLAYER_MAX_X - PLAYER_SPEED) player_x += PLAYER_SPEED;
        else player_x = PLAYER_MAX_X;
    }

    /* Shooting */
    if (shot_timer) {
        --shot_timer;
    } else if (pad1 & BTN_A) {
        fire_bullet();
        shot_timer = SHOT_COOLDOWN;
        play_sfx(1);
    }

    /* Bomb */
    if ((pad1_new & BTN_B) && bombs > 0) {
        use_bomb();
    }

    ++player_anim;
}

/* ===========================================================================
 * Game logic: Bullets
 * =========================================================================== */

static void update_player_bullets(void)
{
    unsigned char i, spd;
    spd = (power_level >= 3) ? BULLET_SPEED + 1 : BULLET_SPEED;
    for (i = 0; i < MAX_BULLETS; ++i) {
        if (!pbullet_active[i]) continue;
        if (pbullet_y[i] < spd) {
            pbullet_active[i] = 0;
        } else {
            pbullet_y[i] -= spd;
        }
    }
}

static void update_enemy_bullets(void)
{
    unsigned char i;
    for (i = 0; i < MAX_ENEMY_BULLETS; ++i) {
        if (!ebullet_active[i]) continue;
        ebullet_x[i] = (unsigned char)((signed char)ebullet_x[i] + ebullet_vx[i]);
        ebullet_y[i] = (unsigned char)((signed char)ebullet_y[i] + ebullet_vy[i]);

        /* Off screen? */
        if (ebullet_y[i] > 240 || ebullet_x[i] > 248) {
            ebullet_active[i] = 0;
        }
    }
}

/* ===========================================================================
 * Game logic: Enemies
 * =========================================================================== */

static void enemy_fire(unsigned char idx)
{
    unsigned char i;
    signed char dx, dy;

    for (i = 0; i < MAX_ENEMY_BULLETS; ++i) {
        if (!ebullet_active[i]) break;
    }
    if (i >= MAX_ENEMY_BULLETS) return;

    ebullet_active[i] = 1;
    ebullet_x[i] = enemy_x[idx];
    ebullet_y[i] = enemy_y[idx] + 8;

    /* Aim at player (simplified) */
    dx = (signed char)(player_x - enemy_x[idx]);
    dy = (signed char)(player_y - enemy_y[idx]);

    /* Normalize to speed 2 */
    if (dx > 16) dx = ENEMY_BULLET_SPEED;
    else if (dx < -16) dx = -ENEMY_BULLET_SPEED;
    else dx = (dx > 0) ? 1 : (dx < 0) ? -1 : 0;

    if (dy > 16) dy = ENEMY_BULLET_SPEED;
    else if (dy < -16) dy = -ENEMY_BULLET_SPEED;
    else dy = (dy > 0) ? 1 : (dy < 0) ? -1 : 0;

    if (dy == 0) dy = ENEMY_BULLET_SPEED;  /* always move downward at least */

    ebullet_vx[i] = dx;
    ebullet_vy[i] = dy;
}

static void check_enemy_spawn(void)
{
    if (boss_active) return;
    if (!spawn_ptr) return;

    while (spawn_scroll != 0xFF && (unsigned char)scroll_pos >= spawn_scroll) {
        unsigned char type, x, y, pattern, i;
        type    = spawn_ptr[1];
        x       = spawn_ptr[2];
        y       = spawn_ptr[3];
        pattern = spawn_ptr[4];

        /* Find free enemy slot */
        for (i = 0; i < MAX_ENEMIES; ++i) {
            if (enemy_type[i] == 0) break;
        }
        if (i < MAX_ENEMIES) {
            enemy_type[i]    = type;
            enemy_x[i]       = x;
            enemy_y[i]       = y;
            enemy_hp[i]      = (type == 3) ? 3 : (type == 2) ? 1 : 1;
            enemy_state[i]   = 0;
            enemy_timer[i]   = 0;
            enemy_pattern[i] = pattern;
            enemy_dir[i]     = 0;
        }

        spawn_ptr += 5;
        spawn_scroll = spawn_ptr[0];

        if (spawn_scroll == 0xFF) {
            /* Boss trigger */
            boss_active = 1;
            boss_hp     = 80;
            boss_x      = 120;
            boss_y      = 30;
            boss_timer  = 0;
            boss_phase  = 0;
            boss_dir    = 0;
        }
    }
}

static void update_enemies(void)
{
    unsigned char i;
    for (i = 0; i < MAX_ENEMIES; ++i) {
        if (!enemy_type[i]) continue;

        ++enemy_timer[i];

        switch (enemy_pattern[i]) {
        case 0: /* straight down */
            enemy_y[i] += 2;
            break;
        case 1: /* sine wave */
            enemy_y[i] += 2;
            enemy_x[i] = (unsigned char)(
                (signed char)enemy_x[i] + sine_table[enemy_timer[i] & 31] / 4
            );
            break;
        case 2: /* swoop from left */
            enemy_y[i] += 2;
            if (enemy_x[i] < 200) enemy_x[i] += 4;
            break;
        case 3: /* swoop from right */
            enemy_y[i] += 2;
            if (enemy_x[i] > 20) enemy_x[i] -= 4;
            break;
        }

        /* Fire bullets (fighters and bombers) */
        if (enemy_type[i] >= 2 && (enemy_timer[i] & 63) == 30) {
            enemy_fire(i);
        }

        /* Remove if off screen */
        if (enemy_y[i] > 240) {
            enemy_type[i] = 0;
        }
    }

    /* Boss update */
    if (boss_active) {
        ++boss_timer;
        /* Move left/right */
        if (boss_dir == 0) {
            boss_x += 2;
            if (boss_x >= 200) boss_dir = 1;
        } else {
            boss_x -= 2;
            if (boss_x <= 40) boss_dir = 0;
        }
        /* Fire periodically */
        if ((boss_timer & 31) == 0) {
            unsigned char j;
            for (j = 0; j < MAX_ENEMY_BULLETS; ++j) {
                if (!ebullet_active[j]) break;
            }
            if (j < MAX_ENEMY_BULLETS) {
                ebullet_active[j] = 1;
                ebullet_x[j] = boss_x;
                ebullet_y[j] = boss_y + 24;
                ebullet_vx[j] = 0;
                ebullet_vy[j] = 5;
            }
        }
    }
}

/* ===========================================================================
 * Collision detection (AABB)
 * =========================================================================== */

static unsigned char boxes_overlap(unsigned char ax, unsigned char ay,
                                    unsigned char aw, unsigned char ah,
                                    unsigned char bx, unsigned char by,
                                    unsigned char bw, unsigned char bh)
{
    unsigned char dx, dy;
    dx = (ax > bx) ? ax - bx : bx - ax;
    dy = (ay > by) ? ay - by : by - ay;
    return (dx < (aw + bw) / 2) && (dy < (ah + bh) / 2);
}

static void check_collisions(void)
{
    unsigned char i, j;

    /* Player bullets vs enemies */
    for (i = 0; i < MAX_BULLETS; ++i) {
        if (!pbullet_active[i]) continue;
        for (j = 0; j < MAX_ENEMIES; ++j) {
            if (!enemy_type[j]) continue;
            if (boxes_overlap(pbullet_x[i], pbullet_y[i], 4, 8,
                              enemy_x[j], enemy_y[j], 8, 8)) {
                pbullet_active[i] = 0;
                play_sfx(2);
                if (--enemy_hp[j] == 0) {
                    kill_enemy(j);
                }
                break;
            }
        }
        /* Player bullets vs boss */
        if (pbullet_active[i] && boss_active) {
            if (boxes_overlap(pbullet_x[i], pbullet_y[i], 4, 8,
                              boss_x, boss_y, 24, 32)) {
                pbullet_active[i] = 0;
                play_sfx(2);
                if (--boss_hp == 0) {
                    boss_active = 0;
                    spawn_effect(boss_x, boss_y);
                    add_score_val(10000);
                    /* Stage clear */
                    game_state = STATE_CLEAR;
                }
            }
        }
    }

    /* Skip remaining checks if player is invincible or not alive */
    if (player_state != 0 || player_timer > 0) return;

    /* Enemy bullets vs player */
    for (i = 0; i < MAX_ENEMY_BULLETS; ++i) {
        if (!ebullet_active[i]) continue;
        if (boxes_overlap(ebullet_x[i], ebullet_y[i], 4, 4,
                          player_x, player_y, 8, 8)) {
            ebullet_active[i] = 0;
            player_die();
            return;
        }
    }

    /* Enemy bodies vs player */
    for (i = 0; i < MAX_ENEMIES; ++i) {
        if (!enemy_type[i]) continue;
        if (boxes_overlap(enemy_x[i], enemy_y[i], 8, 8,
                          player_x, player_y, 8, 8)) {
            player_die();
            return;
        }
    }

    /* Boss vs player */
    if (boss_active) {
        if (boxes_overlap(boss_x, boss_y, 24, 32,
                          player_x, player_y, 8, 8)) {
            player_die();
        }
    }
}

/* ===========================================================================
 * Effects
 * =========================================================================== */

static void update_effects(void)
{
    unsigned char i;
    for (i = 0; i < MAX_EFFECTS; ++i) {
        if (effect_timer[i]) --effect_timer[i];
    }
}

/* ===========================================================================
 * Scroll
 * =========================================================================== */

static void update_scroll(void)
{
    if (boss_active) return;

    /* Scroll up: decrease Y by 2 (wraps at 240 for NES) */
    if (scroll_y < 2) {
        scroll_y = scroll_y + 238;  /* 240 - 2 + scroll_y */
        scroll_y_hi ^= 0x02;  /* toggle nametable Y */
    } else {
        scroll_y -= 2;
    }

    scroll_pos += 2;
}

/* ===========================================================================
 * Build OAM
 * =========================================================================== */

static void build_oam(void)
{
    unsigned char i, tile;

    oam_clear();

    /* Sprite 0: for raster split (behind BG, at row 2 col 31) */
    /* Y=15 (scanline 16), X=248 — overlaps BG_SPR0 marker pixel at (16, 248) */
    oam_spr(248, 15, TILE_SPR0, 0x20);  /* attr $20 = behind BG */

    /* Player */
    if (player_state == 0) {
        /* Flicker during invincibility */
        if (player_timer && (frame_count & 0x02)) goto skip_player;

        tile = (player_anim & 0x08) ? TILE_PLAYER2_TL : TILE_PLAYER_TL;
        oam_spr(player_x - 8, player_y - 8, tile,     0x00);
        oam_spr(player_x,     player_y - 8, tile + 1, 0x00);
        oam_spr(player_x - 8, player_y,     tile + 2, 0x00);
        oam_spr(player_x,     player_y,     tile + 3, 0x00);
    } else if (player_state == 1) {
        /* Explosion */
        if (player_timer > 20)      tile = TILE_EXPLODE1;
        else if (player_timer > 10) tile = TILE_EXPLODE2;
        else                        tile = TILE_EXPLODE3;
        oam_spr(player_x - 4, player_y - 4, tile, 0x01);
    }
skip_player:

    /* Player bullets */
    for (i = 0; i < MAX_BULLETS; ++i) {
        if (!pbullet_active[i]) continue;
        tile = TILE_BULLET;
        if (pbullet_type[i] == 1) tile = TILE_BULLET_W1;
        if (pbullet_type[i] == 2) tile = TILE_BULLET_W2;
        oam_spr(pbullet_x[i] - 4, pbullet_y[i], tile, 0x02);
    }

    /* Enemies */
    for (i = 0; i < MAX_ENEMIES; ++i) {
        if (!enemy_type[i]) continue;
        if (enemy_type[i] == 3) {
            /* Bomber: 2x2 */
            oam_spr(enemy_x[i] - 8, enemy_y[i] - 8, TILE_ENEMY_BIG_TL, 0x01);
            oam_spr(enemy_x[i],     enemy_y[i] - 8, TILE_ENEMY_BIG_TR, 0x01);
            oam_spr(enemy_x[i] - 8, enemy_y[i],     TILE_ENEMY_BIG_BL, 0x01);
            oam_spr(enemy_x[i],     enemy_y[i],     TILE_ENEMY_BIG_BR, 0x01);
        } else {
            tile = (enemy_type[i] == 2) ? TILE_ENEMY2 : TILE_ENEMY1;
            oam_spr(enemy_x[i] - 4, enemy_y[i] - 4, tile, 0x01);
        }
    }

    /* Enemy bullets */
    for (i = 0; i < MAX_ENEMY_BULLETS; ++i) {
        if (!ebullet_active[i]) continue;
        oam_spr(ebullet_x[i] - 4, ebullet_y[i] - 4, TILE_ENEMY_BULLET, 0x02);
    }

    /* Boss: skull battlecruiser (3x3 tiles, H-flip symmetry) */
    if (boss_active) {
        /* Top row: wing origins + skull face */
        oam_spr(boss_x - 12, boss_y - 16, TILE_BOSS_TL, 0x01);
        oam_spr(boss_x - 4,  boss_y - 16, TILE_BOSS_TC, 0x01);
        oam_spr(boss_x + 4,  boss_y - 16, TILE_BOSS_TL, 0x41);
        /* Mid row: wings + core */
        oam_spr(boss_x - 12, boss_y - 8,  TILE_BOSS_ML, 0x01);
        oam_spr(boss_x - 4,  boss_y - 8,  TILE_BOSS_MC, 0x01);
        oam_spr(boss_x + 4,  boss_y - 8,  TILE_BOSS_ML, 0x41);
        /* Bottom row: weapon pods + engines */
        oam_spr(boss_x - 12, boss_y,      TILE_BOSS_BL, 0x01);
        oam_spr(boss_x - 4,  boss_y,      TILE_BOSS_BC, 0x01);
        oam_spr(boss_x + 4,  boss_y,      TILE_BOSS_BL, 0x41);
    }

    /* Effects */
    for (i = 0; i < MAX_EFFECTS; ++i) {
        if (!effect_timer[i]) continue;
        if (effect_timer[i] > 8)      tile = TILE_EXPLODE1;
        else if (effect_timer[i] > 4) tile = TILE_EXPLODE2;
        else                          tile = TILE_EXPLODE3;
        oam_spr(effect_x[i] - 4, effect_y[i] - 4, tile, 0x01);
    }
}

/* ===========================================================================
 * Game state updates
 * =========================================================================== */

static void start_new_game(void)
{
    player_x = PLAYER_START_X;
    player_y = PLAYER_START_Y;
    player_state = 0;
    player_timer = 0;
    shot_timer = 0;
    player_anim = 0;
    bomb_flash = 0;
    boss_active = 0;

    score_val = 0;
    lives = 3;
    lives_display = 3;
    lives_dirty = 0;
    bombs = 3;
    power_level = 1;
    stage_num = 1;

    scroll_y = 0;
    scroll_y_hi = 0;
    scroll_pos = 0;

    clear_all_entities();

    extend_next = 50000UL;

    spawn_ptr = spawn_table_stage1;
    spawn_scroll = spawn_ptr[0];

    draw_game_screen();

    game_state = STATE_STAGING;
    stage_timer = 120;
}

static void update_title(void)
{
    ++title_blink;

    if (pad1_new & BTN_START) {
        start_new_game();
        return;
    }

    oam_clear();
}

static void update_staging(void)
{
    if (--stage_timer == 0) {
        game_state = STATE_PLAY;
    }
    oam_clear();
    /* Always place sprite 0 so raster split works when transitioning to STATE_PLAY */
    oam_spr(248, 15, TILE_SPR0, 0x20);
}

static void update_play(void)
{
    /* Pause */
    if (pad1_new & BTN_START) {
        game_state = STATE_PAUSE;
        return;
    }

    update_scroll();
    update_player();
    update_player_bullets();
    check_enemy_spawn();
    update_enemies();
    update_enemy_bullets();
    check_collisions();
    update_effects();
    update_sfx();
    prepare_score_display();
    build_oam();
}

static void update_pause(void)
{
    if (pad1_new & BTN_START) {
        game_state = STATE_PLAY;
    }
}

static void update_gameover(void)
{
    oam_clear();
    if (pad1_new & BTN_START) {
        game_state = STATE_TITLE;
        draw_title_screen();
    }
}

static void update_clear(void)
{
    oam_clear();
    /* Simple: go back to title after a delay */
    if (++stage_timer > 180) {
        game_state = STATE_TITLE;
        draw_title_screen();
    }
}

/* ===========================================================================
 * Main
 * =========================================================================== */

void main(void)
{
    /* Init sound */
    sound_init();

    /* Load palette (initial load with rendering off) */
    ppu_load_palette();
    palette_dirty = 0;

    /* Draw title screen */
    draw_title_screen();

    game_state = STATE_TITLE;

    /* Main loop */
    for (;;) {
        wait_nmi();

        switch (game_state) {
        case STATE_TITLE:    update_title();    break;
        case STATE_PLAY:     update_play();     break;
        case STATE_PAUSE:    update_pause();    break;
        case STATE_GAMEOVER: update_gameover(); break;
        case STATE_CLEAR:    update_clear();    break;
        case STATE_STAGING:  update_staging();  break;
        }
    }
}
