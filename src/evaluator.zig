//! # Resources
//!
//! https://github.com/zekyll/OMPEval
//! https://github.com/HenryRLee/PokerHandEvaluator
//! https://github.com/tangentforks/TwoPlusTwoHandEvaluator
//! https://github.com/kennethshackleton/SKPokerEval
//! https://jonathanhsiao.com/blog/evaluating-poker-hands-with-bit-math
//! https://github.com/eljefeo/dead-horse-eval/
//! https://github.com/kennethshackleton/SKPokerEval
//!
//! https://github.com/MarioSieg/Bit-Twiddling-Hacks-Collection/blob/master/bithax.h
//!

pub const Category = enum(u6) {
    high_card,
    one_pair,
    two_pair,
    three_kind,
    straight,
    flush,
    full_house,
    four_kind,
    straight_flush,

    high_card_short,
    one_pair_short,
    two_pair_short,
    three_kind_short,
    straight_short,
    full_house_short,
    flush_short,
    four_kind_short,
    straight_flush_short,

    _straight_flush_low, // unused, padding for descriptions
    four_kind_low,
    full_house_low,
    _flush_low, // unused, padding for descriptions
    _straight_low, // unused, padding for descriptions
    three_kind_low,
    two_pair_low,
    one_pair_low,
    high_card_low,

    pub const descriptions = [9][]const u8{
        "High Card",
        "One Pair",
        "Two Pair",
        "Three Kind",
        "Straight",
        "Flush",
        "Full House",
        "Four Kind",
        "Straight Flush",
    };

    pub fn startRank(cat: Category) Rank {
        return .{ .category = cat, .hi = 0, .lo = 0 };
    }

    pub fn endRank(cat: Category) Rank {
        return .{ .category = cat, .hi = math.maxInt(u13), .lo = math.maxInt(u13) };
    }

    pub fn kind(cat: Category) Variant.Kind {
        return @fromBackingInt(std.simd.firstTrue(@Vector(3, bool){
            @backingInt(cat) <= @backingInt(Category.straight_flush),
            @backingInt(cat) <= @backingInt(Category.straight_flush_short),
            true,
        }).?);
    }

    const NFIELDS = @typeInfo(Category).@"enum".field_names.len;
    const GROUP_SIZE = @divExact(NFIELDS, 3);

    pub fn format(cat: Category, w: *std.Io.Writer) !void {
        const index = switch (cat.kind()) {
            .low => (GROUP_SIZE - 1) - (@backingInt(cat) - @backingInt(Category._straight_flush_low)),
            .high, .omaha => @backingInt(cat),
            .short => switch (cat) {
                .full_house_short => 6,
                .flush_short => 5,
                else => @backingInt(cat) - @backingInt(Category.high_card_short),
            },
        };
        const desc = descriptions[index];
        try w.writeAll(desc);
    }
};

pub const Rank = packed struct(u32) {
    lo: u13,
    hi: u13,
    category: Category,

    pub const uninit: Rank = @fromBackingInt(0);

    pub fn init(category: Category, hi: u13, lo: u13) Rank {
        return .{ .category = category, .hi = hi, .lo = lo };
    }

    pub fn fromInt(r: u32) Rank {
        return @fromBackingInt(r);
    }

    pub fn toInt(r: Rank) u32 {
        return @backingInt(r);
    }

    pub fn order(r1: Rank, r2: Rank) math.Order {
        assert(r1.category.kind() == r2.category.kind());
        return math.order(@backingInt(r1), @backingInt(r2));
    }

    pub fn max(r1: Rank, r2: Rank) Rank {
        return @fromBackingInt(@max(@backingInt(r1), @backingInt(r2)));
    }

    pub fn orderInt(r1: Rank, r2: Rank) i2 {
        assert(r1.category.kind() == r2.category.kind());
        return switch (math.order(@backingInt(r1), @backingInt(r2))) {
            .lt => -1,
            .eq => 0,
            .gt => 1,
        };
    }

    pub const Comparison = struct {
        r1: Rank,
        r2: Rank,

        pub fn init(r1: Rank, r2: Rank) Comparison {
            return .{ .r1 = r1, .r2 = r2 };
        }

        pub fn format(c: Comparison, w: *std.Io.Writer) !void {
            assert(c.r1.category.kind() == c.r2.category.kind());
            try w.print("{f} {t} {f} ({t} eval)", .{ c.r1.category, c.r1.order(c.r2), c.r2.category, c.r1.category.kind() });
        }
    };

    pub const compare = Comparison.init;

    pub fn highToShort(r: Rank) Rank {
        assert(r.category.kind() == .high); // only convert high to short
        return .{
            .hi = r.hi,
            .lo = r.lo,
            .category = switch (r.category) {
                .high_card_short,
                .one_pair_short,
                .two_pair_short,
                .three_kind_short,
                .straight_short,
                .flush_short,
                .full_house_short,
                .four_kind_short,
                .straight_flush_short,

                .four_kind_low,
                .three_kind_low,
                .full_house_low,
                .two_pair_low,
                .one_pair_low,
                .high_card_low,
                ._flush_low,
                ._straight_low,
                ._straight_flush_low,
                => unreachable,
                inline else => |t| @field(Category, @tagName(t) ++ "_short"),
            },
        };
    }

    /// wrapping negate hi and lo to reverse ordering.  also works for low to high.
    pub fn highToLow(r: Rank) Rank {
        assert(r.category.kind() == .low); // only convert low
        return .init(r.category, -%r.hi, -%r.lo);
    }

    pub fn format(rank: Rank, w: *Io.Writer) !void {
        var r: Rank = if (rank.category.kind() == .low)
            rank.highToLow()
        else
            rank;
        try w.print("{f} ", .{r.category});

        const kind = r.category.kind();
        switch (r.category) {
            .high_card,
            .high_card_short,
            .high_card_low,
            => {
                try w.print("{c}", .{Cards.rankName(kind, 12 - @clz(r.lo), .upper)});
                inline for (0..4) |_| {
                    r.lo = dropHighest(r.lo, 1);
                    try w.print("{c}", .{Cards.rankName(kind, 12 - @clz(r.lo), .upper)});
                }
            },
            .one_pair,
            .one_pair_short,
            .one_pair_low,
            => {
                try w.print("{c}{0c}{1c}", .{
                    Cards.rankName(kind, 12 - @clz(r.hi), .upper),
                    Cards.rankName(kind, 12 - @clz(r.lo), .upper),
                });
                inline for (0..2) |_| {
                    r.lo = dropHighest(r.lo, 1);
                    try w.print("{c}", .{Cards.rankName(kind, 12 - @clz(r.lo), .upper)});
                }
            },
            .two_pair,
            .two_pair_short,
            .two_pair_low,
            => {
                try w.print("{c}{0c}", .{Cards.rankName(kind, 12 - @clz(r.hi), .upper)});
                r.hi = dropHighest(r.hi, 1);
                try w.print("{c}{0c}{1c}", .{
                    Cards.rankName(kind, 12 - @clz(r.hi), .upper),
                    Cards.rankName(kind, @ctz(r.lo), .upper),
                });
            },
            .three_kind,
            .three_kind_short,
            .three_kind_low,
            => {
                try w.print("{c}{0c}{0c}{1c}", .{
                    Cards.rankName(kind, 12 - @clz(r.hi), .upper),
                    Cards.rankName(kind, 12 - @clz(r.lo), .upper),
                });
                r.lo = dropHighest(r.lo, 1);
                try w.print("{c}", .{Cards.rankName(kind, 12 - @clz(r.lo), .upper)});
            },
            .flush,
            .flush_short,
            => {
                try w.print("{c}", .{Cards.rankName(kind, 12 - @clz(r.lo), .upper)});
                inline for (0..4) |_| {
                    r.lo = dropHighest(r.lo, 1);
                    try w.print("{c}", .{Cards.rankName(kind, 12 - @clz(r.lo), .upper)});
                }
            },
            .straight,
            .straight_flush,
            .straight_short,
            .straight_flush_short,
            => {
                const rank_names = Cards.rank_names[@intFromBool(kind == .short)][1];
                switch (r.lo) {
                    0 => try w.print("A{s}", .{rank_names[0..4]}),
                    else => |x| try w.writeAll(rank_names[x - 1 ..][0..5]),
                }
            },
            .full_house,
            .full_house_short,
            .full_house_low,
            => try w.print("{c}{0c}{0c}{1c}{1c}", .{
                Cards.rankName(kind, 12 - @clz(r.hi), .upper),
                Cards.rankName(kind, 12 - @clz(r.lo), .upper),
            }),
            .four_kind,
            .four_kind_short,
            .four_kind_low,
            => try w.print("{c}{0c}{0c}{0c}{1c}", .{
                Cards.rankName(kind, 12 - @clz(r.hi), .upper),
                Cards.rankName(kind, @ctz(r.lo), .upper),
            }),
            else => unreachable,
        }
        if (false) {
            try w.writeByte(' ');
            try (FmtBinary{ .r = r }).format(w);
        }
    }

    test format {
        try testing.expectFmt("Flush AJ932", "{f}", .{evaluateHand(.high, "Ac2c3c9cJc")});
        try testing.expectFmt("High Card J932A", "{f}", .{evaluateHand(.low, "Ac2c3c9cJc")});
        try testing.expectFmt("High Card JT963", "{f}", .{evaluateHand(.low, "3s6h9sTsJcKdKs")});
        try testing.expectFmt("High Card T9732", "{f}", .{evaluateHand(.low, "2d3d3h7h9c9dTd")});
        try testing.expectFmt("Straight Flush TJQKA", "{f}", .{evaluateHand(.short, "AsKsQsJsTs")});
        try testing.expectFmt("Straight TJQKA", "{f}", .{evaluateHand(.short, "AcKcQsJsTs")});
        try testing.expectFmt("Flush KJT98", "{f}", .{evaluateHand(.short, "KdJd8dTd9h6d9dQs")});
        try testing.expectFmt("Two Pair KK44T", "{f}", .{evaluateHand(.low, "Kh4h4dKsTd4c")});
        try testing.expectFmt("Straight A6789", "{f}", .{evaluateHand(.short, "As9cJs7s8d6h9s7d")});
        try testing.expectFmt("One Pair AAJ87", "{f}", .{evaluateHand(.short, "AsAcJs7s8d")});
        try testing.expectFmt("Four Kind 22224", "{f}", .{evaluateHand(.high, "2c2d2h2s3c3d4c")});
        try testing.expectFmt("Four Kind 33332", "{f}", .{evaluateHand(.high, "2c2d2h2s3c3d3h3s")});
        try testing.expectFmt("Two Pair 77AAQ", "{f}", .{evaluateHand(.low, "AhQcQdAc7c7d")});
    }

    pub const FmtBinary = struct {
        r: Rank,
        pub fn format(f: FmtBinary, w: *Io.Writer) !void {
            const r = f.r;
            const is_low = r.category.kind() == .low;
            try w.print("{b:0>6}:{b:0>13}:{b:0>13}", .{
                @backingInt(r.category),
                if (is_low) -%r.hi else r.hi,
                if (is_low) -%r.lo else r.lo,
            });
        }
    };
};

pub const Variant = enum(u8) {
    /// 52 card deck with high rules.
    high5,
    high6,
    high7,
    high8,
    /// 36 card deck with A6789 straights.
    short5,
    short6,
    short7,
    short8,
    /// 52 card deck with low rules.  Best low hand wins.  No straights or flushes.
    low5,
    low6,
    low7,
    low8,
    /// 52 card deck with omaha rules.  Hands must use exactly 2 hold cards and 3 board cards.
    omaha,

    pub fn nCards(v: Variant) u8 {
        return switch (v) {
            inline else => |t| @tagName(t)[@tagName(t).len - 1] - '0',
            .omaha => 9,
        };
    }

    pub const Kind = enum {
        // WARNING: changing order will break Variant.kind() and others.
        high,
        short,
        low,
        omaha,

        pub fn nRanks(k: Kind) u8 {
            return switch (k) {
                .high, .low, .omaha => 13,
                .short => 9,
            };
        }

        const NTAGS = @typeInfo(Kind).@"enum".field_names.len;
    };

    pub fn kind(v: Variant) Kind {
        return @fromBackingInt(@intCast(simd.firstTrue(@Vector(Kind.NTAGS, bool){
            @backingInt(v) <= @backingInt(Variant.high8),
            @backingInt(v) <= @backingInt(Variant.short8),
            @backingInt(v) <= @backingInt(Variant.low8),
            true,
        }).?));
    }

    test kind {
        comptime assert(kind(.high5) == .high);
        comptime assert(kind(.high6) == .high);
        comptime assert(kind(.high7) == .high);
        comptime assert(kind(.high8) == .high);
        comptime assert(kind(.short5) == .short);
        comptime assert(kind(.short8) == .short);
        comptime assert(kind(.low5) == .low);
        comptime assert(kind(.low8) == .low);
    }
};

/// accepts hand of card names such as AcJh3dTs. converts names to ids,
/// copies to a temporary buffer and evaluates with buffer.
pub fn evaluateHand(kind: Variant.Kind, hand: []const u8) Rank {
    if (kind == .omaha)
        return evaluateHandOmaha(hand[0..18]);
    const len = @divExact(hand.len, 2);
    assert(0 < len and len <= 9);
    const kind_variants = [3][8]Variant{ // zig fmt: off
        //       1        2        3        4        5        6        7        8
        .{  .high5,  .high5,  .high5,  .high5,  .high5,  .high6,  .high7,  .high8 },
        .{ .short5, .short5, .short5, .short5, .short5, .short6, .short7, .short8 },
        .{   .low5,   .low5,   .low5,   .low5,   .low5,   .low6,   .low7,   .low8 },
    };  // zig fmt: on
    return evaluateCards(kind_variants[@backingInt(kind)][len - 1], Cards.parse(kind, hand).hand);
}

pub fn evaluateHandOmaha(hand_and_board: *const [18]u8) Rank {
    var holdids: [4]u8 = undefined;
    assert(4 == Cards.parseIds(.high, hand_and_board[0..8], &holdids));
    var boardids: [5]u8 = undefined;
    assert(5 == Cards.parseIds(.high, hand_and_board[8..18], &boardids));

    // std.debug.print("hold {any} board {any}\n", .{ holdids, boardids });
    util.trace(@src(), "hold: {f} {f}. board: {f} {f}\n", .{
        Cards.fromIdsAny(.high, &holdids).fmtColor(),
        Cards.fromIdsAny(.high, &holdids),
        Cards.fromIdsAny(.high, &boardids).fmtColor(),
        Cards.fromIdsAny(.high, &boardids),
    });
    var bestrank = Rank.init(.high_card, 0, 0);
    comptime var iter4c2 = CombinationIterator(4, 2).init;
    inline while (comptime iter4c2.next()) |holdmask| {
        var holditer = (std.bit_set.Integer(4){ .mask = holdmask }).iterator(.{});
        var hold = @as(u64, 1) << @intCast(holdids[holditer.next().?]);
        hold |= @as(u64, 1) << @intCast(holdids[holditer.next().?]);
        assert(holditer.next() == null);

        comptime var iter5c3 = CombinationIterator(5, 3).init;
        inline while (comptime iter5c3.next()) |boardmask| {
            var boarditer = (std.bit_set.Integer(5){ .mask = boardmask }).iterator(.{});
            var cards = hold;
            cards |= @as(u64, 1) << @intCast(boardids[boarditer.next().?]);
            cards |= @as(u64, 1) << @intCast(boardids[boarditer.next().?]);
            cards |= @as(u64, 1) << @intCast(boardids[boarditer.next().?]);
            assert(boarditer.next() == null);
            const rank = evaluateCardsHigh(.high5, cards);
            bestrank = bestrank.max(rank);
            util.trace(@src(), "  {f}: {f} best: {f}\n", .{ Cards.init(.high, cards).fmtColor(), rank, bestrank });
            assert(@popCount(cards) == 5);
        }
    }
    return bestrank;
}

/// WARNING: this is likely slower than `evaluateCards` due to ids to mask conversion.
///
/// ids range from [0,52) when V.kind() is high or low and from [0,36) when small.
pub fn evaluateIds(V: Variant, ids: []const u8) Rank {
    return evaluateCards(V, Cards.fromIds(V.kind(), ids).hand);
}

/// cards is a suit major, rank minor mask of card ids, usually [0,52) with suit
/// ranks aligned to 16 bits.
///
/// For Example: 0b11111 is a 5 card straight flush 2c-6c.
pub fn evaluateCards(V: Variant, cards: u64) Rank {
    return switch (V.kind()) {
        .high, .omaha => evaluateCardsHigh(V, cards),
        .short => evaluateCardsHigh(V, cards).highToShort(),
        .low => evaluateCardsLow(V, cards),
    };
}

pub fn evaluateCardsHigh(V: Variant, cards: u64) Rank {
    const ncards = V.nCards();
    const kind = V.kind();
    const nranks = kind.nRanks();
    const suits: u13x4 = @intCast(@as(u16x4, @bitCast(cards)));
    const ranks = @reduce(.Or, suits);
    const flushmask: u4 = @bitCast(@popCount(suits) >= @as(u16x4, @splat(5)));
    const a, const b, const c, const d = suits;
    const a_and_b = a & b;
    const c_and_d = c & d;
    const a_or_b = a | b;
    const c_or_d = c | d;
    const pairplus = // pair or better ranks
        a_and_b |
        c_and_d |
        (a_or_b & c_or_d);
    const tripplus = // trip or better ranks
        (a_and_b & c_or_d) |
        (c_and_d & a_or_b);

    var rank: Rank = undefined;
    defer if (false) util.trace(@src(),
        \\V                 :{t}
        \\cards             :{f} {f}
        // \\ranks             :{b:0>13}
        // \\                  :---As    8     2---Ah    8     2---Ad    8     2---Ac    8     2
        // \\                  :{b:0>64}
        \\rank              :{f}
        \\
        \\
    , .{
        V,
        Cards.init(kind, cards).fmtColor(),
        Cards.init(kind, cards),
        // ranks,
        rank,
    });

    if (flushmask == 0 and tripplus == 0 and pairplus != 0) {
        @branchHint(.likely);
        if (highestStraight(nranks, ranks)) |mstraight| {
            @branchHint(.unlikely);
            rank = .init(.straight, 0, mstraight);
            return rank;
        }
        rank = switch (@popCount(pairplus)) {
            1 => .init(.one_pair, pairplus, dropLowest2(ranks & ~pairplus, ncards - 5)),
            2 => .init(.two_pair, pairplus, keepHighest(ranks & ~pairplus, 1)),
            3 => blk: {
                const hi = dropLowest(pairplus, 1);
                break :blk .init(.two_pair, hi, keepHighest(ranks & ~hi, 1));
            },
            4 => blk: {
                const hi = dropLowest(pairplus, 2);
                break :blk .init(.two_pair, hi, keepHighest(ranks & ~hi, 1));
            },
            else => unreachable,
        };
        return rank;
    }

    if (flushmask == 0 and pairplus == 0) {
        @branchHint(.likely);
        if (highestStraight(nranks, ranks)) |mstraight| {
            @branchHint(.unlikely);
            rank = .init(.straight, 0, mstraight);
            return rank;
        }
        rank = .init(.high_card, 0, dropLowest2(ranks, ncards - 5));
        return rank;
    }

    if (flushmask != 0) {
        @branchHint(.unlikely);
        const flush = @as([4]u13, suits)[@ctz(flushmask)];
        if (highestStraight(nranks, flush)) |sf| {
            @branchHint(.unlikely);
            rank = .init(.straight_flush, 0, sf);
            return rank;
        }
    }

    const quads = a_and_b & c_and_d;
    if (quads != 0) {
        @branchHint(.unlikely);
        rank = .init(.four_kind, quads, keepHighest(ranks & ~quads, 1));
        return rank;
    }

    if (flushmask != 0 and kind == .short) {
        @branchHint(.unlikely);
        const flush = @as([4]u13, suits)[@ctz(flushmask)];
        rank = .init(.flush, 0, keepLowest5(flush));
        return rank;
    }

    const trips = tripplus & ~quads;
    if (@popCount(trips) > 1) {
        @branchHint(.unlikely);
        const tripshi = dropLowest(trips, 1);
        rank = .init(.full_house, tripshi, trips & ~tripshi);
        return rank;
    }

    const pairs = pairplus & ~tripplus;
    if (trips != 0 and pairs != 0) {
        @branchHint(.unlikely);
        rank = .init(.full_house, trips, pairs);
        return rank;
    }

    if (flushmask != 0) {
        @branchHint(.unlikely);
        const flush = @as([4]u13, suits)[@ctz(flushmask)];
        rank = .init(.flush, 0, keepLowest5(flush));
        return rank;
    }

    if (highestStraight(nranks, ranks)) |mstraight| {
        @branchHint(.unlikely);
        rank = .init(.straight, 0, mstraight);
        return rank;
    }

    assert(trips != 0);
    rank = .init(.three_kind, trips, dropLowest2(ranks & ~trips, ncards - 5));
    return rank;
}

pub const u16x4 = @Vector(4, u16);
pub const u13x4 = @Vector(4, u13);

/// Evaluate cards with low rules where there are no straights or flushes, ace
/// is always low, there are 13 ranks, and A2345 is the best possible hand.
///
/// Returned Rank hi and lo integers are inverted with the `-%` operator so that
/// low hands score higher.
pub fn evaluateCardsLow(V: Variant, cards: u64) Rank {
    const kind = V.kind();
    assert(kind == .low);
    const ncards: u5 = @truncate(V.nCards());
    const suits: u13x4 = @intCast(@as(u16x4, @bitCast(cards)));
    assert(@reduce(.Add, @popCount(suits)) == ncards);
    const ranks: u13 = @intCast(@reduce(.Or, suits));
    const a, const b, const c, const d = suits;
    var pairplus = // pair or better ranks
        (a & b) |
        (c & d) |
        ((a | b) & (c | d));
    var tripplus = //   trip or better ranks
        (a & b & (c | d)) |
        (c & d & (a | b));
    var quads = a & b & c & d;
    var trips = tripplus & ~quads;
    var pairs = pairplus & ~tripplus;
    const nranks = @popCount(ranks);
    util.trace(@src(),
        \\V                 :{t}
        \\cards             :{f}
        // \\                  :---As    8     2---Ah    8     2---Ad    8     2---Ac    8     2
        // \\                  :{b:0>64}
        // \\ranks             :{b:0>13}: nranks {}
        \\
    , .{
        V,
        Cards.init(kind, cards).fmtColor(),
        // cards,
        // suits,
        // ranks,
        // nranks,
    });

    const ret: Rank = switch (nranks) {
        5...8 => blk: {
            const nextra = nranks - 5;
            break :blk .init(.high_card_low, 0, if (nextra == 0)
                ranks
            else
                dropHighest2(ranks, nextra));
        },
        4 => blk: {
            if (ncards == 5)
                break :blk .init(.one_pair_low, pairs, ranks)
            else {
                pairplus = keepLowest(pairplus, 1);
                break :blk .init(.one_pair_low, pairplus, keepLowest(ranks & ~pairplus, 3));
            }
        },
        3 => blk: {
            const npairplus = @popCount(pairplus);
            switch (npairplus) {
                3 => {
                    pairplus = dropHighest(pairplus, 1);
                    break :blk .init(.two_pair_low, pairplus, keepLowest(ranks & ~pairplus, 1));
                },
                2 => {
                    break :blk .init(.two_pair_low, pairplus, keepLowest(ranks & ~pairplus, 1));
                },
                1 => {
                    assert(tripplus != 0);
                    tripplus = keepLowest(tripplus, 1);
                    break :blk .init(.three_kind_low, tripplus, keepLowest(ranks & ~tripplus, 2));
                },
                else => unreachable,
            }
        },
        2 => blk: {
            if (trips != 0) { // prefer full house
                trips = keepLowest(trips, 1);
                const other_pair = pairs & ~trips;
                if (other_pair != 0) {
                    pairs = keepLowest(other_pair, 1);
                    break :blk .init(.full_house_low, trips, pairs);
                }
            }

            if (ncards == 8 and @popCount(quads) > 1)
                quads = keepLowest(quads, 1);
            break :blk .init(.four_kind_low, quads, keepLowest(ranks & ~quads, 1));
        },
        else => unreachable,
    };
    util.trace(@src(), "ret               :{f}\n\n", .{ret.highToLow()});
    return ret.highToLow();
}

/// fast. prefer over other variants below.
fn dropLowest(source: anytype, count: comptime_int) @TypeOf(source) {
    var ret = source;
    inline for (0..count) |_|
        ret &= ret - 1;
    return ret;
}

fn dropLowest2(source: anytype, count: u8) @TypeOf(source) {
    var ret = source;
    for (0..count) |_|
        ret &= ret - 1;
    return ret;
}

fn dropHighest(source: anytype, count: comptime_int) @TypeOf(source) {
    return @bitReverse(dropLowest(@bitReverse(source), count));
}

fn dropHighest2(source: anytype, count: u8) @TypeOf(source) {
    return @bitReverse(dropLowest2(@bitReverse(source), count));
}

fn keepLowest(source: anytype, count: u8) @TypeOf(source) {
    const T = @TypeOf(source);
    var rem = source;
    var ret: T = 0;
    for (0..count) |_| {
        ret |= @as(T, 1) << @ctz(rem);
        rem &= rem - 1;
    }
    return ret;
}

fn keepHighest(source: anytype, count: u8) @TypeOf(source) {
    const T = @TypeOf(source);
    var rem = source;
    var ret: T = 0;
    for (0..count) |_| {
        const b = @as(T, 1) << @intCast(@bitSizeOf(T) - 1 -| @clz(rem));
        ret |= b;
        rem &= ~b;
    }
    // util.trace(@src(), "takehighest({}) {b}: {b}", .{ count, source, ret });
    return ret;
}

fn keepLowest5(ranks: u13) u13 {
    return switch (@popCount(ranks) - 5) {
        0, 1, 2, 3 => |n| dropLowest2(ranks, n),
        else => unreachable,
    };
}

inline fn highestStraight(nranks: u8, ranks_mask: u16) ?u8 {
    var ranks = ranks_mask;
    ranks <<= 1;
    ranks |= ranks_mask >> @truncate(nranks - 1);

    const startbit = ranks &
        (ranks >> 1) & (ranks >> 2) &
        (ranks >> 3) & (ranks >> 4); // non zero for contiguous straights.
    const hibit = 15 -% @clz(startbit);
    const ret: [2]?u8 = .{ hibit, null };
    // util.trace(@src(),
    //     \\ranks0   {b:0>14}
    //     \\ranks1   {b:0>14}
    //     \\startbit {b:0>14}
    //     \\ret      {}
    //     \\
    //     \\
    // , .{ ranks_mask, ranks, startbit, ret });
    return ret[@intFromBool(startbit == 0)];
}

test {
    _ = @import("tests.zig");
    _ = Cards;
    _ = Rank;
}

const std = @import("std");
const assert = std.debug.assert;
const simd = std.simd;
const mem = std.mem;
const math = std.math;
const Io = std.Io;
const util = @import("util.zig");
pub const Cards = @import("Cards.zig");
const CombinationIterator = @import("combinations.zig").CombinationIterator;
const testing = std.testing;
