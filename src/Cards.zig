/// suit major, rank minor
hand: u64,
kind: ev.Variant.Kind,

const Cards = @This();

pub fn init(kind: ev.Variant.Kind, hand: u64) Cards {
    return .{ .hand = hand, .kind = kind };
}

pub fn fromIds(kind: ev.Variant.Kind, ids: []const u8) Cards {
    var hand: u64 = 0;
    for (ids) |id| {
        std.debug.assert(id < kind.nRanks() * 4);
        hand |= @as(u64, 1) << @intCast(id);
    }
    return .{ .kind = kind, .hand = convertPackedMask(kind.nRanks(), hand) };
}

/// hand is assumed packed
pub fn toIds(hand: u64, ids: []u8) !void {
    const bits = std.bit_set.Integer(64){ .mask = hand };
    var iter = bits.iterator(.{});
    for (ids) |*id|
        id.* = @intCast(iter.next() orelse return error.BufferSize);
}

/// convert a packed mask to a 16 bit aligned mask
pub fn convertPackedMask(nranks: u8, packed_mask: u64) u64 {
    switch (nranks) {
        inline 13, 9 => |R| {
            const uR = @Int(.unsigned, R);
            const S = packed struct(@Int(.unsigned, R * 4)) { a: uR, b: uR, c: uR, d: uR };
            const s: S = @fromBackingInt(@intCast(packed_mask));
            return @bitCast([4]u16{ s.a, s.b, s.c, s.d });
        },
        else => unreachable,
    }
}

/// Convert text such as 'AcAs...' to a 64 bit mask which may be passed to
/// evaluateCards.
///
/// Invalid names are omitted and skipped. Valid names must start at even byte
/// offsets.
pub fn parse(kind: ev.Variant.Kind, text: []const u8) Cards {
    const ranks_suits_lut: [128]u8 = comptime blk: {
        var table: [128]u8 = @splat(255);
        for (ev.Card.rank_names[0], 0..) |c, i|
            table[c] = i;
        for (ev.Card.rank_names[1], 0..) |c, i|
            table[c] = i;
        // suits start at 16
        for ("cdhs", 1..) |c, i|
            table[c] = i * 16;
        for ("CDHS", 1..) |c, i|
            table[c] = i * 16;
        break :blk table;
    };
    const ranks_suits_lut_short: [128]u8 = comptime blk: {
        var table: [128]u8 = @splat(255);
        for (ev.Card.rank_names_short[0], 0..) |c, i|
            table[c] = i;
        for (ev.Card.rank_names_short[1], 0..) |c, i|
            table[c] = i;
        // suits start at 16
        for ("cdhs", 1..) |c, i|
            table[c] = i * 16;
        for ("CDHS", 1..) |c, i|
            table[c] = i * 16;
        break :blk table;
    };

    var mask: u64 = 0;
    const lut = if (kind == .short) ranks_suits_lut_short else ranks_suits_lut;
    const nranks = kind.nRanks();
    for (std.mem.bytesAsSlice([2]u8, text)) |pair| {
        const rc: u7 = @truncate(pair[0]);
        const sc: u7 = @truncate(pair[1]);
        const rank = lut[rc];
        const suit = lut[sc] -% 16; // suits start at 16
        const ok = (pair[0] | pair[1]) < 128 and rank < nranks and suit < 49;
        mask |= @as(u64, @intFromBool(ok)) << @truncate(rank +% suit);
    }
    return .{ .hand = mask, .kind = kind };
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
}

const one_rank_mask: u64 = 0b0000000000000001000000000000000100000000000000010000000000000001;

pub fn format(cs: Cards, w: *Io.Writer) !void {
    var mask = one_rank_mask;
    var rank: u8 = 0;
    while (rank < cs.kind.nRanks()) : (rank += 1) {
        defer mask <<= 1;
        const bits = std.bit_set.Integer(64){ .mask = cs.hand & mask };
        var iter = bits.iterator(.{});
        while (iter.next()) |id| {
            const suit: u8 = @truncate(id / 16);
            try w.print("{c}{c}", .{
                ev.Card.rankNameRaw(cs.kind.nRanks(), rank, .upper),
                ev.Card.suitName(suit, .lower),
            });
        }
    }
}

test format {
    {
        const hand = "2c3h9sTcJhQsKdAs";
        try testing.expectFmt(hand, "{f}", .{Cards.init(.high, parse(.high, hand).hand)});
    }
    {
        const hand = "TcJhQsKdAs??????";
        try testing.expectFmt(hand[0..10], "{f}", .{Cards.init(.high, parse(.high, hand).hand)});
    }
}

const FmtColor = struct {
    cards: Cards,
    pub fn format(f: Cards.FmtColor, w: *Io.Writer) !void {
        var mask = one_rank_mask;
        var rank: u8 = 0;
        while (rank < 13) : (rank += 1) {
            defer mask <<= 1;
            const bits = std.bit_set.Integer(64){ .mask = @truncate(f.cards.hand & mask) };
            var iter = bits.iterator(.{});
            while (iter.next()) |id| {
                const suit: u8 = @truncate(id / 16);
                try ev.Card.FmtColor.format(.{ .R = f.cards.kind.nRanks(), .c = .{ .id = rank * 4 + suit } }, w);
            }
        }
    }
};

pub fn fmtColor(cs: Cards) Cards.FmtColor {
    return .{ .cards = cs };
}

const std = @import("std");
const testing = std.testing;
const ev = @import("evaluator.zig");
const Io = std.Io;
