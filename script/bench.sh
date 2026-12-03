# sudo sysctl -w kernel.perf_event_paranoid=0

release="${release:-small}"
strip="${strip:-true}"
variant="${variant:-high7}"
target1="${target1:-phe_c}"
target2="${target:-poker_eval}"

# set -xe

runBench() {

    zig build bench --release=$release -Dbench-variant=$variant -Dstrip=$strip -Dbench-target=$target1 -freference-trace
    cp zig-out/bin/bench zig-out/bin/bench-$target1-$variant-$release

    zig build bench --release=$release -Dbench-variant=$variant -Dstrip=$strip -Dbench-target=$target2 -freference-trace
    cp zig-out/bin/bench zig-out/bin/bench-$target2-$variant-$release


    ~/Documents/Code/zig/poop/zig-out/bin/poop -d 1000 \
        zig-out/bin/bench-$target1-$variant-$release \
        zig-out/bin/bench-$target2-$variant-$release
}

runBench2() {
    # echo "$target-$variant-$release"
    zig build bench -Dverbose -Dbench-variant=$variant --release=$release -Dstrip=$strip -Dbench-target=$target1 -Dtrace
    zig-out/bin/bench
}

bench="${bench:-1}"

run() {
    if [ "$bench" = "1" ]; then
    	runBench
    else
        runBench2
    fi
}
# release=off variant=high5 run
# release=off variant=high7 run
release=safe variant=high5 run
release=safe variant=high7 run
release=small variant=high5 run
release=small variant=high7 run
release=fast  variant=high5 run
release=fast  variant=high7 run
release=fast variant=omaha run
