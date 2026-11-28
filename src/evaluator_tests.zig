test "fuzz" {
    const Context = struct {
        fn testOne(_: @This(), smith: *testing.Smith) anyerror!void {
            try pheOracle(testing.allocator, smith);
        }
    };
    try testing.fuzz(Context{}, Context.testOne, .{}); // TODO create corpus.zon file test "holdem" and use here
}

fn pheOracle(_: mem.Allocator, smith: *testing.Smith) !void {
    const variant = smith.value(ev.Variant);

    var buf: [16]u8 = undefined;
    switch (variant) {
        inline else => |V| {
            const N = comptime V.nCards();
            const R = comptime V.kind().nRanks();
            CombinationIterator(R * 4, N * 2).randomHand(smith, buf[0 .. N * 2]);
            const h1 = buf[0..N];
            const h2 = buf[N .. N * 2];
            const a1 = ev.evaluateIds(V, h1);
            const a2 = ev.evaluateIds(V, h2);
            if (N != 5 and N != 7)
                return;
            const e1, const e2 =
                if (comptime V.kind() == .short)
                    .{ phe.evaluateCardsShortdeck(h1), phe.evaluateCardsShortdeck(h2) }
                else if (comptime V.kind() == .low)
                    .{ phe.evaluateCardsRazz(h1), phe.evaluateCardsRazz(h2) }
                else
                    .{ phe.evaluateCards(N, R, h1.*), phe.evaluateCards(N, R, h2.*) };

            errdefer std.debug.print(
                \\V:     {t}
                \\h1:    {f} {f}
                \\h2:    {f} {f}
                \\e1 e2: {} {}
                \\a1 a2: {} {}
                \\       {f}
                \\       {f}
                \\
            , .{
                V,
                Cards.fromIds(V.kind(), h1),
                Cards.fromIds(V.kind(), h2).fmtColor(),
                Cards.fromIds(V.kind(), h1).fmtColor(),
                Cards.fromIds(V.kind(), h2),
                e1.value,
                e2.value,
                a1.toInt(),
                a2.toInt(),
                a1,
                a2,
            });

            // skip known oracle incorrect rank for short steel wheel
            if ((a1.category == .straight_flush_short and a1.lo == 1) or
                (a2.category == .straight_flush_short and a2.lo == 1))
            {
                // skip
            } else {
                try testing.expectEqual(e1.value > e2.value, a1.toInt() < a2.toInt());
            }
        },
    }
}

fn pheFuzzFile(io: Io, path: []const u8) !void {
    const contents = Io.Dir.cwd().readFileAlloc(io, path, testing.allocator, .unlimited) catch return;
    defer testing.allocator.free(contents);
    var smith = testing.Smith{ .in = contents };
    try pheOracle(testing.allocator, &smith);
}

test "crash - current" {
    try pheFuzzFile(testing.io, ".zig-cache/f/crash");
}

const TestCtx = struct {
    hand_idx: usize,
    max_hand_idx: usize = std.math.maxInt(usize),
    total_time: Io.Duration,
    map: *Map,
    rand: std.Random.DefaultPrng,
    pub const Map = std.AutoHashMap(u8, void);
    pub fn init(map: *Map, io: Io) !TestCtx {
        return TestCtx{
            .hand_idx = 0,
            .total_time = .fromNanoseconds(0),
            .rand = .init(@intCast(Io.Timestamp.now(io, .cpu_process).toMilliseconds())),
            .map = map,
        };
    }
};

// compare against phe_z
test "validate 5" {
    if (true) return error.SkipZigTest; // TODO
    if (options.run_slow_tests) {
        const cb = struct {
            fn func(ids: [5]u8, ctx: *[5]u8) !bool {
                const a1 = ev.evaluateCards(.high5, ids);
                const a2 = ev.evaluateCards(.high5, ctx.*);
                const e1 = phe.evaluate5Cards(13, ids);
                const e2 = phe.evaluate5Cards(13, ctx.*);
                errdefer std.debug.print("{f}\n{f}\n{} {} {} {}\n", .{ Cards.fromIds(.high, &ids), Cards.fromIds(.high, ctx), a1, a2, e1.value, e2.value });
                try testing.expectEqual(a1.toInt() > a2.toInt(), e1.value < e2.value);
                ctx.* = ids;
                return true;
            }
        }.func;
        var prev: [5]u8 = std.simd.iota(u8, 5);
        try util.comb5Cb(0, 52, cb, &prev);
    }
    var prng = std.Random.DefaultPrng.init(@intCast(Io.Timestamp.now(testing.io, .cpu_process).nanoseconds));
    const random = prng.random();
    var ids: [10]u8 = undefined;
    for (0..10_000) |_| {
        CombinationIterator(52, 10).randomHand(random, &ids);
        const a1 = ev.evaluateIds(.high5, ids[0..5]);
        const a2 = ev.evaluateIds(.high5, ids[5..10]);
        const e1 = phe.evaluate5Cards(13, ids[0..5].*);
        const e2 = phe.evaluate5Cards(13, ids[5..10].*);
        errdefer std.debug.print(
            \\h1: {f} {f}
            \\h2: {f} {f}
            \\e1: {} {t}
            \\e2: {} {t}
            \\a1: {f}
            \\a2: {f}
            \\
        , .{
            Cards.fromIds(.high, ids[0..5]),
            Cards.fromIds(.high, ids[0..5]).fmtColor(),
            Cards.fromIds(.high, ids[5..10]),
            Cards.fromIds(.high, ids[5..10]).fmtColor(),
            e1.value,
            e1.category(),
            e2.value,
            e2.category(),
            a1,
            a2,
        });
        try testing.expectEqual(e1.value < e2.value, a1.toInt() > a2.toInt());
    }
}

test "validate 7" {
    if (true) return error.SkipZigTest; // TODO
    if (options.run_slow_tests) {
        const cb = struct {
            fn func(ids: [7]u8, ctx: *[7]u8) !bool {
                const a1 = ev.evaluateCards(.high7, Cards.fromIds(.high, &ids).hand);
                const a2 = ev.evaluateCards(.high7, Cards.fromIds(.high, ctx).hand);
                const e1 = phe.evaluate7Cards(13, ids);
                const e2 = phe.evaluate7Cards(13, ctx.*);
                const cards1 = Cards.fromIds(.high, &ids);
                const cards2 = Cards.fromIds(.high, ctx);
                errdefer std.debug.print(
                    \\{f} {f}
                    \\{f} {f}
                    \\{} {} {} {}
                    \\
                , .{
                    cards1,
                    cards1.fmtColor(),
                    cards2,
                    cards2.fmtColor(),
                    a1,
                    a2,
                    e1.value,
                    e2.value,
                });
                try testing.expectEqual(e1.value < e2.value, a1.toInt() > a2.toInt());
                ctx.* = ids;
                return true;
            }
        }.func;
        var prev: [7]u8 = std.simd.iota(u8, 7);
        try util.comb7Cb(0, 52, cb, &prev);
    }

    var prng = std.Random.DefaultPrng.init(@intCast(Io.Timestamp.now(testing.io, .cpu_process).nanoseconds));
    const random = prng.random();
    var ids: [14]u8 = undefined;
    for (0..10_000) |_| {
        CombinationIterator(52, 14).randomHand(random, &ids);
        const a1 = ev.evaluateIds(.high7, ids[0..7]);
        const a2 = ev.evaluateIds(.high7, ids[7..14]);
        const e1 = phe.evaluate7Cards(13, ids[0..7].*);
        const e2 = phe.evaluate7Cards(13, ids[7..14].*);
        const cards1 = Cards.fromIds(.high, ids[0..7]);
        const cards2 = Cards.fromIds(.high, ids[7..14]);
        errdefer std.debug.print("{f} {f}\n{f} {f}\n{} {}\n{f} {f}\n", .{
            cards1,
            cards1.fmtColor(),
            cards2,
            cards2.fmtColor(),
            e1.value,
            e2.value,
            a1,
            a2,
        });
        try testing.expectEqual(e1.value < e2.value, a1.toInt() > a2.toInt());
    }
}

const testing = std.testing;

fn randomCardSample(comptime len: u8, map: *std.AutoHashMap(u8, void), rand: std.Random, low: u8, hi: u8) ![len]u8 {
    var result: [len]u8 = undefined;
    map.clearRetainingCapacity();
    while (map.count() < len) {
        const i = rand.intRangeLessThan(u8, low, hi);
        _ = map.putAssumeCapacity(i, {});
    }
    var it = map.iterator();
    var i: u8 = 0;
    while (it.next()) |kv| : (i += 1) {
        result[i] = kv.key_ptr.*;
    }
    return result;
}

fn evaluateOmahaCardsC(N: comptime_int, R: comptime_int, cs: [9]u8) u32 {
    _ = N;
    _ = R;
    return phe.evaluateOmahaCards(cs);
}

test "holdem 8" {
    if (true) return error.SkipZigTest;
    try testing.expectEqual(.straight_flush, ev.evaluateHand(.high, "5h6h7h8h9h9c9d9s").category);
}

test "holdem" {
    const hi_seven = "2h3s4c5c7d";
    const hi_ace = "AhJsQcKc9d";
    const pr = "2h2s4c5c7d";
    const pr2 = "2h2sAcKcQd";
    const pr3 = "3h3s4c5c6d";
    const pr4 = "4c6c6hJsKc";
    const pr5 = "3h4h7c7d8h";
    const pr6 = "KhKs4c5c7d";
    const pr7 = "AhAsKcQcJd";
    const two_pr1 = "2h2s3c3d4d";
    const two_pr2 = "2h2s4c4dAd";
    const two_pr3 = "AhAsQcQdKd";
    const three_kind1 = "2h2s2c4d5d";
    const three_kind2 = "ThTsTc4d7d";
    const three_kind3 = "AhAsAcKdQd";
    const straight_wheel = "2h3s5c4dAd";
    const straight = "2h3s6c5d4d";
    const straight_broadway = "KhQsTcJdAd";
    const flush0 = "2h4h5h9h7h";
    const flush_a_hi = "2h4h5h9hAh";
    const flush_k_hi = "2h4h5h9hKh";
    const full_house1 = "2h5d2d2c5s";
    const full_house2 = "8h7d8d8c7s";
    const four_kind1 = "2h2s2c2d3d";
    const four_kind2 = "9h9s9c9d7d";
    const four_kind3 = "9h9s9c9d8d";
    const strt_flush1 = "2h3h6h5h4h";
    const strt_flush_wheel = "2d3d4d5dAd";
    const strt_flush_royal = "TsAsQsKsJs";
    const ajq23_b = "AhJsQc2c3c";
    const hh1 = "KcTc";
    const hh2 = "AsQd";
    const hh3 = "AdJc";
    const hh4 = "AsTc";

    try checkRankOrder(.high5, hi_seven, hi_ace, "", .lt);
    try checkRankOrder(.high5, hi_ace, pr, "", .lt);
    try checkRankOrder(.high5, pr, pr2, "", .lt);
    try checkRankOrder(.high5, pr2, pr3, "", .lt);
    try checkRankOrder(.high5, pr3, pr4, "", .lt);
    try checkRankOrder(.high5, pr4, pr5, "", .lt);
    try checkRankOrder(.high5, pr5, pr6, "", .lt);
    try checkRankOrder(.high5, pr6, pr7, "", .lt);
    try checkRankOrder(.high5, pr6, two_pr1, "", .lt);
    try checkRankOrder(.high5, two_pr1, two_pr2, "", .lt);
    try checkRankOrder(.high5, two_pr2, two_pr3, "", .lt);
    try checkRankOrder(.high5, two_pr3, three_kind1, "", .lt);
    try checkRankOrder(.high5, three_kind1, three_kind2, "", .lt);
    try checkRankOrder(.high5, three_kind2, three_kind3, "", .lt);
    try checkRankOrder(.high5, three_kind3, straight_wheel, "", .lt);
    try checkRankOrder(.high5, straight_wheel, straight, "", .lt);
    try checkRankOrder(.high5, straight, straight_broadway, "", .lt);
    try checkRankOrder(.high5, straight_broadway, flush0, "", .lt);
    try checkRankOrder(.high5, flush0, flush_k_hi, "", .lt);
    try checkRankOrder(.high5, flush_k_hi, flush_a_hi, "", .lt);
    try checkRankOrder(.high5, flush_a_hi, full_house1, "", .lt);
    try checkRankOrder(.high5, full_house1, full_house2, "", .lt);
    try checkRankOrder(.high5, full_house2, four_kind1, "", .lt);
    try checkRankOrder(.high5, four_kind1, four_kind2, "", .lt);
    try checkRankOrder(.high5, four_kind2, four_kind3, "", .lt);
    try checkRankOrder(.high5, four_kind3, strt_flush_wheel, "", .lt);
    try checkRankOrder(.high5, strt_flush_wheel, strt_flush1, "", .lt);
    try checkRankOrder(.high5, strt_flush1, strt_flush_royal, "", .lt);

    try checkRankOrder(.high7, hh2, hh1, ajq23_b, .lt);
    try checkRankOrder(.high7, hh3, hh2, ajq23_b, .lt);
    try checkRankOrder(.high7, hh4, hh3, ajq23_b, .lt);

    // misc validation failures
    try checkRankOrder(.high5, "5c6c7c8d8s", "5c6c7c8d9c", "", .lt);
    try checkRankOrder(.high7, "2c2d3c4c5c6c8c", "2c2d3c4c5c6c7s", "", .eq);
    try checkRankOrder(.high7, "2c2d3d4d5d6d7c", "2c2d3d4d5d6d6s", "", .eq);
    try checkRankOrder(.high7, "2c2d3c4c5c6cAc", "2c2d3c4c5c6cKs", "", .eq);
    try checkRankOrder(.high7, "2c2d3c4c5d6dAc", "2c2d3c4c5d6dKs", "", .eq);
    try checkRankOrder(.high7, "2c3c4c5c6c7cAd", "2c3c4c5c6c7cAc", "", .eq);
    try checkRankOrder(.high7, "2c3c4c5c6c7d8c", "2c3c4c5c6c7d7s", "", .eq);
    try checkRankOrder(.high7, "2c9cTcJcQcKcKs", "2c9cTcJcQcKcAc", "", .lt);
    try checkRankOrder(.high7, "2c2s3s4s5s6dAs", "2c2s3s4s5s6h6s", "", .lt);
    try checkRankOrder(.high7, "Jd5sKd8dAcQs6c", "AhJcKcQh3d8c7h", "", .eq);
    try checkRankOrder(.high7, "Qh7cJsAd7sKc2d", "7dQd7hKhAhTd3c", "", .eq);
    try checkRankOrder(.high7, "2c2d2h2s3c3d3s", "2c2d2h2s3c3d4c", "", .lt);
    try checkRankOrder(.high7, "2c2d3c3d4c4d5s", "2c2d3c3d4c4d6c", "", .lt);
    try checkRankOrder(.high7, "QhQdKd5d7h5hKs", "6hKhQsJsKc2cQc", "", .lt);
    try checkRankOrder(.high7, "Js4s2s7s3s6hKs", "As4dKd7d3d7hJd", "", .eq);
    try checkRankOrder(.high5, "2c2d2h3c5d", "2c2d2h4c5c", "", .lt);
    try checkRankOrder(.high5, "2c2d2h3c5d", "2c2d2h4c5c", "", .lt);
    try checkRankOrder(.high7, "5dAcAd9dKd7d8d", "9sAsKs2s7s4s8s", "", .eq);
    try checkRankOrder(.high5, "Kd8d7d5d6d", "As8s7s4s5s", "", .lt);

    try checkRankOrder(.high5, straight, straight_broadway, "", .lt);
    try checkRankOrder(.high5, straight_wheel, straight, "", .lt);
}

fn checkRankOrder(comptime V: ev.Variant, comptime l: []const u8, comptime r: []const u8, comptime b: []const u8, order: std.math.Order) !void {
    const lhand = b ++ l;
    const rhand = b ++ r;
    comptime assert(lhand.len == rhand.len);
    const cards1 = Cards.parse(V.kind(), lhand);
    const cards2 = Cards.parse(V.kind(), rhand);
    const lr0 = ev.evaluateCards(V, cards1.hand);
    const rr0 = ev.evaluateCards(V, cards2.hand);
    var lr = lr0;
    var rr = rr0;
    errdefer {
        std.debug.print(
            "{t}:\n  low:  {f} {f} {f}\n  high: {f} {f} {f}\n",
            .{ V, cards1.fmtColor(), cards1, lr, cards2.fmtColor(), cards2, rr },
        );
    }
    try testing.expectEqual(order, std.math.order(lr.toInt(), rr.toInt()));

    const lh = Cards.parse(V.kind(), lhand ++ @as([16 - lhand.len]u8, @splat('?')));
    const rh = Cards.parse(V.kind(), rhand ++ @as([16 - lhand.len]u8, @splat('?')));
    lr = ev.evaluateCards(V, lh.hand);
    rr = ev.evaluateCards(V, rh.hand);
    try testing.expectEqual(order, std.math.order(lr.toInt(), rr.toInt()));
    try testing.expectEqual(lr0.category, lr.category);
    try testing.expectEqual(rr0.category, rr.category);
}

test "omaha ranks" {
    if (true) return error.SkipZigTest;
    // omaha 9 card with board
    const ajq23_b = "AhJsQc2c3c";
    const oh1 = "AcTc9d9h";
    const oh2 = "KcTc9d9h";
    const oh3 = "KhTs9d9h";
    const oh4 = "AcQh9d9h";
    const four_flush_b = "AhJcQc2c3c";
    const five_flush_b = "AcJcQc2c3c";
    const oh5 = "KcQh9d9h";
    const two_pr_b = "AcAd9h9d9s";
    const lo_b = "2c3d4s5c7h";
    const lo_b2 = "2c3d7sTcKh";
    const oh6 = "AhJcQdTh";
    const oh7 = "2d3h8d9h";
    _ = oh7;
    const oh8 = "AsKh2sKd";
    _ = oh8;
    const oh9 = "AsKh4sKd";
    const oh10 = "AsKh5sKd";
    const oh_b1 = "8hTs9c9h3s";
    _ = oh_b1;
    const oh11 = "4h6d9sJc";
    _ = oh11;

    try islessRkOmaha(oh4, oh3, ajq23_b, .hi);
    try islessRkOmaha(oh3, oh2, ajq23_b, .hi);
    try islessRkOmaha(oh2, oh1, ajq23_b, .hi);
    try islessRkOmaha(oh4, oh1, four_flush_b, .hi);

    try isRankClassOh(.two_pair, oh4, four_flush_b);
    try isRankClassOh(.one_pair, oh5, five_flush_b);
    try isRankClassOh(.three_kind, oh6, two_pr_b);

    // omaha lo tests
    try islessRkOmaha(oh10, oh9, lo_b2, .lo);
    try islessRkOmaha(oh6, oh10, lo_b2, .lo);
    try islessRkOmaha(oh6, oh10, lo_b, .lo);
    // try isRankClassOh(.two_pair, oh7, lo_b);
    // try isRankClassOh(.two_pair, oh8, lo_b);
}

fn islessRkOmaha(
    comptime l: []const u8,
    comptime h: []const u8,
    comptime board: []const u8,
    comptime hilo: enum { hi, lo },
) !void {
    const lr = ev.evaluateOmahaHand(board ++ l);
    const hr = ev.evaluateOmahaHand(board ++ h);
    if (hilo == .hi and lr.value < hr.value) {
        const ld = lr.category().describe();
        const hd = lr.category().describe();
        std.debug.print(
            "{s} {} {s} should lose to {s} {} {s} board {s}",
            .{ l, lr, ld, h, hr, hd, board },
        );
    } else if (hilo == .lo and lr.value < lr.value) {
        const ld = lr.category().describe();
        const hd = hr.category().describe();
        std.debug.print(
            "{s} {} {s} should lose to {s} {} {s} board {s}",
            .{ l, lr, ld, h, hr, hd, board },
        );
    }
}

fn isRankClassOh(c: Rank.Category, comptime h: []const u8, comptime board: []const u8) !void {
    const r = ev.evaluateOmahaHand(board ++ h);
    const rc = r.category();
    if (rc != c) {
        const cd = c.describe();
        const rcd = rc.describe();
        const cards = Card.cardsFromString(9, board ++ h);
        const r2 = phe.evaluateOmahaCards(@as(c_int, @intCast(cards[0].id)), @as(c_int, @intCast(cards[1].id)), @as(c_int, @intCast(cards[2].id)), @as(c_int, @intCast(cards[3].id)), @as(c_int, @intCast(cards[4].id)), @as(c_int, @intCast(cards[5].id)), @as(c_int, @intCast(cards[6].id)), @as(c_int, @intCast(cards[7].id)), @as(c_int, @intCast(cards[8].id)));
        const rc2 = Rank{ .value = @as(u16, @intCast(r2)) };
        std.debug.print(
            "expected {s} but got {s} hand {s} board {s}. c rank class: {}",
            .{ cd, rcd, h, board, rc2.category() },
        );
        try testing.expect(rc == c);
    }
}

inline fn makeFlush(comptime ranks: []const u8) [ranks.len * 2]u8 {
    var cards: [ranks.len * 2]u8 = @splat('s');
    for (ranks, 0..) |rk, i| cards[i * 2] = rk;
    // sortHandByRank(@ptrCast(&cards));
    return cards;
}

inline fn makeNonFlush(comptime ascii_ranks: []const u8) [ascii_ranks.len * 2]u8 {
    var cards: [ascii_ranks.len * 2]u8 = @splat('s');
    for (ascii_ranks, 0..) |rk, i| {
        cards[i * 2 ..][0..2].* = .{ rk, "cdhs"[i % 4] };
    }
    return cards;
}

test "shortdeck" {
    try testing.expectEqual(.high_card_short, ev.evaluateHand(.short, &makeNonFlush("6789J")).category);
    try checkRankOrder(.short5, &makeNonFlush("66677"), &makeFlush("6789J"), "", .lt);
    try checkRankOrder(.short7, "Ks9hQdJd9sAc8c", "9cAd8h9d7d6hJc", "", .lt);
    try checkRankOrder(.short7, "Qs9hKdJd9sAc8c", "9cAd8h9d7d6hJc", "", .lt);
    try checkRankOrder(.short7, "Jd8d6dKsAd9dKd", "6s7s8sAsJs9s9c", "", .lt); // flush < sf
    try checkRankOrder(.short7, "6d8dQdKsAd9dKd", "6s7s8sAsJs9s9c", "", .lt);
    try checkRankOrder(.short7, "7s6s8sAsKs9s8c", "6dTdAdQd8d9d7d", "", .lt); // 9 hi sf < 10 hi sf
    try checkRankOrder(.short7, "6h7h8h9hTcJhAh", "6d6s7d8d9dQdAd", "", .eq);
    try checkRankOrder(.short8, "Js8cJd6d9s6s9h8h", "Qs7d7s8sJh9cAcQd", "", .lt);
    try checkRankOrder(.short8, "6d7hAs6sKcQdJdQh", "8dQs8cKdQc7d7sKs", "", .lt);
    try checkRankOrder(.short8, "AcAd6dJsQh", "AsKsQsJsTs", "", .lt);
    try testing.expectFmt("Straight Flush A high 010001:0000000000000:0000000001000", "{f}", .{ev.evaluateHand(.short, "AsKsQsJsTs")});
}

fn printDebugInfo(comptime ev_name: []const u8, len: usize, h: []Card, h2: []Card, rank: Rank, rank2: Rank, rank_sd: Rank, rank_sd2: Rank, cat: Rank.Category, cat2: Rank.Category, sdcat: Rank.Category, sd2cat: Rank.Category, bin: u16, bin2: u16) void {
    var buf: [20]u8 = undefined;
    var buf2: [20]u8 = undefined;
    const cardsToSFn = if (comptime mem.eql(u8, ev_name, "sd")) Card.cardsToStringSd else Card.cardsToString;
    std.debug.print("\nevaluate{}{12s} didn't match evaluate{} ({s}  {s}) {12s} ({}-{s} {}-{s}) expected ({}-{s} {}-{s})\n", .{
        len,                 len,
        cardsToSFn(h, &buf), cardsToSFn(h2, &buf2),
        rank_sd.value,       sdcat.describe(),
        rank_sd2.value,      sd2cat.describe(),
        rank.value,          cat.describe(),
        rank2.value,         cat2.describe(),
        ev_name,
    });
    std.debug.print("bin {b:0<9} bin2 {b:0<9}\n", .{ bin, bin2 });
}

test "low cases" {
    try checkRankOrder(.low7, &makeNonFlush("2455566"), &makeNonFlush("A223334"), "", .lt); // 55:246 < 22:A34
    try checkRankOrder(.low7, "4h5d6s5s2h5c6h", "3s3d4cAs2s3h2d", "", .lt); // 555:66 < 333:22
    try checkRankOrder(.low7, "7c8c9d6cTcTd5s", "4c8h7d2h3cJs5d", "", .lt);
    try checkRankOrder(.low7, &makeNonFlush("3344677"), &makeNonFlush("2233466"), "", .lt);
    try checkRankOrder(.low7, &makeNonFlush("56789TT"), &makeNonFlush("234578J"), "", .lt);
    try checkRankOrder(.low7, &makeNonFlush("27788TJ"), &makeNonFlush("234669T"), "", .lt);
    try checkRankOrder(.low5, &makeNonFlush("22457"), &makeNonFlush("22456"), "", .lt);
    try checkRankOrder(.low7, &makeNonFlush("2224445"), &makeNonFlush("35667TQ"), "", .lt);
    try checkRankOrder(.low5, "AcAdAs4s9h", "2d2s8dKdKh", "", .lt);
    try checkRankOrder(.low7, "TsQc4sJsAsAd7h", "3dTd8hJdTc4h4d", "", .lt);
}

test "validate low" {
    const sorted_hands = [_][]const u8{
        "5432a", "6432a", "6532a", "6542a", "6543a", "65432", "7432a", "7543a", "75432", "7632a", "7642a",
        "7643a", "76432", "7652a", "7653a", "7654a", "76542", "76543", "8432a", "8532a", "8542a", "8543a",
        "85432", "89tjq", "8tjqk", "9tjqk", "aa234", "aa235", "aajkq", "22a34", "22a35", "22jkq", "aa223",
        "aa224", "aa22k", "qqkka", "qqkk2", "qqkkj", "aaa23", "aaa24", "222a3", "222a4", "kkkqj", "aaa22",
        "aaa33", "22233", "22244", "jjjqq", "jjjkk", "qqqkk", "qqkkk", "aaaa2", "aaaa3", "kkkkj", "kkkkq",
    };
    const mask = Cards.parse(.low, &makeFlush(sorted_hands[0])).hand;
    try testing.expectEqual(.high_card_low, ev.evaluateCards(.low5, mask).category);
    inline for (.{makeNonFlush}) |makeFn| {
        inline for (sorted_hands[0 .. sorted_hands.len - 1], sorted_hands[1..]) |prevhand, hand| {
            const prevcards = Cards.parse(.low, &makeFn(prevhand));
            const prevrank = ev.evaluateCards(.low5, prevcards.hand);
            const cards = Cards.parse(.low, &makeFn(hand));
            const rank = ev.evaluateCards(.low5, cards.hand);
            errdefer std.debug.print("hand     {s}-{f}-{f}\nprevhand {s}-{f}-{f}\n", .{ hand, cards, rank, prevhand, prevcards, prevrank });
            try testing.expect(prevrank.toInt() > rank.toInt());
        }
    }
}

const std = @import("std");
const Io = std.Io;
const mem = std.mem;
const math = std.math;
const ev = @import("evaluator.zig");
const Card = ev.Card;
const Cards = ev.Cards;
const Rank = ev.Rank;
const util = @import("util.zig");
const assert = std.debug.assert;
const phe = @import("phe");
const CombinationIterator = @import("combinations.zig").CombinationIterator;
const options = @import("build-options");
