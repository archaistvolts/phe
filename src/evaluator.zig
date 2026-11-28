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
        const index = (@backingInt(cat) % GROUP_SIZE);
        const desc = descriptions[if (cat.kind() == .low) (GROUP_SIZE - 1) - index else index];
        try w.writeAll(desc);
    }
};

pub const Rank = packed struct(u32) {
    lo: u13,
    hi: u13,
    category: Category,

    pub const uninit: Rank = @fromBackingInt(0);

    pub fn init(category: Category, hi: u16, lo: u16) Rank {
        return .{ .category = category, .hi = @truncate(hi), .lo = @truncate(lo) };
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

    pub fn toShort(r: Rank) Rank {
        assert(r.category.kind() == .high); // only convert from high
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

    pub fn format(r: Rank, w: *Io.Writer) !void {
        try w.print("{f} ", .{r.category});
        switch (r.category.kind()) {
            else => |K| {
                const R = K.nRanks();
                switch (r.category) {
                    .high_card,
                    .high_card_low,
                    .high_card_short,
                    => try w.print("{c},{c},{c}", .{
                        Card.rankNameRaw(R, R - 1 -| @clz(r.lo), .upper),
                        Card.rankNameRaw(R, R - 1 -| @clz(dropHighest(r.lo, 1)), .upper),
                        Card.rankNameRaw(R, R - 1 -| @clz(dropHighest(r.lo, 2)), .upper),
                    }),
                    .one_pair,
                    .one_pair_low,
                    .one_pair_short,
                    => try w.print("{c}s", .{Card.rankNameRaw(R, R - 1 -| @clz(r.hi), .upper)}),
                    .two_pair,
                    .two_pair_low,
                    .two_pair_short,
                    => try w.print("{c}s and {c}s", .{
                        Card.rankNameRaw(R, R - 1 -| @clz(r.hi), .upper),
                        Card.rankNameRaw(R, R - 1 -| @clz(dropHighest(r.hi, 1)), .upper),
                    }),
                    .three_kind,
                    .three_kind_low,
                    .three_kind_short,
                    => try w.print("{c}s", .{Card.rankNameRaw(R, R - 1 -| @clz(r.hi), .upper)}),
                    .straight,
                    .straight_short,
                    => try w.print("{c} high", .{if (r.lo == 1) '5' else Card.rankNameRaw(R, @clz(r.lo), .upper)}),
                    .flush,
                    .flush_short,
                    => try w.print("{c},{c} high", .{
                        Card.rankNameRaw(R, R - 1 -| @clz(r.lo), .upper),
                        Card.rankNameRaw(R, R - 1 -| @clz(dropHighest(r.lo, 1)), .upper),
                    }),
                    .full_house,
                    .full_house_low,
                    .full_house_short,
                    => try w.print("{c}s over {c}s", .{
                        Card.rankNameRaw(R, R - 1 -| @clz(r.hi), .upper),
                        Card.rankNameRaw(R, R - 1 -| @clz(r.lo), .upper),
                    }),
                    .four_kind,
                    .four_kind_low,
                    .four_kind_short,
                    => try w.print("{c}s", .{Card.rankNameRaw(R, R - 1 -| @clz(r.hi), .upper)}),
                    .straight_flush,
                    .straight_flush_short,
                    => try w.print("{c} high", .{if (r.lo == 1)
                        @as(u8, if (R == 13) '5' else '9')
                    else
                        Card.rankNameRaw(R, @intCast(r.lo), .upper)}),
                    else => unreachable,
                }
            },
        }
        try w.writeByte(' ');
        try (FmtBinary{ .r = r }).format(w);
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
    /// 52 card deck with holdem rules - 5 cards.
    high5,
    high6,
    high7,
    high8,
    /// 36 card deck with A6789 straights.
    short5,
    short6,
    short7,
    short8,
    /// 52 card deck.  Best low hand wins.  No straights or flushes.
    low5,
    low6,
    low7,
    low8,

    pub fn nCards(v: Variant) u8 {
        return switch (v) {
            inline else => |t| @tagName(t)[@tagName(t).len - 1] - '5' + 5,
        };
    }

    pub const Kind = enum {
        // Warning: changing order will break Variant.kind()
        high,
        short,
        low,

        pub fn nRanks(k: Kind) u8 {
            return switch (k) {
                .short => 9,
                .high, .low => 13,
            };
        }

        const NTAGS = @typeInfo(Kind).@"enum".field_names.len;
    };

    pub fn kind(v: Variant) Kind {
        return @fromBackingInt(@intCast(simd.firstTrue(@Vector(Kind.NTAGS, bool){
            @backingInt(v) <= @backingInt(Variant.high8),
            @backingInt(v) <= @backingInt(Variant.short8),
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
    const handmask = Cards.parse(kind, hand).hand;
    const lut: [@typeInfo(Variant.Kind).@"enum".field_names.len][8]Variant = .{ // zig fmt: off
        .{ .high5,  .high5,  .high5,  .high5,  .high5,  .high6,  .high7,  .high8 },
        .{ .short5, .short5, .short5, .short5, .short5, .short6, .short7, .short8 },
        .{ .low5,   .low5,   .low5,   .low5,   .low5,   .low6,   .low7,   .low8 },
    };// zig fmt: on
    const len = @divExact(hand.len, 2);
    assert(len <= 8);
    return evaluateCards(lut[@backingInt(kind)][len], handmask);
}

/// Evaluate cards with low rules where there are no straights or flushes, ace
/// is always low, there are 13 ranks, and A2345 is the best possible hand.
///
/// Returned Rank hi and lo integers are inverted with the `-%` operator so that
/// low hands score higher.
pub fn evaluateCardsLow(comptime V: Variant, cards: [V.nCards()]u8) Rank {
    comptime assert(V.kind() == .low);
    const R: u4 = comptime V.kind().nRanks();
    const N = comptime V.nCards();
    const u8xR = @Vector(R, u8);
    const u1xR = @Vector(R, u1);
    const uR = @Int(.unsigned, R);

    var ranksuits: [R]u8 = @splat(0); // suit masks by rank
    var ranks: uR = 0; // all ranks mask
    // util.trace(@src(), "{t} {any} R {} N {}\n", .{ V, cards, R, N });
    inline for (0..N) |i| {
        const rank = ((cards[i] >> 2) + 1) % R; // +1 % R to shift A to low
        assert(rank < R);
        const suit = cards[i] & 0b11;
        const rankmask = @as(uR, 1) << @truncate(rank);
        ranks |= rankmask;
        const suitmask = @as(u8, 1) << @truncate(suit);
        ranksuits[rank] |= suitmask;
    }

    const nranks = @popCount(ranks);
    const bin_fmt = std.fmt.comptimePrint("{{b:0>{}}}", .{R});
    util.trace(@src(), // zig fmt: off
            \\V             :{t}
            \\cards         :{f}
            \\ranksuits     :{b:0>4}
            \\ranks         :
            ++ bin_fmt ++ \\
            \\nranks        :{}
            \\
            \\
        , .{ // zig fmt: on
        V,
        Cards.init(V.kind(), &cards).fmtColor(),
        @as(u8xR, ranksuits),
        ranks,
        nranks,
    });
    const ret: Rank = switch (nranks) {
        inline 5...N => blk: {
            ranks = @bitReverse(ranks);
            for (0..nranks - 5) |_|
                ranks &= ranks - 1;
            ranks = @bitReverse(ranks);
            // we use -% throughout to so that a lower ranks produce a larger ints
            break :blk .init(.high_card_low, 0, -%ranks);
        },
        4 => blk: {
            const rankcounts = @popCount(@as(u8xR, ranksuits));
            var pair: uR = @bitCast(@as(u1xR, @bitCast(rankcounts >= @as(u8xR, @splat(2)))));
            if (N == 5)
                break :blk .init(.one_pair_low, -%pair, -%ranks)
            else {
                pair = keepLowest(pair, 1);
                break :blk .init(.one_pair_low, -%pair, -%keepLowest(ranks & ~pair, 3));
            }
        },
        3 => blk: {
            const rankcounts = @popCount(@as(u8xR, ranksuits));
            var pair: uR = @bitCast(@as(u1xR, @bitCast(rankcounts >= @as(u8xR, @splat(2)))));
            var trip: uR = @bitCast(@as(u1xR, @bitCast(rankcounts >= @as(u8xR, @splat(3)))));
            // util.trace(@src(), "3. ranks {b:0>13} pair {b:0>13} trip {b:0>13}\n", .{ ranks, pair, trip });
            if (@popCount(pair) >= 2) { // prefer 2 pair
                pair = keepLowest(pair, 2);
                break :blk .init(.two_pair_low, -%pair, -%keepLowest(ranks & ~pair, 1));
            } else {
                trip = keepLowest(trip, 1);
                break :blk .init(.three_kind_low, -%trip, -%keepLowest(ranks & ~trip, 2));
            }
        },
        2 => blk: {
            const rankcounts = @popCount(@as(u8xR, ranksuits));
            var trip: uR = @bitCast(@as(u1xR, @bitCast(rankcounts >= @as(u8xR, @splat(3)))));
            if (trip != 0) { // prefer full house
                trip = keepLowest(trip, 1);
                var pair: uR = @bitCast(@as(u1xR, @bitCast(rankcounts >= @as(u8xR, @splat(2)))));
                const other_pair = pair & ~trip;
                if (other_pair != 0) {
                    pair = keepLowest(other_pair, 1);
                    break :blk .init(.full_house_low, -%trip, -%pair);
                }
            }

            var quad: uR = @bitCast(@as(u1xR, @bitCast(rankcounts >= @as(u8xR, @splat(4)))));
            if (N == 8 and @popCount(quad) > 1)
                quad = keepLowest(quad, 1);
            break :blk .init(.four_kind_low, -%quad, -%keepLowest(ranks & ~quad, 1));
        },
        else => unreachable,
    };

    util.trace(@src(), "ret           :{f}\n\n", .{ret});
    return ret;
}

/// cards is a suit major, rank minor mask of card ids which usually range from
/// [0,52) and with suit ranks aligned to 16 bits.
///
/// Example: 0b11111 is a 5 card straight flush 2c-6c.
pub fn evaluateCards2(comptime V: Variant, cards: u64) Rank {
    const rank = evaluateCardsInner(V, cards);
    if (comptime V.kind() == .short)
        return rank.toShort();
    return rank;
}

/// WARNING: this is likely slower than `evaluateCards` due to conversion from ids to mask.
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
        .high => evaluateCardsInner(V, cards),
        .short => evaluateCardsInner(V, cards).toShort(),
        .low => evaluateCardsLow(V, cards),
    };
}

// TODO remove comptime from V param.
fn evaluateCardsInner(V: Variant, cards: u64) Rank {
    const C = V.nCards();
    const kind = V.kind();
    const R: u4 = @intCast(kind.nRanks());
    const u16x4 = @Vector(4, u16);

    const suits: u16x4 = @bitCast(cards);
    const ranks = @reduce(.Or, suits);

    const a, const b, const c, const d = suits;
    const pairplus = (a & b) | (c & d) | ((a | b) & (c | d)); // pair or better ranks
    const tripplus = (a & b & (c | d)) | (c & d & (a | b)); //   trip or better ranks
    const quads = a & b & c & d;
    const trips = tripplus & ~quads;
    const pairs = pairplus & ~tripplus;

    util.trace(@src(),
        \\V                 :{t}
        \\cards             :{f}
        \\                  :---As    8     2---Ah    8     2---Ad    8     2---Ac    8     2
        \\                  :{b:0>64}
        \\ranks             :{b:0>13}
        \\pairs             :{b:0>13}
        \\trips             :{b:0>13}
        \\quads             :{b:0>13}
        \\
        \\
    , .{
        V,
        Cards.init(kind, cards).fmtColor(),
        cards,
        ranks,
        pairs,
        trips,
        quads,
    });

    assert(@popCount(cards) <= C); // permit less than C cards
    const ranksmask = (@as(u16, 1) << R) - 1;
    assert(0 == @reduce(.Or, suits & ~@as(u16x4, @splat(ranksmask)))); // ranks above R

    if (quads != 0) // FIXME N=8 and straight flush
        return .init(.four_kind, quads, ranks & ~quads);
    if (trips != 0 and pairs != 0)
        return .init(.full_house, trips, pairs);

    const isflushes = @popCount(suits) >= @as(u16x4, @splat(5));
    assert(@reduce(.Add, @as(@Vector(4, u8), @as(@Vector(4, u1), @bitCast(isflushes)))) <= 1);
    const mflushsuit = simd.firstTrue(isflushes);
    const mflush: ?u16 = if (mflushsuit) |suit| @truncate(@as([4]u16, suits)[suit]) else null;
    if (mflush) |flush|
        return if (highestStraight(kind, flush)) |i|
            .init(.straight_flush, 0, i)
        else
            .init(.flush, 0, switch (@popCount(flush) - 5) {
                inline 0, 1, 2, 3 => |n| dropLowest(flush, n),
                else => unreachable,
            });

    if (highestStraight(kind, @truncate(ranks))) |i|
        return .init(.straight, 0, i);

    if (trips != 0)
        return .init(.three_kind, trips, dropLowest(ranks & ~trips, C - 5));

    const npairs = @popCount(pairs);
    return switch (npairs) {
        4 => blk: {
            const hi = dropLowest(pairs, 2);
            break :blk .init(.two_pair, hi, keepHighest(ranks & ~hi, 1));
        },
        3 => blk: {
            const hi = dropLowest(pairs, 1);
            break :blk .init(.two_pair, hi, keepHighest(ranks & ~hi, 1));
        },
        2 => .init(.two_pair, pairs, keepHighest(ranks & ~pairs, 1)),
        1 => .init(.one_pair, pairs, dropLowest(ranks & ~pairs, C - 5)),
        0 => .init(.high_card, 0, dropLowest(ranks, C - 5)),
        else => unreachable,
    };
}

/// fast and preferred over other variants below.
fn dropLowest(source: anytype, count: u8) @TypeOf(source) {
    var ret = source;
    for (0..count) |_|
        ret &= ret -| 1;
    return ret;
}

fn dropHighest(source: anytype, count: u8) @TypeOf(source) {
    return @bitReverse(dropLowest(@bitReverse(source), count));
}

fn keepLowest(source: anytype, count: u8) @TypeOf(source) {
    const T = @TypeOf(source);
    var rem = source;
    var ret: T = 0;
    for (0..count) |_| {
        ret |= @as(T, 1) << @intCast(@ctz(rem));
        rem &= rem - 1;
    }
    return ret;
}

fn keepHighest(source: anytype, count: u8) @TypeOf(source) {
    const T = @TypeOf(source);
    var rem = source;
    var ret: T = 0;
    for (0..count) |_| {
        const b = @as(T, 1) << @intCast(@bitSizeOf(T) - 1 - @clz(rem));
        ret |= b;
        rem &= ~b;
    }

    // util.trace(@src(), "takehighest({}) {b}: {b}", .{ count, source, ret });
    return ret;
}

fn highestStraight(kind: Variant.Kind, ranks_mask: u16) ?u16 {
    var ranks = ranks_mask;
    ranks <<= 1;
    const nranks = kind.nRanks();
    ranks |= ranks_mask >> @truncate(nranks - 1);

    const starts = ranks &
        (ranks >> 1) & (ranks >> 2) &
        (ranks >> 3) & (ranks >> 4); // non zero for contiguous straights.
    const ret: [2]?u16 = .{ 18 - @clz(starts), null }; // FIXME 18 because reasons
    // util.trace(
    //     @src(),
    //     "ranks_mask {b:0>16} starts {b:0>16} @clz(starts) {} 16-@clz(starts) {} ret {?}\n",
    //     .{ ranks_mask, starts, @clz(starts), 16 - @clz(starts), ret[@intFromBool(starts == 0)] },
    // );
    return ret[@intFromBool(starts == 0)];
}

fn packInts(N: comptime_int, T: type, ints: [N]T) @Int(.unsigned, @bitSizeOf(T) * N) {
    return @bitCast(ints);
}

fn u8x3_u32(ints: anytype) u32 {
    return packInts(3, u8, ints);
}

test {
    _ = @import("evaluator_tests.zig");
    _ = Cards;
}

const std = @import("std");
const assert = std.debug.assert;
const simd = std.simd;
const mem = std.mem;
const math = std.math;
const Io = std.Io;
const util = @import("util.zig");

pub const Card = @import("Card.zig");
pub const Cards = @import("Cards.zig");
