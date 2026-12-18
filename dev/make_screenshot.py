#!/usr/bin/env python3
"""Снять скриншот терминала с короткой первой фразой."""

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
os.environ.setdefault("SDL_VIDEODRIVER", "dummy")
os.environ.setdefault("SDL_AUDIODRIVER", "dummy")
sys.path.insert(0, HERE)

from test_tokipona import make_emu, output_text, extract_phrase  # noqa: E402
import pygame  # noqa: E402


def main():
    emu = None
    for _ in range(200):
        candidate = make_emu()
        text = output_text(candidate)
        phrase = extract_phrase(text, boot=True)
        emu = candidate
        if len(phrase) <= 10:
            break
    if emu is None:
        raise SystemExit("не удалось сгенерировать фразу")

    width, height = emu.console_w, emu.console_h
    cell_w, cell_h = emu.console[0][0].get_size()
    image = pygame.Surface((cell_w * width, cell_h * height))
    image.fill((255, 255, 255))
    for y, row in enumerate(emu.console):
        for x, cell in enumerate(row):
            image.blit(cell, (x * cell_w, y * cell_h))
    image = pygame.transform.scale(image, (image.get_width() * 4, image.get_height() * 4))
    path = os.path.join(ROOT, "screenshots", "terminal.png")
    pygame.image.save(image, path)
    print(f"saved {path} {image.get_size()}")
    print(f"phrase: {phrase}.")


if __name__ == "__main__":
    main()
