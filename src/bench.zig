const NHANDS_TOTAL = 1_000_000;

pub fn main(init: std.process.Init) !void {
    const tstart: std.Io.Timestamp = if (options.verbose)
        .now(init.io, .cpu_process)
    else
        undefined;
    const V = @field(ev.Variant, @tagName(options.bench_variant));
    if (options.bench_target == .phe_c and V.kind() == .low)
        if (V.kind() == .low) @panic("phe_c doesn't support low eval");

    const C = comptime V.nCards();
    const kind = comptime V.kind();
    const R = comptime V.kind().nRanks();

    var prng = std.Random.DefaultPrng.init(0);
    const random = prng.random();
    var batch: [1024 * 8]u8 = undefined;
    const ids_batch = mem.bytesAsSlice([8]u8, &batch);
    const names_batch = mem.bytesAsSlice([16]u8, &batch);
    const masks_batch = mem.bytesAsSlice(u64, &batch);
    const batch_stride = if (options.bench_target == .poker_eval_parse) 2 else 1;
    const nbatches = NHANDS_TOTAL / (batch.len / (8 * batch_stride));
    for (0..nbatches) |_| {
        switch (options.bench_target) {
            .phe_c => {
                for (ids_batch) |*ids|
                    CombinationIterator(R * 4, C).randomIds(random, ids[0..C]);
            },
            .poker_eval => {
                for (masks_batch) |*mask|
                    mask.* = ev.Cards.convertPackedMask(R, CombinationIterator(R * 4, C).randomHandMask(random));
            },
            .poker_eval_parse => {
                for (names_batch) |*names|
                    CombinationIterator(R * 4, C).randomNames(
                        random,
                        names[0 .. C * 2],
                        ev.Cards.rank_names[@backingInt(kind)][1],
                        ev.Cards.suit_names[0],
                    );
            },
        }

        switch (options.bench_target) {
            .phe_c => {
                for (ids_batch) |ids|
                    mem.doNotOptimizeAway(phe_c.evaluateNCards(C, R, ids[0..C].*));
            },
            .poker_eval => {
                for (masks_batch) |mask|
                    mem.doNotOptimizeAway(ev.evaluateCards(V, mask));
            },
            .poker_eval_parse => {
                for (names_batch) |names|
                    mem.doNotOptimizeAway(ev.evaluateHand(V.kind(), names[0..C]));
            },
        }
    }

    if (options.verbose) {
        const telapsed = tstart.untilNow(init.io, .cpu_process);
        std.debug.print(
            "{:.1}M hands/s. {t} {t} {t}. {s} {} hands in {f}.\n",
            .{
                @as(f64, NHANDS_TOTAL) / @as(f64, @floatFromInt(telapsed.toMicroseconds())),
                V,
                @import("builtin").mode,
                options.bench_target,
                if (options.bench_target == .poker_eval_parse) "Parsed and Evaluated" else "Evaluated",
                NHANDS_TOTAL,
                telapsed,
            },
        );
    }
}

const phe_c = struct {
    pub extern fn evaluate_5cards(c_int, c_int, c_int, c_int, c_int) c_int;
    pub extern fn evaluate_6cards(c_int, c_int, c_int, c_int, c_int, c_int) c_int;
    pub extern fn evaluate_7cards(c_int, c_int, c_int, c_int, c_int, c_int, c_int) c_int;
    pub extern fn evaluate_8cards(c_int, c_int, c_int, c_int, c_int, c_int, c_int, c_int) c_int;
    pub extern fn evaluate_omaha_cards(c_int, c_int, c_int, c_int, c_int, c_int, c_int, c_int, c_int) c_int;

    pub fn evaluateNCards(N: comptime_int, R: usize, cs: [N]u8) u32 {
        std.debug.assert(R == 13);
        return @intCast(switch (N) {
            5 => evaluate_5cards(cs[0], cs[1], cs[2], cs[3], cs[4]),
            6 => evaluate_6cards(cs[0], cs[1], cs[2], cs[3], cs[4], cs[5]),
            7 => evaluate_7cards(cs[0], cs[1], cs[2], cs[3], cs[4], cs[5], cs[6]),
            8 => evaluate_8cards(cs[0], cs[1], cs[2], cs[3], cs[4], cs[5], cs[6], cs[7]),
            else => unreachable,
        });
    }
};

const std = @import("std");
const mem = std.mem;
const ev = @import("evaluator.zig");
const options = @import("build-options");
const CombinationIterator = @import("combinations.zig").CombinationIterator;
