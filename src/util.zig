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

/// clear the lowest count set bits from mask
pub fn dropLowest(mask: u13, count: u2) u13 {
    var ret = mask;
    for (0..count) |_|
        ret &= ret -% 1;
    return ret;
}

/// keep the lowest count set bits from mask
pub fn keepLowest(mask: u13, count: u2) u13 {
    return mask ^ dropLowest(mask, count);
}

const drop_highest_masks = [_]u13{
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

/// clear the highest count set bits from mask
pub fn dropHighest(mask: u13, count: u2) u13 {
    var rem = mask;
    for (0..count) |_| {
        rem &= drop_highest_masks[@clz(rem)];
    }
    return rem;
}

/// keep the highest count set bits from mask
pub fn keepHighest(mask: u13, count: u2) u13 {
    return mask ^ dropHighest(mask, count);
}

/// keep the highest 5 set bits from mask
pub fn keepHighest5(ranks: u13, ranks_popcount: u4) u13 {
    return dropLowest(ranks, @intCast(ranks_popcount - 5));
}

pub const straight_masks13: [10]u16 = .{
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

pub const straight_masks9: [6]u16 = .{
    0b100001111,
    0b11111,
    0b111110,
    0b1111100,
    0b11111000,
    0b111110000,
};

const u16x10 = @Vector(10, u16);
const u16x6 = @Vector(6, u16);

pub fn highestStraight(nranks: comptime_int, ranks_mask: u16) if (nranks == 13) ?u4 else ?u3 {
    return switch (nranks) {
        13 => simd.lastTrue((straight_masks13 & @as(u16x10, @splat(ranks_mask))) == straight_masks13),
        9 => simd.lastTrue((straight_masks9 & @as(u16x6, @splat(ranks_mask))) == straight_masks9),
        else => unreachable,
    };
}

const std = @import("std");
const simd = std.simd;
