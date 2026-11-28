id: u8,

const Case = enum { upper, lower };

pub fn suitName(c: u8, case: Case) u8 {
    return ([_][]const u8{ "cdhs", "CDHS" })[@intFromBool(case == .upper)][c & 0b11];
}

pub const rank_names = [_][]const u8{ "23456789tjqka", "23456789TJQKA" };
pub const rank_names_short = [_][]const u8{ rank_names[0][4..], rank_names[1][4..] };

/// rank: [0,R)
pub fn rankNameRaw(nranks: u8, rank: u8, case: Case) u8 {
    assert(rank < nranks);
    return (switch (nranks) {
        13 => rank_names[@intFromBool(case == .upper)][rank],
        9 => rank_names_short[@intFromBool(case == .upper)][rank],
        else => unreachable,
    });
}

pub fn rankName(R: u8, c: u8, case: Case) u8 {
    return rankNameRaw(R, c >> 2, case);
}

pub const Fmt = struct {
    c: Card,

    pub fn format(f: Fmt, w: *Io.Writer) !void {
        try w.print("{c}{c}", .{ rankName(13, f.c.id, .upper), suitName(f.c.id, .lower) });
    }
};

pub const FmtShort = struct {
    c: Card,

    pub fn format(f: Fmt, w: *Io.Writer) !void {
        try w.print("{c}{c}", .{ rankName(9, f.c.id, .upper), suitName(f.c.id, .lower) });
    }
};

pub fn suitVtEscape(c: u8) []const u8 {
    return ([4][]const u8{
        "\x1b[38;2;0;230;0m", //        c - green
        "\x1b[38;2;120;120;255m", //    d - blue
        "\x1b[31m", //                  h - red
        "\x1b[38;2;120;120;120m", //    s - bright black
    })[@as(u2, @truncate(c))];
}

/// ranks only colored with VT escapes
pub const FmtColor = struct {
    c: Card,
    R: u8,

    pub fn format(x: FmtColor, w: *Io.Writer) !void {
        const reset = "\x1b[0m";
        try w.print("{s}{c}{s}", .{
            suitVtEscape(x.c.id),
            switch (x.R) {
                13 => rankName(13, x.c.id, .upper),
                9 => rankName(9, x.c.id, .upper),
                else => unreachable,
            },
            reset,
        });
    }
};

const Card = @This();
const std = @import("std");
const Io = std.Io;
const assert = std.debug.assert;
