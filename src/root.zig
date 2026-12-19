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

pub const Cards = @import("Cards.zig");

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

    pub fn kind(cat: Category) Variant.Kind {
        return @fromBackingInt(switch (@backingInt(cat) / 9) {
            0, 1, 2, 3 => |n| @truncate(n),
            else => unreachable,
        });
    }

    const NFIELDS = @typeInfo(Category).@"enum".field_names.len;
    const GROUP_SIZE = @divExact(NFIELDS, 4);

    pub fn format(cat: Category, w: *Io.Writer) !void {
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

        pub fn format(c: Comparison, w: *Io.Writer) !void {
            assert(c.r1.category.kind() == c.r2.category.kind());
            try w.print("{f} {t} {f} ({t} eval)", .{ c.r1.category, c.r1.order(c.r2), c.r2.category, c.r1.category.kind() });
        }
    };

    pub const compare = Comparison.init;

    pub fn highToShort(r: Rank) Rank {
        assert(r.category.kind() == .high); // only convert high to short
        // util.trace(@src(), "{f}\n", .{r});
        return .{
            .hi = r.hi,
            .lo = r.lo,
            .category = blk: {
                const ci = @backingInt(r.category);
                break :blk ([9]Category{
                    .high_card_short,
                    .one_pair_short,
                    .two_pair_short,
                    .three_kind_short,
                    .straight_short,
                    .flush_short,
                    .full_house_short,
                    .four_kind_short,
                    .straight_flush_short,
                })[ci];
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
            .category = blk: {
                const ci = @backingInt(r.category);
                break :blk ([9]Category{
                    .high_card_lows,
                    .one_pair_lows,
                    .two_pair_lows,
                    .three_kind_lows,
                    .straight_lows,
                    .flush_lows,
                    .full_house_lows,
                    .four_kind_lows,
                    .straight_flush_lows,
                })[ci];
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
                try w.print("{c}", .{Cards.rankName(kind, 12 -% @clz(r.lo), .upper)});
                inline for (0..4) |_| {
                    r.lo = dropHighest(r.lo, 1);
                    try w.print("{c}", .{Cards.rankName(kind, 12 -% @clz(r.lo), .upper)});
                }
            },
            .one_pair,
            .one_pair_short,
            .one_pair_low,
            .one_pair_lows,
            => {
                try w.print("{c}{0c}{1c}", .{
                    Cards.rankName(kind, 12 -% @clz(r.hi), .upper),
                    Cards.rankName(kind, 12 -% @clz(r.lo), .upper),
                });
                inline for (0..2) |_| {
                    r.lo = dropHighest(r.lo, 1);
                    try w.print("{c}", .{Cards.rankName(kind, 12 -% @clz(r.lo), .upper)});
                }
            },
            .two_pair,
            .two_pair_short,
            .two_pair_low,
            .two_pair_lows,
            => {
                try w.print("{c}{0c}", .{Cards.rankName(kind, 12 -% @clz(r.hi), .upper)});
                r.hi = dropHighest(r.hi, 1);
                try w.print("{c}{0c}{1c}", .{
                    Cards.rankName(kind, 12 -% @clz(r.hi), .upper),
                    Cards.rankName(kind, @ctz(r.lo), .upper),
                });
            },
            .three_kind,
            .three_kind_short,
            .three_kind_low,
            .three_kind_lows,
            => {
                try w.print("{c}{0c}{0c}{1c}", .{
                    Cards.rankName(kind, 12 -% @clz(r.hi), .upper),
                    Cards.rankName(kind, 12 -% @clz(r.lo), .upper),
                });
                r.lo = dropHighest(r.lo, 1);
                try w.print("{c}", .{Cards.rankName(kind, 12 -% @clz(r.lo), .upper)});
            },
            .flush,
            .flush_short,
            .flush_lows,
            => {
                try w.print("{c}", .{Cards.rankName(kind, 12 -% @clz(r.lo), .upper)});
                inline for (0..4) |_| {
                    r.lo = dropHighest(r.lo, 1);
                    try w.print("{c}", .{Cards.rankName(kind, 12 -% @clz(r.lo), .upper)});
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
                Cards.rankName(kind, 12 -% @clz(r.hi), .upper),
                Cards.rankName(kind, 12 -% @clz(r.lo), .upper),
            }),
            .four_kind,
            .four_kind_short,
            .four_kind_low,
            .four_kind_lows,
            => try w.print("{c}{0c}{0c}{0c}{1c}", .{
                Cards.rankName(kind, 12 -% @clz(r.hi), .upper),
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

    test format { // zig fmt: off
        try testing.expectFmt("Flush AJ932", "{f}",          .{evaluateHand(.high, "Ac2c3c9cJc")});
        try testing.expectFmt("High Card J932A", "{f}",      .{evaluateHand(.low, "Ac2c3c9cJc")});
        try testing.expectFmt("High Card JT963", "{f}",      .{evaluateHand(.low, "3s6h9sTsJcKdKs")});
        try testing.expectFmt("High Card T9732", "{f}",      .{evaluateHand(.low, "2d3d3h7h9c9dTd")});
        try testing.expectFmt("Straight Flush TJQKA", "{f}", .{evaluateHand(.short, "AsKsQsJsTs")});
        try testing.expectFmt("Straight TJQKA", "{f}",       .{evaluateHand(.short, "AcKcQsJsTs")});
        try testing.expectFmt("Flush KJT98", "{f}",          .{evaluateHand(.short, "KdJd8dTd9h6d9dQs")});
        try testing.expectFmt("Two Pair KK44T", "{f}",       .{evaluateHand(.low, "Kh4h4dKsTd4c")});
        try testing.expectFmt("Straight A6789", "{f}",       .{evaluateHand(.short, "As9cJs7s8d6h9s7d")});
        try testing.expectFmt("One Pair AAJ87", "{f}",       .{evaluateHand(.short, "AsAcJs7s8d")});
        try testing.expectFmt("Four Kind 22224", "{f}",      .{evaluateHand(.high, "2c2d2h2s3c3d4c")});
        try testing.expectFmt("Four Kind 33332", "{f}",      .{evaluateHand(.high, "2c2d2h2s3c3d3h3s")});
        try testing.expectFmt("Two Pair 77AAQ", "{f}",       .{evaluateHand(.low, "AhQcQdAc7c7d")});
        try testing.expectFmt("High Card 6543A", "{f}",      .{evaluateHand(.low, "3s4s5s6sAs")});
        try testing.expectFmt("Full House 55599", "{f}",     .{evaluateHand(.low, "5d9h9d5c5h9s")});
        try testing.expectFmt("Unqualified Low", "{f}",      .{evaluateHand(.omaha8, "5d5c9h9d5h5s9c2c2s")});
        try testing.expectFmt("Straight TJQKA", "{f}",       .{evaluateHand(.high, "QdJdTs4c8cKdQcAd")});
        try testing.expectFmt("Full House 99944", "{f}",     .{evaluateHand(.omaha, "9c9s8c5s4c9d3cTc4h")});
        try testing.expectFmt("High Card 75432", "{f}",      .{evaluateHand(.low_standard, "2h3d4s5c7h")});
        try testing.expectFmt("Straight 6789T", "{f}",       .{evaluateHand(.low_standard, "6h7d8s9cTh")});
        try testing.expectFmt("One Pair 99K52", "{f}",       .{evaluateHand(.low_standard, "Kd2hKh5d9c9h")});
        try testing.expectFmt("One Pair JJKT3", "{f}",       .{evaluateHand(.low_standard, "Jh3hKhTsKcJdKs")});
        try testing.expectFmt("Straight Flush 56789", "{f}", .{evaluateHand(.low_standard, "5h6h7h8h9h")});
        try testing.expectFmt("Straight A2345", "{f}",       .{evaluateHand(.omaha, &simd.interlace(.{"A589493T2".*, "cdhscdhsc".*}))});
        try testing.expectFmt("Straight A2345", "{f}",       .{evaluateHand(.omaha, &simd.interlace(.{"A589493T2".*, "cdhscdhsc".*}))});
        try testing.expectFmt("High Card A987?", "{f}",       .{evaluateHand(.short, "As5c7d8h9s")}); // invalid card
    }  // zig fmt: on

    /// display a rank as 3 colon separated binary numbers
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
    lowstd5,
    lowstd6,
    lowstd7,
    lowstd8,
    /// 52 card deck with omaha rules.  Hands must use exactly 2 hold cards and 3 board cards.
    omaha,
    omaha8,

    pub fn nCards(v: Variant) u8 {
        const vint = @backingInt(v);
        return ([2]u8{ 5 + (vint & 0b11), 9 })[@intFromBool(vint >= @backingInt(Variant.omaha))];
    }

    pub const Kind = enum {
        // WARNING: changing order will break Variant.kind() and others.
        high,
        /// missing ranks 2,3,4,5 and flush beats a full house. like shortdeck.
        short,
        /// aces are always low with no straights or flushes. like razz.
        low,
        /// aces are always high. straights and flushes count. like lowball or deuce to seven.
        low_standard,
        omaha,
        omaha8,

        pub fn nRanks(k: Kind) u8 {
            return ([2]u8{ 13, 9 })[@intFromBool(k == .short)];
        }

        /// returns either high, short or low corresponding to Cards.rank_names
        pub fn rankKind(k: Kind) Kind {
            return ([6]Kind{ .high, .short, .low, .high, .high, .low })[@backingInt(k)];
        }
    };

    pub fn kind(v: Variant) Kind {
        return std.EnumArray(Variant, Kind).init(.{
            .high5 = .high,
            .high6 = .high,
            .high7 = .high,
            .high8 = .high,
            .short5 = .short,
            .short6 = .short,
            .short7 = .short,
            .short8 = .short,
            .low5 = .low,
            .low6 = .low,
            .low7 = .low,
            .low8 = .low,
            .lowstd5 = .low_standard,
            .lowstd6 = .low_standard,
            .lowstd7 = .low_standard,
            .lowstd8 = .low_standard,
            .omaha = .omaha,
            .omaha8 = .omaha8,
        }).get(v);
    }
};

/// accepts hand of card names such as AcJh3dTs. converts names to ids,
/// copies to a temporary buffer and evaluates with buffer.
pub fn evaluateHand(kind: Variant.Kind, hand: []const u8) Rank {
    switch (kind) {
        .omaha, .omaha8 => return evaluateOmahaHand(kind, hand[0..18]),
        .high, .short, .low, .low_standard => {
            const len: u8 = @truncate(hand.len / 2);
            assert(0 < len and len <= 8);
            // infer variant from hand len
            const v: Variant = @fromBackingInt(@as(u6, @backingInt(kind)) * 4 + @max(len, 5) - 5);
            return evaluateCards(v, Cards.parse(kind, hand).hand);
        },
    }
}

/// hold_and_board: first 4 cards are hold cards. last 5 cards are board cards.
///
/// kind: omaha8 - omaha low where hands higher than 9432A return category
/// `no_qualifying_low`.
pub fn evaluateOmahaHand(kind: Variant.Kind, hold_and_board: *const [18]u8) Rank {
    var ids: [9]u8 = undefined;
    const nhold = Cards.parseIds(kind.rankKind(), hold_and_board[0..8], ids[0..4]);
    const nboard = Cards.parseIds(kind.rankKind(), hold_and_board[8..], ids[4..]);
    @memset(ids[nhold..4], ids[0]); // duplicate first id in any empty space
    @memset(ids[4 + nboard ..], ids[4]);
    return switch (kind) {
        .omaha => evaluateOmahaIdsHigh(ids[0..4].*, ids[4..9].*),
        .omaha8 => evaluateOmahaIdsLow(ids[0..4].*, ids[4..9].*),
        else => unreachable,
    };
}

/// load unique combos of ids (NCARDS choose CHOOSE) to masks.
fn loadIdsToMasks(
    NCARDS: comptime_int,
    CHOOSE: comptime_int,
    ids: [NCARDS]u8,
    combo_masks: *[ComboIter(NCARDS, CHOOSE).n_combos]u64,
) void {
    comptime var comboiter = ComboIter(NCARDS, CHOOSE).init;
    inline for (combo_masks) |*mask| {
        var iter = (std.bit_set.Integer(NCARDS){ .mask = comptime comboiter.next().? }).iterator(.{});
        mask.* = @as(u64, 1) << @intCast(ids[iter.next().?]);
        for (0..CHOOSE - 1) |_| {
            mask.* |= @as(u64, 1) << @intCast(ids[iter.next().?]);
        }
        assert(iter.next() == null);
    }
    comptime assert(comboiter.next() == null);
}

const u64x10 = @Vector(10, u64);
const u6x10 = @Vector(10, u6);
const u64x4 = @Vector(4, u64);
const u6x4 = @Vector(4, u6);
const boolx4 = @Vector(4, bool);

inline fn pick(
    pred: boolx4,
    c: Category,
    high: u13x4,
    low: u13x4,
    categories: *u6x4,
    highs: *u13x4,
    lows: *u13x4,
) void {
    categories.* = @select(u6, pred, @as(u6x4, @splat(@backingInt(c))), categories.*);
    highs.* = @select(u13, pred, high, highs.*);
    lows.* = @select(u13, pred, low, lows.*);
}

/// evaluate 4 hands at once.  returns max rank.
fn evaluate5CardsHighx4(cards: u64x4, andpair: u64x4, orpair: u64x4, ranks: u13x4) u32 {
    const aandb: u13x4 = @truncate(andpair);
    const candd: u13x4 = @truncate(andpair >> @splat(32));
    const aorb: u13x4 = @truncate(orpair);
    const cord: u13x4 = @truncate(orpair >> @splat(32));
    const pairplus = aandb | candd | (aorb & cord);
    var straight = (@as(u16x4, ranks) << @splat(1)); // widen and move ace from bit pos 13 to 1 and 14
    straight |= ranks >> @splat(12);
    straight &=
        (straight >> @splat(1)) &
        (straight >> @splat(2)) &
        (straight >> @splat(3)) &
        (straight >> @splat(4));
    const straightrank = @as(u13x4, @splat(15)) -% @clz(straight);
    const isstraight = straight != @as(u16x4, @splat(0));
    var categories: u6x4 = @splat(0); // .high_card;
    const zero: u13x4 = @splat(0);
    var highs = zero;
    var lows = ranks;
    pick(isstraight, .straight, zero, straightrank, &categories, &highs, &lows);

    const pairany = pairplus != zero;
    const a: u13x4 = @truncate(cards);
    const b: u13x4 = @truncate(cards >> @splat(16));
    const c: u13x4 = @truncate(cards >> @splat(32));
    const d: u13x4 = @truncate(cards >> @splat(48));
    const flush = !pairany &
        ((ranks == a) | (ranks == b) | (ranks == c) | (ranks == d));
    pick(flush, .flush, zero, ranks, &categories, &highs, &lows);
    pick(isstraight & flush, .straight_flush, zero, straightrank, &categories, &highs, &lows);

    const tripplus = (aandb & cord) | (candd & aorb);
    const tripany = tripplus != zero;
    const paironly = pairany & !tripany;
    const pairone = (pairplus & (pairplus -% @as(u13x4, @splat(1)))) == zero;
    pick(paironly & pairone, .one_pair, pairplus, ranks & ~pairplus, &categories, &highs, &lows);
    pick(paironly & !pairone, .two_pair, pairplus, ranks & ~pairplus, &categories, &highs, &lows);

    const quads = aandb & candd;
    const quadany = quads != zero;
    const triponly = tripany & !quadany;
    pick(triponly & pairone, .three_kind, tripplus, ranks & ~tripplus, &categories, &highs, &lows);
    pick(triponly & !pairone, .full_house, tripplus, ranks & ~tripplus, &categories, &highs, &lows);
    pick(quadany, .four_kind, quads, ranks & ~quads, &categories, &highs, &lows);

    var out: u32 = 0;
    inline for (0..4) |i| {
        out = @max(out, Rank.init(@fromBackingInt(categories[i]), highs[i], lows[i]).toInt());
    }

    if (false)
        std.debug.print(
            \\{f}
            \\{f}
            \\{f}
            \\{f}
            \\ranks         {b:0>13}
            \\flush         {}
            \\straight      {}
            \\out           {}
            \\
            \\
        , .{
            Cards.init(.high, cards[0]).fmtColor(),
            Cards.init(.high, cards[1]).fmtColor(),
            Cards.init(.high, cards[2]).fmtColor(),
            Cards.init(.high, cards[3]).fmtColor(),
            ranks.*,
            flush,
            straightrank,
            out,
        });

    return out;
}

pub fn evaluateOmahaIdsHigh(hold_ids: [4]u8, board_ids: [5]u8) Rank {
    var holdcards: [6]u64 = undefined;
    loadIdsToMasks(4, 2, hold_ids, &holdcards);
    var boardcards: [10]u64 = undefined;
    loadIdsToMasks(5, 3, board_ids, &boardcards);

    // util.trace(@src(), "hold:  {f}\n", .{Cards.fromIdsAny(.high, &hold_ids).fmtColor()});
    // util.trace(@src(), "board: {f}\n", .{Cards.fromIdsAny(.high, &board_ids).fmtColor()});

    var cards: [15]u64x4 = undefined; // all 60 combos
    const cards2: *[6][10]u64 = @ptrCast(&cards);
    for (cards2, holdcards) |*row, holds| {
        row.* = @as(u64x10, @splat(holds)) | boardcards;
    }

    var best: u32 = 0;
    for (cards) |row| {
        const row_shifted = row >> @splat(16);
        const andpair = row & row_shifted; // a & b
        const orpair = row | row_shifted; //  a | b
        const ranks: u13x4 = @truncate(orpair | (orpair >> @splat(32))); // a | b | c | d
        best = @max(best, evaluate5CardsHighx4(row, andpair, orpair, ranks));
    }
    return Rank.fromInt(best);
}

pub fn evaluateOmahaIdsLow(hold_ids: [4]u8, board_ids: [5]u8) Rank {
    var holdcards: [6]u64 = undefined;
    loadIdsToMasks(4, 2, hold_ids, &holdcards);
    var boardcards: [10]u64 = undefined;
    loadIdsToMasks(5, 3, board_ids, &boardcards);

    util.trace(@src(), "evaluateOmahaIdsLow hold: {f} {f}. board: {f} {f}\n", .{
        Cards.fromIdsAny(.low, &hold_ids).fmtColor(),
        Cards.fromIdsAny(.low, &hold_ids),
        Cards.fromIdsAny(.low, &board_ids).fmtColor(),
        Cards.fromIdsAny(.low, &board_ids),
    });

    const low_qualifier: u16 = 0b100001111; // 9432A
    var bestrank = low_qualifier;
    inline for (holdcards) |hcards| {
        inline for (boardcards) |bcards| {
            const cards = hcards | bcards;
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
        ([2]Category{ .unqualified_low, .high_card_low })[@intFromBool(bestrank < low_qualifier)],
        0,
        @truncate(-%bestrank),
    );
}

/// WARNING: this is likely slowed by id to mask conversion compared with
/// `evaluateCards(v, Cards.parse("...").hand)`.
///
/// ids range from [0,52) when V.kind() is high or low and from [0,36) when small.
pub fn evaluateIds(v: Variant, ids: []const u8) Rank {
    return evaluateCards(v, Cards.fromIdsAny(v.kind(), ids).hand);
}

test evaluateIds {
    var ids: [5]u8 = undefined;
    _ = Cards.parseIds(.high, "As2s3s4s5s", &ids);
    try testing.expectEqual(.straight_flush, evaluateIds(.high5, &ids).category);
}

/// cards is a suit major, rank minor mask of card ids with
/// suit ranks aligned to 16 bits.  see [Cards](Cards.zig)
///
/// For Example: 0b11111 is a 5 card straight flush 23456 in clubs.
pub fn evaluateCards(v: Variant, cards: u64) Rank {
    // util.trace(@src(), "v={t} kind={t}\n", .{ v, v.kind() });
    return switch (v.kind()) {
        .high => evaluateCardsHigh(v, cards),
        .short => evaluateCardsShort(v, cards),
        .low => evaluateCardsLow(v, cards),
        .low_standard => evaluateCardsLowStandard(v, cards),
        .omaha, .omaha8 => @panic("omaha not available with this api"),
    };
}

pub fn evaluateCardsShort(v: Variant, cards: u64) Rank {
    return evaluateCardsHigh(v, cards).highToShort();
}

pub fn evaluateCardsHigh(v: Variant, cards: u64) Rank {
    const nranks = v.kind().nRanks();
    const ncards = v.nCards();
    const rank = switch (ncards * 16 + nranks) { // zig fmt: off
        5 * 16 + 13 => evaluate5CardsHigh13Ranks(cards),
        5 * 16 + 9  => evaluate5CardsHigh9Ranks(cards),
        6 * 16 + 13 => evaluate6CardsHigh13Ranks(cards),
        6 * 16 + 9  => evaluate6CardsHigh9Ranks(cards),
        7 * 16 + 13 => evaluate7CardsHigh13Ranks(cards),
        7 * 16 + 9  => evaluate7CardsHigh9Ranks(cards),
        8 * 16 + 13 => evaluate8CardsHigh13Ranks(cards),
        8 * 16 + 9  => evaluate8CardsHigh9Ranks(cards),
        else => unreachable,
    }; // zig fmt: on
    if (false) util.trace(@src(),
        \\V                 :{t}
        \\cards             :{f} {f}
        \\rank              :{f}
        \\
        \\
    , .{
        v,
        Cards.init(v.kind(), cards).fmtColor(),
        Cards.init(v.kind(), cards),
        rank,
    });
    return rank;
}

pub fn evaluate5CardsHigh13Ranks(cards: u64) Rank {
    return evaluate5CardsHigh(13, cards);
}

pub fn evaluate5CardsHigh9Ranks(cards: u64) Rank {
    return evaluate5CardsHigh(9, cards);
}

pub fn evaluate6CardsHigh13Ranks(cards: u64) Rank {
    return evaluate6CardsHigh(13, cards);
}

pub fn evaluate6CardsHigh9Ranks(cards: u64) Rank {
    return evaluate6CardsHigh(9, cards);
}

pub fn evaluate7CardsHigh13Ranks(cards: u64) Rank {
    return evaluate7CardsHigh(13, cards);
}

pub fn evaluate7CardsHigh9Ranks(cards: u64) Rank {
    return evaluate7CardsHigh(9, cards);
}

pub fn evaluate8CardsHigh13Ranks(cards: u64) Rank {
    return evaluate8CardsHigh(13, cards);
}

pub fn evaluate8CardsHigh9Ranks(cards: u64) Rank {
    return evaluate8CardsHigh(9, cards);
}

pub fn evaluate5CardsHigh(nranks: comptime_int, cards: u64) Rank {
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

pub fn evaluate6CardsHigh(nranks: comptime_int, cards: u64) Rank {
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

pub fn evaluate7CardsHigh(nranks: comptime_int, cards: u64) Rank {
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

pub fn evaluate8CardsHigh(nranks: comptime_int, cards: u64) Rank {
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
            1 => .init(.one_pair, pairplus, dropLowest(ranks & ~pairplus, 3)),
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
        return .init(.high_card, 0, dropLowest(ranks, 3));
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
    return .init(.three_kind, trips, dropLowest(ranks & ~trips, 3));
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
/// the minimum result from evaluate5CardsHigh().
fn evaluateCardsLowStandardNaive(v: Variant, cards: u64) Rank {
    const ncards: u5 = @truncate(v.nCards());
    var ids: [8]u8 = undefined;
    assert(ncards <= 8);
    if (ncards != 5)
        Cards.toIds(cards, ids[0..ncards]) catch unreachable;
    switch (ncards) {
        5 => {
            const rets = [2]Rank{ evaluate5CardsHigh(13, cards), .init(.high_card, 0, util.straight_masks13[0]) };
            return rets[@intFromBool(rets[0].toInt() == Rank.init(.straight, 0, 0).toInt())].highToLowStandard();
        },
        inline 6, 7, 8 => |NCARDS| {
            var ret: Rank = .init(.straight_flush, math.maxInt(u13), math.maxInt(u13));
            var combos: [ComboIter(NCARDS, 5).n_combos]u64 = undefined;
            loadIdsToMasks(NCARDS, 5, ids[0..NCARDS].*, &combos);
            for (combos) |combo_cards| {
                var candidate = evaluate5CardsHigh(13, combo_cards);
                if (candidate.toInt() == Rank.init(.straight, 0, 0).toInt())
                    candidate = .init(.high_card, 0, util.straight_masks13[0]);
                ret = ret.min(candidate);
                // util.trace(@src(), "{f} {f} {t} {b}\n", .{ Cards.init(.low_standard, combo_cards).fmtColor(), ret, ret.category, ret.lo });
            }
            util.trace(@src(), "{f}: {f}\n", .{ Cards.init(.low_standard, cards).fmtColor(), ret });
            return ret.highToLowStandard();
        },
        else => unreachable,
    }
}

test {
    _ = @import("tests.zig");
    _ = Cards;
    _ = Rank;
    _ = combinations;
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
const dropHighest = util.dropHighest;
const keepLowest = util.keepLowest;
const keepHighest = util.keepHighest;
const keepHighest5 = util.keepHighest5;
const combinations = @import("combinations.zig");
const ComboIter = combinations.Iterator;

// # Resources
//
// * https://github.com/zekyll/OMPEval
// * https://github.com/HenryRLee/PokerHandEvaluator
// * https://github.com/tangentforks/TwoPlusTwoHandEvaluator
// * https://github.com/kennethshackleton/SKPokerEval
// * https://jonathanhsiao.com/blog/evaluating-poker-hands-with-bit-math
// * https://github.com/eljefeo/dead-horse-eval/
// * https://github.com/kennethshackleton/SKPokerEval
// * https://github.com/deflexor/omaha_eval
// * https://github.com/pokerinfra/poker-eval
//
// https://github.com/MarioSieg/Bit-Twiddling-Hacks-Collection/blob/master/bithax.h
//
