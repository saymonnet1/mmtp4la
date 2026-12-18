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
