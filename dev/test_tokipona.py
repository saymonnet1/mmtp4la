#!/usr/bin/env python3
"""Проверка toki pona-генератора на локальном Python-эмуляторе."""

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
BASE = os.environ.get("CHUBRIK_EMU_BASE") or "/workspace/emulator"
sys.path.insert(0, BASE)
import headless_test

MAX_WORDS = 10


class IdleStop(Exception):
    pass


class IdleEmu(headless_test.HarnessEmulator):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.idle_pending = False

    def read(self, address):
        if self.idle_pending:
            raise IdleStop()
        if self.version == 1 and address == 0x3E and not self.key_queue:
            self.idle_pending = True
        return super().read(address)

    def until_idle(self, limit=4000):
        self.idle_pending = False
        for _ in range(limit):
            try:
                self.update([], 1)
            except IdleStop:
                return
        raise RuntimeError("программа не вернулась в ожидание Enter")


def vocabulary():
    words = set()
    with open(os.path.join(ROOT, "corpus.txt"), "r", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if line and not line.startswith("#"):
                words.update(line.split())
    return words


def make_emu():
    emu = IdleEmu(version=1)
    emu.filename = os.path.join(ROOT, "tokipona.asm")
    emu.load()
    if emu.compilation_error:
        raise RuntimeError("ошибка компиляции tokipona.asm")
    emu.pause = False
    emu.speed = 50000

    emu.output = []
    original = emu.update_ports

    def capture(ind, value):
        if ind == 0x3C:
            emu.output.append(value)
        return original(ind, value)

    emu.update_ports = capture
    emu.until_idle()
    return emu


def output_text(emu):
    return "".join(chr(c) for c in emu.output)


def extract_phrase(text, boot=False):
    if boot:
        text = text.split("toki pona\n", 1)[1]
    else:
        text = text[1:]  # программа печатает перевод строки после Enter
    marker = ".\n> "
    assert marker in text, repr(text)
    phrase = text.rsplit(marker, 1)[0]
    return phrase


def check_phrase(phrase):
    words = phrase.split()
    assert 1 <= len(words) <= MAX_WORDS, phrase
    assert all(word in vocabulary() for word in words), (phrase, words)


def main():
    emu = make_emu()
    text = output_text(emu)
    assert "toki pona\n" in text, repr(text)
    check_phrase(extract_phrase(text, boot=True))

    # Любая клавиша, кроме Enter, ничего не генерирует.
    emu.output.clear()
    emu.key_queue.append(ord("x"))
    emu.until_idle()
    assert emu.output == [], emu.output

    # Enter генерирует следующую фразу.
    for _ in range(5):
        emu.output.clear()
        emu.key_queue.append(0x0A)
        emu.until_idle()
        check_phrase(extract_phrase(output_text(emu)))

    print("toki pona: OK")


if __name__ == "__main__":
    main()
