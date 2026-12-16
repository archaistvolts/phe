fn factorial(n: usize) usize {
    var ret = n;
    var m = n;
    while (m > 1) : (m -= 1) {
        const next = m - 1;
        ret *= next;
    }
    return ret;
}

test factorial {
    try testing.expectEqual(24, factorial(4));
    try testing.expectEqual(120, factorial(5));
}

/// N choose K where K <= N.
pub fn Iterator(N: comptime_int, K: comptime_int) type {
    return struct {
        current: I,

        const I = @Int(.unsigned, N);
        const start = (1 << K) - 1; //   7c5: 0b0011111
        const limit: I = start << (N - K); // 0b1111100
        const sentinel = std.math.maxInt(I);

        /// the total number of combos.  next() will return null after calling it
        /// this many times.
        pub const n_combos = @divExact(factorial(N), factorial(K) * factorial(N - K));

        pub const init: @This() = .{ .current = start };

        pub fn next(self: *@This()) ?I {
            comptime assert(sentinel > limit);
            if (self.current == sentinel)
                return null;

            const res = self.current;

            if (res == limit) {
                self.current = sentinel;
                return res;
            }

            // Gosper's Hack
            const c = res & -%res;
            const r = res +% c;
            self.current = (((r ^ res) >> 2) / c) | r;

            return res;
        }

        // smith must be a `*std.testing.Smith` or `std.Random`
        pub fn randomIds(smith: anytype, ids: *[K]u8) void {
            const bits = std.bit_set.Integer(64){ .mask = randomHandMask(smith) };
            var iter = bits.iterator(.{});
            for (ids) |*c|
                c.* = @intCast(iter.next().?);
        }

        // smith must be a `*std.testing.Smith` or `std.Random`
        pub fn randomNames(smith: anytype, names: *[K * 2]u8, ranks: []const u8, suits: []const u8) void {
            const bits = std.bit_set.Integer(64){ .mask = randomHandMask(smith) };
            var iter = bits.iterator(.{});
            const pairs = std.mem.bytesAsSlice([2]u8, names);
            for (pairs) |*pair| {
                const id: u8 = @intCast(iter.next().?);
                // std.debug.print("id {} id/R {} id&0b11 {}\n", .{ id, id / R, id & 0b11 });
                pair.* = .{ ranks[id % @divExact(N, 4)], suits[id & 0b11] };
            }
            // std.debug.print("mask={b} names={s}\n", .{ bits.mask, names });
        }

        pub fn randomHandMask(smith: anytype) u64 {
            return randomHandMaskInner(smith, 0);
        }

        /// usedbits are excluded
        pub fn randomHandMaskInner(
            smith: anytype,
            usedbits: u64,
        ) u64 {
            var ret = usedbits;
            // floyd's algorithm: sample K unique ids from [0,N).
            for (N - K..N) |j| {
                const t = (switch (@TypeOf(smith)) {
                    *testing.Smith => testing.Smith.valueRangeLessThan,
                    std.Random => std.Random.intRangeLessThan,
                    else => unreachable, // expected *testing.Smith or std.Random
                })(smith, u8, 0, @intCast(j + 1));

                const bit = @as(u64, 1) << @intCast(t);
                const chosen: u6 = @intCast(if (ret & bit == 0)
                    t // use t when not already used
                else
                    j); // else use j

                ret |= @as(u64, 1) << chosen;
            }
            return ret & ~usedbits;
        }
    };
}

test Iterator {
    try testing.expectEqual(6, Iterator(4, 2).n_combos);
    try testing.expectEqual(10, Iterator(5, 3).n_combos);
}

const std = @import("std");
const assert = std.debug.assert;
const testing = std.testing;
