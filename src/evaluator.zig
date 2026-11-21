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

    four_kind_low,
    full_house_low,
    three_kind_low,
    two_pair_low,
    one_pair_low,
    high_card_low,

    pub fn startRank(cat: Category) Rank {
        return .{ .category = cat, .hi = 0, .lo = 0 };
    }

    pub fn endRank(cat: Category) Rank {
        return .{ .category = cat, .hi = math.maxInt(u13), .lo = math.maxInt(u13) };
    }

    pub fn isKind(cat: Category, kind: Variant.Kind) bool {
        return (kind == .high and @backingInt(cat) <= @backingInt(Category.straight_flush)) or
            std.mem.endsWith(u8, @tagName(cat), @tagName(kind));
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

    pub fn toVariant(r: Rank, comptime v: Variant) Rank {
        switch (v) {
            .high5, .high6, .high7, .high8, .low5, .low6, .low7, .low8 => return r,
            .short5, .short6, .short7, .short8 => {
                assert(@backingInt(r.category) < @backingInt(Category.high_card_short)); // only allow from standard
                return .{
                    .hi = r.hi,
                    .lo = r.lo,
                    .category = switch (r.category) {
                        inline .high_card_short,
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
                        => unreachable,
                        inline else => |t| @field(Category, @tagName(t) ++ "_short"),
                    },
                };
            },
        }
    }

    pub fn format(r: Rank, w: *Io.Writer) !void {
        const is_low = r.category.isKind(.low);
        try w.print("{t}:{b:0>6}:{b:0>13}:{b:0>13}", .{
            r.category,
            @backingInt(r.category),
            if (is_low) -%r.hi else r.hi,
            if (is_low) -%r.lo else r.lo,
        });
    }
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

    pub fn nRanks(v: Variant) u8 {
        return if (v.isKind(.short)) 9 else 13;
    }

    pub const Kind = enum { high, short, low };

    pub fn isKind(v: Variant, kind: Kind) bool {
        switch (kind) {
            inline else => |t| return 0 +
                @backingInt(v) -% @backingInt(@field(Variant, @tagName(t) ++ "5")) < 4,
        }
    }

    test isKind {
        comptime assert(isKind(.high5, .high));
        comptime assert(isKind(.high6, .high));
        comptime assert(isKind(.high7, .high));
        comptime assert(isKind(.high8, .high));
        comptime assert(isKind(.short5, .short));
        comptime assert(isKind(.short8, .short));
        comptime assert(isKind(.low5, .low));
        comptime assert(isKind(.low8, .low));
    }
};

/// accepts hand of card names such as AcJh3dTs. converts names to ids,
/// copies to buffer and evaluates with buffer.
pub fn evaluateHand(comptime V: Variant, hand: []const u8) Rank {
    const N = comptime V.nCards();
    assert(hand.len == N * 2);
    var ids: [N]u8 = undefined;
    Cards.idsFromNames(V, hand, &ids);
    return evaluateCards(V, ids);
}

pub fn evaluateCards(comptime V: Variant, cards: [V.nCards()]u8) Rank {
    if (comptime V.isKind(.low))
        return evaluateCardsLow(V, cards);

    const R: u4 = comptime V.nRanks();
    const N = comptime V.nCards();
    const u8xR = @Vector(R, u8);
    const u1xR = @Vector(R, u1);
    const uR = @Int(.unsigned, R);

    var ranksuits: [R]u8 = @splat(0); // suit masks by rank
    var ranks: uR = 0; // all ranks mask
    var suits: [4]uR = @splat(0); // rank masks by suit
    // trace("{t} {any} NRANKS {} N {}\n", .{ V, cards, NRANKS, N });
    inline for (0..N) |i| {
        const rank = cards[i] >> 2;
        assert(rank < R);
        const suit = cards[i] & 0b11;
        const rankmask = @as(uR, 1) << @truncate(rank);
        ranks |= rankmask;
        const suitmask = @as(u8, 1) << @truncate(suit);
        suits[suit] |= rankmask;
        ranksuits[rank] |= suitmask;
    }

    var flush: uR = 0;
    inline for (0..N - 4) |i| { // 0..3 when N=7
        comptime assert(N < 10); // more than 1 flush possible in N cards - 9 cards max here.
        const candidateflush = suits[cards[i] & 0b11];
        if (@popCount(candidateflush) > 4) {
            flush = candidateflush;
            break;
        }
    }

    var ret: Rank = (if (highestStraight(uR, flush)) |r|
        .init(.straight_flush, 0, r)
    else if (flush != 0)
        if (N == 5)
            .init(.flush, 0, flush)
        else blk: {
            const count = @popCount(flush);
            flush &= flush - @intFromBool(count >= 6);
            flush &= flush - @intFromBool(count >= 7);
            break :blk .init(.flush, 0, flush);
        }
    else if (highestStraight(uR, ranks)) |r|
        .init(.straight, 0, r)
    else rank: {
        // benchmarks show simd speedup here vs scalar inline loop
        const rankcounts = @popCount(@as(u8xR, ranksuits));
        var single: uR = @bitCast(@as(u1xR, @bitCast(rankcounts == @as(u8xR, @splat(1)))));
        var pair: uR = @bitCast(@as(u1xR, @bitCast(rankcounts == @as(u8xR, @splat(2)))));
        var trip: uR = @bitCast(@as(u1xR, @bitCast(rankcounts == @as(u8xR, @splat(3)))));
        const quad: uR = @bitCast(@as(u1xR, @bitCast(rankcounts == @as(u8xR, @splat(4)))));

        inline for (0..N - 5) |_|
            single &= single -| 1;
        break :rank switch (u8x3_u32(.{ @popCount(pair), @popCount(trip), @popCount(quad) })) {
            u8x3_u32(.{ 0, 0, 1 }) => .init(.four_kind, quad, single),
            u8x3_u32(.{ 0, 1, 1 }),
            u8x3_u32(.{ 1, 0, 1 }),
            => if (N == 5)
                unreachable
            else
                .init(.four_kind, quad, @as(uR, 1) << (R - 1 - @clz(ranks & ~quad))),
            u8x3_u32(.{ 1, 1, 0 }) => .init(.full_house, trip, pair),
            u8x3_u32(.{ 0, 2, 0 }),
            => if (N == 5)
                unreachable
            else blk: {
                trip &= trip - 1;
                break :blk .init(.full_house, trip, ~trip);
            },
            u8x3_u32(.{ 2, 1, 0 }),
            => if (N == 5)
                unreachable
            else
                .init(.full_house, trip, pair & (pair - 1)),
            u8x3_u32(.{ 0, 1, 0 }) => .init(.three_kind, trip, single),
            u8x3_u32(.{ 2, 0, 0 }) => .init(.two_pair, pair, single),
            u8x3_u32(.{ 3, 0, 0 }),
            => if (N == 5)
                unreachable
            else blk: {
                pair &= pair - 1;
                break :blk .init(.two_pair, pair, @as(uR, 1) << (R - 1 - @clz(ranks & ~pair)));
            },
            packInts(3, u8, .{ 1, 0, 0 }) => .init(.one_pair, pair, single),
            else => .init(.high_card, 0, single),
        };
    });

    const bin_fmt = std.fmt.comptimePrint("{{b:0>{}}}", .{R});
    defer util.trace(@src(), // zig fmt: off
        \\V             :{t}
        \\cards         :{f}
        \\ranksuits     :{b:0>4}
        \\flushmask     :
        ++ bin_fmt ++ \\
        \\ranks         :
        ++ bin_fmt ++ \\
        \\ret           :{f}
        \\
        \\
    , .{ // zig fmt: on
        V,
        Cards.fromIds(V, &cards).fmtColor(),
        @as(u8xR, ranksuits),
        flush,
        ranks,
        ret,
    });

    ret = ret.toVariant(V);
    return ret;
}

fn takeLowest(source: anytype, count: comptime_int) @TypeOf(source) {
    const T = @TypeOf(source);
    var remaining = source;
    var selected: T = 0;

    inline for (0..count) |_| {
        selected |= @as(T, 1) << @ctz(remaining);
        remaining &= remaining - 1;
    }

    return selected;
}

fn highestStraight(T: type, mask: T) ?T {
    if (@popCount(mask) < 5)
        return null;

    const starts = mask &
        (mask >> 1) & (mask >> 2) &
        (mask >> 3) & (mask >> 4); // non zero for contiguous, non wheel straights.

    const rank = -%@clz(starts);
    const WHEEL = 0b1111 | (1 << (@bitSizeOf(T) - 1));
    const isnonwheel = starts != 0;
    const ret = rank * @intFromBool(isnonwheel) + @intFromBool(!isnonwheel and (mask & WHEEL) == WHEEL);
    // util.trace(@src(), "highestStr8   :mask {b} starts {b} rank {} isnonwheel {} ret {}\n", .{ mask, starts, rank, isnonwheel, ret });
    return ([2]?T{ ret, null })[@intFromBool(ret == 0)];
}

/// Evaluate cards with low rules where there are no straights or flushes, ace
/// is always low, there are 13 ranks, and A2345 is the best possible hand.
///
/// Returned Rank hi and lo integers are inverted with the `-%` operator so that
/// low hands score higher.
pub fn evaluateCardsLow(comptime V: Variant, cards: [V.nCards()]u8) Rank {
    comptime assert(V.isKind(.low));
    const R: u4 = comptime V.nRanks();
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
        Cards.fromIds(V, &cards).fmtColor(),
        @as(u8xR, ranksuits),
        ranks,
        nranks,
    });
    const ret: Rank = switch (nranks) {
        inline 5...N => blk: {
            inline for (0..N - 5) |_| {
                const highrank = @as(uR, 1) << (R - 1 - @clz(ranks));
                ranks &= highrank - 1;
            }
            // we use -% throughout to so that a lower ranks produce a larger ints
            break :blk .init(.high_card_low, 0, -%ranks);
        },
        4 => blk: {
            const rankcounts = @popCount(@as(u8xR, ranksuits));
            var pair: uR = @bitCast(@as(u1xR, @bitCast(rankcounts >= @as(u8xR, @splat(2)))));
            if (N == 5)
                break :blk .init(.one_pair_low, -%pair, -%ranks)
            else {
                pair = takeLowest(pair, 1);
                break :blk .init(.one_pair_low, -%pair, -%takeLowest(ranks & ~pair, 3));
            }
        },
        3 => blk: {
            const rankcounts = @popCount(@as(u8xR, ranksuits));
            var pair: uR = @bitCast(@as(u1xR, @bitCast(rankcounts >= @as(u8xR, @splat(2)))));
            var trip: uR = @bitCast(@as(u1xR, @bitCast(rankcounts >= @as(u8xR, @splat(3)))));
            // util.trace(@src(), "3. ranks {b:0>13} pair {b:0>13} trip {b:0>13}\n", .{ ranks, pair, trip });
            if (@popCount(pair) >= 2) { // prefer 2 pair
                pair = takeLowest(pair, 2);
                break :blk .init(.two_pair_low, -%pair, -%takeLowest(ranks & ~pair, 1));
            } else {
                trip = takeLowest(trip, 1);
                break :blk .init(.three_kind_low, -%trip, -%takeLowest(ranks & ~trip, 2));
            }
        },
        2 => blk: {
            const rankcounts = @popCount(@as(u8xR, ranksuits));
            var trip: uR = @bitCast(@as(u1xR, @bitCast(rankcounts >= @as(u8xR, @splat(3)))));
            if (trip != 0) { // prefer full house
                trip = takeLowest(trip, 1);
                var pair: uR = @bitCast(@as(u1xR, @bitCast(rankcounts >= @as(u8xR, @splat(2)))));
                const other_pair = pair & ~trip;
                if (other_pair != 0) {
                    pair = takeLowest(other_pair, 1);
                    break :blk .init(.full_house_low, -%trip, -%pair);
                }
            }

            var quad: uR = @bitCast(@as(u1xR, @bitCast(rankcounts >= @as(u8xR, @splat(4)))));
            if (N == 8 and @popCount(quad) > 1)
                quad = takeLowest(quad, 1);
            break :blk .init(.four_kind_low, -%quad, -%takeLowest(ranks & ~quad, 1));
        },
        else => unreachable,
    };

    util.trace(@src(), "ret           :{f}\n\n", .{ret});
    return ret;
}

fn packInts(N: comptime_int, T: type, ints: [N]T) @Int(.unsigned, @bitSizeOf(T) * N) {
    return @bitCast(ints);
}

fn u8x3_u32(ints: anytype) u32 {
    return packInts(3, u8, ints);
}

const std = @import("std");
const assert = std.debug.assert;
const simd = std.simd;
const mem = std.mem;
const math = std.math;
const Io = std.Io;
pub const Card = @import("Card.zig");
pub const Cards = @import("Cards.zig");
pub const util = @import("util.zig");
