# Copyright (C) 2026 René Rebe <rene@exactco.de>
# SPDX-License-Identifier: GPL-2.0-only

RIVR ?= rivr
TARGET ?= $(shell "$(RIVR)" --host-target)
RUNNER ?=
RIVRFLAGS ?= -O2
OUT := objs/$(TARGET)
SOLVER := picosat/solver.rv picosat/runtime.rv

.PHONY: all test clean
all: $(OUT)/picosat

$(OUT):
	mkdir -p "$@"

$(OUT)/picosat: picosat.rv $(SOLVER) | $(OUT)
	"$(RIVR)" --target $(TARGET) $(RIVRFLAGS) $< -o "$@"

$(OUT)/api: tests/api.rv $(SOLVER) | $(OUT)
	"$(RIVR)" --target $(TARGET) $(RIVRFLAGS) -I . $< -o "$@"

test: $(OUT)/picosat $(OUT)/api
	$(RUNNER) $(OUT)/api > "$(OUT)/api.out"
	diff -u tests/api.expect "$(OUT)/api.out"
	sh tests/cli.sh "$(OUT)/picosat" "$(RUNNER)" > "$(OUT)/cli.out" 2>&1
	diff -u tests/cli.expect "$(OUT)/cli.out"
	@echo "PicoSAT CLI and incremental API passed ($(TARGET))"

clean:
	rm -rf objs
