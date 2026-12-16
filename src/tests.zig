test "high cases" {
    const hi_seven = "2h3s4c5c7d";
    const hi_ace = "AhJsQcKc9d";
    const pr = "2h2s4c5c7d";
    const pr2 = "2h2sAcKcQd";
    const pr3 = "3h3s4c5c6d";
    const pr4 = "4c6c6hJsKc";
    const pr5 = "3h4h7c7d8h";
    const pr6 = "KhKs4c5c7d";
    const pr7 = "AhAsKcQcJd";
    const two_pr1 = "2h2s3c3d4d";
    const two_pr2 = "2h2s4c4dAd";
    const two_pr3 = "AhAsQcQdKd";
    const three_kind1 = "2h2s2c4d5d";
    const three_kind2 = "ThTsTc4d7d";
    const three_kind3 = "AhAsAcKdQd";
    const straight_wheel = "2h3s5c4dAd";
    const straight = "2h3s6c5d4d";
    const straight_broadway = "KhQsTcJdAd";
    const flush0 = "2h4h5h9h7h";
    const flush_a_hi = "2h4h5h9hAh";
    const flush_k_hi = "2h4h5h9hKh";
    const full_house1 = "2h5d2d2c5s";
    const full_house2 = "8h7d8d8c7s";
    const four_kind1 = "2h2s2c2d3d";
    const four_kind2 = "9h9s9c9d7d";
    const four_kind3 = "9h9s9c9d8d";
    const strt_flush1 = "2h3h6h5h4h";
    const strt_flush_wheel = "2d3d4d5dAd";
    const strt_flush_royal = "TsAsQsKsJs";
    const ajq23_b = "AhJsQc2c3c";
    const hh1 = "KcTc";
    const hh2 = "AsQd";
    const hh3 = "AdJc";
    const hh4 = "AsTc";

    try checkRankOrder(.high5, hi_seven, hi_ace, "", .lt);
    try checkRankOrder(.high5, hi_ace, pr, "", .lt);
    try checkRankOrder(.high5, pr, pr2, "", .lt);
    try checkRankOrder(.high5, pr2, pr3, "", .lt);
    try checkRankOrder(.high5, pr3, pr4, "", .lt);
    try checkRankOrder(.high5, pr4, pr5, "", .lt);
    try checkRankOrder(.high5, pr5, pr6, "", .lt);
    try checkRankOrder(.high5, pr6, pr7, "", .lt);
    try checkRankOrder(.high5, pr6, two_pr1, "", .lt);
    try checkRankOrder(.high5, two_pr1, two_pr2, "", .lt);
    try checkRankOrder(.high5, two_pr2, two_pr3, "", .lt);
    try checkRankOrder(.high5, two_pr3, three_kind1, "", .lt);
    try checkRankOrder(.high5, three_kind1, three_kind2, "", .lt);
    try checkRankOrder(.high5, three_kind2, three_kind3, "", .lt);
    try checkRankOrder(.high5, three_kind3, straight_wheel, "", .lt);
    try checkRankOrder(.high5, straight_wheel, straight, "", .lt);
    try checkRankOrder(.high5, straight, straight_broadway, "", .lt);
    try checkRankOrder(.high5, straight_broadway, flush0, "", .lt);
    try checkRankOrder(.high5, flush0, flush_k_hi, "", .lt);
    try checkRankOrder(.high5, flush_k_hi, flush_a_hi, "", .lt);
    try checkRankOrder(.high5, flush_a_hi, full_house1, "", .lt);
    try checkRankOrder(.high5, full_house1, full_house2, "", .lt);
    try checkRankOrder(.high5, full_house2, four_kind1, "", .lt);
    try checkRankOrder(.high5, four_kind1, four_kind2, "", .lt);
    try checkRankOrder(.high5, four_kind2, four_kind3, "", .lt);
    try checkRankOrder(.high5, four_kind3, strt_flush_wheel, "", .lt);
    try checkRankOrder(.high5, strt_flush_wheel, strt_flush1, "", .lt);
    try checkRankOrder(.high5, strt_flush1, strt_flush_royal, "", .lt);

    try checkRankOrder(.high7, hh2, hh1, ajq23_b, .lt);
    try checkRankOrder(.high7, hh3, hh2, ajq23_b, .lt);
    try checkRankOrder(.high7, hh4, hh3, ajq23_b, .lt);

    // misc validation failures
    try checkRankOrder(.high5, "5c6c7c8d8s", "5c6c7c8d9c", "", .lt);
    try checkRankOrder(.high7, "2c2d3c4c5c6c8c", "2c2d3c4c5c6c7s", "", .eq);
    try checkRankOrder(.high7, "2c2d3d4d5d6d7c", "2c2d3d4d5d6d6s", "", .eq);
    try checkRankOrder(.high7, "2c2d3c4c5c6cAc", "2c2d3c4c5c6cKs", "", .eq);
    try checkRankOrder(.high7, "2c2d3c4c5d6dAc", "2c2d3c4c5d6dKs", "", .eq);
    try checkRankOrder(.high7, "2c3c4c5c6c7cAd", "2c3c4c5c6c7cAc", "", .eq);
    try checkRankOrder(.high7, "2c3c4c5c6c7d8c", "2c3c4c5c6c7d7s", "", .eq);
    try checkRankOrder(.high7, "2c9cTcJcQcKcKs", "2c9cTcJcQcKcAc", "", .lt);
    try checkRankOrder(.high7, "2c2s3s4s5s6dAs", "2c2s3s4s5s6h6s", "", .lt);
    try checkRankOrder(.high7, "Jd5sKd8dAcQs6c", "AhJcKcQh3d8c7h", "", .eq);
    try checkRankOrder(.high7, "Qh7cJsAd7sKc2d", "7dQd7hKhAhTd3c", "", .eq);
    try checkRankOrder(.high7, "2c2d2h2s3c3d3s", "2c2d2h2s3c3d4c", "", .lt);
    try checkRankOrder(.high7, "2c2d3c3d4c4d5s", "2c2d3c3d4c4d6c", "", .lt);
    try checkRankOrder(.high7, "QhQdKd5d7h5hKs", "6hKhQsJsKc2cQc", "", .lt);
    try checkRankOrder(.high7, "Js4s2s7s3s6hKs", "As4dKd7d3d7hJd", "", .eq);
    try checkRankOrder(.high5, "2c2d2h3c5d", "2c2d2h4c5c", "", .lt);
    try checkRankOrder(.high5, "2c2d2h3c5d", "2c2d2h4c5c", "", .lt);
    try checkRankOrder(.high7, "5dAcAd9dKd7d8d", "9sAsKs2s7s4s8s", "", .eq);
    try checkRankOrder(.high5, "Kd8d7d5d6d", "As8s7s4s5s", "", .lt);

    try checkRankOrder(.high5, straight, straight_broadway, "", .lt);
    try checkRankOrder(.high5, straight_wheel, straight, "", .lt);
    try checkRankOrder(.high5, "QhAd3cKh3hThQc5h", "Ts7c4s5sKs7sAsQd", "", .lt);
    try testing.expectFmt("Full House AAAKK", "{f}", .{ev.evaluateHand(.high, &makeNonFlush("AAAKKKQ"))});
    try checkRankOrder(.high8, "2h6d6hTh9c8h7d2s", "QdJdTs4c8cKdQcAd", "", .lt);
}

test "high 8 cases" {
    try testing.expectEqual(.full_house, ev.evaluateHand(.high, "8cQsAdAhQcQdAcKh").category);
    try testing.expectEqual(.straight_flush, ev.evaluateHand(.high, "5h6h7h8h9h9c9d9s").category); // 4 kind and straight flush
}

test "short cases" {
    try testing.expectEqual(.high_card_short, ev.evaluateHand(.short, &makeNonFlush("6789J")).category);
    try checkRankOrder(.short5, &makeNonFlush("66677"), &makeFlush("6789J"), "", .lt);
    try checkRankOrder(.short7, "Ks9hQdJd9sAc8c", "9cAd8h9d7d6hJc", "", .lt);
    try checkRankOrder(.short7, "Qs9hKdJd9sAc8c", "9cAd8h9d7d6hJc", "", .lt);
    try checkRankOrder(.short7, "Jd8d6dKsAd9dKd", "6s7s8sAsJs9s9c", "", .lt); // flush < sf
    try checkRankOrder(.short7, "6d8dQdKsAd9dKd", "6s7s8sAsJs9s9c", "", .lt);
    try checkRankOrder(.short7, "7s6s8sAsKs9s8c", "6dTdAdQd8d9d7d", "", .lt); // 9 hi sf < 10 hi sf
    try checkRankOrder(.short7, "6h7h8h9hTcJhAh", "6d6s7d8d9dQdAd", "", .eq);
    try checkRankOrder(.short8, "Js8cJd6d9s6s9h8h", "Qs7d7s8sJh9cAcQd", "", .lt);
    try checkRankOrder(.short8, "6d7hAs6sKcQdJdQh", "8dQs8cKdQc7d7sKs", "", .lt);
    try checkRankOrder(.short8, "AcAd6dJsQh", "AsKsQsJsTs", "", .lt);
    try checkRankOrder(.short8, "KdJd8dTd9h6d9dQs", "KcQh7cQc7dQd6c8c", "", .lt); // flush and full house
    try checkRankOrder(.short5, "Qh7cQc7dQd", "KdJd8dTd9d", "", .lt);
    try testing.expectEqual(.flush_short, ev.evaluateHand(.short, "KcQh7cQc7dQd6c8c").category);
}

test "low cases" {
    try checkRankOrder(.low7, &makeNonFlush("2455566"), &makeNonFlush("A223334"), "", .lt); // 55:246 < 22:A34
    try checkRankOrder(.low7, "4h5d6s5s2h5c6h", "3s3d4cAs2s3h2d", "", .lt); // 555:66 < 333:22
    try checkRankOrder(.low7, "7c8c9d6cTcTd5s", "4c8h7d2h3cJs5d", "", .lt);
    try checkRankOrder(.low7, &makeNonFlush("3344677"), &makeNonFlush("2233466"), "", .lt);
    try checkRankOrder(.low7, &makeNonFlush("56789TT"), &makeNonFlush("234578J"), "", .lt);
    try checkRankOrder(.low7, &makeNonFlush("27788TJ"), &makeNonFlush("234669T"), "", .lt);
    try checkRankOrder(.low5, &makeNonFlush("22457"), &makeNonFlush("22456"), "", .lt);
    try checkRankOrder(.low7, &makeNonFlush("2224445"), &makeNonFlush("35667TQ"), "", .lt);
    try checkRankOrder(.low5, "AcAdAs4s9h", "2d2s8dKdKh", "", .lt);
    try checkRankOrder(.low7, "3dTd8hJdTc4h4d", "TsQc4sJsAsAd7h", "", .lt);
    try checkRankOrder(.low6, "2d6hQh7d2c2s", "Jd3d3s5d4sKh", "", .lt);
    try testing.expectEqual(.two_pair_low, ev.evaluateHand(.low, "Kh4h4dKsTd4c").category);
    try checkRankOrder(.low6, "Kh4h4dKsTd4c", "8c9s2c9c9h2d", "", .lt);
    try testing.expectEqual(.three_kind_low, ev.evaluateHand(.low, "Qs6sAcAhAdAs").category);
    try checkRankOrder(.low6, "9s3h9d5s5h5c", "AhQcQdAc7c7d", "", .lt);
    try checkRankOrder(.low5, &makeNonFlush("98765"), &makeNonFlush("A3456"), "", .lt);
    try checkRankOrder(.low5, "Jc3d5h8hAdTdJh8d", "4c7c5cAh8s6sJs9d", "", .lt);
}

test "low validate" {
    const sorted_hands = [_][]const u8{
        "5432a", "6432a", "6532a", "6542a", "6543a", "65432", "7432a", "7543a", "75432", "7632a", "7642a",
        "7643a", "76432", "7652a", "7653a", "7654a", "76542", "76543", "8432a", "8532a", "8542a", "8543a",
        "85432", "89tjq", "8tjqk", "9tjqk", "aa234", "aa235", "aajkq", "22a34", "22a35", "22jkq", "aa223",
        "aa224", "aa22k", "qqkka", "qqkk2", "qqkkj", "aaa23", "aaa24", "222a3", "222a4", "kkkqj", "aaa22",
        "aaa33", "22233", "22244", "jjjqq", "jjjkk", "qqqkk", "qqkkk", "aaaa2", "aaaa3", "kkkkj", "kkkkq",
    };
    const mask = Cards.parse(.low, &makeFlush(sorted_hands[0])).hand;
    try testing.expectEqual(.high_card_low, ev.evaluateCards(.low5, mask).category);
    inline for (.{makeNonFlush}) |makeFn| {
        inline for (sorted_hands[0 .. sorted_hands.len - 1], sorted_hands[1..]) |prevhand, hand| {
            const prevcards = Cards.parse(.low, &makeFn(prevhand));
            const prevrank = ev.evaluateCards(.low5, prevcards.hand);
            const cards = Cards.parse(.low, &makeFn(hand));
            const rank = ev.evaluateCards(.low5, cards.hand);
            errdefer std.debug.print(
                "hand     {s}-{f}-{f}-{f}\nprevhand {s}-{f}-{f}-{f}\n",
                .{ hand, cards, cards.fmtColor(), rank, prevhand, prevcards, prevcards.fmtColor(), prevrank },
            );
            try testing.expect(prevrank.toInt() > rank.toInt());
        }
    }
}

test "lowstandard" {
    try testing.expectEqual(.one_pair_lows, ev.evaluateHand(.low_standard, "7h8s6hTh9d8h").category);
    try checkRankOrder(.lows6, "7h8s6hTh9d8h", "9c2h2d4d5hJc", "", .lt);
    try checkRankOrder(.lows5, "9h6d5d7c8h", "KhAs4sThAc", "", .lt);
    try checkRankOrder(.lows7, &makeNonFlush("2247QQA"), &makeNonFlush("6789TJQ"), "", .lt);
    try checkRankOrder(.lows5, "Js8s8dAh8c", "7d5d8hTs3h", "", .lt);
    try testing.expectEqual(.high_card_lows, ev.evaluateHand(.low_standard, "Kh9c8c5d3h2h9h5h").category);
    try checkRankOrder(.lows8, "9d7cAcJdJcKs8dQd", "Kh9c8c5d3h2h9h5h", "", .lt);
    try checkRankOrder(.lows8, &makeNonFlush("22345"), &makeNonFlush("A2345"), "", .lt);
    try checkRankOrder(.lows8, &makeFlush("23456"), &makeFlush("23457"), "", .lt);
    try testing.expectEqual(.straight_flush_lows, ev.evaluateHand(.low_standard, &makeFlush("23456")).category);
    try checkRankOrder(.lows6, "TdAh4h4sThAs", "9hAdJc8cQs9d", "", .lt);
    try checkRankOrder(.lows6, "6s5cTs6cTd9h", "AhAc3dJs4s4d", "", .lt);
    try checkRankOrder(.lows6, "Kd2hKh5d9c9h", "8hAhQcTd5cTc", "", .lt);
    try testing.expectEqual(.two_pair_lows, ev.evaluateHand(.low_standard, &makeNonFlush("666KKQ")).category);
    try testing.expectEqual(.one_pair_lows, ev.evaluateHand(.low_standard, &makeNonFlush("KKKJJ3T")).category);
    try checkRankOrder(.lows6, "9c6c7c8c5c", "KhQc4sKdTd", "", .lt);
}

test "omaha" {
    // omaha 9 card with board
    const ajq23_b = "AhJsQc2c3c";
    const oh1 = "AcTc9d9h";
    const oh2 = "KcTc9d9h";
    const oh3 = "KhTs9d9h";
    const oh4 = "AcQh9d9h";
    const four_flush_b = "AhJcQc2c3c";
    const five_flush_b = "AcJcQc2c3c";
    const oh5 = "KcQh9d9h";
    const two_pr_b = "AcAd9h9d9s";
    const lo_b = "2c3d4s5c7h";
    const lo_b2 = "2c3d7sTcKh";
    const oh6 = "AhJcQdTh";
    const oh7 = "2d3h8d9h";
    const oh8 = "AsKh2sKd";
    const oh9 = "AsKc4sKd";
    const oh10 = "AsKc5sKd";
    // const oh_b1 = "8hTs9c9h3s";
    // const oh11 = "4h6d9sJc";

    try islessRkOmaha(oh4, oh3, ajq23_b, .high);
    try islessRkOmaha(oh3, oh2, ajq23_b, .high);
    try islessRkOmaha(oh2, oh1, ajq23_b, .high);
    try islessRkOmaha(oh4, oh1, four_flush_b, .high);
    try islessRkOmaha("Kd6h4d9d", "2h6c3cQh", "7c5s3h4c9s", .high);
    try islessRkOmaha("5cKh5h9c", "QhAd8d5d", "As2h2d5sAh", .high);

    try isRankClassOh(.two_pair, oh4, four_flush_b, .high);
    try isRankClassOh(.one_pair, oh5, five_flush_b, .high);
    try isRankClassOh(.three_kind, oh6, two_pr_b, .high);
    try isRankClassOh(.straight, "6cQc7c8s", "3d4s5s9s9h", .high);
    try isRankClassOh(.two_pair, "JcThKs7d", "6dQdAdQs7h", .high);
    try isRankClassOh(.two_pair, oh7, lo_b, .high);
    try isRankClassOh(.straight, oh8, lo_b, .high);
    try isRankClassOh(.four_kind, "4h2dKc7h", "3s2c7d7s7c", .high);

    // omaha lo tests
    try isRankClassOh(.high_card_low, "KcJdAs4h", "5d5h3h9h6c", .low);
    try isRankClassOh(.unqualified_low, "8c8h6dKs", "5d5h3h9h6c", .low);
    try islessRkOmaha("Ac4cQcAh", "4s9cJc2s", "5d7d5s2dQh", .low);

    try islessRkOmaha(oh10, oh9, lo_b2, .low);
    try islessRkOmaha(oh6, oh10, lo_b2, .low);
    try islessRkOmaha(oh6, oh10, lo_b, .low);
}

fn checkRankOrder(
    comptime V: ev.Variant,
    comptime l: []const u8,
    comptime r: []const u8,
    comptime b: []const u8,
    order: std.math.Order,
) !void {
    const lhand = b ++ l;
    const rhand = b ++ r;
    comptime assert(lhand.len == rhand.len);
    const lrank = ev.evaluateHand(V.kind(), lhand);
    const rrank = ev.evaluateHand(V.kind(), rhand);
    errdefer {
        const lcards = Cards.parse(V.kind(), lhand);
        const rcards = Cards.parse(V.kind(), rhand);
        std.debug.print(
            "{t}:\n  low:  {f} {f} {f}\n  high: {f} {f} {f}\n",
            .{ V, lcards.fmtColor(), lcards, lrank, rcards.fmtColor(), rcards, rrank },
        );
    }
    try testing.expectEqual(order, std.math.order(lrank.toInt(), rrank.toInt()));
}

fn islessRkOmaha(
    comptime l: []const u8,
    comptime h: []const u8,
    comptime board: []const u8,
    comptime hilo: ev.HighLow,
) !void {
    const lr = ev.evaluateOmahaHand(hilo, board ++ l);
    const hr = ev.evaluateOmahaHand(hilo, board ++ h);
    if (lr.toInt() > hr.toInt()) {
        std.debug.print(
            "{s} {f} should lose to {s} {f} board {s}\n",
            .{ l, lr, h, hr, board },
        );
        return error.Unexpected;
    }
}

fn isRankClassOh(c: ev.Category, comptime h: []const u8, comptime board: []const u8, comptime hilo: ev.HighLow) !void {
    try testing.expectEqual(c, ev.evaluateOmahaHand(hilo, h ++ board).category);
}

inline fn makeFlush(comptime ascii_ranks: []const u8) [ascii_ranks.len * 2]u8 {
    var cards: [ascii_ranks.len * 2]u8 = @splat('s');
    for (ascii_ranks, 0..) |rk, i| {
        cards[i * 2] = rk;
    }
    return cards;
}

inline fn makeNonFlush(comptime ascii_ranks: []const u8) [ascii_ranks.len * 2]u8 {
    var cards: [ascii_ranks.len * 2]u8 = undefined;
    for (ascii_ranks, 0..) |rk, i| {
        cards[i * 2 ..][0..2].* = .{ rk, ev.Cards.suit_names[0][i % 4] };
    }
    return cards;
}

const std = @import("std");
const Io = std.Io;
const mem = std.mem;
const math = std.math;
const ev = @import("evaluator.zig");
const Card = ev.Card;
const Cards = ev.Cards;
const Rank = ev.Rank;
const util = @import("util.zig");
const assert = std.debug.assert;
const CombinationIterator = @import("combinations.zig").CombinationIterator;
const options = @import("build-options");
const testing = std.testing;
