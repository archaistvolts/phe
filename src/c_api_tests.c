#include <assert.h>
#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <string.h>
#include "c_api.h"

static void test_eval(void) {
    char *h1 = "As2s3s4s5s";
    rank_t r1 = pokerev_evaluate_hand(pokerev_kind_high, h1, 10);

    char rankbuf[32];
    size_t ranklen = pokerev_buf_print_rank(r1, rankbuf, 32);
    assert(0 == strcmp("Straight Flush A2345", rankbuf));

    uint64_t cards1 = pokerev_parse_hand(pokerev_kind_high, h1, 10);
    rank_t r1a = pokerev_evaluate_cards(pokerev_kind_high, cards1);
    assert(r1 == r1a);

    char ids1[5];
    size_t idslen = pokerev_parse_ids(pokerev_kind_high, h1, 10, ids1, sizeof(ids1));
    rank_t r1b = pokerev_evaluate_ids(pokerev_variant_high5, ids1, idslen);
    assert(r1 == r1b);

    char *h2 = "As2s????3s4s5s????";
    rank_t r2 = pokerev_evaluate_hand(pokerev_kind_omaha, h2, 18);
    assert(r1 == r2);
}

int main(void) {
    test_eval();
    return 0;
}
