import pokerev
from pokerev import Kind

cards = pokerev.parse_hand(Kind.HIGH, b"AcAdAsKdKs");
rank = pokerev.evaluate_cards(Kind.HIGH, cards)
assert("Full House AAAKK" == pokerev.rank_to_str(rank))

rank2 = pokerev.evaluate_hand(Kind.HIGH, b"As2s3s4s5s")
assert("Straight Flush A2345" == pokerev.rank_to_str(rank2))
assert(rank < rank2);

rank = pokerev.evaluate_hand(Kind.LOW, b"As2s3s4s5s")
assert("High Card 5432A" == pokerev.rank_to_str(rank))

rank = pokerev.evaluate_hand(Kind.LOWSTD, b"As2s3d4s5s")
assert("High Card A5432" == pokerev.rank_to_str(rank))

rank = pokerev.evaluate_hand(Kind.SHORT, b"As6s7s8s9d")
assert("Straight A6789" == pokerev.rank_to_str(rank))

ids = pokerev.parse_ids(Kind.HIGH, b"AcKcQcJcTh");
rank = pokerev.evaluate_ids(pokerev.Variant.HIGH5, ids)
assert("Straight TJQKA" == pokerev.rank_to_str(rank))
