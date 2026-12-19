#!/usr/bin/env bash

zig build c-lib -Dtrace # --release=safe

python setup.py build_ext --inplace

LD_LIBRARY_PATH=../zig-out/lib python pokerev_tests.py
