/-
The diagram of RULES.md section 3.4, verbatim, and a reader for it. The
SFEN of 3.4 is `startSfen` (Position.lean); `Proofs/Initial.lean` and the
tests check that the two give the same position.
-/
import Maka.Position

namespace Maka

def diagramLines : List (List Char) := [
  chars! "      19 18 17 16 15 14 13 12 11 10  9  8  7  6  5  4  3  2  1",
  chars! "   |  la ea st ti ir co si go ds ki dv go si co ir ti st ea la  | a",
  chars! "   |  rc  . cs  . om  . rd fl bt de bt fl cl  . cc  . cs  . rc  | b",
  chars! "   |   . or  . ab  . ew  . bb ph li kr bb  . ew  . ab  . or  .  | c",
  chars! "   |  dn  . kn  . vo  . fd sd gu ld wr bd fd  . vo  . kn  . dn  | d",
  chars! "   |  ro rh sm sf vm bi dh dk hm fk ca dk dh bi vm sf sm lc ro  | e",
  chars! "   |  pa pa pa pa pa pa pa pa pa pa pa pa pa pa pa pa pa pa pa  | f",
  chars! "   |   .  .  .  .  . gb  .  .  .  .  .  .  . gb  .  .  .  .  .  | g",
  chars! "   |   .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  | h",
  chars! "   |   .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  | i",
  chars! "   |   .  .  .  .  . GB  .  .  .  .  .  .  . GB  .  .  .  .  .  | j",
  chars! "   |  PA PA PA PA PA PA PA PA PA PA PA PA PA PA PA PA PA PA PA  | k",
  chars! "   |  RO LC SM SF VM BI DH DK CA FK HM DK DH BI VM SF SM RH RO  | l",
  chars! "   |  DN  . KN  . VO  . FD BD WR LD GU SD FD  . VO  . KN  . DN  | m",
  chars! "   |   . OR  . AB  . EW  . BB KR LI PH BB  . EW  . AB  . OR  .  | n",
  chars! "   |  RC  . CS  . CC  . CL FL BT DE BT FL RD  . OM  . CS  . RC  | o",
  chars! "   |  LA EA ST TI IR CO SI GO DV KI DS GO SI CO IR TI ST EA LA  | p"]

/-- One diagram cell: `.` or a two-letter code (lower case: Gote). -/
def diagramCell (t : List Char) : Option (Option Piece) :=
  match t with
  | ['.'] => some none
  | [a, b] =>
    match Base.ofChars a.toUpper b.toUpper with
    | some k => some (some { color := if a.isUpper then .sente else .gote, base := k })
    | none => none
  | _ => none

/-- The 19 cells between the bars of a rank line, files 19 → 1. -/
def diagramRank (line : List Char) : Option (List (Option Piece)) :=
  match splitChars '|' line with
  | [_, mid, _] => ((splitChars ' ' mid).filter (· ≠ [])).mapM diagramCell
  | _ => none

def diagramPosition : Option Position := do
  let rs ← (diagramLines.drop 1).mapM diagramRank
  if rs.length == 16 && rs.all (·.length == 19) then
    pure { board := boardOfRanks rs, stm := .sente }
  else none

end Maka
