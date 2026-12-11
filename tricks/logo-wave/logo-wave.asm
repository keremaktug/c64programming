// C64 trick: a waving logo.
// The program writes a new horizontal scroll value to $d016 on every raster line
// of the logo, so every pixel line of the logo is shifted by a different amount.

BasicUpstart2(start)

.const SCREEN = $0400
.const COLORS = $d800
.const LOGO_ROW = 9                 // Text row of the top of the logo.
.const LOGO_COLUMN = 11
.const LOGO_WIDTH = 17
.const WAVE_START = 120             // First raster line we change (a few lines above the logo).
.const WAVE_END = 180               // First raster line after the logo.
.const WAVE_LENGTH = 32             // Raster lines in one full wave.
.const NORMAL_SCROLL = $08          // 40 columns, no horizontal scroll.

.var logo = List().add(
    "##### ##### ##  #",
    "##    ##    ##  #",
    "##    ##    ##  #",
    "##    ##### #####",
    "##    ##  #     #",
    "##    ##  #     #",
    "##### #####     #")
.var rowColors = List().add(2, 8, 7, 5, 3, 14, 4)

start:
    sei                             // No interrupts: our timing must not be disturbed.
    lda #0
    sta $d020
    sta $d021
    jsr $e544                       // Clear the screen.

    // Copy the logo to the screen, one row at a time, each row in its own color.
    .for (var row = 0; row < logo.size(); row++) {
        ldx #LOGO_WIDTH - 1
    !copy:
        lda logoData + row * LOGO_WIDTH,x
        sta SCREEN + (LOGO_ROW + row) * 40 + LOGO_COLUMN,x
        lda #rowColors.get(row)
        sta COLORS + (LOGO_ROW + row) * 40 + LOGO_COLUMN,x
        dex
        bpl !copy-
    }

frame:
    lda #WAVE_START
!waitStart:
    cmp $d012
    bne !waitStart-

    ldx wavePhase                   // X walks through the wave table.
    ldy #WAVE_START                 // Y is the raster line we wait for.
!line:
    lda waveScroll,x
!waitLine:
    cpy $d012
    bne !waitLine-
    sta $d016                       // The new scroll value for this line.
    inx
    iny
    cpy #WAVE_END
    bcs !done+                      // Equal or past, not just equal.
    tya
    and #7
    cmp #3                          // Is the next line a badline?
    bne !line-

    // On a badline the VIC-II stops the CPU for about 40 cycles, so a write
    // on that line would come too late. Write its value now, at the end of this line.
    .for (var i = 0; i < 10; i++) {
        nop
    }
    bit $00
    lda waveScroll,x
    sta $d016
    inx
    iny
    jmp !line-

!done:
    lda #NORMAL_SCROLL
    sta $d016                       // The rest of the screen is not scrolled.
    inc wavePhase                   // Next frame, the wave starts one step later.
    lda wavePhase
    cmp #WAVE_LENGTH
    bne frame
    lda #0
    sta wavePhase
    jmp frame

wavePhase: .byte 0

// One sine wave, plus enough extra values for every line of the logo.
waveScroll:
    .fill WAVE_LENGTH + WAVE_END - WAVE_START, NORMAL_SCROLL + round(3.5 + 3.5 * sin(i * 2 * PI / WAVE_LENGTH))

logoData:
    .for (var row = 0; row < logo.size(); row++) {
        .for (var column = 0; column < LOGO_WIDTH; column++) {
            .byte logo.get(row).charAt(column) == '#' ? 160 : 32
        }
    }
