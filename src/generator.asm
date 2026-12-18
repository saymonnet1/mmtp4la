; Генератор фраз. Банки слов: WORD_BANK_BASE + id, id START_ID — служебный
; стартовый банк, id 0xFE — конец фразы.
.bank TOKIPONA_BANK_2

generate_loop:
  ldi a, START_ID
  st a, cur_word
  ldi a, MAX_WORDS
  st a, words_left
  ldi a, 1
  st a, first_word

gen_loop:
  ld a, words_left
  test a
  jz phrase_end

  ld a, cur_word
  ldi b, WORD_BANK_BASE
  add a, b
  ldi b, pick_next
  ldi c, after_pick
  jmp do_call

after_pick:
  ld a, next_word
  ldi b, 0xFE
  cmp a, b
  jz phrase_end

  ; Пробел ставим только перед словами, начиная со второго.
  ld a, first_word
  test a
  jnz no_space
  ldi a, 0x20
  st a, 0x3C
  jmp print_next
no_space:
  clr a
  st a, first_word

print_next:
  ld a, next_word
  ldi b, WORD_BANK_BASE
  add a, b
  ldi b, print_word
  ldi c, after_print
  jmp do_call

after_print:
  ld a, next_word
  st a, cur_word
  ld a, words_left
  dec a
  st a, words_left
  jmp gen_loop

phrase_end:
  ldi a, 0x2E
  st a, 0x3C
  ldi a, 0x0A
  st a, 0x3C
  ldi a, 0x3E
  st a, 0x3C
  ldi a, 0x20
  st a, 0x3C

wait_enter:
  ld a, 0x3E
  test a
  jz wait_enter
  ldi b, 0x0A
  cmp a, b
  jnz wait_enter

  ldi a, 0x0A
  st a, 0x3C
  jmp generate_loop
