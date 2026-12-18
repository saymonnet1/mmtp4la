#!/usr/bin/env python3
"""Собрать toki pona-модель и ассемблерные исходники для Chubrik v2.

Модель — биграммная марковская цепь по словам. Для каждого слова в отдельном
банке хранятся строка слова и список следующих слов. Список дополняется до
степени двойки, чтобы выбор был одним `rnd` + `and`.

Результаты:
  tokipona.asm         — для локального Python-эмулятора;
  tokipona_online.asm  — для онлайн-компилятора Chubrik;
  build/config.asm     — константы модели;
  build/data.asm       — банки слов (имена банков для онлайн-компилятора).
"""

import os
import re
from collections import Counter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "src")
BUILD = os.path.join(ROOT, "build")

WORD_BANK_BASE = 16
MAX_TRANSITIONS = 64
MAX_WORDS = 10
END_WORD = 0xFE
MAX_WORD_LEN = 31


def read(path):
    with open(path, "r", encoding="utf-8") as f:
        return f.read()


def load_corpus():
    sentences = []
    with open(os.path.join(ROOT, "corpus.txt"), "r", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            words = line.split()
            if not words:
                continue
            sentences.append(words)
    if not 1 <= len(sentences) <= 64:
        raise SystemExit(f"нужно от 1 до 64 предложений, получено {len(sentences)}")
    return sentences


def pad_state(counts):
    """Вернуть (mask, entries) для словаря {id: count}."""
    expanded = []
    for word_id, count in counts.items():
        expanded.extend([word_id] * count)

    if not expanded:
        return 0, []
    if all(x == END_WORD for x in expanded):
        return 0, []

    target = 2
    while target < len(expanded):
        target *= 2
    if target > MAX_TRANSITIONS:
        raise SystemExit(
            f"слишком много переходов: {len(expanded)} (максимум {MAX_TRANSITIONS})"
        )

    # Дополняем повторением уже имеющихся вариантов. Это немного смещает
    # вероятности, зато выбор становится быстрым и не требует деления.
    padded = [expanded[i % len(expanded)] for i in range(target)]
    return target - 1, padded


def make_model(sentences):
    words = sorted({w for sentence in sentences for w in sentence})
    if len(words) + 1 > 254:
        raise SystemExit("слишком большой словарь")

    for word in words:
        try:
            raw = word.encode("ascii")
        except UnicodeEncodeError:
            raise SystemExit(f"слово не в ASCII: {word!r}")
        if len(raw) > MAX_WORD_LEN:
            raise SystemExit(f"слово длиннее {MAX_WORD_LEN} символов: {word!r}")

    word_id = {word: i for i, word in enumerate(words)}
    start_id = len(words)

    start_counts = Counter(sentence[0] for sentence in sentences)
    transitions = {word: Counter() for word in words}

    for sentence in sentences:
        for a, b in zip(sentence, sentence[1:]):
            transitions[a][word_id[b]] += 1
        transitions[sentence[-1]][END_WORD] += 1

    states = []
    # Обычные слова.
    for word in words:
        counts = transitions[word]
        mask, entries = pad_state(counts)
        states.append((word_id[word], word, counts, mask, entries))
    # Служебный стартовый банк: его переходы — первые слова предложений.
    mask, entries = pad_state(Counter({word_id[w]: c for w, c in start_counts.items()}))
    states.append((start_id, "", start_counts, mask, entries))

    return words, start_id, states


def emit_data(states):
    lines = []
    for state_id, word, counts, mask, entries in states:
        bank = WORD_BANK_BASE + state_id
        label = "start" if word == "" else repr(word)
        lines.append(f"; state {state_id} {label}: mask={mask}, entries={len(entries)}")
        lines.append(f".bank TOKIPONA_BANK_{bank}")
        raw = word.encode("ascii")
        header = [len(raw)] + list(raw)
        header += [0] * (32 - len(header))
        data = header + [mask] + entries
        if len(data) > 128:
            raise SystemExit(f"банк слова {word!r} не помещается: {len(data)} байт")
        for i in range(0, len(data), 16):
            chunk = data[i:i + 16]
            label = f"TOKIPONA_DATA_{bank}_{i // 16}"
            lines.append("  " + label + " db " + ",".join(str(x) for x in chunk))
    return "\n".join(lines)


def emit_zero_banks(first, last):
    lines = []
    for bank in range(first, last + 1):
        lines.append(f".bank TOKIPONA_BANK_{bank}")
        for i in range(8):
            lines.append(f"  TOKIPONA_ZERO_{bank}_{i} db " + ",".join(["0"] * 16))
    return "\n".join(lines)


def main():
    sentences = load_corpus()
    words, start_id, states = make_model(sentences)

    max_bank = WORD_BANK_BASE + start_id
    if max_bank >= 255:
        raise SystemExit("адреса банков выходят за 255")

    os.makedirs(BUILD, exist_ok=True)

    config = "\n".join([
        "; Константы, сгенерированные tools/build.py",
        f"WORD_BANK_BASE equ {WORD_BANK_BASE}",
        f"START_ID equ {start_id}",
        f"MAX_WORDS equ {MAX_WORDS}",
        "",
    ])

    data_text = emit_data(states)
    with open(os.path.join(BUILD, "config.asm"), "w", encoding="utf-8") as f:
        f.write(config)
    with open(os.path.join(BUILD, "data.asm"), "w", encoding="utf-8") as f:
        f.write(data_text + "\n")

    common = read(os.path.join(SRC, "common.asm"))
    boot = read(os.path.join(SRC, "boot.asm"))
    generator = read(os.path.join(SRC, "generator.asm"))

    # Для онлайн-компилятора заполняем пропущенные номера банков.
    gaps = ""
    if WORD_BANK_BASE > 3:
        gaps = emit_zero_banks(3, WORD_BANK_BASE - 1) + "\n"

    named_source = "\n".join([
        "; toki pona Markov generator for Chubrik v2",
        config,
        common,
        boot,
        generator,
        gaps,
        data_text,
        "",
    ])

    with open(os.path.join(ROOT, "tokipona_online.asm"), "w", encoding="utf-8") as f:
        f.write(named_source)

    local_source = "\n".join([
        "; toki pona Markov generator for Chubrik v2 (local emulator)",
        ".set_terminal_w 12",
        ".set_terminal_h 4",
        named_source,
    ])
    local_source = re.sub(
        r"^\.bank TOKIPONA_BANK_(\d+)\s*$",
        r".bank \1",
        local_source,
        flags=re.MULTILINE,
    )
    with open(os.path.join(ROOT, "tokipona.asm"), "w", encoding="utf-8") as f:
        f.write(local_source)

    max_entries = max(len(e) for _, _, _, _, e in states)
    print(f"предложений: {len(sentences)}")
    print(f"слов: {len(words)} (id 0..{len(words)-1}), стартовый банк {max_bank}")
    print(f"банков слов: {len(states)}, максимальный список: {max_entries}")
    print("записано: tokipona.asm, tokipona_online.asm, build/config.asm, build/data.asm")


if __name__ == "__main__":
    main()
