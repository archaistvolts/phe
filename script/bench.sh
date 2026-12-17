# sudo sysctl -w kernel.perf_event_paranoid=0

release="${release:-fast}"
strip="${strip:-true}"
variant="${variant:-high7}"
target1="${target1:-phe_c}"
target2="${target:-eval}"
bench="${bench:-4}"

# set -xe

runBench1() {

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
    zig build bench -Dverbose -Dbench-variant=$variant --release=$release -Dstrip=$strip -Dbench-target=$target2
    zig-out/bin/bench
}

runBench3() {
    variant=high5   target2=$target1   runBench2
    variant=high6   target2=$target1   runBench2
    variant=high7   target2=$target1   runBench2
    variant=omaha   target2=$target1   runBench2

    variant=high5   target2=eval       runBench2
    variant=high6   target2=eval       runBench2
    variant=high7   target2=eval       runBench2
    variant=high8   target2=eval       runBench2
    variant=short5  target2=eval       runBench2
    variant=short6  target2=eval       runBench2
    variant=short7  target2=eval       runBench2
    variant=short8  target2=eval       runBench2
    variant=low5    target2=eval       runBench2
    variant=low6    target2=eval       runBench2
    variant=low7    target2=eval       runBench2
    variant=low8    target2=eval       runBench2
    variant=lowstd5 target2=eval      runBench2
    variant=lowstd6 target2=eval      runBench2
    variant=lowstd7 target2=eval      runBench2
    variant=lowstd8 target2=eval      runBench2
    variant=omaha   target2=eval       runBench2
    variant=omaha8  target2=eval       runBench2

    variant=high5  target2=eval-parse runBench2
    variant=high7  target2=eval-parse runBench2
    variant=short5 target2=eval-parse runBench2
    variant=short7 target2=eval-parse runBench2
    variant=low5   target2=eval-parse runBench2
    variant=low7   target2=eval-parse runBench2
    variant=omaha  target2=eval-parse runBench2
    variant=omaha8 target2=eval-parse runBench2
}

runBench4() {
    # release=off  variant=high5 runBench
    # release=off  variant=high7 runBench
    # release=safe variant=high5 runBench
    # release=safe variant=high7 runBench
    release=small variant=high5 runBench1
    release=small variant=high7 runBench1
    release=fast  variant=high5 runBench1
    release=fast  variant=high7 runBench1
    release=fast  variant=omaha runBench1
}

runBench5() {
    python3 script/bench_csv.py
    gnuplot testdata/bench.gp
    xdg-open testdata/bench_results.png &
}

run() {
    if [ "$bench" = "1" ]; then
    	runBench1
    elif [ "$bench" = "2" ]; then
        runBench2
    elif [ "$bench" = "3" ]; then
        runBench3
    elif [ "$bench" = "4" ]; then
        runBench4
    elif [ "$bench" = "5" ]; then
        runBench5
    fi
}

run
