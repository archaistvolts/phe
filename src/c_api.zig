export fn pokerev_buf_print_rank(rank: u32, buf: [*]u8, buf_len: usize) usize {
    const slice = buf[0..buf_len];
    const ret = std.fmt.bufPrintSentinel(slice, "{f}", .{@as(ev.Rank, @fromBackingInt(rank))}, 0) catch blk: {
        slice[slice.len - 1] = 0;
        break :blk slice;
    };
    return ret.len;
}

export fn pokerev_evaluate_hand(kind: u8, hand: [*]const u8, hand_len: usize) u32 {
    return ev.evaluateHand(@fromBackingInt(@intCast(kind)), hand[0..hand_len]).toInt();
}

export fn pokerev_evaluate_omaha_hand(kind: u8, hold_and_board: *const [18]u8) u32 {
    return ev.evaluateOmahaHand(@fromBackingInt(@intCast(kind)), hold_and_board).toInt();
}

export fn pokerev_parse_hand(kind: u8, hand: [*]const u8, hand_len: usize) u64 {
    return ev.Cards.parse(@fromBackingInt(@intCast(kind)), hand[0..hand_len]).hand;
}

export fn pokerev_evaluate_cards(kind: u8, cards: u64) u32 {
    return ev.evaluateCards(@fromBackingInt(@intCast(kind)), cards).toInt();
}

export fn pokerev_parse_ids(kind: u8, hand: [*]const u8, hand_len: usize, out_ids: [*]u8, ids_len: usize) usize {
    return ev.Cards.parseIds(@fromBackingInt(@intCast(kind)), hand[0..hand_len], out_ids[0..ids_len]);
}

export fn pokerev_evaluate_ids(v: ev.Variant, ids: [*]const u8, ids_len: usize) u32 {
    return ev.evaluateIds(v, ids[0..ids_len]).toInt();
}

const ev = @import("poker_eval");
const std = @import("std");
