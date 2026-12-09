// pub fn comb5(lo: u8, hi: u8, ch: *std.event.Channel(?[5]u8)) void {
//     var a: u8 = lo;
//     while (a < hi - 4) : (a += 1) {
//         var b: u8 = a + 1;
//         while (b < hi - 3) : (b += 1) {
//             var c: u8 = b + 1;
//             while (c < hi - 2) : (c += 1) {
//                 var d: u8 = c + 1;
//                 while (d < hi - 1) : (d += 1) {
//                     var e: u8 = d + 1;
//                     while (e < hi) : (e += 1) {
//                         ch.put([5]u8{ a, b, c, d, e });
//                     }
//                 }
//             }
//         }
//     }
//     ch.put(null);
// }

// pub fn comb7(lo: u8, hi: u8, ch: *std.event.Channel(?[7]u8)) void {
//     var y: u8 = lo;
//     while (y < hi - 6) : (y += 1) {
//         var z: u8 = y + 1;
//         while (z < hi - 5) : (z += 1) {
//             var a: u8 = z + 1;
//             while (a < hi - 4) : (a += 1) {
//                 var b: u8 = a + 1;
//                 while (b < hi - 3) : (b += 1) {
//                     var c: u8 = b + 1;
//                     while (c < hi - 2) : (c += 1) {
//                         var d: u8 = c + 1;
//                         while (d < hi - 1) : (d += 1) {
//                             var e: u8 = d + 1;
//                             while (e < hi) : (e += 1) {
//                                 ch.put([7]u8{ y, z, a, b, c, d, e });
//                             }
//                         }
//                     }
//                 }
//             }
//         }
//     }
//     ch.put(null);
// }

// test "sanity" {
//     var ch: std.event.Channel(?[5]u8) = undefined;
//     ch.init(&[_]?[5]u8{});
//     _ = async comb5(0, 36, &ch);
//     var i: u32 = 0;
//     var combs_set = std.AutoHashMap([5]u8, void).init(std.heap.page_allocator);
//     while (ch.get()) |comb| : (i += 1) {
//         const dupe = try std.heap.page_allocator.create([5]u8);
//         for (comb) |e, j| dupe[j] = e;
//         _ = try combs_set.put(dupe.*, {});
//     }
//     std.testing.expectEqual(i, 376992);
//     std.testing.expectEqual(combs_set.count(), 376992);

//     const combs75 = [_][5]u8{
//         .{ 0, 1, 2, 3, 4 },
//         .{ 0, 1, 2, 3, 5 },
//         .{ 0, 1, 2, 3, 6 },
//         .{ 0, 1, 2, 4, 5 },
//         .{ 0, 1, 2, 4, 6 },
//         .{ 0, 1, 2, 5, 6 },
//         .{ 0, 1, 3, 4, 5 },
//         .{ 0, 1, 3, 4, 6 },
//         .{ 0, 1, 3, 5, 6 },
//         .{ 0, 1, 4, 5, 6 },
//         .{ 0, 2, 3, 4, 5 },
//         .{ 0, 2, 3, 4, 6 },
//         .{ 0, 2, 3, 5, 6 },
//         .{ 0, 2, 4, 5, 6 },
//         .{ 0, 3, 4, 5, 6 },
//         .{ 1, 2, 3, 4, 5 },
//         .{ 1, 2, 3, 4, 6 },
//         .{ 1, 2, 3, 5, 6 },
//         .{ 1, 2, 4, 5, 6 },
//         .{ 1, 3, 4, 5, 6 },
//         .{ 2, 3, 4, 5, 6 },
//     };

//     ch.init(&[_]?[5]u8{});
//     _ = async comb5(0, 7, &ch);
//     i = 0;
//     while (ch.get()) |comb| : (i += 1) {
//         std.testing.expectEqualSlices(u8, &comb, &combs75[i]);
//     }
//     std.testing.expectEqual(i, combs75.len);
// }

// cb return true to continue, false to halt
pub fn comb5Cb(lo: u8, hi: u8, comptime cb: anytype, ctx: anytype) !void {
    var a: u8 = lo;
    while (a < hi - 4) : (a += 1) {
        var b: u8 = a + 1;
        while (b < hi - 3) : (b += 1) {
            var c: u8 = b + 1;
            while (c < hi - 2) : (c += 1) {
                var d: u8 = c + 1;
                while (d < hi - 1) : (d += 1) {
                    var e: u8 = d + 1;
                    while (e < hi) : (e += 1) {
                        if (!try cb([5]u8{ a, b, c, d, e }, ctx)) return;
                    }
                }
            }
        }
    }
}

pub fn comb7Cb(lo: u8, hi: u8, comptime cb: anytype, ctx: anytype) !void {
    var y: u8 = lo;
    while (y < hi - 6) : (y += 1) {
        var z: u8 = y + 1;
        while (z < hi - 5) : (z += 1) {
            var a: u8 = z + 1;
            while (a < hi - 4) : (a += 1) {
                var b: u8 = a + 1;
                while (b < hi - 3) : (b += 1) {
                    var c: u8 = b + 1;
                    while (c < hi - 2) : (c += 1) {
                        var d: u8 = c + 1;
                        while (d < hi - 1) : (d += 1) {
                            var e: u8 = d + 1;
                            while (e < hi) : (e += 1) {
                                if (!try cb([7]u8{ y, z, a, b, c, d, e }, ctx)) return;
                            }
                        }
                    }
                }
            }
        }
    }
}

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

const std = @import("std");
