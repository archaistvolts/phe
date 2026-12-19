#include <stddef.h>

typedef enum pokerev_kind {
    pokerev_kind_high,
    pokerev_kind_short,
    pokerev_kind_low,
    pokerev_kind_lowstd,
    pokerev_kind_omaha,
    pokerev_kind_omaha8,
} pokerev_kind;

typedef enum pokerev_variant {
    pokerev_variant_high5,
    pokerev_variant_high6,
    pokerev_variant_high7,
    pokerev_variant_high8,
    pokerev_variant_short5,
    pokerev_variant_short6,
    pokerev_variant_short7,
    pokerev_variant_short8,
    pokerev_variant_low5,
    pokerev_variant_low6,
    pokerev_variant_low7,
    pokerev_variant_low8,
    pokerev_variant_lowstd5,
    pokerev_variant_lowstd6,
    pokerev_variant_lowstd7,
    pokerev_variant_lowstd8,
    pokerev_variant_omaha,
    pokerev_variant_omaha8,
} pokerev_variant;

typedef unsigned int rank_t;
typedef unsigned long cards_t;

rank_t pokerev_evaluate_hand(pokerev_kind kind, const char* hand, size_t handlen);

size_t pokerev_buf_print_rank(rank_t rank, char *buf, size_t buf_len);

cards_t pokerev_parse_hand(pokerev_kind kind, const char* hand, size_t handlen);
rank_t  pokerev_evaluate_cards(pokerev_kind kind, cards_t cards);

size_t  pokerev_parse_ids(pokerev_kind kind, const char* hand, size_t handlen, char* outids, size_t idslen);
rank_t  pokerev_evaluate_ids(pokerev_variant variant, const char* ids, size_t idslen);

rank_t  pokerev_evaluate_omaha_hand(pokerev_kind kind, char* hand_and_board);
