# poker_eval
A fast and small poker evaluator written in zig for many variants including holdem, shortdeck, razz, and deuce to seven each with either 5, 6, 7 or 8 cards. And also with omaha and omaha8 (low) eval.

# Goals
Competitive with [PHE](https://github.com/HenryRLee/PokerHandEvaluator) eval but with more variants, smaller binary size, and no large lookup tables.

# Features
* A [C api](src/c_api_tests.c)
* A [python wrapper](python/pokerev_tests.py)

# About

### Rank
All eval methods return a 32 bit integer with a category in the high 6 bits and two 13 bit rank masks in bits 26-14 and 13-1:
```
bits: 32      26 :        13 :        0
        category : high_rank : low_rank
```
We can use integer comparison to check if one hand ranks higher than another.

##### Low ranks
Low and low standard rank categories order is inverted.  And their mid and low masks are negated to preserve integer comparison.  So a low hand rank is greater than a high hand rank.


##### Shortdeck ranks
Short deck categories flush and full house are swapped.

##### Examples
A high eval, one pair hand 22345 is `1:0b1:0b111` where 1 is the category `one_pair`.  The mid bits are a mask representing rank `2`.  And the low bits are a mask representing ranks `543`.

A high eval full house hand 22233 is `6:0b1:0b10` where the 6 is the category `full_house`, mid bits are a mask for rank `2`, and the low bits are the mask `3_`.

### Algorithms
The core eval methods operate on u64 masks layed out in suit major order and with ranks starting at 16 bit boundaries:

```
bits: 64              48              32              16               0
        ...sssssssssssss...hhhhhhhhhhhhh...ddddddddddddd...ccccccccccccc
```

For the most part, this layout is the key to fast eval in this project.  Most eval methods are implemented with very small lookup tables, light use of SIMD, and some bit twiddling.  I would recommend to read [root.zig](src/root.zig), maybe starting with `evaluateHigh5Cards()`.

# Benchmarks
Bench commands are shown below.  You should be able to run them yourself on linux compatible machines.  These are all approximate timings from an AMD Ryzen 7 5700X with avx2 and compiled with zig 0.17.1.

- high 7 card
```
$ variant=high7 bench=2 script/bench.sh
41.6M hands/s. high7 fast eval.
```
  - PHE
```
$ variant=high7 target=phe_c bench=2 script/bench.sh
31.3M hands/s. high7 fast phe_c.
```
- omaha high
```
$ variant=omaha bench=2 script/bench.sh
5.6M hands/s. omaha fast eval.
```
  - PHE
```
$ variant=omaha target=phe_c bench=2 script/bench.sh
15.3M hands/s. omaha fast phe_c.
```
- omaha8 (low only)
```
$ variant=omaha8 bench=2 script/bench.sh
13.3M hands/s. omaha8 fast eval.
```
- shortdeck 7 card
```
$ variant=short7 bench=2 script/bench.sh
39.1M hands/s. short7 fast eval.
```
- razz 7 card
```
$ variant=low7 bench=2 script/bench.sh
45.2M hands/s. low7 fast eval.
```
- deuce to seven, 7 card
```
$ variant=lowstd7 bench=2 script/bench.sh
11.4M hands/s. lowstd7 fast eval.
```

# Binary size
TODO: show binary size difference with PHE

# Random resources

* https://github.com/HenryRLee/PokerHandEvaluator
* https://github.com/zekyll/OMPEval
* https://github.com/tangentforks/TwoPlusTwoHandEvaluator
* https://github.com/kennethshackleton/SKPokerEval
* https://jonathanhsiao.com/blog/evaluating-poker-hands-with-bit-math
* https://github.com/eljefeo/dead-horse-eval/
* https://github.com/kennethshackleton/SKPokerEval
* https://github.com/deflexor/omaha_eval
* https://github.com/pokerinfra/poker-eval
* https://github.com/MarioSieg/Bit-Twiddling-Hacks-Collection/blob/master/bithax.h
