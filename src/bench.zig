const num_hands = 1_000_000;

fn bench(comptime V: ev.Variant, random: std.Random, evfn: anytype) void {
    const N = comptime V.nCards();
    const R = comptime V.nRanks();
    var cards: [N]u8 = undefined;
    for (0..num_hands) |_| {
        @import("combinations.zig").CombinationIterator(R * 4, N).randomHand(random, &cards);
        // std.debug.print("{f}\n", .{ev.Card.Cards.fromIds(&cards).fmtColor()});

        mem.doNotOptimizeAway(switch (@TypeOf(evfn)) {
            @TypeOf(phe_c.evaluateNCards),
            @TypeOf(phe_z.evaluateCards),
            => evfn(N, R, cards),
            @TypeOf(ev.evaluateCards),
            => evfn(V, cards),
            @TypeOf(phe_z.evaluateCardsRazz),
            => evfn(&cards),
            else => unreachable,
        });
    }
}

pub fn main(init: std.process.Init) !void {
    // var args = try init.minimal.args.iterateAllocator(init.gpa);
    // _ = args.next();

    var prng = std.Random.DefaultPrng.init(0);
    const random = prng.random();
    const tstart: std.Io.Timestamp = if (options.verbose) .now(init.io, .cpu_process) else undefined;
    const V = @field(ev.Variant, @tagName(options.benchV));
    switch (options.bench_target) {
        .phe_c => {
            if (V.isKind(.low)) @panic("phe_c doesn't support low eval");
            bench(V, random, phe_c.evaluateNCards);
        },
        .phe_z => if (V.isKind(.low))
            bench(V, random, phe_z.evaluateCardsRazz)
        else
            bench(V, random, phe_z.evaluateCards),
        .ev_z => bench(V, random, ev.evaluateCards),
    }

    if (options.verbose) {
        const telapsed = tstart.untilNow(init.io, .cpu_process);
        std.debug.print(
            "{} hands in {f}: {:.1}M/s\n",
            .{ num_hands, telapsed, @as(f64, num_hands) / @as(f64, @floatFromInt(telapsed.toMicroseconds())) },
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
const phe_z = @import("phe");

const options = @import("build-options");
