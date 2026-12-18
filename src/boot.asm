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
