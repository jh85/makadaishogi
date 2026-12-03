/-
The axioms each main theorem depends on. `lake env lean Proofs/Summary.lean`
prints them; the output is kept in results/axioms.txt.
-/
import Proofs.Tables
import Proofs.Initial
import Proofs.Pawns
import Proofs.Invariants
import Proofs.Notation
import Proofs.ShortWins
import Proofs.Termination
import Proofs.Results
import Proofs.Immobile
import Proofs.SamePiece
import Proofs.Parse
import Proofs.V04
import Proofs.V041
import Proofs.Colours

namespace Maka

-- (a) resolution
#print axioms board_by_set
#print axioms resolution_shape
#print axioms resolution_mover
-- (b) results
#print axioms play_win_first
#print axioms status_result
#print axioms legal_after_end
#print axioms royal_static_only_setup
-- (c) notation
#print axioms written_injective
#print axioms legal_written_injective
#print axioms parse_legal
#print axioms same_position_two_moves
#print axioms same_piece_positions
#print axioms same_piece_legal
#print axioms parseSqChars_exact
#print axioms parseMoveChars_exact
#print axioms parse_iff
-- (d) SFEN
#print axioms start_parses
#print axioms parseSfen_size
-- (e) can capture
#print axioms canCapture_eq
#print axioms emperorSafe_def
-- (f) invariants
#print axioms camp_invariant
#print axioms promotion_final
#print axioms promoted_moves_nonempty
#print axioms valid_invariant
#print axioms gb_not_displaced
#print axioms lion_not_displacing
#print axioms spirit_no_spirit
#print axioms count_le
#print axioms spirit_claim_false
-- (g) short wins
#print axioms no_early_escape
#print axioms line_escape_camp
#print axioms line_escape_capture
#print axioms line_royal
-- (h) tables
#print axioms base_complete
#print axioms base_count
#print axioms codes_ok
#print axioms piece_counts
#print axioms camp_classes
#print axioms promoting_counts
#print axioms promoted_walkers_slide
#print axioms promoted_golds
#print axioms walkers_distinct
#print axioms walkers_distinct_if_boar_FLR
#print axioms mirror_relations
#print axioms asymmetric_kinds
-- (i) initial position
#print axioms diagram_eq_sfen
#print axioms start_symmetric
#print axioms start_counts
#print axioms start_ranks
#print axioms start_colours
#print axioms start_moves
#print axioms start_quiet
#print axioms start_lion_dog
#print axioms unprotected_pawns
-- (j) termination
#print axioms game_terminates
#print axioms game_terminates_sfen
-- (k) immobile pieces
#print axioms immobile_no_moves
#print axioms immobile_no_legal
#print axioms immobile_list
-- RULES.md v0.4: counterexamples to explanatory sentences (FINDINGS.md F30, F31)
#print axioms emperorSafe_of_legal
#print axioms not_legal_of_unsafe
#print axioms f30_protected
#print axioms f30_by_spirit_only
#print axioms f30_capture_illegal
#print axioms f31_no_dark_spirit
-- RULES.md v0.4.1: the proof targets (7.3 restated, 7.2 group counts)
#print axioms lionIgui_captures
#print axioms threatens_all
#print axioms emperor_rule
#print axioms emperor_to_empty
#print axioms emperor_capture
#print axioms group_le
#print axioms group_eq
-- RULES.md 11.1: opposing capricorns, bishops, flying dragons (Proofs/Colours.lean)
#print axioms trio_moves_colour
#print axioms trio_colours
#print axioms trio_no_capture

end Maka
