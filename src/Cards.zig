ids: []const u8,
V: ev.Variant,

pub fn fromIds(comptime V: ev.Variant, ids: []const u8) Cards {
    if (@import("builtin").is_test) {
        var i: usize = 1;
        while (i < ids.len) : (i += 1)
            assert(ids[i] >> 2 < comptime V.nRanks());
    }
    return .{ .ids = ids, .V = V };
}

pub fn idsFromNames(comptime V: ev.Variant, hand: []const u8, ids: *[V.nCards()]u8) void {
    const N = @divExact(hand.len, 2);
    assert(hand.len == N * 2);
    const names: []const [2]u8 = @ptrCast(hand);
    for (ids, names) |*card, *name| {
        card.* = Card.fromName(V.nRanks(), name);
    }
}

fn sort(cards: []u8, V: ev.Variant) void {
    std.mem.sortUnstable(u8, cards, V, (struct {
        fn lessThanFn(variant: ev.Variant, a: u8, b: u8) bool {
            if (variant.isKind(.low)) {
                const arot = ((a >> 2) + 1) % variant.nRanks();
                const brot = ((b >> 2) + 1) % variant.nRanks();
                return (arot << 2 | (a & 0b11)) < (brot << 2 | (b & 0b11));
            }
            return a < b;
        }
    }).lessThanFn);
}

/// ordered iterator up to 13 ids
pub const Iterator = struct {
    order: Order,
    ids: [13:255]u8,
    index: u8 = 0,

    const Order = enum { sorted, unsorted };

    pub fn init(ids: []const u8, order: Order, variant: ev.Variant) Iterator {
        var iter: Iterator = .{ .ids = undefined, .order = order };
        @memcpy(iter.ids[0..ids.len], ids);
        iter.ids[ids.len] = 255;
        if (order == .sorted)
            sort(iter.ids[0..ids.len], variant);
        return iter;
    }

    pub fn next(i: *Iterator) ?u8 {
        if (i.ids[i.index] == 255)
            return null;
        defer i.index += 1;
        return i.ids[i.index];
    }
};

pub fn format(cs: Cards, w: *Io.Writer) !void {
    var iter: Iterator = .init(cs.ids, .sorted, cs.V);
    switch (cs.V) {
        .high5, .high6, .high7, .high8, .low5, .low6, .low7, .low8 => while (iter.next()) |id| {
            try Card.Fmt.format(.{ .c = .{ .id = id } }, w);
        },

        .short5, .short6, .short7, .short8 => while (iter.next()) |id| {
            try Card.FmtShort.format(.{ .c = .{ .id = id } }, w);
        },
    }
}

const FmtColor = struct {
    cards: Cards,
    pub fn format(f: Cards.FmtColor, w: *Io.Writer) !void {
        var iter = Iterator.init(f.cards.ids, .sorted, f.cards.V);
        while (iter.next()) |id| {
            try Card.FmtColor.format(.{ .R = f.cards.V.nRanks(), .c = .{ .id = id } }, w);
        }
    }
};

pub fn fmtColor(cs: Cards) Cards.FmtColor {
    return .{ .cards = cs };
}

const Cards = @This();
const std = @import("std");
const Io = std.Io;
const Card = @import("Card.zig");
const ev = @import("evaluator.zig");
const assert = std.debug.assert;
