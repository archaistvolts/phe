# sudo sysctl -w kernel.perf_event_paranoid=0

release="${release:-small}"
strip="${strip:-true}"
variant="${variant:-high7}"
target="${target:-phe_c}"

set -xe

runBench() {
    zig build --release=$release -DbenchV=$variant -Dstrip=$strip
    cp zig-out/bin/bench zig-out/bin/bench-$variant-$release
    zig build --release=$release -DbenchV=$variant -Dstrip=$strip -Dbench-target=$target
    cp zig-out/bin/bench zig-out/bin/bench-c-$variant-$release
    ~/Documents/Code/zig/poop/zig-out/bin/poop -d 1000 zig-out/bin/bench-c-$variant-$release zig-out/bin/bench-$variant-$release
}

runBench2() {
    echo "phe-c-$variant-$release"
    time zig-out/bin/bench-c-$variant-$release

    echo "$variant-$release"
    zig build bench -Dverbose -DbenchV=$variant --release=$release -Dstrip=$strip
}

bench="${bench:-1}"

if [ "$bench" = "1" ]; then
	runBench
else
    runBench2
fi
