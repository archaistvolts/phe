pub fn trace(src: std.builtin.SourceLocation, comptime fmt: []const u8, args: anytype) void {
    _ = src;
    if (!@inComptime()) {
        if (@import("build-options").trace) {
            var buffer: [64]u8 = undefined;
            const stderr = std.debug.lockStderr(&buffer);
            defer std.debug.unlockStderr();
            var term = stderr.terminal();
            term.mode = .escape_codes;
            // term.writer.print("src/{s}:{}:{}: ", .{ src.file, src.line, src.column }) catch {};
            // term.setColor(.yellow) catch {};
            // term.writer.print("{s}", .{src.fn_name}) catch {};
            // term.setColor(.white) catch {};
            // term.writer.print(" : ", .{}) catch {};
            term.writer.print(fmt, args) catch {};
            // term.writer.print("\n", .{}) catch {};
        }
    }
}

/// fast. prefer over other variants below.
pub fn dropLowest(source: anytype, count: comptime_int) @TypeOf(source) {
    var ret = source;
    inline for (0..count) |_|
        ret &= ret - 1;
    return ret;
}

pub fn dropLowest2(source: anytype, count: u8) @TypeOf(source) {
    var ret = source;
    for (0..count) |_|
        ret &= ret - 1;
    return ret;
}

pub fn dropHighest(source: anytype, count: u2) @TypeOf(source) {
    return switch (count) {
        0 => source,
        1 => source ^ keepHighest(source, 1),
        2 => source ^ keepHighest(source, 2),
        3 => source ^ keepHighest(source, 3),
    };
}

pub fn keepLowest(source: anytype, count: comptime_int) @TypeOf(source) {
    return source ^ dropLowest(source, count);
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
pub fn keepHighest(mask: u13, count: comptime_int) u13 {
    var rem = mask;
    inline for (0..count) |_| {
        rem &= keep_highest_masks[@clz(rem)];
    }
    return mask ^ rem;
}

pub fn keepHighest5(ranks: u13) u13 {
    return switch (@popCount(ranks) - 5) {
        0 => ranks,
        1 => dropLowest(ranks, 1),
        2 => dropLowest(ranks, 2),
        else => unreachable,
    };
}

pub fn lastTrue(vec: anytype) ?u8 {
    const len = @typeInfo(@TypeOf(vec)).vector.len;
    const i: @Int(.unsigned, len) = @bitCast(vec);
    if (i == 0)
        return null;

    const all_zeroes: @Vector(len, u8) = @splat(0);
    const indices = @select(u8, vec, simd.iota(u8, len), all_zeroes);
    return @reduce(.Max, indices);
}

const hs_masks13: [10]u16 = .{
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

const hs_masks9: [6]u16 = .{
    0b100001111,
    0b11111,
    0b111110,
    0b1111100,
    0b11111000,
    0b111110000,
};

pub fn highestStraight(nranks: comptime_int, ranks_mask: u16) ?u8 {
    const u16x10 = @Vector(10, u16);
    const u16x6 = @Vector(6, u16);
    return switch (nranks) {
        13 => lastTrue((hs_masks13 & @as(u16x10, @splat(ranks_mask))) == hs_masks13),
        9 => lastTrue((hs_masks9 & @as(u16x6, @splat(ranks_mask))) == hs_masks9),
        else => unreachable,
    };
}

const std = @import("std");
const simd = std.simd;
