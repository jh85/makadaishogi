/-
Regression tests, checked on every build (`./build.sh Tests`):
  * the example position of every finding (FINDINGS.md), with the
    behaviour of the reading the model adopts;
  * the accept and reject cases of RULES.md 10.1;
  * SFEN and move round trips;
  * the test values of RULES.md section 11.
-/
import Maka
import Maka.Checks

namespace Maka.Tests

def esc : Options := {}
def escCap : Options := { prom := .capture }
def roy : Options := { win := .royal }
def royCap : Options := { win := .royal, prom := .capture }

def legalSet (o : Options) (sfen : String) (moves : List String := []) : List String :=
  match gameOf o sfen moves with
  | .ok g => (g.legal o).map (moveString o g.current)
  | .error e => ["error: " ++ e]

def sfenAfter (o : Options) (sfen : String) (moves : List String) : String :=
  match gameOf o sfen moves with
  | .ok g => g.current.sfen3
  | .error e => "error: " ++ e

def outcome (o : Options) (sfen : String) (moves : List String := []) : String :=
  match gameOf o sfen moves with
  | .error e => "error: " ++ e
  | .ok g => match g.status o with
    | none => "ongoing"
    | some (.senteWins, r) => "sente " ++ r
    | some (.goteWins, r) => "gote " ++ r
    | some (.draw, r) => "draw " ++ r

def accepts (o : Options) (sfen : String) : Bool := (parseSfen o sfen).toOption.isSome

/-- A board with the given ranks (index, text) and empty ranks elsewhere. -/
def board (rs : List (Nat × String)) (side : String := "b") : String :=
  "/".intercalate ((List.range 16).map fun y => (rs.lookup y).getD "19") ++ " " ++ side ++ " - 1"

/-! ## Section 11 test values -/

#guard (legalMoves esc startPos).length == 79
#guard (legalMoves esc { startPos with stm := .gote }).length == 79
#guard allOptions.all fun o => (legalMoves o startPos).length == 79
#guard (legalMoves esc startPos).all fun m => (capturedSquares startPos m).isEmpty && !changesKind esc startPos m
#guard ((legalMoves esc startPos).filter (·.src == mkSq 9 12)).map Move.body == ["10m10j", "10m13j", "10m7j"]
-- the breakdown by piece
#guard (Base.all.filterMap fun b =>
    let n := (legalMoves esc startPos).countP fun m => (startPos.at m.src).any (·.base == b)
    if n == 0 then none else some (b.code, n)) ==
  [("PA", 17), ("GB", 6), ("EA", 2), ("ST", 4), ("IR", 4), ("CO", 2), ("FL", 2), ("CL", 1), ("RD", 1),
   ("CC", 3), ("EW", 6), ("BB", 2), ("AB", 8), ("OR", 2), ("RC", 2), ("DH", 6), ("LD", 3), ("KR", 1),
   ("GU", 2), ("WR", 1), ("BD", 2), ("DN", 2)]
-- unprotected pawns
#guard (allSquares.filter fun s => match startPos.at s with
    | some q => q.base == .PA && !protects esc startPos q.color s
    | none => false).map sqName == ["4f", "16f", "4k", "16k"]
-- the three-move line
def line := ["9k9j", "19f19g", "10l4f", "19g19h"]
#guard outcome esc startSfen line == "ongoing"
#guard ["4f4g", "4f4h", "4f4i", "4f4j", "4f7i", "4f8j", "4f9k", "4f10l", "4f2h", "4f1i"].all
  fun m => outcome esc startSfen (line ++ [m]) == "sente escape"
#guard ["4f5g", "4f6h", "4f3g"].all fun m => outcome esc startSfen (line ++ [m]) == "ongoing"
#guard outcome escCap startSfen (line ++ ["4f4g"]) == "sente escape"
#guard outcome roy startSfen (line ++ ["4f4g"]) == "ongoing"
-- the diagram and the SFEN of 3.4 agree; 180° symmetry
#guard diagramPosition == some startPos
#guard startPos.rotate.board == startPos.board

/-! ## 10.1: SFEN accept and reject cases -/

-- MUST reject
#guard !accepts esc (board [(7, "18P")])                -- a single letter
#guard !accepts esc (board [(7, "9Pa9")])               -- mixed case
#guard !accepts esc (board [(7, "9pA9")])
#guard !accepts esc (board [(7, "9XX9")])               -- unknown code
#guard ["LI", "LD", "FK", "DK", "DH"].all fun c =>
  allOptions.all fun o => !accepts o (board [(7, "9+" ++ c ++ "9")])
#guard ["HM", "CA"].all fun c => !accepts esc (board [(7, "9+" ++ c ++ "9")]) && !accepts roy (board [(7, "9+" ++ c ++ "9")])
#guard ["HM", "CA"].all fun c => accepts escCap (board [(7, "9+" ++ c ++ "9")]) && accepts royCap (board [(7, "9+" ++ c ++ "9")])
#guard !accepts esc (board [(7, "18")])                 -- rank too short
#guard !accepts esc (board [(7, "19PA")])               -- rank too long
#guard !accepts esc ("/".intercalate (List.replicate 15 "19"))   -- 15 ranks
#guard !accepts esc ("/".intercalate (List.replicate 17 "19"))   -- 17 ranks
#guard !accepts esc (board [(7, "0PA18")])              -- count 0
#guard !accepts esc (board [(7, "20")])                 -- count > 19
#guard !accepts esc (board [(7, "09PA9")])              -- leading zero
#guard !accepts esc (board [(7, "PA018")])
#guard !accepts esc (board [] "x")                      -- side to move
#guard !accepts esc ("/".intercalate (List.replicate 16 "19") ++ " b a")   -- third field
#guard !accepts esc ("/".intercalate (List.replicate 16 "19") ++ " b - 1 x") -- fifth field
-- MUST accept
#guard accepts esc (board [(0, "PA18"), (1, "KN18")])  -- immobile pieces
#guard accepts esc (board [(7, "KIKIKI16"), (8, "+DS+DS+DV+dv15")]) -- any number of each kind
#guard accepts esc (board [])                           -- no king
#guard accepts esc (board [(2, "9GB9"), (12, "9pa9")])  -- unpromoted pieces inside the enemy camp
-- omitted fields
#guard (parseSfen esc ("/".intercalate (List.replicate 16 "19"))).toOption.map (·.stm) == some .sente
#guard (parseSfen esc ("/".intercalate (List.replicate 16 "19") ++ " w")).toOption.map (·.stm) == some .gote
-- F9 (not decided by 10.1): the model accepts only a decimal number without leading zero
#guard accepts esc ("/".intercalate (List.replicate 16 "19") ++ " b - 123")
#guard !accepts esc ("/".intercalate (List.replicate 16 "19") ++ " b - 0")
#guard !accepts esc ("/".intercalate (List.replicate 16 "19") ++ " b - abc")

/-! ## Round trips -/

#guard (parseSfen esc startPos.sfen).toOption == some startPos
#guard startPos.sfen == startSfen
#guard (legalMoves esc startPos).all fun m => parseMove esc startPos (moveString esc startPos m) == some m
#guard (legalMoves esc startPos).all fun m => parseMove esc startPos (m.body ++ "+") == some m

/-! ## Findings -/

-- F1 (10.3): two igui by different pieces lead to the same position.
def iguiTwo := board [(7, "9LIpaLD7")]
#guard (samePositionPairs esc ((parseSfen esc iguiTwo).toOption.get!)).length == 1
#guard ["10h9h10h", "8h9h8h"].all (legalSet esc iguiTwo).contains

-- F2 (6.3, 7.2 vs 7.4): a Buddhist spirit may capture a go-between by igui.
def dsGB := board [(7, "9+DSgb8")]
#guard (legalSet esc dsGB).contains "10h9h10h"
#guard !(legalSet esc dsGB).contains "10h9h"
#guard sfenAfter esc dsGB ["10h9h10h"] == "19/19/19/19/19/19/19/9+DS9/19/19/19/19/19/19/19/19 w -"

-- F3 (7.2 last sentence): two Buddhist spirits captured, one created.
def twoDS := board [(7, "9+ds9"), (8, "9+ds9"), (9, "9LD9")]
#guard sfenAfter esc twoDS ["10j10i10h10j+"] == "19/19/19/19/19/19/19/19/19/9+DS9/19/19/19/19/19/19 w -"
def mixed := board [(7, "9+dv9"), (8, "9+ds9"), (9, "9LD9")]
#guard sfenAfter esc mixed ["10j10i10h10j"] == "19/19/19/19/19/19/19/19/19/9+DV9/19/19/19/19/19/19 w -"

-- F6 (9.4): the emperor captures the last royal on a protected square (royal): illegal.
def empLast := board [(0, "9go9"), (1, "9ki9"), (15, "9+KI9")]
#guard !(legalSet roy empLast).contains "10p10b"
#guard (legalSet roy empLast).contains "10p10h"

-- F7 (7.3): the emperor converts on its move; the test is made on the converted piece.
def empConv := board [(0, "18ki"), (6, "9dv9"), (7, "9ds9"), (15, "9+KI9")]
#guard (legalSet esc empConv).contains "10p10h+"
#guard !(legalSet roy empConv).contains "10p10h"
#guard !(legalSet esc empConv).contains "10p10i"

-- F4 (9.3): an escape that is also the fourth occurrence of a position.
def repEsc := board [(0, "18ki"), (6, "9FK9")]
def repMoves := ["10g10h", "1a2a", "10h10g", "2a1a", "10g10h", "1a2a", "10h10g", "2a1a", "10g10h", "1a2a", "10h10e", "2a1a"]
#guard outcome esc repEsc repMoves == "ongoing"
#guard outcome esc repEsc (repMoves ++ ["10e10h"]) == "sente escape"
#guard outcome esc repEsc (repMoves.take 8 ++ ["10g10h"]) == "ongoing"
#guard outcome esc repEsc ((repMoves.take 8 ++ ["10g10h"]) ++ ["1a2a", "10h10g", "2a1a"]) == "draw repetition"

-- F5 (9.2 vs 9.3): Gote, to move, has a royal and no legal move; Sente has no royal.
def boxed := board [(0, "17GBki"), (1, "17GBGB")] "w"
#guard outcome roy boxed == "gote noroyal"
#guard outcome esc boxed == "sente nomoves"
def nobody := board [(15, "9pa9")] "b"
#guard outcome roy nobody == "draw noroyal"
#guard outcome esc nobody == "gote nomoves"

-- F11 (10.2, 10.3): a `+` that is not due is accepted; the non-canonical order of a
-- lion igui of two adjacent pieces is not; nor a file number with a leading zero.
#guard (parseMove esc startPos "10k10j+").isSome
#guard (parseMove esc startPos "010k10j").isNone
def lionPair := board [(6, "9papa8"), (7, "9LI9")]
#guard (legalSet esc lionPair).contains "10h10g9g10h"
#guard !(legalSet esc lionPair).contains "10h9g10g10h"
-- with one piece of each spirit group both orders are emitted (10.3)
def lionSpirits := board [(6, "9dsdv8"), (7, "9LI9")]
#guard (legalSet esc lionSpirits).contains "10h10g9g10h+"
#guard (legalSet esc lionSpirits).contains "10h9g10g10h+"
#guard sfenAfter esc lionSpirits ["10h10g9g10h"] == "19/19/19/19/19/19/19/9+DV9/19/19/19/19/19/19/19/19 w -"
#guard sfenAfter esc lionSpirits ["10h9g10g10h"] == "19/19/19/19/19/19/19/9+DS9/19/19/19/19/19/19/19/19 w -"

-- F13 (4): an enemy piece on an intermediate square is captured or jumped; an enemy
-- go-between on the landing square makes the move illegal, on an intermediate square it may be taken.
def odori := board [(5, "10gb8"), (7, "10pa8"), (8, "10GU8")]
#guard ["9i9h9f", "9i9f"].all fun m => !(legalSet esc odori).contains m
def odori2 := board [(5, "10pa8"), (6, "10gb8"), (7, "10pa8"), (8, "10GU8")]
#guard ["9i9f", "9i9h9f", "9i9g9f", "9i9h9g9f"].all (legalSet esc odori2).contains

-- F15 (7.1, B.1): a capricorn move that leaves the enemy camp at its corner square and
-- ends inside it again has not left the camp; one route through the camp is enough.
def caInside := board [(0, "18pa"), (5, "9CA9")]
#guard outcome esc caInside ["10f12f"] == "ongoing"
#guard outcome esc caInside ["10f11g"] == "sente escape"
def hookOut := board [(0, "18pa"), (2, "9HM9")]
#guard outcome esc hookOut ["10c12h"] == "sente escape"
#guard outcome esc hookOut ["10c12a"] == "ongoing"

-- set-up positions: unpromoted pieces inside the enemy camp (8.1, B.2)
def setupPawn := board [(2, "9PA9"), (5, "9GB9")]
#guard sfenAfter esc setupPawn ["10c10b+"] == "19/9+PA9/19/19/19/9GB9/19/19/19/19/19/19/19/19/19/19 w -"
#guard sfenAfter esc setupPawn ["10f10g"] == "19/19/9PA9/19/19/19/9GB9/19/19/19/19/19/19/19/19/19 w -"
#guard sfenAfter escCap setupPawn ["10c10b"] == "19/9PA9/19/19/19/9GB9/19/19/19/19/19/19/19/19/19/19 w -"

-- conversion replaces promotion; a converted deciding piece does not win (7.2, 9.1 cond. 3)
def convEscape := board [(0, "18pa"), (5, "9FK9"), (6, "9ds9")]
#guard outcome esc convEscape ["10f10g+"] == "ongoing"
#guard sfenAfter esc convEscape ["10f10g+"] == "18pa/19/19/19/19/19/9+DS9/19/19/19/19/19/19/19/19/19 w -"
-- F19: under royal the king is exempt and promotes on entering the camp instead
def kingDS := board [(0, "18ki"), (5, "9ds9"), (6, "9KI9")]
#guard sfenAfter roy kingDS ["10g10f+"] == "18ki/19/19/19/19/9+KI9/19/19/19/19/19/19/19/19/19/19 w -"
#guard sfenAfter esc kingDS ["10g10f+"] == "18ki/19/19/19/19/9+DS9/19/19/19/19/19/19/19/19/19/19 w -"

-- F21 (11): a promoted bishop captures the opposing bishop on the other colour
def biGold := board [(0, "18ki"), (6, "9bi9"), (7, "9+BI9")]
#guard (legalSet esc biGold).contains "10h10g"
#guard sqColour (mkSq 9 7) != sqColour (mkSq 9 6)

-- F8 (9.3): the set-up position counts as the first occurrence
#guard outcome esc repEsc (repMoves.take 8 ++ ["10g10h", "1a2a", "10h10g"]) == "ongoing"

-- F10 (10.1): fields separated by several spaces, leading and trailing spaces
#guard accepts esc ("  " ++ "/".intercalate (List.replicate 16 "19") ++ "   w  -  7 ")
#guard !accepts esc ("/".intercalate (List.replicate 16 "19") ++ "\tw")

-- F12 (6.3): lion igui on an open board, enemy pieces on all 24 squares within
-- distance 2: 24 single captures and 44 pairs (56 ordered pairs, 12 counted twice)
def lionRing := board [(5, "7papapapapa7"), (6, "7papapapapa7"), (7, "7papaLIpapa7"),
  (8, "7papapapapa7"), (9, "7papapapapa7")]
#guard ((legalSet esc lionRing).filter (·.startsWith "10h")).length == 68

-- F22: immobile pieces have no legal move (8.1, 8.2)
#guard legalSet escCap (board [(0, "18PA")]) == []
#guard legalSet esc (board [(0, "LC18")]) == []
#guard legalSet esc (board [(0, "18RH")]) == []
#guard legalSet escCap (board [(1, "KN18")]) == []

-- F28 (10.2 vs 7.2): a dark spirit captured first and a pawn captured last: the
-- dark spirit decides (reading (a)); jumping the dark spirit promotes under capture only
def guConv := board [(5, "10pa8"), (7, "10ds8"), (8, "10GU8")]
#guard (legalSet esc guConv).contains "9i9h9f+"
#guard sfenAfter esc guConv ["9i9h9f"] == "19/19/19/19/19/10+DS8/19/19/19/19/19/19/19/19/19/19 w -"
#guard sfenAfter escCap guConv ["9i9h9f"] == "19/19/19/19/19/10+DS8/19/19/19/19/19/19/19/19/19/19 w -"
#guard (legalSet esc guConv).contains "9i9f"
#guard (legalSet escCap guConv).contains "9i9f+"
-- the order of a lion igui of a dark spirit and a pawn does not matter: one move
def lionDsPa := board [(6, "9dspa8"), (7, "9LI9")]
#guard (legalSet esc lionDsPa).contains "10h10g9g10h+"
#guard !(legalSet esc lionDsPa).contains "10h9g10g10h+"

-- F29 (3.2, 7.4): the lion leaps over a go-between without capturing it
def lionGB := board [(7, "9gb9"), (8, "9LI9")]
#guard sfenAfter esc lionGB ["10i10g"] == "19/19/19/19/19/19/9LI9/9gb9/19/19/19/19/19/19/19/19 w -"
#guard (legalSet esc lionGB).contains "10i10h10i"
#guard ((legalSet esc lionGB).filter fun m => m.startsWith "10i10h" && m != "10i10h10i").isEmpty

end Maka.Tests
