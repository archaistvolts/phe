# sudo sysctl -w kernel.perf_event_paranoid=0

release="${release:-small}"
strip="${strip:-true}"
variant="${variant:-high7}"
target="${target:-poker_eval}"
target2="${target2:-phe_c}"

# set -xe

runBench() {

    zig build --release=$release -DbenchV=$variant -Dstrip=$strip -Dbench-target=$target2
    cp zig-out/bin/bench zig-out/bin/bench-$target2-$variant-$release

    zig build --release=$release -DbenchV=$variant -Dstrip=$strip -Dbench-target=$target
    cp zig-out/bin/bench zig-out/bin/bench-$target-$variant-$release


    ~/Documents/Code/zig/poop/zig-out/bin/poop -d 1000 \
        zig-out/bin/bench-$target2-$variant-$release \
        zig-out/bin/bench-$target-$variant-$release
    # zig-out/bin/bench-$target2-$variant-$release \
}

runBench2() {
    # echo "$target-$variant-$release"
    zig build bench -Dverbose -DbenchV=$variant --release=$release -Dstrip=$strip -Dbench-target=$target
}

bench="${bench:-1}"

run() {
    if [ "$bench" = "1" ]; then
    	runBench
    else
        runBench2
    fi
}
# release=off variant=high5 strip=false runBench
# release=off variant=high7 strip=false runBench
echo "-- $target"
release=small variant=high5 run
release=small variant=high7 run
release=fast  variant=high5 run
release=fast  variant=high7 run

target=phe_c
echo "-- $target"
release=small variant=high5 run
release=small variant=high7 run
release=fast  variant=high5 run
release=fast  variant=high7 run
