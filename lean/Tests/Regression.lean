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
-- F9, 10.1 v0.4: a positive decimal integer of at most 9 digits, no sign or leading zero
def emptyB : String := "/".intercalate (List.replicate 16 "19")
#guard accepts esc (emptyB ++ " b - 123")
#guard accepts esc (emptyB ++ " b - 999999999")
#guard !accepts esc (emptyB ++ " b - 1000000000")
#guard ["0", "007", "-3", "+3", "abc", "1x"].all fun n => !accepts esc (emptyB ++ " b - " ++ n)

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

/-! ## RULES.md section 11.2: igui counts -/

def lionPos : Position := (parseSfen esc lionRing).toOption.get!
def lionIgui : List Move := (legalMoves esc lionPos).filter fun m => m.src == mkSq 9 7 && m.isIgui
#guard (lionIgui.filter (·.caps.length == 1)).length == 24
#guard (lionIgui.filter (·.caps.length == 2)).length == 44
-- ordered pairs (A, B): A adjacent to the lion, B adjacent to A, B not the lion's square
#guard ((neighbours (mkSq 9 7)).flatMap fun a =>
    ((neighbours a).filter (· != mkSq 9 7)).map fun b => (a, b)).length == 56
-- the pairs in which both pieces are adjacent to the lion (and to each other)
#guard ((lionIgui.filter (·.caps.length == 2)).filter fun m =>
    m.caps.all fun t => dist (mkSq 9 7) t == 1).length == 12
-- lion dog with enemy pieces on the first three squares in all eight directions
def dogRing := board [(4, "6pa2pa2pa6"), (5, "7pa1pa1pa7"), (6, "8papapa8"), (7, "6papapaLDpapapa6"),
  (8, "8papapa8"), (9, "7pa1pa1pa7"), (10, "6pa2pa2pa6")]
#guard ((legalMoves esc (parseSfen esc dogRing).toOption.get!).filter fun m =>
    m.src == mkSq 9 7 && m.isIgui).length == 56

/-! ## RULES.md section 11.3: the rule examples, SFEN text as printed there -/

def movesTo (o : Options) (sfen : String) (to : String) : List String :=
  match gameOf o sfen with
  | .ok g => ((g.legal o).filter fun m => some m.dst == parseSq to).map (moveString o g.current)
  | .error e => ["error: " ++ e]

-- 1
def ex1 := "19/19/19/19/19/19/19/9LIpaLD7/19/19/19/19/19/19/19/19 b - 1"
#guard ["10h9h10h", "8h9h8h"].all (legalSet esc ex1).contains
#guard sfenAfter esc ex1 ["10h9h10h"] == sfenAfter esc ex1 ["8h9h8h"]
-- 2
def ex2 := "19/19/19/19/19/19/19/9+DSgb8/19/19/19/19/19/19/19/19 b - 1"
#guard (legalSet esc ex2).contains "10h9h10h" && !(legalSet esc ex2).contains "10h9h"
#guard (parseMove esc (parseSfen esc ex2).toOption.get! "10h9h").isNone
-- 3
def ex3 := "19/19/19/19/19/19/19/9+ds9/9+ds9/9LD9/19/19/19/19/19/19 b - 1"
#guard (legalSet esc ex3).contains "10j10i10h10j+"
#guard sfenAfter esc ex3 ["10j10i10h10j+"] == "19/19/19/19/19/19/19/19/19/9+DS9/19/19/19/19/19/19 w -"
-- 4
def ex4 := "19/19/19/19/19/19/9dsdv8/9LI9/19/19/19/19/19/19/19/19 b - 1"
#guard ["10h10g9g10h+", "10h9g10g10h+"].all (legalSet esc ex4).contains
#guard sfenAfter esc ex4 ["10h10g9g10h+"] == "19/19/19/19/19/19/19/9+DV9/19/19/19/19/19/19/19/19 w -"
#guard sfenAfter esc ex4 ["10h9g10g10h+"] == "19/19/19/19/19/19/19/9+DS9/19/19/19/19/19/19/19/19 w -"
-- 5
def ex5 := "19/19/19/19/19/19/9papa8/9LI9/19/19/19/19/19/19/19/19 b - 1"
#guard (legalSet esc ex5).contains "10h10g9g10h" && !(legalSet esc ex5).contains "10h9g10g10h"
#guard (parseMove esc (parseSfen esc ex5).toOption.get! "10h9g10g10h").isNone
-- 6: rank before file
def ex6 := "19/19/19/19/19/19/9pa9/8paLI9/19/19/19/19/19/19/19/19 b - 1"
#guard (legalSet esc ex6).contains "10h10g11h10h" && !(legalSet esc ex6).contains "10h11h10g10h"
#guard (parseMove esc (parseSfen esc ex6).toOption.get! "10h11h10g10h").isNone
#guard [esc, escCap].all fun o => (legalSet o ex6).contains "10h10g11h10h"  -- no royal piece: over under royal
-- 7: exactly four moves to 9f
def ex7 := "19/19/19/19/19/10pa8/10gb8/10pa8/10GU8/19/19/19/19/19/19/19 b - 1"
#guard (movesTo esc ex7 "9f").length == 4
#guard ["9i9f", "9i9h9f", "9i9g9f", "9i9h9g9f"].all (movesTo esc ex7 "9f").contains
-- 8
def ex8 := "19/19/19/19/19/10gb8/19/10pa8/10GU8/19/19/19/19/19/19/19 b - 1"
#guard movesTo esc ex8 "9f" == []
-- 9
def ex9 := "19/19/19/19/19/10pa8/19/10ds8/10GU8/19/19/19/19/19/19/19 b - 1"
#guard (legalSet esc ex9).contains "9i9h9f+" && (legalSet esc ex9).contains "9i9f"
#guard sfenAfter esc ex9 ["9i9h9f"] == "19/19/19/19/19/10+DS8/19/19/19/19/19/19/19/19/19/19 w -"
#guard sfenAfter esc ex9 ["9i9f"] == "19/19/19/19/19/10GU8/19/10ds8/19/19/19/19/19/19/19/19 w -"
-- 10
def ex10 := "19/19/19/19/19/19/19/9gb9/9LI9/19/19/19/19/19/19/19 b - 1"
#guard (legalSet esc ex10).contains "10i10g" && (legalSet esc ex10).contains "10i10h10i"
#guard sfenAfter esc ex10 ["10i10g"] == "19/19/19/19/19/19/9LI9/9gb9/19/19/19/19/19/19/19/19 w -"
#guard ((legalSet esc ex10).filter fun m => m.startsWith "10i10h" && m != "10i10h10i").isEmpty
-- 11: legal under escape, illegal under royal
def ex11 := "18ki/19/19/19/19/19/9dv9/9ds9/19/19/19/19/19/19/19/9+KI9 b - 1"
#guard (legalSet esc ex11).contains "10p10h+" && (legalSet escCap ex11).contains "10p10h+"
#guard !(legalSet roy ex11).contains "10p10h" && !(legalSet royCap ex11).contains "10p10h"
#guard sfenAfter esc ex11 ["10p10h"] == "18ki/19/19/19/19/19/9dv9/9+DS9/19/19/19/19/19/19/19/19 w -"
-- 12
def ex12 := "18pa/19/19/19/19/9CA9/19/19/19/19/19/19/19/19/19/19 b - 1"
#guard outcome esc ex12 ["10f11g"] == "sente escape" && outcome esc ex12 ["10f12f"] == "ongoing"
-- perft (11.1, reading (a) of F32): 151, 55, 8,285. 95 first moves escape, and `10f1a` takes
-- Gote's only piece, so Gote has no legal move: 96 first moves end the game (F36).
def ex12Pos : Position := (parseSfen esc ex12).toOption.get!
#guard [1, 2, 3].map (perft esc ex12Pos) == [151, 55, 8285]
#guard ((legalIn esc ex12Pos).filter fun m => (playMove esc ex12Pos m).result.isSome).length == 95
#guard outcome esc ex12 ["10f1a"] == "sente nomoves"
-- 13
def ex13 := "18pa/19/9HM9/19/19/19/19/19/19/19/19/19/19/19/19/19 b - 1"
#guard outcome esc ex13 ["10c12h"] == "sente escape" && outcome esc ex13 ["10c12a"] == "ongoing"
-- 14
def ex14 := "18ki/19/19/19/19/19/9FK9/19/19/19/19/19/19/19/19/19 b - 1"
def cycle := ["10g10h", "1a2a", "10h10g", "2a1a"]
#guard outcome esc ex14 (cycle ++ cycle ++ cycle.take 3) == "ongoing"
#guard outcome esc ex14 (cycle ++ cycle ++ cycle) == "draw repetition"
def ex14b := ["10g10h", "1a2a", "10h10g", "2a1a", "10g10h", "1a2a", "10h10g", "2a1a", "10g10h", "1a2a",
  "10h10e", "2a1a", "10e10h"]
#guard outcome esc ex14 ex14b == "sente escape"
#guard outcome esc ex14 (ex14b.take 12) == "ongoing"
-- 15
def ex15a := "LC18/19/19/19/19/19/19/19/19/19/19/19/19/19/19/19 b - 1"
def ex15b := "18RH/19/19/19/19/19/19/19/19/19/19/19/19/19/19/19 b - 1"
#guard [ex15a, ex15b].all fun e => legalSet esc e == [] && outcome esc e == "gote nomoves" &&
  outcome escCap e == "gote nomoves"
-- 16 (v0.4.1): the emperor on 10j screens the rook on 10p from 10i and 10h
def ex16 := "18ki/19/19/19/19/19/9dv9/9ds9/19/9+KI9/19/19/19/19/19/9ro9 b - 1"
#guard allOptions.all fun o => outcome o ex16 == "ongoing" &&
  ["10j10i", "10j10h", "10j10h+"].all fun mv => !(legalSet o ex16).contains mv
#guard (legalSet esc ex16).contains "10j10g+"
-- 11.1: opposing pieces of the same kind among CA, BI, FD never capture each
-- other (`trio_no_capture`), but across kinds they may: Sente's bishops stand
-- on the colour of Gote's capricorn. Sente bishop on 10l, Gote capricorn on 13i.
def biCa := board [(8, "6ca12"), (11, "9BI9")]
#guard (legalSet esc biCa).contains "10l13i"

/-! ## Findings on RULES.md v0.4 -/

-- F30 (7.3): the emperor's departure opens a line. Sente emperor on 10i, Gote rook on 10k.
def empOpen := board [(8, "9+KI9"), (10, "9ro9")]
def empOpenPos : Position := (parseSfen esc empOpen).toOption.get!
-- 10h is not attacked by Gote before the move, yet the emperor may not go there
#guard !protects esc empOpenPos .gote (mkSq 9 7)
#guard !(legalSet esc empOpen).contains "10i10h" && (legalSet esc empOpen).contains "10i11h"
-- a dark spirit on 10h protected only by a deva on 10g: the capture still is illegal
def empSpirit := board [(6, "9dv9"), (7, "9ds9"), (8, "9+KI9"), (10, "9ro9")]
def empSpiritPos : Position := (parseSfen esc empSpirit).toOption.get!
#guard protects esc empSpiritPos .gote (mkSq 9 7)
#guard !protects esc (empSpiritPos.set (mkSq 9 6) none) .gote (mkSq 9 7)
#guard !(legalSet esc empSpirit).contains "10i10h+"
-- without the rook the capture is legal (example 11 of 11.3)
#guard (legalSet esc (board [(6, "9dv9"), (7, "9ds9"), (8, "9+KI9")])).contains "10i10h+"

-- F31 (7.2): "a spirit piece of the same group appears" fails twice. Example 4: the dark
-- spirit is captured first, and no dark spirit or Buddhist spirit is left (proof: f31_no_dark_spirit).
#guard sfenAfter esc ex4 ["10h10g9g10h+"] == "19/19/19/19/19/19/19/9+DV9/19/19/19/19/19/19/19/19 w -"
-- under royal an exempt king captures the dark spirit, and no spirit piece appears (F19's position)
#guard sfenAfter roy kingDS ["10g10f+"] == "18ki/19/19/19/19/9+KI9/19/19/19/19/19/19/19/19/19/19 w -"

/-! ## RULES.md v0.4 10.1 and 10.2: what the parsers reject -/

-- SFEN: the board cannot be omitted; no white space other than spaces; nothing after the 4th field
#guard ["", "   ", emptyB ++ "\tb", emptyB ++ " b - 1 x"].all fun s => !accepts esc s
#guard accepts esc (emptyB ++ " b -  1  ")
-- moves (proof: parse_iff): only the written form of a legal move, with at most one trailing `+`
#guard ["10k10j", "10k10j+"].all fun s => (parseMove esc startPos s).isSome
#guard ["10k10j++", "+10k10j", "10K10J", "10k10J", "10k 10j", "10k10j ", " 10k10j", "10k", "",
  "10k10k", "10k10j10j", "20k19k", "010k10j"].all fun s => (parseMove esc startPos s).isNone

end Maka.Tests
