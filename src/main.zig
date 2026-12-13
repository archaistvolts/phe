fn bail(comptime fmt: []const u8, args: anytype) noreturn {
    std.debug.print(fmt, args);
    std.process.exit(1);
}

pub fn main(init: std.process.Init) !void {
    var args = try init.minimal.args.iterateAllocator(init.gpa);
    _ = args.next();
    const Cmd = enum { order, order_invert, display };
    const command = args.next() orelse bail("missing command. expected one of {any}\n", .{std.meta.tags(Cmd)});
    const variant = args.next() orelse bail("missing variant kind.  expected one of {any}\n", .{std.meta.tags(ev.Variant.Kind)});
    const hand1 = args.next() orelse bail("missing hand1\n", .{});
    const hand2 = args.next() orelse "";
    const kind = std.meta.stringToEnum(ev.Variant.Kind, variant) orelse bail("variant '{s}' not supported.  expected one of {any}\n", .{ variant, std.meta.tags(ev.Variant.Kind) });
    const cmd = std.meta.stringToEnum(Cmd, command) orelse bail("command '{s}' not supported.  expected one of {any}\n", .{ variant, std.meta.tags(Cmd) });
    const r1 = ev.evaluateHand(kind, hand1);
    const r2 = ev.evaluateHand(kind, hand2);
    std.debug.print("{f}\n{f}\n", .{ r1, r2 });
    var stdoutw = std.Io.File.stdout().writer(init.io, &.{});
    switch (cmd) {
        .order => try stdoutw.interface.print("{}\n", .{r1.orderInt(r2)}),
        .order_invert => try stdoutw.interface.print("{}\n", .{r2.orderInt(r1)}),
        .display => {
            const cards1 = ev.Cards.parse(kind, hand1);
            const cards2 = ev.Cards.parse(kind, hand2);
            try stdoutw.interface.print("{f} {f}\n{f} {f}\n{f}\n", .{ r1, cards1.fmtColor(), r2, cards2.fmtColor(), r1.compare(r2) });
        },
    }
}

const std = @import("std");
const ev = @import("poker_eval");
