//! # Resources
//!
//! https://github.com/zekyll/OMPEval
//! https://github.com/HenryRLee/PokerHandEvaluator
//! https://github.com/tangentforks/TwoPlusTwoHandEvaluator
//! https://github.com/kennethshackleton/SKPokerEval
//! https://jonathanhsiao.com/blog/evaluating-poker-hands-with-bit-math
//! https://github.com/eljefeo/dead-horse-eval/
//! https://github.com/kennethshackleton/SKPokerEval
//! https://github.com/deflexor/omaha_eval
//! https://github.com/pokerinfra/poker-eval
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

    unqualified_low, // 8 or better hands with high card above 8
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
            .low => (GROUP_SIZE - 1) - (@backingInt(cat) - @backingInt(Category.unqualified_low)),
            .high, .omaha, .omaha8 => @backingInt(cat),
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
                .unqualified_low,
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

        if (r.category != .unqualified_low)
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
            .unqualified_low => try w.writeAll("Unqualified Low"),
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
        try testing.expectFmt("High Card 6543A", "{f}", .{evaluateHand(.low, "3s4s5s6sAs")});
        try testing.expectFmt("Full House 55599", "{f}", .{evaluateHand(.low, "5d9h9d5c5h9s")});
        try testing.expectFmt("Unqualified Low", "{f}", .{evaluateOmahaHand(.low, "5d5c9h9d5h5s9c2c2s")});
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
    omaha8,

    pub fn nCards(v: Variant) u8 {
        return switch (v) {
            inline else => |t| @tagName(t)[@tagName(t).len - 1] - '0',
            .omaha, .omaha8 => 9,
        };
    }

    pub const Kind = enum {
        // WARNING: changing order will break Variant.kind() and others.
        high,
        short,
        low,
        omaha,
        omaha8,

        pub fn nRanks(k: Kind) u8 {
            return switch (k) {
                .high, .low, .omaha, .omaha8 => 13,
                .short => 9,
            };
        }

        pub fn base(k: Kind) Kind {
            return switch (k) {
                .omaha => .high,
                .omaha8 => .low,
                else => k,
            };
        }

        const NTAGS = @typeInfo(Kind).@"enum".field_names.len;
    };

    pub fn kind(v: Variant) Kind {
        return @fromBackingInt(@intCast(simd.firstTrue(@Vector(Kind.NTAGS, bool){
            @backingInt(v) <= @backingInt(Variant.high8),
            @backingInt(v) <= @backingInt(Variant.short8),
            @backingInt(v) <= @backingInt(Variant.low8),
            @backingInt(v) == @backingInt(Variant.omaha),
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
    switch (kind) {
        .omaha => return evaluateOmahaHand(.high, hand[0..18]),
        .omaha8 => return evaluateOmahaHand(.low, hand[0..18]),
        .high, .short, .low => {
            const len = @divExact(hand.len, 2);
            assert(0 < len and len <= 8);
            const kind_variants = [3][8]Variant{ // zig fmt: off
                //       1        2        3        4        5        6        7        8
                .{  .high5,  .high5,  .high5,  .high5,  .high5,  .high6,  .high7,  .high8 },
                .{ .short5, .short5, .short5, .short5, .short5, .short6, .short7, .short8 },
                .{   .low5,   .low5,   .low5,   .low5,   .low5,   .low6,   .low7,   .low8 },
            };  // zig fmt: on
            return evaluateCards(kind_variants[@backingInt(kind)][len - 1], Cards.parse(kind, hand).hand);
        },
    }
}

pub const HighLow = enum { high, low };

/// hold_and_board: first 4 cards are hold cards. last 5 cards are board cards.
///
/// mode: low - omaha 8 or better - hands higher than 9432A return category
/// `no_qualifying_low`.
pub fn evaluateOmahaHand(comptime mode: HighLow, hold_and_board: *const [18]u8) Rank {
    var holdids: [4]u8 = undefined;
    const kind = @field(Variant.Kind, @tagName(mode));
    assert(4 == Cards.parseIds(kind, hold_and_board[0..8], &holdids));
    var boardids: [5]u8 = undefined;
    assert(5 == Cards.parseIds(kind, hold_and_board[8..18], &boardids));
    return switch (mode) {
        .high => evaluateOmahaIdsHigh(holdids, boardids),
        .low => evaluateOmahaIdsLow(holdids, boardids),
    };
}

/// load unique combos (4 choose 2 hold and 5 choose 3 board) from ids to masks.
inline fn loadIdsToMasks(
    hold_ids: [4]u8,
    board_ids: [5]u8,
    holdcardss: *[6]u64,
    boardcardss: *[10]u64,
) void {
    comptime var iter4c2 = CombinationIterator(4, 2).init;
    inline for (holdcardss) |*hcards| {
        const holdcards = comptime iter4c2.next().?;
        var holditer = (std.bit_set.Integer(4){ .mask = holdcards }).iterator(.{});
        hcards.* |= @as(u64, 1) << @intCast(hold_ids[holditer.next().?]);
        hcards.* |= @as(u64, 1) << @intCast(hold_ids[holditer.next().?]);
        assert(holditer.next() == null);
    }

    comptime var iter5c3 = CombinationIterator(5, 3).init;
    inline for (boardcardss) |*bcards| {
        const boardcards = comptime iter5c3.next().?;
        var boarditer = (std.bit_set.Integer(64){ .mask = boardcards }).iterator(.{});
        bcards.* |= @as(u64, 1) << @intCast(board_ids[boarditer.next().?]);
        bcards.* |= @as(u64, 1) << @intCast(board_ids[boarditer.next().?]);
        bcards.* |= @as(u64, 1) << @intCast(board_ids[boarditer.next().?]);
        assert(boarditer.next() == null);
    }
}

pub fn evaluateOmahaIdsHigh(hold_ids: [4]u8, board_ids: [5]u8) Rank {
    var holdcardss: [6]u64 = @splat(0);
    var boardcardss: [10]u64 = @splat(0);
    loadIdsToMasks(hold_ids, board_ids, &holdcardss, &boardcardss);

    var bestrank = Rank.init(.high_card, 0, 0);
    inline for (holdcardss) |holdcards| {
        inline for (boardcardss) |boardcards| {
            const cards = holdcards | boardcards;
            bestrank = bestrank.max(evaluateCardsHigh5(13, cards));
        }
    }
    return bestrank;
}

pub fn evaluateOmahaIdsLow(hold_ids: [4]u8, board_ids: [5]u8) Rank {
    var holdcardss: [6]u64 = @splat(0);
    var boardcardss: [10]u64 = @splat(0);
    loadIdsToMasks(hold_ids, board_ids, &holdcardss, &boardcardss);

    util.trace(@src(), "evaluateOmahaIdsLow hold: {f} {f}. board: {f} {f}\n", .{
        Cards.fromIdsAny(.low, &hold_ids).fmtColor(),
        Cards.fromIdsAny(.low, &hold_ids),
        Cards.fromIdsAny(.low, &board_ids).fmtColor(),
        Cards.fromIdsAny(.low, &board_ids),
    });

    const low_qualifier: u16 = 0b100001111; // 9432A
    var bestrank = low_qualifier;
    inline for (holdcardss) |holdcards| {
        inline for (boardcardss) |boardcards| {
            const cards = holdcards | boardcards;
            const ranks: u16 = @reduce(.Or, @as(u16x4, @bitCast(cards)));
            if (ranks < bestrank and @popCount(ranks) >= 5)
                bestrank = ranks;
            util.trace(@src(), "{f} {f} {b}\n", .{
                Cards.init(.low, cards).fmtColor(),
                Cards.init(.low, cards),
                bestrank,
            });
            assert(@popCount(cards) == 5);
        }
    }
    return .init(
        if (bestrank < low_qualifier) .high_card_low else .unqualified_low,
        0,
        @truncate(-%bestrank),
    );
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
        .high => evaluateCardsHigh(V, cards),
        .short => evaluateCardsHigh(V, cards).highToShort(),
        .low => evaluateCardsLow(V, cards),
        .omaha, .omaha8 => @panic("omaha not available with this api"),
    };
}

pub fn evaluateCardsHigh(V: Variant, cards: u64) Rank {
    const nranks = V.kind().nRanks();
    const ncards = V.nCards();
    const rank = switch (ncards * 13 + nranks) {
        5 * 13 + 13 => evaluateCardsHigh5(13, cards),
        5 * 13 + 9 => evaluateCardsHigh5(9, cards),
        6 * 13 + 13 => evaluateCardsHigh6(13, cards),
        6 * 13 + 9 => evaluateCardsHigh6(9, cards),
        7 * 13 + 13 => evaluateCardsHigh7(13, cards),
        7 * 13 + 9 => evaluateCardsHigh7(9, cards),
        8 * 13 + 13 => evaluateCardsHigh8(8, 13, cards),
        8 * 13 + 9 => evaluateCardsHigh8(8, 9, cards),
        else => unreachable,
    };
    if (false) util.trace(@src(),
        \\V                 :{t}
        \\cards             :{f} {f}
        \\rank              :{f}
        \\
        \\
    , .{
        V,
        Cards.init(V.kind(), cards).fmtColor(),
        Cards.init(V.kind(), cards),
        rank,
    });
    return rank;
}

fn evaluateCardsHigh5(nranks: comptime_int, cards: u64) Rank {
    const suits: u13x4 = @intCast(@as(u16x4, @bitCast(cards)));
    const a, const b, const c, const d = suits;
    const a_and_b = a & b;
    const c_and_d = c & d;
    const a_or_b = a | b;
    const c_or_d = c | d;

    const pairplus = // pair or better ranks
        a_and_b |
        c_and_d |
        (a_or_b & c_or_d);

    if (pairplus == 0) { // no pairs
        const flushidx = simd.firstTrue(@popCount(suits) >= @as(u16x4, @splat(5)));
        if (flushidx != null) {
            @branchHint(.unlikely);
            const flush = @as([4]u13, suits)[flushidx.?];
            if (highestStraight(nranks, flush)) |straight| {
                @branchHint(.unlikely);
                return .init(.straight_flush, 0, straight);
            }
            return .init(.flush, 0, flush);
        }
        const ranks = a_or_b | c_or_d;
        if (highestStraight(nranks, ranks)) |straight| {
            return .init(.straight, 0, straight);
        }

        return .init(.high_card, 0, ranks);
    }

    const tripplus = // trip or better ranks
        (a_and_b & c_or_d) |
        (c_and_d & a_or_b);

    if (tripplus == 0) {
        const ranks = a_or_b | c_or_d;
        if (@popCount(pairplus) == 1) {
            return .init(.one_pair, pairplus, ranks & ~pairplus);
        } else {
            @branchHint(.unlikely);
            return .init(.two_pair, pairplus, ranks & ~pairplus);
        }
    }

    const quads = a_and_b & c_and_d;
    if (quads == 0) {
        // if (@popCount(ranks) == 3) {
        if (pairplus & (pairplus -% 1) == 0) {
            const ranks = a_or_b | c_or_d;
            return .init(.three_kind, tripplus, ranks & ~tripplus);
        } else {
            @branchHint(.unlikely);
            return .init(.full_house, tripplus, pairplus & ~tripplus);
        }
    } else {
        @branchHint(.unlikely);
        const ranks = a_or_b | c_or_d;
        return .init(.four_kind, quads, ranks & ~quads);
    }
}

fn evaluateCardsHigh6(nranks: comptime_int, cards: u64) Rank {
    const suits: u13x4 = @intCast(@as(u16x4, @bitCast(cards)));
    const a, const b, const c, const d = suits;
    const a_and_b = a & b;
    const c_and_d = c & d;
    const a_or_b = a | b;
    const c_or_d = c | d;
    var pairplus = // pair or better ranks
        a_and_b |
        c_and_d |
        (a_or_b & c_or_d);
    const ranks = a_or_b | c_or_d;
    var tripplus = // trip or better ranks
        (a_and_b & c_or_d) |
        (c_and_d & a_or_b);

    if (tripplus == 0) {
        const npairs = @popCount(pairplus);
        if (npairs >= 2) {
            pairplus = keepHighest(pairplus, 2);
            return .init(.two_pair, pairplus, keepHighest(ranks & ~pairplus, 1));
        }

        if (simd.firstTrue(@popCount(suits) >= @as(u16x4, @splat(5)))) |flushidx| {
            @branchHint(.unlikely);
            const flush = @as([4]u13, suits)[flushidx];
            if (highestStraight(nranks, flush)) |straight| {
                return .init(.straight_flush, 0, straight);
            }
            return .init(.flush, 0, keepHighest5(flush));
        }
        if (highestStraight(nranks, ranks)) |straight| {
            @branchHint(.unlikely);
            return .init(.straight, 0, straight);
        }
        if (npairs == 0) {
            return .init(.high_card, 0, dropLowest(ranks, 1));
        }
        return .init(.one_pair, pairplus, dropLowest(ranks & ~pairplus, 1));
    }

    const quads = a_and_b & c_and_d;
    if (quads != 0) {
        @branchHint(.unlikely);
        return .init(.four_kind, quads, keepHighest(ranks & ~quads, 1));
    }

    if (pairplus == tripplus and @popCount(tripplus) == 1) {
        return .init(.three_kind, tripplus, keepHighest(ranks & ~tripplus, 2));
    } else {
        @branchHint(.unlikely);
        tripplus = keepHighest(tripplus, 1);
        return .init(.full_house, tripplus, keepHighest(pairplus & ~tripplus, 1));
    }
}

fn evaluateCardsHigh7(nranks: comptime_int, cards: u64) Rank {
    const suits: u13x4 = @intCast(@as(u16x4, @bitCast(cards)));
    if (simd.firstTrue(@popCount(suits) >= @as(u16x4, @splat(5)))) |flushidx| {
        @branchHint(.unlikely);
        const flush = @as([4]u13, suits)[flushidx];
        if (highestStraight(nranks, flush)) |straight| {
            @branchHint(.unlikely);
            return .init(.straight_flush, 0, straight);
        }
        return .init(.flush, 0, keepHighest5(flush));
    }

    const a, const b, const c, const d = suits;
    const a_or_b = a | b;
    const c_or_d = c | d;
    const ranks = a_or_b | c_or_d;
    if (highestStraight(nranks, ranks)) |straight| {
        return .init(.straight, 0, straight);
    }

    const a_and_b = a & b;
    const c_and_d = c & d;
    var pairplus = // pair or better ranks
        a_and_b |
        c_and_d |
        (a_or_b & c_or_d);

    if (pairplus == 0) {
        return .init(.high_card, 0, dropLowest(ranks, 2));
    }

    var tripplus = // trip or better ranks
        (a_and_b & c_or_d) |
        (c_and_d & a_or_b);

    if (tripplus == 0) {
        if (pairplus & (pairplus -% 1) == 0) {
            return .init(.one_pair, pairplus, dropLowest(ranks & ~pairplus, 2));
        } else {
            pairplus = keepHighest(pairplus, 2);
            return .init(.two_pair, pairplus, keepHighest(ranks & ~pairplus, 1));
        }
    }

    const quads = a_and_b & c_and_d;
    if (quads == 0) {
        if (pairplus == tripplus and (tripplus & (tripplus -% 1)) == 0) { // @popCount(tripplus) == 1
            return .init(.three_kind, tripplus, dropLowest(ranks & ~tripplus, 2));
        } else {
            @branchHint(.unlikely);
            tripplus = keepHighest(tripplus, 1);
            return .init(.full_house, tripplus, keepHighest(pairplus & ~tripplus, 1));
        }
    } else {
        @branchHint(.unlikely);
        return .init(.four_kind, quads, keepHighest(ranks & ~quads, 1));
    }
}

fn evaluateCardsHigh8(ncards: comptime_int, nranks: comptime_int, cards: u64) Rank {
    const suits: u13x4 = @intCast(@as(u16x4, @bitCast(cards)));
    const flushidx = simd.firstTrue(@popCount(suits) >= @as(u16x4, @splat(5)));
    const a, const b, const c, const d = suits;
    const a_and_b = a & b;
    const c_and_d = c & d;
    const a_or_b = a | b;
    const c_or_d = c | d;
    const ranks = a_or_b | c_or_d;
    const pairplus = // pair or better ranks
        a_and_b |
        c_and_d |
        (a_or_b & c_or_d);
    const tripplus = // trip or better ranks
        (a_and_b & c_or_d) |
        (c_and_d & a_or_b);

    if (flushidx == null and tripplus == 0 and pairplus != 0) {
        if (highestStraight(nranks, ranks)) |straight| {
            return .init(.straight, 0, straight);
        }
        return switch (@popCount(pairplus)) {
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
    }

    if (flushidx == null and pairplus == 0) {
        if (highestStraight(nranks, ranks)) |straight| {
            return .init(.straight, 0, straight);
        }
        return .init(.high_card, 0, dropLowest2(ranks, ncards - 5));
    }

    if (flushidx != null) {
        @branchHint(.unlikely);
        const flush = @as([4]u13, suits)[flushidx.?];
        if (highestStraight(nranks, flush)) |straight| {
            @branchHint(.unlikely);
            return .init(.straight_flush, 0, straight);
        }
    }

    var quads = a_and_b & c_and_d;
    if (quads != 0) {
        @branchHint(.unlikely);
        quads = keepHighest(quads, 1);
        return .init(.four_kind, quads, keepHighest(ranks & ~quads, 1));
    }

    if (nranks == 9 and flushidx != null) {
        @branchHint(.unlikely);
        const flush = @as([4]u13, suits)[flushidx.?];
        return .init(.flush, 0, keepHighest5(flush));
    }

    const trips = tripplus & ~quads;
    if (@popCount(trips) > 1) {
        @branchHint(.unlikely);
        const tripshi = dropLowest(trips, 1);
        return .init(.full_house, tripshi, trips & ~tripshi);
    }

    const pairs = pairplus & ~tripplus;
    if (trips != 0 and pairs != 0) {
        @branchHint(.unlikely);
        return .init(.full_house, trips, pairs);
    }

    if (flushidx != null) {
        @branchHint(.unlikely);
        const flush = @as([4]u13, suits)[flushidx.?];
        return .init(.flush, 0, keepHighest5(flush));
    }

    if (highestStraight(nranks, ranks)) |straight| {
        return .init(.straight, 0, straight);
    }

    assert(trips != 0);
    return .init(.three_kind, trips, dropLowest2(ranks & ~trips, ncards - 5));
}

pub const u16x4 = @Vector(4, u16);
pub const u13x4 = @Vector(4, u13);

/// Evaluate cards with low rules where there are no straights or flushes, ace
/// is always low, there are 13 ranks, and A2345 is the best possible hand.
///
/// Returned Rank hi and lo integers are inverted with the `-%` operator so that
/// low hands sort higher.
pub fn evaluateCardsLow(V: Variant, cards: u64) Rank {
    const kind = V.kind();
    assert(kind == .low or kind == .omaha8);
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
    const pairs = pairplus & ~tripplus;
    const nranks = @popCount(ranks);
    if (false) util.trace(@src(),
        \\V                 :{t}
        \\cards             :{f}
        // \\                  :---As    8     2---Ah    8     2---Ad    8     2---Ac    8     2
        // \\                  :{b:0>64}
        \\
    , .{
        V,
        Cards.init(kind, cards).fmtColor(),
    });

    const ret: Rank = switch (nranks) {
        5...8 => .init(.high_card_low, 0, dropHighest(ranks, @truncate(nranks - 5))),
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
                const other_pair = pairplus & ~trips;
                if (other_pair != 0) {
                    pairplus = keepLowest(other_pair, 1);
                    break :blk .init(.full_house_low, trips, pairplus);
                }
            }

            if (ncards == 8 and @popCount(quads) > 1)
                quads = keepLowest(quads, 1);
            break :blk .init(.four_kind_low, quads, keepLowest(ranks & ~quads, 1));
        },
        else => unreachable,
    };
    if (false) util.trace(@src(), "ret               :{f}\n\n", .{ret.highToLow()});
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

fn dropHighest(source: anytype, count: u2) @TypeOf(source) {
    return switch (count) {
        0 => source,
        1 => source ^ keepHighest(source, 1),
        2 => source ^ keepHighest(source, 2),
        3 => source ^ keepHighest(source, 3),
    };
}

fn keepLowest(source: anytype, count: u8) @TypeOf(source) {
    return source ^ dropLowest2(source, count);
}

const keep_highest_masks = [_]u13{
    0b0111111111111,
    0b0011111111111,
    0b0001111111111,
    0b0000111111111,
    0b0000011111111,
    0b0000001111111,
    0b0000000111111,
    0b0000000011111,
    0b0000000001111,
    0b0000000000111,
    0b0000000000011,
    0b0000000000001,
    0b0000000000000,
};

/// the highest count set bits from mask
fn keepHighest(mask: u13, count: comptime_int) u13 {
    var rem = mask;
    inline for (0..count) |_| {
        const n = @clz(rem);
        rem &= keep_highest_masks[n];
        // util.trace(@src(), "  takehighest {b} {} {b}\n", .{ rem, n, masks[n] });
    }
    // util.trace(@src(), "takehighest({}) {b}: {b}\n", .{ count, source, rem });
    return mask ^ rem;
}

fn keepHighest5(ranks: u13) u13 {
    return switch (@popCount(ranks) - 5) {
        0 => ranks,
        1 => dropLowest(ranks, 1),
        2 => dropLowest(ranks, 2),
        else => unreachable,
    };
}

fn keepLowest5(ranks: u13) u13 {
    return switch (@popCount(ranks) - 5) {
        0 => ranks,
        1 => dropHighest(ranks, 1),
        2 => dropHighest(ranks, 2),
        else => unreachable,
    };
}

inline fn highestStraight(nranks: comptime_int, ranks_mask: u16) if (nranks == 13) ?u4 else ?u3 {
    switch (nranks) {
        13 => {
            const masks: [10]u16 = .{
                0b1000000001111,
                0b11111,
                0b111110,
                0b1111100,
                0b11111000,
                0b111110000,
                0b1111100000,
                0b11111000000,
                0b111110000000,
                0b1111100000000,
            };
            return simd.lastTrue((masks & @as(@Vector(10, u16), @splat(ranks_mask))) == masks);
        },
        9 => {
            const masks: [6]u16 = .{
                0b100001111,
                0b11111,
                0b111110,
                0b1111100,
                0b11111000,
                0b111110000,
            };
            return simd.lastTrue((masks & @as(@Vector(6, u16), @splat(ranks_mask))) == masks);
        },
        else => unreachable,
    }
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
