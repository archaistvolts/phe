#!/usr/bin/env python3

import random
import subprocess
from itertools import combinations
from turtle import mainloop
from datetime import datetime
from pokerkit import (
    StandardHighHand,
    RegularLowHand,
    OmahaHoldemHand,
    OmahaEightOrBetterLowHand,
    StandardLowHand,
    ShortDeckHoldemHand,
)

BIN = "./zig-out/bin/poker-eval"
TRIALS = 1_000_000

rng = random.Random(datetime.now().timestamp())

RANKS = "23456789TJQKA"
RANKS_SHORT = "6789TJQKA"
SUITS = "cdhs"
DECK = [rank + suit for rank in RANKS for suit in SUITS]
DECK_SHORT = [rank + suit for rank in RANKS_SHORT for suit in SUITS]

def pokerkit_best_five(cards, hand_type):
    return max(hand_type("".join(five)) for five in combinations(cards, 5))


def pokerkit_compare(a, b):
    # +1: first is stronger; 0: tie; -1: second is stronger.
    # None means no qualifying Omaha low.
    if a is None:
        return 0 if b is None else -1
    if b is None:
        return 1
    return (a > b) - (a < b)

def poker_eval_compare(mode, handa, handb):
    args = [BIN, "order", mode, handa, handb]
    # print(" ".join(args))
    result = subprocess.run(
        args,
        check=True,
        capture_output=True,
        text=True,
    )

    return int(result.stdout.strip())

def check(mode, refa, refb, handa, handb):
    expected = pokerkit_compare(refa, refb)
    actual = poker_eval_compare(mode, handa, handb)
    if actual != expected:
        print(f"MISMATCH: {mode}")
        print(f"hands: {refa} {refb}")
        print(f"hands: {handa} {handb}")
        print("PokerKit:", expected)
        print("your CLI:", actual)
        result = subprocess.run(
            [BIN, "display", mode, handa, handb],
            check=True,
            capture_output=True,
            text=True,
        )
        print(result.stdout)
        print(result.stderr)
        raise SystemExit(1)


def test_cards(hand_kind, HandType, n):
    dealt = rng.sample(DECK_SHORT if hand_kind == "short" else DECK, 2 * n)
    handa, handb = dealt[:n], dealt[n:]

    refa = pokerkit_best_five(handa, HandType)
    refb = pokerkit_best_five(handb, HandType)

    check(hand_kind, refa, refb, ''.join(handa), ''.join(handb))


def test_omaha(mode):
    dealt = rng.sample(DECK, 13)
    holea, holeb, board = dealt[:4], dealt[4:8], dealt[8:13]

    if mode == "omaha":
        refa = OmahaHoldemHand.from_game("".join(holea), "".join(board))
        refb = OmahaHoldemHand.from_game("".join(holeb), "".join(board))
    elif mode == "omaha8":
        try:
            refa = OmahaEightOrBetterLowHand.from_game(
                "".join(holea), "".join(board)
            )
        except ValueError:
            refa = None

        try:
            refb = OmahaEightOrBetterLowHand.from_game(
                "".join(holeb), "".join(board)
            )
        except ValueError:
            refb = None
    else:
        assert(False)

    check(mode, refa, refb, "".join(holea) + "".join(board), "".join(holeb) + "".join(board))

for i in range(TRIALS):
    game = rng.choice(("high", "low", "short", "omaha", "omaha8", "low_standard"))
    if i % 1000 == 0: print(f"{i}")

    if game == "high":
        test_cards("high", StandardHighHand, rng.randint(5, 8))
    elif game == "low":
        test_cards("low", RegularLowHand, rng.randint(5, 8))
    elif game == "short":
        test_cards("short", ShortDeckHoldemHand, rng.randint(5, 8))
    elif game == "omaha" or game == "omaha8":
        test_omaha(game)
    elif game == "low_standard":
        test_cards("low_standard", StandardLowHand, rng.randint(5, 8))
    else:
        assert(False) # test_omaha(game)



print(f"Passed {TRIALS} random comparisons.")
