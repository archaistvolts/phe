from enum import IntEnum

cdef extern from "c_api.h":
    ctypedef unsigned int rank_t

    ctypedef unsigned long cards_t

    ctypedef enum pokerev_kind:
        pokerev_kind_high
        pokerev_kind_short
        pokerev_kind_low
        pokerev_kind_lowstd
        pokerev_kind_omaha
        pokerev_kind_omaha8

    ctypedef enum pokerev_variant:
        pokerev_variant_high5
        pokerev_variant_high6
        pokerev_variant_high7
        pokerev_variant_high8
        pokerev_variant_short5
        pokerev_variant_short6
        pokerev_variant_short7
        pokerev_variant_short8
        pokerev_variant_low5
        pokerev_variant_low6
        pokerev_variant_low7
        pokerev_variant_low8
        pokerev_variant_lowstd5
        pokerev_variant_lowstd6
        pokerev_variant_lowstd7
        pokerev_variant_lowstd8
        pokerev_variant_omaha
        pokerev_variant_omaha8

    rank_t  pokerev_evaluate_hand(pokerev_kind kind, char *hand, size_t handlen) nogil

    size_t  pokerev_buf_print_rank(rank_t rank, char *buf, size_t buflen) nogil

    cards_t pokerev_parse_hand(pokerev_kind kind, const char* hand, size_t handlen) nogil
    rank_t  pokerev_evaluate_cards(pokerev_kind kind, cards_t cards) nogil

    cards_t pokerev_parse_ids(pokerev_kind kind, const char* hand, size_t handlen, char* outids, size_t idslen) nogil
    rank_t  pokerev_evaluate_ids(pokerev_variant variant, const char* ids, size_t idslen) nogil

    rank_t  pokerev_evaluate_omaha_hand(pokerev_kind kind, char* hand_and_board) nogil

class Kind(IntEnum):
    HIGH = pokerev_kind_high
    SHORT = pokerev_kind_short
    LOW = pokerev_kind_low
    LOWSTD = pokerev_kind_lowstd
    OMAHA = pokerev_kind_omaha
    OMAHA8 = pokerev_kind_omaha8

class Variant(IntEnum):
    HIGH5 = pokerev_variant_high5
    HIGH6 = pokerev_variant_high6
    HIGH7 = pokerev_variant_high7
    HIGH8 = pokerev_variant_high8
    SHORT5 = pokerev_variant_short5
    SHORT6 = pokerev_variant_short6
    SHORT7 = pokerev_variant_short7
    SHORT8 = pokerev_variant_short8
    LOW5 = pokerev_variant_low5
    LOW6 = pokerev_variant_low6
    LOW7 = pokerev_variant_low7
    LOW8 = pokerev_variant_low8
    LOWSTD5 = pokerev_variant_lowstd5
    LOWSTD6 = pokerev_variant_lowstd6
    LOWSTD7 = pokerev_variant_lowstd7
    LOWSTD8 = pokerev_variant_lowstd8
    OMAHA = pokerev_variant_omaha
    OMAHA8 = pokerev_variant_omaha8

def evaluate_hand(pokerev_kind kind, bytes hand):
    return pokerev_evaluate_hand(kind, hand, len(hand))

def rank_to_str(rank_t rank):
    cdef char buf[32]
    cdef size_t n = pokerev_buf_print_rank(rank, buf, sizeof(buf))
    return buf[:n].decode("ascii")

def parse_hand(pokerev_kind kind, bytes hand):
    return pokerev_parse_hand(kind, hand, len(hand))

def evaluate_cards(pokerev_kind kind, cards_t cards):
    return pokerev_evaluate_cards(kind, cards)

def parse_ids(pokerev_kind kind, bytes hand):
    cdef char ids[16]
    cdef size_t n = pokerev_parse_ids(kind, hand, len(hand), ids, len(hand)//2)
    return ids[:n]

def evaluate_ids(pokerev_variant v, bytes ids):
    return pokerev_evaluate_ids(v, ids, len(ids))
