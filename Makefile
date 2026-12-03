CXX ?= g++
CXXFLAGS ?= -std=c++17 -O2 -Wall -Wextra -Wpedantic

SRC := src/types.cpp src/position.cpp src/notation.cpp src/movegen.cpp src/game.cpp
HDR := src/types.h src/position.h src/notation.h src/movegen.h src/game.h
BIN := maka
UNIT := tests/unit_tests
SELF := tests/selfcheck
GAME := tests/gamecheck
TESTLIB := tests/slow_movegen.cpp
TESTHDR := tests/slow_movegen.h tests/check.h tests/positions.h

all: $(BIN)

$(BIN): $(SRC) src/main.cpp $(HDR)
	$(CXX) $(CXXFLAGS) -o $@ $(SRC) src/main.cpp

$(UNIT): $(SRC) $(TESTLIB) tests/unit_tests.cpp $(HDR) $(TESTHDR)
	$(CXX) $(CXXFLAGS) -Isrc -o $@ $(SRC) $(TESTLIB) tests/unit_tests.cpp

$(GAME): $(SRC) tests/gamecheck.cpp $(HDR) tests/check.h
	$(CXX) $(CXXFLAGS) -Isrc -o $@ $(SRC) tests/gamecheck.cpp

$(SELF): $(SRC) $(TESTLIB) tests/selfcheck.cpp $(HDR) $(TESTHDR)
	$(CXX) $(CXXFLAGS) -Isrc -o $@ $(SRC) $(TESTLIB) tests/selfcheck.cpp

# Unit tests (section 11 of RULES.md, rule examples, notation), the
# self-consistency checks (random games and positions, slow generator) and
# the game rules (section 9, random player). No Lean needed.
test: $(BIN) $(UNIT) $(SELF) $(GAME)
	./$(UNIT)
	./$(SELF)
	./$(GAME)

# Comparison with the Lean model on its 53,045 sample positions and on
# replayed random games. Needs lean/.lake/build/bin/maka-lean (lean/build.sh).
leancheck: $(BIN)
	python3 tests/leancheck.py

# Longer self-consistency run. Usage: make selfcheck-long SEED=7
SEED ?= 1
selfcheck-long: $(SELF)
	./$(SELF) --seed $(SEED) --games 100 --scatter 20000

clean:
	rm -f $(BIN) $(UNIT) $(SELF) $(GAME)

.PHONY: all test leancheck selfcheck-long clean
