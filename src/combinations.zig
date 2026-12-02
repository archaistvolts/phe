/// choose K items from N with K <= N.
pub fn CombinationIterator(N: comptime_int, K: comptime_int) type {
    return struct {
        current: I,

        const I = @Int(.unsigned, N);
        const start = (1 << K) - 1; //   7c5: 0b0011111
        const limit: I = start << (N - K); // 0b1111100
        const sentinel = std.math.maxInt(I);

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

            if (false) {
                // randomize order to prevent order-dependent bugs.
                var i: u8 = K;
                while (i > 1) {
                    i -= 1;
                    const j = (switch (@TypeOf(smith)) {
                        *testing.Smith => testing.Smith.valueRangeLessThan,
                        std.Random => std.Random.intRangeLessThan,
                        else => unreachable,
                    })(smith, u8, 0, i + 1);
                    const tmp = ids[i];
                    ids[i] = ids[j];
                    ids[j] = tmp;
                }
            }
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

const std = @import("std");
const assert = std.debug.assert;
const testing = std.testing;
