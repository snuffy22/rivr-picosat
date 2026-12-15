#!/bin/sh
# rivr - cases for picosat.rv, recorded with PicoSAT 965 (--trace)
# Copyright (C) 2026 René Rebe <rene@exactco.de>
# SPDX-License-Identifier: GPL-2.0-only
set -eu
export LC_ALL=C
prog=$1
runner=${2:-}
d=$(mktemp -d "$(dirname "$prog")/cli.XXXXXXXX")
trap 'rm -rf "$d"' EXIT
trap 'exit 1' HUP INT TERM

run() {
	printf '== %s\n' "$1"
	shift
	status=0
	${runner:+"$runner"} "$prog" "$@" < "$d/in" || status=$?
	echo "-- exit $status"
}

cat > "$d/in" <<'EOF'
c an implication chain
p cnf 4 3
-1 2 0 -2
3 0
c clause with a repeated literal
3 3 4 0
EOF
run "version" --version
run "propagate assumptions" -a 1 -a -4
run "failed assumptions" -a 4 -a 1 -a -3 -A "$d/failed"
cat "$d/failed"
run "print formula" -p -a 1
run "partial assignment" --partial
run "decision limit" --plain -l 0
run "propagation limit" -P 0

printf 'p cnf 3 2\n1 2 0\n-1 3 0\n' > "$d/in"
run "enumerate and block solutions" --all -i 3 -s 42 "$d/in"
run "enumerate with an assumption" --all -n -a 1
run "redirect assignment" -o "$d/model" -a -1 -a -3
cat "$d/model"

# Force multi-byte clause indices in the proof while keeping the core small.
awk 'BEGIN {
	print "p cnf 4 68"
	for (i = 0; i < 64; i++)
		print "3 4 0"
	print "1 2 0\n-1 2 0\n1 -2 0\n-1 -2 0"
}' > "$d/in"

run "learned clauses and core" --plain -t "$d/t" -T "$d/T" -r "$d/r" -c "$d/c" -V "$d/V"
cat "$d/t" "$d/T"
awk 'NR == 1 { print $1, $2, $3, length; next } 1' "$d/r"
cat "$d/c" "$d/V"
run "incremental proof" -R "$d/R"
awk 'NR == 1 { print $1, $2, $3, length; next } 1' "$d/R"

# Four pigeons, three holes.
awk 'BEGIN {
	print "p cnf 12 22"
	for (i = 1; i <= 12; i += 3)
		print i, i + 1, i + 2, 0
	for (i = 1; i <= 12; i++)
		for (j = i + 3; j <= 12; j += 3)
			print -i, -j, 0
}' > "$d/in"

run "backtracking" --plain

printf 'p cnf 1 2\n1 0\n-1 50 0\n' > "$d/in"
run "variable out of range"
run "grow literal storage" -f
printf 'p cnf 2 1\n1 -2\n' > "$d/in"
run "missing terminator"
printf 'p cnf 0 1\n0\n' > "$d/in"
run "empty clause"
printf 'p cnf 0 0\n' > "$d/in"
run "empty formula"
