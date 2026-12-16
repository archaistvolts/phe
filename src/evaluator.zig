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

    straight_flush_lows,
    four_kind_lows,
    full_house_lows,
    flush_lows,
    straight_lows,
    three_kind_lows,
    two_pair_lows,
    one_pair_lows,
    high_card_lows,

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
        return @fromBackingInt(std.simd.firstTrue(@Vector(5, bool){
            @backingInt(cat) <= @backingInt(Category.straight_flush),
            @backingInt(cat) <= @backingInt(Category.straight_flush_short),
            @backingInt(cat) <= @backingInt(Category.high_card_low),
            @backingInt(cat) <= @backingInt(Category.high_card_lows),
            true,
        }).?);
    }

    const NFIELDS = @typeInfo(Category).@"enum".field_names.len;
    const GROUP_SIZE = @divExact(NFIELDS, 4);

    pub fn format(cat: Category, w: *std.Io.Writer) !void {
        const index = switch (cat.kind()) {
            .low => (GROUP_SIZE - 1) - (@backingInt(cat) - @backingInt(Category.unqualified_low)),
            .low_standard => (GROUP_SIZE - 1) - (@backingInt(cat) - @backingInt(Category.straight_flush_lows)),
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

    pub fn min(r1: Rank, r2: Rank) Rank {
        return @fromBackingInt(@min(@backingInt(r1), @backingInt(r2)));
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
                inline .high_card,
                .one_pair,
                .two_pair,
                .three_kind,
                .straight,
                .flush,
                .full_house,
                .four_kind,
                .straight_flush,
                => |t| @field(Category, @tagName(t) ++ "_short"),
                inline else => unreachable,
            },
        };
    }

    /// convert category from high to low_standard. wrapping negate hi and lo to
    /// reverse ordering.
    pub fn highToLowStandard(r: Rank) Rank {
        assert(r.category.kind() == .high); // only convert high to low_standard
        return .{
            .hi = -%r.hi,
            .lo = -%r.lo,
            .category = switch (r.category) {
                inline .high_card,
                .one_pair,
                .two_pair,
                .three_kind,
                .straight,
                .flush,
                .full_house,
                .four_kind,
                .straight_flush,
                => |t| @field(Category, @tagName(t) ++ "_lows"),
                inline else => unreachable,
            },
        };
    }

    /// wrapping negate hi and lo to reverse ordering. asserts category is low
    /// or low_standard.
    pub fn highToLow(r: Rank) Rank {
        assert(switch (r.category.kind()) {
            .low, .low_standard => true,
            else => false,
        });
        return .init(r.category, -%r.hi, -%r.lo);
    }

    pub fn format(rank: Rank, w: *Io.Writer) !void {
        var r: Rank = switch (rank.category.kind()) {
            .low, .low_standard => rank.highToLow(),
            else => rank,
        };

        if (r.category != .unqualified_low)
            try w.print("{f} ", .{r.category});

        const kind = r.category.kind();
        switch (r.category) {
            .high_card,
            .high_card_short,
            .high_card_low,
            .high_card_lows,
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
            .one_pair_lows,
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
            .two_pair_lows,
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
            .three_kind_lows,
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
            .flush_lows,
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
            .straight_lows,
            .straight_flush_short,
            .straight_flush_lows,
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
            .full_house_lows,
            => try w.print("{c}{0c}{0c}{1c}{1c}", .{
                Cards.rankName(kind, 12 - @clz(r.hi), .upper),
                Cards.rankName(kind, 12 - @clz(r.lo), .upper),
            }),
            .four_kind,
            .four_kind_short,
            .four_kind_low,
            .four_kind_lows,
            => try w.print("{c}{0c}{0c}{0c}{1c}", .{
                Cards.rankName(kind, 12 - @clz(r.hi), .upper),
                Cards.rankName(kind, @ctz(r.lo), .upper),
            }),
            .unqualified_low => try w.writeAll("Unqualified Low"),
            ._flush_low, ._straight_low => unreachable,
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
        try testing.expectFmt("Straight TJQKA", "{f}", .{evaluateHand(.high, "QdJdTs4c8cKdQcAd")});
        try testing.expectFmt("Full House 99944", "{f}", .{evaluateHand(.omaha, "9c9s8c5s4c9d3cTc4h")});
        try testing.expectFmt("High Card 75432", "{f}", .{evaluateHand(.low_standard, "2h3d4s5c7h")});
        try testing.expectFmt("Straight 6789T", "{f}", .{evaluateHand(.low_standard, "6h7d8s9cTh")});
        try testing.expectFmt("One Pair 99K52", "{f}", .{evaluateHand(.low_standard, "Kd2hKh5d9c9h")});
        try testing.expectFmt("One Pair JJKT3", "{f}", .{evaluateHand(.low_standard, "Jh3hKhTsKcJdKs")});
        try testing.expectFmt("Straight Flush 56789", "{f}", .{evaluateHand(.low_standard, "5h6h7h8h9h")});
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
    /// Low standard. 52 card deck with aces always high.  With straights and flushes.
    lows5,
    lows6,
    lows7,
    lows8,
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
        /// without ranks 2,3,4,5 and flush beats a full house. like shortdeck.
        short,
        /// aces are always low with no straights or flushes. like razz.
        low,
        /// aces are always high. straights and flushes count. like lowball or deuce to seven.
        low_standard,
        omaha,
        omaha8,

        pub fn nRanks(k: Kind) u8 {
            return switch (k) {
                .high, .low, .low_standard, .omaha, .omaha8 => 13,
                .short => 9,
            };
        }

        pub fn rankKind(k: Kind) Kind {
            return switch (k) {
                .omaha, .low_standard => .high,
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
            @backingInt(v) <= @backingInt(Variant.lows8),
            v == .omaha,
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
        .high, .short, .low, .low_standard => {
            const len = @divExact(hand.len, 2);
            assert(0 < len and len <= 8);
            const kind_variants = [4][8]Variant{ // zig fmt: off
                //       1        2        3        4        5        6        7        8
                .{  .high5,  .high5,  .high5,  .high5,  .high5,  .high6,  .high7,  .high8 },
                .{ .short5, .short5, .short5, .short5, .short5, .short6, .short7, .short8 },
                .{   .low5,   .low5,   .low5,   .low5,   .low5,   .low6,   .low7,   .low8 },
                .{  .lows5,  .lows5,  .lows5,  .lows5,  .lows5,  .lows6,  .lows7,  .lows8 },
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
inline fn loadOmahaIdsToMasks(
    hold_ids: [4]u8,
    board_ids: [5]u8,
    holdcardss: *[6]u64,
    boardcardss: *[10]u64,
) void {
    comptime var iter4c2 = CombinationIterator(4, 2).init;
    inline for (holdcardss) |*hcards| {
        const holdcards = comptime iter4c2.next().?;
        var holditer = (std.bit_set.Integer(4){ .mask = holdcards }).iterator(.{});
        hcards.* = @as(u64, 1) << @intCast(hold_ids[holditer.next().?]);
        hcards.* |= @as(u64, 1) << @intCast(hold_ids[holditer.next().?]);
        assert(holditer.next() == null);
    }

    comptime var iter5c3 = CombinationIterator(5, 3).init;
    inline for (boardcardss) |*bcards| {
        const boardcards = comptime iter5c3.next().?;
        var boarditer = (std.bit_set.Integer(64){ .mask = boardcards }).iterator(.{});
        bcards.* = @as(u64, 1) << @intCast(board_ids[boarditer.next().?]);
        bcards.* |= @as(u64, 1) << @intCast(board_ids[boarditer.next().?]);
        bcards.* |= @as(u64, 1) << @intCast(board_ids[boarditer.next().?]);
        assert(boarditer.next() == null);
    }
}

pub fn evaluateOmahaIdsHigh(hold_ids: [4]u8, board_ids: [5]u8) Rank {
    var holdcardss: [6]u64 = undefined;
    var boardcardss: [10]u64 = undefined;
    loadOmahaIdsToMasks(hold_ids, board_ids, &holdcardss, &boardcardss);

    var bestrank = Rank.init(.high_card, 0, 0);
    inline for (boardcardss) |boardcards| {
        // util.trace(@src(), "bestrank {} board {f}\n", .{ bestrank, Cards.init(.high, boardcards).fmtColor() });
        inline for (holdcardss) |holdcards| {
            const cards = holdcards | boardcards;
            bestrank = bestrank.max(evaluateCardsHigh5(13, cards));
        }
    }
    return bestrank;
}

pub fn evaluateOmahaIdsLow(hold_ids: [4]u8, board_ids: [5]u8) Rank {
    var holdcardss: [6]u64 = @splat(0);
    var boardcardss: [10]u64 = @splat(0);
    loadOmahaIdsToMasks(hold_ids, board_ids, &holdcardss, &boardcardss);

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
pub fn evaluateCards(v: Variant, cards: u64) Rank {
    // util.trace(@src(), "v={t} kind={t}\n", .{ v, v.kind() });
    return switch (v.kind()) {
        .high => evaluateCardsHigh(v, cards),
        .short => evaluateCardsHigh(v, cards).highToShort(),
        .low => evaluateCardsLow(v, cards),
        .low_standard => evaluateCardsLowStandard(v, cards),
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
    const ranks = a_or_b | c_or_d;

    if (pairplus == 0) { // no pairs
        if (simd.firstTrue(@popCount(suits) >= @as(u8x4, @splat(5)))) |flushidx| {
            const flush = @as([4]u13, suits)[flushidx];
            if (highestStraight(nranks, flush)) |straight| {
                @branchHint(.unlikely);
                return .init(.straight_flush, 0, straight);
            }
            return .init(.flush, 0, flush);
        }
        return if (highestStraight(nranks, ranks)) |straight|
            return .init(.straight, 0, straight)
        else
            .init(.high_card, 0, ranks);
    }

    const tripplus = // trip or better ranks
        (a_and_b & c_or_d) |
        (c_and_d & a_or_b);

    if (tripplus == 0) {
        const category = ([2]Category{ .two_pair, .one_pair })[@intFromBool(@popCount(pairplus) == 1)];
        return .init(category, pairplus, ranks & ~pairplus);
    }

    const quads = a_and_b & c_and_d;
    if (quads == 0) {
        const category = ([2]Category{ .full_house, .three_kind })[@intFromBool(@popCount(pairplus) == 1)];
        return .init(category, tripplus, ranks & ~tripplus);
    } else {
        @branchHint(.unlikely);
        return .init(.four_kind, pairplus, ranks & ~pairplus);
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
        if (npairs > 1) {
            pairplus = keepHighest(pairplus, 2);
            return .init(.two_pair, pairplus, keepHighest(ranks & ~pairplus, 1));
        }

        const counts: [4]u4 = @popCount(suits);
        if (simd.firstTrue(counts >= @as(u8x4, @splat(5)))) |flushidx| {
            const flush = @as([4]u13, suits)[flushidx];
            if (highestStraight(nranks, flush)) |straight| {
                return .init(.straight_flush, 0, straight);
            }
            return .init(.flush, 0, keepHighest5(flush, counts[flushidx]));
        }
        if (highestStraight(nranks, ranks)) |straight| {
            return .init(.straight, 0, straight);
        }
        if (npairs == 0) {
            return .init(.high_card, 0, dropLowest(ranks, 1));
        }
        return .init(.one_pair, pairplus, dropLowest(ranks & ~pairplus, 1));
    }

    const quads = a_and_b & c_and_d;
    if (quads != 0) {
        return .init(.four_kind, quads, keepHighest(ranks & ~quads, 1));
    }

    if (pairplus == tripplus and @popCount(tripplus) == 1) {
        return .init(.three_kind, tripplus, keepHighest(ranks & ~tripplus, 2));
    } else {
        tripplus = keepHighest(tripplus, 1);
        return .init(.full_house, tripplus, keepHighest(pairplus & ~tripplus, 1));
    }
}

fn evaluateCardsHigh7(nranks: comptime_int, cards: u64) Rank {
    const suits: u13x4 = @intCast(@as(u16x4, @bitCast(cards)));
    const counts: [4]u4 = @popCount(suits);
    if (simd.firstTrue(counts >= @as(u8x4, @splat(5)))) |flushidx| {
        const flush = @as([4]u13, suits)[flushidx];
        if (highestStraight(nranks, flush)) |straight| {
            return .init(.straight_flush, 0, straight);
        }
        return .init(.flush, 0, keepHighest5(flush, counts[flushidx]));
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
        if (@popCount(pairplus) == 1) {
            return .init(.one_pair, pairplus, dropLowest(ranks & ~pairplus, 2));
        } else {
            pairplus = keepHighest(pairplus, 2);
            return .init(.two_pair, pairplus, keepHighest(ranks & ~pairplus, 1));
        }
    }

    const quads = a_and_b & c_and_d;
    if (quads == 0) {
        if (pairplus == tripplus and @popCount(tripplus) == 1) {
            return .init(.three_kind, tripplus, dropLowest(ranks & ~tripplus, 2));
        } else {
            tripplus = keepHighest(tripplus, 1);
            return .init(.full_house, tripplus, keepHighest(pairplus & ~tripplus, 1));
        }
    } else {
        return .init(.four_kind, quads, keepHighest(ranks & ~quads, 1));
    }
}

fn evaluateCardsHigh8(ncards: comptime_int, nranks: comptime_int, cards: u64) Rank {
    const suits: u13x4 = @intCast(@as(u16x4, @bitCast(cards)));
    const counts: [4]u4 = @popCount(suits);
    const flushidx = simd.firstTrue(counts >= @as(u8x4, @splat(5)));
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
            1 => .init(.one_pair, pairplus, dropLowest(ranks & ~pairplus, @intCast(ncards - 5))),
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
        return .init(.high_card, 0, dropLowest(ranks, @intCast(ncards - 5)));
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
        return .init(.flush, 0, keepHighest5(flush, counts[flushidx.?]));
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
        return .init(.flush, 0, keepHighest5(flush, counts[flushidx.?]));
    }

    if (highestStraight(nranks, ranks)) |straight| {
        return .init(.straight, 0, straight);
    }

    assert(trips != 0);
    return .init(.three_kind, trips, dropLowest(ranks & ~trips, @intCast(ncards - 5)));
}

pub const u16x4 = @Vector(4, u16);
pub const u13x4 = @Vector(4, u13);
pub const u8x4 = @Vector(4, u8);

/// Evaluate cards with razz low rules where there are no straights or flushes,
/// ace is always low, there are 13 ranks, and A2345 is the best possible hand.
///
/// Returned Rank hi and lo integers are inverted with the `-%` operator so that
/// low hands sort higher.
pub fn evaluateCardsLow(v: Variant, cards: u64) Rank {
    const kind = v.kind();
    assert(switch (kind) {
        .low, .omaha8 => true,
        else => false,
    });
    const ncards: u5 = @truncate(v.nCards());
    const suits: u13x4 = @intCast(@as(u16x4, @bitCast(cards)));
    assert(@reduce(.Add, @popCount(suits)) == ncards);

    const a, const b, const c, const d = suits;
    const a_and_b = a & b;
    const c_and_d = c & d;
    const a_or_b = a | b;
    const c_or_d = c | d;
    var pairplus = // pair or better ranks
        a_and_b |
        c_and_d |
        (a_or_b & c_or_d);
    var tripplus = //   trip or better ranks
        (a_and_b & c_or_d) |
        (c_and_d & a_or_b);
    const ranks = a_or_b | c_or_d;
    const nranks = @popCount(ranks);
    if (false) util.trace(@src(),
        \\v                 :{t}
        \\cards             :{f}
        \\nranks            :{}
        // \\                  :---As    8     2---Ah    8     2---Ad    8     2---Ac    8     2
        // \\                  :{b:0>64}
        \\
    , .{
        v,
        Cards.init(kind, cards).fmtColor(),
        nranks,
    });

    const ret: Rank = switch (nranks) {
        5...8 => .init(.high_card_low, 0, dropHighest(ranks, @truncate(nranks - 5))),
        4 => blk: {
            if (ncards == 5)
                break :blk .init(.one_pair_low, pairplus & ~tripplus, ranks)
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
            var quads = a_and_b & c_and_d;
            var trips = tripplus & ~quads;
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

/// Evaluate cards with deuce to seven, standard low rules where there are
/// straights and flushes, ace is always high, there are 13 ranks, and 23457 is
/// the best possible hand.
///
/// Returned Rank hi and lo integers are inverted with the `-%` operator so that
/// low hands sort higher.
pub fn evaluateCardsLowStandard(v: Variant, cards: u64) Rank {
    return evaluateCardsLowStandardNaive(v, cards);
}

/// a naive implementation which checks each 5 card combo in cards and selects
/// the minimum result from evaluateCardsHigh5().
fn evaluateCardsLowStandardNaive(v: Variant, cards: u64) Rank {
    const ncards: u5 = @truncate(v.nCards());
    var ids: [8]u8 = undefined;
    assert(ncards <= 8);
    Cards.toIds(cards, ids[0..ncards]) catch unreachable;
    var ret: Rank = .init(.straight_flush, math.maxInt(u13), math.maxInt(u13));
    switch (ncards) {
        5 => {
            ret = evaluateCardsHigh5(13, cards);
            if (ret.toInt() == Rank.init(.straight, 0, 0).toInt())
                ret = .init(.high_card, 0, util.straight_masks13[0]);
        },
        inline 6, 7, 8 => |NCARDS| {
            comptime var iter = CombinationIterator(NCARDS, 5).init;
            inline while (comptime iter.next()) |combo_mask| {
                var combo_iter = (std.bit_set.Integer(64){ .mask = combo_mask }).iterator(.{});
                var combo_cards = @as(u64, 1) << @intCast(ids[combo_iter.next().?]);
                combo_cards |= @as(u64, 1) << @intCast(ids[combo_iter.next().?]);
                combo_cards |= @as(u64, 1) << @intCast(ids[combo_iter.next().?]);
                combo_cards |= @as(u64, 1) << @intCast(ids[combo_iter.next().?]);
                combo_cards |= @as(u64, 1) << @intCast(ids[combo_iter.next().?]);
                assert(combo_iter.next() == null);
                var candidate = evaluateCardsHigh5(13, combo_cards);
                if (candidate.toInt() == Rank.init(.straight, 0, 0).toInt())
                    candidate = .init(.high_card, 0, util.straight_masks13[0]);
                ret = ret.min(candidate);
                // util.trace(@src(), "{f} {f} {t} {b}\n", .{ Cards.init(.low_standard, combo_cards).fmtColor(), ret, ret.category, ret.lo });
            }
            comptime assert(iter.next() == null);
        },
        else => unreachable,
    }
    util.trace(@src(), "{f}: {f}\n", .{ Cards.init(.low_standard, cards).fmtColor(), ret });
    return ret.highToLowStandard();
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
const testing = std.testing;
const util = @import("util.zig");
const highestStraight = util.highestStraight;
const dropLowest = util.dropLowest;
const dropLowest2 = util.dropLowest2;
const dropHighest = util.dropHighest;
const keepLowest = util.keepLowest;
const keepHighest = util.keepHighest;
const keepHighest5 = util.keepHighest5;
pub const Cards = @import("Cards.zig");
const CombinationIterator = @import("combinations.zig").CombinationIterator;
