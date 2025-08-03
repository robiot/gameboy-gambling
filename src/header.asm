; Simple Game Boy Slot Machine Game
; Press A to "spin" the slots (minimal version)

INCLUDE "hardware.inc"

SECTION "Header", ROM0[$100]

  jp EntryPoint

  ds $150 - @, 0 ; Make room for the header

EntryPoint:
  ; Shut down audio circuitry
  xor a
  ldh [rAUDENA], a

  ; Do not turn the LCD off outside of VBlank
.wait_vblank
  ldh a, [rLY]
  cp LY_VBLANK
  jr c, .wait_vblank

  ; Turn the LCD off
  ld a, LCDCF_OFF
  ldh [rLCDC], a

  ; Copy the tile data
  ld de, Tiles
  ld hl, _VRAM
  ld bc, Tiles.end - Tiles
  call Copy

  ; Copy the tilemap
  ld de, Tilemap
  ld hl, _SCRN0
  ld bc, Tilemap.end - Tilemap
  call Copy

  ; Turn the LCD on
  ld a, LCDCF_ON | LCDCF_BGON
  ldh [rLCDC], a

  ; Set palette for red background
  ; %11_10_01_00 = 3=darkest (red), 2=dark gray, 1=light gray, 0=lightest
  ld a, %11_10_01_00
  ldh [rBGP], a

; Main game loop
GameLoop:
  ; Wait for VBlank
.wait_vblank_loop
  ldh a, [rLY]
  cp LY_VBLANK
  jr c, .wait_vblank_loop

  ; Check if A button is pressed
  call ReadJoypad
  ld a, [wJoypadPressed]
  and PADF_A
  jr z, GameLoop ; If A not pressed, continue loop

  ; A button was pressed - for now just continue
  ; (In future we'll add slot spinning logic here)
  jr GameLoop

; Subroutine to copy bc bytes from de to hl
Copy:
  ld a, [de]
  ld [hli], a
  inc de
  dec bc
  ld a, b
  or a, c
  jr nz, Copy
  ret

; Simple joypad reading routine
ReadJoypad:
  ; Save current state to previous
  ld a, [wJoypadCurrent]
  ld [wJoypadPrevious], a

  ; Read buttons (A, B, Select, Start)
  ld a, JOYP_GET_BTN
  ldh [rJOYP], a
  ldh a, [rJOYP]
  ldh a, [rJOYP] ; Read twice for stability
  cpl ; Invert bits (0 = pressed becomes 1 = pressed)
  and $0F
  ld b, a

  ; Read D-pad
  ld a, JOYP_GET_DPAD
  ldh [rJOYP], a
  ldh a, [rJOYP]
  ldh a, [rJOYP] ; Read twice for stability
  cpl ; Invert bits
  and $0F
  swap a ; Move to upper nibble
  or b ; Combine with buttons
  ld [wJoypadCurrent], a

  ; Calculate newly pressed buttons
  ld b, a ; Current state
  ld a, [wJoypadPrevious]
  cpl ; Invert previous
  and b ; Get newly pressed
  ld [wJoypadPressed], a

  ; Reset joypad
  ld a, JOYP_GET_NONE
  ldh [rJOYP], a
  ret

SECTION "Tile data", ROM0

Tiles:
  ; Tile $00 - All pixels color 3 (darkest shade = red background)
  dw `33333333, `33333333, `33333333, `33333333, `33333333, `33333333, `33333333, `33333333
  
  ; Tile $01 - All pixels color 0 (lightest shade = white square)
  dw `00000000, `00000000, `00000000, `00000000, `00000000, `00000000, `00000000, `00000000
.end

SECTION "Tilemap", ROM0

Tilemap:
  ; Create a big square in the middle of the screen
  ; Screen is 20x18 tiles visible, so we'll make a 6x6 square in the center
  
  ; Top rows (0-5): all background
  REPT 6
    REPT 32
      db $00
    ENDR
  ENDR
  
  ; Middle rows (6-11): square in center
  REPT 6
    ; Left margin (8 tiles)
    REPT 8
      db $00
    ENDR
    ; Square (6 tiles wide)
    REPT 6
      db $01
    ENDR
    ; Right margin (18 tiles)
    REPT 18
      db $00
    ENDR
  ENDR
  
  ; Bottom rows (12-17): all background
  REPT 6
    REPT 32
      db $00
    ENDR
  ENDR
.end

SECTION "Variables", WRAM0

wJoypadCurrent: db
wJoypadPrevious: db
wJoypadPressed: db
