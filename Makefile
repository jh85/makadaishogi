CXX ?= g++
CXXFLAGS ?= -std=c++17 -O2 -Wall -Wextra -Wpedantic

SRC := src/types.cpp src/position.cpp src/notation.cpp src/movegen.cpp src/game.cpp
HDR := src/types.h src/position.h src/notation.h src/movegen.h src/game.h
BIN := maka
UNIT := tests/unit_tests
SELF := tests/selfcheck
TESTLIB := tests/slow_movegen.cpp
TESTHDR := tests/slow_movegen.h tests/check.h tests/positions.h

all: $(BIN)

$(BIN): $(SRC) src/main.cpp $(HDR)
	$(CXX) $(CXXFLAGS) -o $@ $(SRC) src/main.cpp

$(UNIT): $(SRC) $(TESTLIB) tests/unit_tests.cpp $(HDR) $(TESTHDR)
	$(CXX) $(CXXFLAGS) -Isrc -o $@ $(SRC) $(TESTLIB) tests/unit_tests.cpp

$(SELF): $(SRC) $(TESTLIB) tests/selfcheck.cpp $(HDR) $(TESTHDR)
	$(CXX) $(CXXFLAGS) -Isrc -o $@ $(SRC) $(TESTLIB) tests/selfcheck.cpp

# Unit tests (section 11 of RULES.md, rule examples, notation) and the
# self-consistency checks (random games and positions, slow generator).
test: $(BIN) $(UNIT) $(SELF)
	./$(UNIT)
	./$(SELF)

# Longer self-consistency run. Usage: make selfcheck-long SEED=7
SEED ?= 1
selfcheck-long: $(SELF)
	./$(SELF) --seed $(SEED) --games 100 --scatter 20000

clean:
	rm -f $(BIN) $(UNIT) $(SELF)

.PHONY: all test selfcheck-long clean
