//! Suit major, rank minor with 16 bit aligned ranks.
//!
//! ```
//! 64              48              32              16               0
//!   ...sssssssssssss...hhhhhhhhhhhhh...ddddddddddddd...ccccccccccccc
//! ```

hand: u64,
kind: ev.Variant.Kind,

const Cards = @This();

pub fn init(kind: ev.Variant.Kind, cards: u64) Cards {
    return .{ .hand = cards, .kind = kind };
}

/// ids are assumed packed [0,52).
pub fn fromIds(kind: ev.Variant.Kind, ids: []const u8) Cards {
    return init(kind, fromPackedMask(kind.nRanks(), fromIdsAny(kind, ids).hand));
}

/// ids may be packed from [0,52) or padded from [0,64) with suits starting at
/// multiples of 16.
pub fn fromIdsAny(kind: ev.Variant.Kind, ids: []const u8) Cards {
    var cards: u64 = 0;
    for (ids) |id| {
        cards |= @as(u64, 1) << @intCast(id);
    }
    return init(kind, cards);
}

/// packed_cards are not padded to 16 bits.
pub fn toIds(packed_cards: u64, ids: []u8) !void {
    const bits = std.bit_set.Integer(64){ .mask = packed_cards };
    var iter = bits.iterator(.{});
    for (ids) |*id|
        id.* = @intCast(iter.next() orelse return error.OutOfMemory);
}

/// convert a packed mask to a 16 bit aligned mask
pub fn fromPackedMask(nranks: u8, packed_mask: u64) u64 {
    switch (nranks) {
        13 => {
            const packed_maskv: ev.u13x4 = @bitCast(@as(u52, @intCast(packed_mask)));
            return @bitCast(@as(ev.u16x4, packed_maskv));
        },
        9 => {
            const u9x4 = @Vector(4, u9);
            const packed_maskv: u9x4 = @bitCast(@as(u36, @intCast(packed_mask)));
            return @bitCast(@as(ev.u16x4, packed_maskv));
        },
        else => unreachable,
    }
}

/// 67 - large enough for any char from '2'...'t'. includes upper case chars
/// intentionally for simpler codegen.
const TBL_LEN = 't' - '2' + 1;
/// ranks range from 0 to 13 and suits start from 16.
const ranks_suits_tbl: [TBL_LEN]u8 = table: {
    var table: [TBL_LEN]u8 = @splat(255);
    for (rank_names_high[0], 0..) |c, i|
        table[c - '2'] = i;
    for (rank_names_high[1], 0..) |c, i|
        table[c - '2'] = i;
    for (suit_names[0], 1..) |c, i|
        table[c - '2'] = i * 16;
    for (suit_names[1], 1..) |c, i|
        table[c - '2'] = i * 16;
    break :table table;
};
const ranks_suits_tbl_short: [TBL_LEN]u8 = table: {
    var table: [TBL_LEN]u8 = @splat(255);
    for (rank_names_short[0], 0..) |c, i|
        table[c - '2'] = i;
    for (rank_names_short[1], 0..) |c, i|
        table[c - '2'] = i;
    for (suit_names[0], 1..) |c, i|
        table[c - '2'] = i * 16;
    for (suit_names[1], 1..) |c, i|
        table[c - '2'] = i * 16;
    break :table table;
};
const ranks_suits_tbl_low: [TBL_LEN]u8 = table: {
    var table: [TBL_LEN]u8 = @splat(255);
    for (rank_names_low[0], 0..) |c, i|
        table[c - '2'] = i;
    for (rank_names_low[1], 0..) |c, i|
        table[c - '2'] = i;
    for (suit_names[0], 1..) |c, i|
        table[c - '2'] = i * 16;
    for (suit_names[1], 1..) |c, i|
        table[c - '2'] = i * 16;
    break :table table;
};

/// Convert text such as 'AcAs...' to a 64 bit mask which may be passed to
/// evaluateCards.
///
/// Invalid names are skipped. Valid names must start at even byte offsets.
pub fn parse(kind: ev.Variant.Kind, text: []const u8) Cards {
    var mask: u64 = 0;
    const tbl = ([_]*const [TBL_LEN]u8{
        &ranks_suits_tbl,
        &ranks_suits_tbl_short,
        &ranks_suits_tbl_low,
    })[@backingInt(kind.rankKind())];
    const nranks = kind.nRanks();
    for (std.mem.bytesAsSlice([2]u8, text)) |pair| {
        const rcsc = @as(@Vector(2, u8), pair) -% @as(@Vector(2, u8), @splat('2'));
        const rc, const sc = rcsc;
        const rank = tbl[rc % TBL_LEN];
        const suit = tbl[sc % TBL_LEN] -% 16; // suits start at 16
        const ok = @max(rc, sc) < TBL_LEN and rank < nranks and suit < 49;
        mask |= @as(u64, @intFromBool(ok)) << @truncate(rank +% suit);
        // std.debug.print("'{s}', rc,sc {},{} rank,suit {},{} ok {} mask {b}\n", .{ pair, rc, sc, rank, suit, ok, mask });
    }
    return .init(kind, mask);
}

test parse {
    try testing.expectEqual(0b110000000, parse(.high, "9cTc????????????").hand);
    try testing.expectEqual(8, @popCount(parse(.high, "2c3h9sTcJhQsKdAs").hand));
    try testing.expectEqual(8, @popCount(parse(.high, "2C3H4STCJHQSKDAS").hand));
    try testing.expectEqual(8, @popCount(parse(.high, "2C3H4Stcjhqskdas").hand));
    try testing.expectEqual(2, @popCount(parse(.high, "2c3h????????????").hand));
    try testing.expectEqual(0, parse(.high, "ZcXhcc22c2??????").hand);
    try testing.expectEqual(0b0000000000000011_0000000000000011_0000000000000011_0000000000000011, parse(.high, "2c2s2d2h3c3s3d3h").hand);
    try testing.expectEqual(0b0001100000000000_0001100000000000_0001100000000000_0001100000000000, parse(.high, "AcAsAdAhKcKsKdKh").hand);
    try testing.expectEqual(0b0000000000000000000000000000000000000000000011111111, parse(.high, "2c3c4c5c6c7c8c9c").hand);
    try testing.expectEqual(0, parse(.high, &[_]u8{ '2' + 128, 'c' + 128 } ++ "??????????????").hand);
    try testing.expectEqual(0b11111, parse(.short, "6c7c8c9cTc????????????").hand);
    try testing.expectEqual(0b100001111, parse(.short, "Ac6c7c8c9c????????????").hand);
    try testing.expectEqual(0b111110000, parse(.short, "AcKcQcJcTc????????????").hand);
    try testing.expectEqual(0, parse(.high, " c??????????????").hand);
    try testing.expectEqual(0, parse(.high, "\rc??????????????").hand);
    try testing.expectEqual(0, parse(.high, "0c??????????????").hand);
    try testing.expectEqual(0, parse(.high, "\x00\x00??????????????").hand);
}

/// Convert text such as 'AcAs...' to ids. Caller must ensure ids have enough
/// room for text.  Returns the number of valid ids parsed.
///
/// Invalid names are skipped. Valid names must start at even byte offsets.
pub fn parseIds(kind: ev.Variant.Kind, text: []const u8, ids: []u8) usize {
    const tbl = ([_]*const [TBL_LEN]u8{
        &ranks_suits_tbl,
        &ranks_suits_tbl_short,
        &ranks_suits_tbl_low,
    })[@backingInt(kind)];
    const nranks = kind.nRanks();
    const pairs = std.mem.bytesAsSlice([2]u8, text);
    var id = ids[0..pairs.len];
    for (pairs) |pair| {
        const rcsc = @as(@Vector(2, u8), pair) -% @as(@Vector(2, u8), @splat('2'));
        const rc, const sc = rcsc;
        const rank = tbl[rc % TBL_LEN];
        const suit = tbl[sc % TBL_LEN] -% 16; // suits start at 16
        const ok = @max(rc, sc) < TBL_LEN and rank < nranks and suit < 49;
        id[0] = rank +% suit; // always write, only advance when ok
        id = id[@intFromBool(ok)..];
        // std.debug.print("'{s}', rc,sc {},{} rank,suit {},{} ok {}\n", .{ pair, rc, sc, rank, suit, ok });
    }
    return ids.len - id.len;
}

pub fn format(cs: Cards, w: *Io.Writer) !void {
    try (Fmt{ .cards = cs, .flags = .{ .color = false } }).format(w);
}

test format {
    {
        const hand = "2c3h9sTcJhQsKdAs";
        try testing.expectFmt(hand, "{f}", .{parse(.high, hand)});
    }
    {
        const hand = "TcJhQsKdAs??????";
        try testing.expectFmt(hand[0..10], "{f}", .{parse(.high, hand)});
    }
    {
        const hand = "Ac2c3c9cJc";
        try testing.expectFmt(hand, "{f}", .{parse(.low, hand)});
    }
}

const Case = enum { upper, lower }; // zig fmt: off
pub const suit_names =          [2][]const u8{ "cdhs?", "CDHS?" };
pub const rank_names_high =     [2][]const u8{ "23456789tjqka?", "23456789TJQKA?" };
pub const rank_names_short =    [2][]const u8{ rank_names_high[0][4..], rank_names_high[1][4..] };
pub const rank_names_low =      [2][]const u8{ "a23456789tjqk?", "A23456789TJQK?" }; // zig fmt: on
pub const rank_names = [_][2][]const u8{
    rank_names_high,
    rank_names_short,
    rank_names_low,
};

pub fn suitName(suit: u2, case: Case) u8 {
    const names = suit_names[@intFromBool(case == .upper)];
    return names[@min(suit, names.len - 1)];
}

/// rank: [0,R) | R=kind.nRanks()
pub fn rankName(kind: ev.Variant.Kind, rank: u8, case: Case) u8 {
    const names = rank_names[@backingInt(kind.rankKind())][@intFromBool(case == .upper)];
    return names[@min(rank, names.len - 1)];
}

pub fn suitVtEscape(suit: u2) []const u8 {
    return ([4][]const u8{
        "\x1b[38;2;0;230;0m", //        c - green
        "\x1b[38;2;140;140;255m", //    d - blue
        "\x1b[31m", //                  h - red
        "\x1b[38;2;120;120;120m", //    s - bright black
    })[suit];
}

const one_rank_mask: u64 = 0b0000000000000001000000000000000100000000000000010000000000000001;

const Fmt = struct {
    cards: Cards,
    flags: packed struct { color: bool },

    pub fn format(f: Fmt, w: *Io.Writer) !void {
        var mask = one_rank_mask;
        var rank: u8 = 0;

        while (rank < f.cards.kind.nRanks()) : (rank += 1) {
            defer mask <<= 1;
            const bits = std.bit_set.Integer(64){ .mask = @truncate(f.cards.hand & mask) };
            var iter = bits.iterator(.{});
            while (iter.next()) |id| {
                const suit: u2 = @truncate(id / 16);
                const reset = "\x1b[0m";
                const r = rank;
                if (f.flags.color)
                    try w.print("{s}{c}{s}", .{
                        suitVtEscape(suit),
                        rankName(f.cards.kind, r, .upper),
                        reset,
                    })
                else
                    try w.print("{c}{c}", .{
                        rankName(f.cards.kind, r, .upper),
                        suitName(suit, .lower),
                    });
            }
        }
    }
};

pub fn fmtColor(cs: Cards) Fmt {
    return .{ .cards = cs, .flags = .{ .color = true } };
}

const std = @import("std");
const testing = std.testing;
const ev = @import("evaluator.zig");
const Io = std.Io;
const assert = std.debug.assert;
