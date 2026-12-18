; toki pona Markov generator for Chubrik v2
; Константы, сгенерированные tools/build.py
WORD_BANK_BASE equ 16
START_ID equ 33
MAX_WORDS equ 10

; Общая память: запуск, вызовы между банками, переменные и помощники модели.
; Адреса 0x3A..0x3F — порты ввода-вывода, поэтому они пропущены.
STACK_BANK equ 255

jmp main

; a = целевой банк, b = целевой адрес, c = адрес возврата в банке вызывающего
do_call:
  ld d, 0x3F
  st a, call_tmp
  ldi a, STACK_BANK
  st a, 0x3F
  ld a, call_sp
  st d, a
  inc a
  st c, a
  inc a
  st a, call_sp
  ld a, call_tmp
  st a, 0x3F
  jmp b

do_return:
  ld a, call_sp
  dec a
  dec a
  st a, call_sp
  ldi b, STACK_BANK
  st b, 0x3F
  ld b, a
  inc a
  ld c, a
  st b, 0x3F
  jmp c

; Переменные модели.
call_sp db 128
call_tmp db 0
cur_word db 0
next_word db 0
words_left db 0
first_word db 0

; Добиваем до 0x3A и пропускаем порты 0x3A..0x3F.
; До этого места: jmp(2) + do_call(21) + do_return(16) + переменные(6) = 45,
; то есть адрес 0x2D; нужно 13 байт до 0x3A.
align_pad db 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
portpad db 0, 0, 0, 0, 0, 0

; Печатает слово из выбранного банка: длина в 0x80, символы с 0x81.
print_word:
  ldi b, 0x80
  ld a, b
  mov c, a
  inc b
pw_loop:
  ld a, b
  st a, 0x3C
  inc b
  dec c
  jnz pw_loop
  jmp do_return

; Выбирает следующее слово из выбранного банка.
; В 0xA0 лежит маска (степень двойки минус 1), в 0xA1 — варианты.
; Маска 0 означает конец фразы.
pick_next:
  ldi b, 0xA0
  ld a, b
  test a
  jz pn_end
  mov c, a
  rnd a
  and a, c
  ldi b, 0xA1
  add b, a
  ld a, b
  st a, next_word
  jmp do_return
pn_end:
  ldi a, 0xFE
  st a, next_word
  jmp do_return

; Загрузка: включаем терминал, чистим страницу, печатаем заголовок
; и передаём управление генератору во втором банке.
.bank TOKIPONA_BANK_1
title_str db "toki pona", 0

main:
  ldi a, 1
  st a, 0x3F
  ldi a, 1
  st a, 0x3E
  ldi a, 0x0C
  st a, 0x3C
  ldi a, 0x0D
  st a, 0x3C

  ldi b, title_str
title_loop:
  ld a, b
  test a
  jz title_done
  st a, 0x3C
  inc b
  jmp title_loop
title_done:
  ldi a, 0x0A
  st a, 0x3C

  ; Генератор работает во втором банке и не возвращается.
  ldi a, 2
  ldi b, generate_loop
  ldi c, main
  jmp do_call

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

.bank TOKIPONA_BANK_3
  TOKIPONA_ZERO_3_0 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_3_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_3_2 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_3_3 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_3_4 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_3_5 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_3_6 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_3_7 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
.bank TOKIPONA_BANK_4
  TOKIPONA_ZERO_4_0 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_4_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_4_2 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_4_3 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_4_4 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_4_5 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_4_6 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_4_7 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
.bank TOKIPONA_BANK_5
  TOKIPONA_ZERO_5_0 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_5_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_5_2 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_5_3 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_5_4 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_5_5 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_5_6 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_5_7 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
.bank TOKIPONA_BANK_6
  TOKIPONA_ZERO_6_0 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_6_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_6_2 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_6_3 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_6_4 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_6_5 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_6_6 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_6_7 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
.bank TOKIPONA_BANK_7
  TOKIPONA_ZERO_7_0 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_7_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_7_2 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_7_3 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_7_4 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_7_5 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_7_6 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_7_7 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
.bank TOKIPONA_BANK_8
  TOKIPONA_ZERO_8_0 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_8_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_8_2 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_8_3 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_8_4 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_8_5 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_8_6 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_8_7 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
.bank TOKIPONA_BANK_9
  TOKIPONA_ZERO_9_0 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_9_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_9_2 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_9_3 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_9_4 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_9_5 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_9_6 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_9_7 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
.bank TOKIPONA_BANK_10
  TOKIPONA_ZERO_10_0 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_10_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_10_2 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_10_3 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_10_4 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_10_5 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_10_6 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_10_7 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
.bank TOKIPONA_BANK_11
  TOKIPONA_ZERO_11_0 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_11_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_11_2 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_11_3 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_11_4 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_11_5 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_11_6 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_11_7 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
.bank TOKIPONA_BANK_12
  TOKIPONA_ZERO_12_0 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_12_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_12_2 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_12_3 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_12_4 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_12_5 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_12_6 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_12_7 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
.bank TOKIPONA_BANK_13
  TOKIPONA_ZERO_13_0 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_13_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_13_2 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_13_3 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_13_4 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_13_5 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_13_6 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_13_7 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
.bank TOKIPONA_BANK_14
  TOKIPONA_ZERO_14_0 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_14_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_14_2 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_14_3 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_14_4 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_14_5 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_14_6 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_14_7 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
.bank TOKIPONA_BANK_15
  TOKIPONA_ZERO_15_0 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_15_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_15_2 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_15_3 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_15_4 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_15_5 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_15_6 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_ZERO_15_7 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

; state 0 'anpa': mask=0, entries=0
.bank TOKIPONA_BANK_16
  TOKIPONA_DATA_16_0 db 4,97,110,112,97,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_16_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_16_2 db 0
; state 1 'e': mask=31, entries=32
.bank TOKIPONA_BANK_17
  TOKIPONA_DATA_17_0 db 1,101,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_17_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_17_2 db 31,8,8,8,8,8,8,8,8,17,17,3,29,29,29,29
  TOKIPONA_DATA_17_3 db 31,31,31,31,30,30,30,30,30,30,30,8,8,8,8,8
  TOKIPONA_DATA_17_4 db 8
; state 2 'esun': mask=1, entries=2
.bank TOKIPONA_BANK_18
  TOKIPONA_DATA_18_0 db 4,101,115,117,110,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_18_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_18_2 db 1,1,1
; state 3 'ijo': mask=0, entries=0
.bank TOKIPONA_BANK_19
  TOKIPONA_DATA_19_0 db 3,105,106,111,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_19_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_19_2 db 0
; state 4 'ike': mask=0, entries=0
.bank TOKIPONA_BANK_20
  TOKIPONA_DATA_20_0 db 3,105,107,101,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_20_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_20_2 db 0
; state 5 'jan': mask=7, entries=8
.bank TOKIPONA_BANK_21
  TOKIPONA_DATA_21_0 db 3,106,97,110,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_21_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_21_2 db 7,10,10,10,10,10,10,10,10
; state 6 'jo': mask=7, entries=8
.bank TOKIPONA_BANK_22
  TOKIPONA_DATA_22_0 db 2,106,111,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_22_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_22_2 db 7,1,1,1,1,1,1,1,1
; state 7 'ken': mask=3, entries=4
.bank TOKIPONA_BANK_23
  TOKIPONA_DATA_23_0 db 3,107,101,110,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_23_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_23_2 db 3,29,16,28,29
; state 8 'kili': mask=7, entries=8
.bank TOKIPONA_BANK_24
  TOKIPONA_DATA_24_0 db 4,107,105,108,105,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_24_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_24_2 db 7,254,254,254,254,254,254,254,23
; state 9 'kute': mask=1, entries=2
.bank TOKIPONA_BANK_25
  TOKIPONA_DATA_25_0 db 4,107,117,116,101,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_25_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_25_2 db 1,1,1
; state 10 'li': mask=15, entries=16
.bank TOKIPONA_BANK_26
  TOKIPONA_DATA_26_0 db 2,108,105,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_26_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_26_2 db 15,23,23,16,16,32,28,26,29,20,13,6,12,23,23,16
  TOKIPONA_DATA_26_3 db 16
; state 11 'lili': mask=0, entries=0
.bank TOKIPONA_BANK_27
  TOKIPONA_DATA_27_0 db 4,108,105,108,105,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_27_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_27_2 db 0
; state 12 'lon': mask=3, entries=4
.bank TOKIPONA_BANK_28
  TOKIPONA_DATA_28_0 db 3,108,111,110,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_28_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_28_2 db 3,30,30,30,14
; state 13 'lukin': mask=3, entries=4
.bank TOKIPONA_BANK_29
  TOKIPONA_DATA_29_0 db 5,108,117,107,105,110,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_29_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_29_2 db 3,1,1,1,1
; state 14 'ma': mask=0, entries=0
.bank TOKIPONA_BANK_30
  TOKIPONA_DATA_30_0 db 2,109,97,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_30_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_30_2 db 0
; state 15 'mi': mask=63, entries=64
.bank TOKIPONA_BANK_31
  TOKIPONA_DATA_31_0 db 2,109,105,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_31_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_31_2 db 63,23,4,27,11,16,16,16,32,32,32,32,32,32,32,7
  TOKIPONA_DATA_31_3 db 7,7,26,26,26,29,29,29,13,9,6,6,6,18,20,21
  TOKIPONA_DATA_31_4 db 2,28,28,28,28,28,12,12,22,22,23,4,27,11,16,16
  TOKIPONA_DATA_31_5 db 16,32,32,32,32,32,32,32,7,7,7,26,26,26,29,29
  TOKIPONA_DATA_31_6 db 29
; state 16 'moku': mask=15, entries=16
.bank TOKIPONA_BANK_32
  TOKIPONA_DATA_32_0 db 4,109,111,107,117,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_32_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_32_2 db 15,254,254,254,254,254,1,1,1,1,1,1,254,254,254,254
  TOKIPONA_DATA_32_3 db 254
; state 17 'ni': mask=0, entries=0
.bank TOKIPONA_BANK_33
  TOKIPONA_DATA_33_0 db 2,110,105,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_33_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_33_2 db 0
; state 18 'olin': mask=1, entries=2
.bank TOKIPONA_BANK_34
  TOKIPONA_DATA_34_0 db 4,111,108,105,110,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_34_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_34_2 db 1,1,1
; state 19 'ona': mask=7, entries=8
.bank TOKIPONA_BANK_35
  TOKIPONA_DATA_35_0 db 3,111,110,97,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_35_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_35_2 db 7,10,10,10,10,10,10,10,10
; state 20 'pali': mask=3, entries=4
.bank TOKIPONA_BANK_36
  TOKIPONA_DATA_36_0 db 4,112,97,108,105,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_36_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_36_2 db 3,254,1,1,1
; state 21 'pana': mask=1, entries=2
.bank TOKIPONA_BANK_37
  TOKIPONA_DATA_37_0 db 4,112,97,110,97,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_37_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_37_2 db 1,1,1
; state 22 'pilin': mask=3, entries=4
.bank TOKIPONA_BANK_38
  TOKIPONA_DATA_38_0 db 5,112,105,108,105,110,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_38_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_38_2 db 3,23,23,4,23
; state 23 'pona': mask=0, entries=0
.bank TOKIPONA_BANK_39
  TOKIPONA_DATA_39_0 db 4,112,111,110,97,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_39_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_39_2 db 0
; state 24 'sewi': mask=0, entries=0
.bank TOKIPONA_BANK_40
  TOKIPONA_DATA_40_0 db 4,115,101,119,105,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_40_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_40_2 db 0
; state 25 'sina': mask=15, entries=16
.bank TOKIPONA_BANK_41
  TOKIPONA_DATA_41_0 db 4,115,105,110,97,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_41_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_41_2 db 15,23,16,32,32,26,29,13,6,28,12,22,23,16,32,32
  TOKIPONA_DATA_41_3 db 26
; state 26 'sona': mask=7, entries=8
.bank TOKIPONA_BANK_42
  TOKIPONA_DATA_42_0 db 4,115,111,110,97,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_42_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_42_2 db 7,254,254,254,1,1,1,1,254
; state 27 'suli': mask=0, entries=0
.bank TOKIPONA_BANK_43
  TOKIPONA_DATA_43_0 db 4,115,117,108,105,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_43_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_43_2 db 0
; state 28 'tawa': mask=15, entries=16
.bank TOKIPONA_BANK_44
  TOKIPONA_DATA_44_0 db 4,116,97,119,97,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_44_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_44_2 db 15,30,30,30,30,254,254,254,31,31,14,24,0,30,30,30
  TOKIPONA_DATA_44_3 db 30
; state 29 'toki': mask=15, entries=16
.bank TOKIPONA_BANK_45
  TOKIPONA_DATA_45_0 db 4,116,111,107,105,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_45_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_45_2 db 15,254,254,254,254,23,23,23,28,28,1,254,254,254,254,23
  TOKIPONA_DATA_45_3 db 23
; state 30 'tomo': mask=15, entries=16
.bank TOKIPONA_BANK_46
  TOKIPONA_DATA_46_0 db 4,116,111,109,111,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_46_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_46_2 db 15,254,254,254,254,254,254,254,254,254,254,254,254,23,11,254
  TOKIPONA_DATA_46_3 db 254
; state 31 'waso': mask=0, entries=0
.bank TOKIPONA_BANK_47
  TOKIPONA_DATA_47_0 db 4,119,97,115,111,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_47_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_47_2 db 0
; state 32 'wile': mask=15, entries=16
.bank TOKIPONA_BANK_48
  TOKIPONA_DATA_48_0 db 4,119,105,108,101,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_48_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_48_2 db 15,16,16,16,16,28,28,26,26,20,20,16,16,16,16,28
  TOKIPONA_DATA_48_3 db 28
; state 33 start: mask=63, entries=64
.bank TOKIPONA_BANK_49
  TOKIPONA_DATA_49_0 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_49_1 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  TOKIPONA_DATA_49_2 db 63,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
  TOKIPONA_DATA_49_3 db 15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
  TOKIPONA_DATA_49_4 db 15,15,15,15,15,15,15,15,15,15,25,25,25,25,25,25
  TOKIPONA_DATA_49_5 db 25,25,25,25,25,19,19,19,19,19,5,5,5,5,5,5
  TOKIPONA_DATA_49_6 db 5
