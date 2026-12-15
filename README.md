# PicoSAT 965 in rivr

A standalone source port of Armin Biere’s [PicoSAT 965](https://fmv.jku.at/picosat/)
SAT solver to [rivr](https://github.com/rxrbln/rivr). It includes the DIMACS
command line, incremental solver API, proof tracing and unsatisfiable core
extraction. The solver uses rivr’s standard library.

## Build on Linux

With `rivr` on your PATH, run `make`. To use a compiler built from source,
point `RIVR` at its executable. Keep the compiler next to its standard library
in the rivr checkout. The commands below assume a sibling checkout named
`rivr` and an x86-64 host.

```sh
make -C ../rivr
export RIVR="$PWD/../rivr/build/rivr"
make
objs/x86-64/picosat --version
```

Tested with [rivr 0a2f6dfa](https://github.com/rxrbln/rivr/commit/0a2f6dfa80e69249152bc6f6e01264f7e95cadd1).
The build places each target’s binaries under `objs/<target>/`.

## Solve a formula

Pass a DIMACS CNF file or pipe the formula to standard input. Here the first
clause sets variable 1 to true and the second makes variable 2 follow it.

```sh
printf 'p cnf 2 2\n1 0\n-1 2 0\n' | objs/x86-64/picosat
```

```text
s SATISFIABLE
v 1 2 0
```

The solver returns **10** for SAT, **20** for UNSAT and **0** for UNKNOWN.
A SAT or UNSAT result therefore gives the shell a nonzero exit status.
Use `-h` for all options, `-a <literal>` for an assumption, `--all` to
enumerate models or `-r proof.rup` to write a reverse unit propagation proof.
Compressed files require the corresponding external tools (`gunzip` or
`bzcat` for input, `gzip` for compressed trace output).

## Test

```sh
make test
make test TARGET=ppc RUNNER=qemu-ppc
```

The second command cross-compiles for 32-bit big-endian PowerPC and requires
QEMU user-mode emulation. The CLI tests compare output and exit statuses
against fixtures recorded with PicoSAT 965 built with `--trace`. They cover
models, failed assumptions, limits, cores, proofs and malformed input.
[The API test](tests/api.rv) shows how to import the solver, add clauses,
push and pop contexts, and query models and failed assumptions.

## Performance on x86-64

### Full suite against GCC -O2

Across 334 [SATLIB](https://www.cs.ubc.ca/~hoos/SATLIB/benchm.html) formulas,
the standalone rivr port took **124.236 seconds** on retest, **0.88% longer**
than the original PicoSAT 965 C solver’s recorded 123.152 seconds. The gap
is small relative to the variation between runs on this VM.

The table shows total wall time in seconds on an AMD Ryzen 9 7950X Linux VM.
GCC 14.2.0 and both rivr builds targeted baseline x86-64 (SSE2) with `-O2`.
Positive percentages mean the standalone port took longer than C. Percentages
use unrounded totals.

| SATLIB family | Cases | GCC | Initial rivr | rivr `0a2f6dfa` retest | Retest vs. GCC |
| --- | ---: | ---: | ---: | ---: | ---: |
| Blocks World | 7 | 0.208 | 0.228 | 0.193 | -7.42% |
| Bounded model checking | 13 | 4.571 | 5.172 | 4.434 | -3.01% |
| Graph coloring (flat200-479) | 100 | 0.885 | 0.892 | 0.847 | -4.22% |
| Parity (par16) | 10 | 0.406 | 0.421 | 0.366 | -9.78% |
| Pigeonhole (hole6–9) | 4 | 1.991 | 2.303 | 2.061 | +3.49% |
| Random 3-SAT (uf250-1065) | 100 | 27.364 | 28.452 | 27.371 | +0.03% |
| Random 3-UNSAT (uuf250-1065) | 100 | 87.728 | 91.521 | 88.964 | +1.41% |
| **Total** | **334** | **123.152** | **128.989** | **124.236** | **+0.88%** |

The GCC and initial rivr figures come from the original comparison. The
two solvers produced identical output on all 334 formulas. Both standalone
runs used the same executable built with [rivr 0a2f6dfa](https://github.com/rxrbln/rivr/commit/0a2f6dfa80e69249152bc6f6e01264f7e95cadd1)
and pinned to CPU 12. Each timing includes startup and DIMACS parsing.

The first standalone run took 126.698 seconds, including 7.509 seconds for
bounded model checking. That slowdown did not recur. On the retest those
13 inputs took 4.434 seconds of wall time and 4.428 seconds of CPU time.
The sibling CPU was busy for about 0.01 seconds during those solves. We
cannot tell whether another job interfered with the first run.

All 334 results agreed with C (230 SAT, 104 UNSAT). Each SAT model satisfied
every clause. The [original timings](benchmarks/satlib-x86-64.csv) and
[retest data](benchmarks/satlib-retest-x86-64.csv) give per-input times in
microseconds. The sibling activity and steal time columns use 10 ms ticks.
To reproduce the two random 3-SAT workloads, remove the `%`
line and everything after it from each file before running PicoSAT.

### Compiler history on 17 SATLIB formulas

On retest, [PR #27](https://github.com/rxrbln/rivr/pull/27) used **6.29% fewer
cycles** than the recorded run of its parent `0a2f6dfa`. Bounded model
checking (BMC) used 8.42% fewer cycles. Pigeonhole went from 1.54% above
the parent to 1.26% below it, so the direction of that change is uncertain.
The parent and `d8db5813` figures are from the original runs.

| rivr commit | BMC cycles (13) | Pigeonhole cycles (4) | Total cycles | Total instructions |
| --- | ---: | ---: | ---: | ---: |
| [d8db5813](https://github.com/rxrbln/rivr/commit/d8db5813a576aab7a8f27145bb78c456cfe48579) | 24.460 | 11.346 | 35.806 | 51.921 |
| [0a2f6dfa](https://github.com/rxrbln/rivr/commit/0a2f6dfa80e69249152bc6f6e01264f7e95cadd1) | 26.865 | 11.373 | 38.237 | 51.586 |
| [d266fce2](https://github.com/snuffy22/rivr/commit/d266fce25eff739c6dd7df99c69c54b2484b0df8) (PR #27) | 25.002 | 11.547 | 36.549 | 50.046 |
| `d266fce2` (retest) | 24.604 | 11.229 | 35.833 | 50.046 |

Counts are in **billions**. The [original counters](benchmarks/picosat-perf-x86-64.csv)
and [PR #27 retest](benchmarks/picosat-perf-d266fce2-retest.csv) use
`perf stat` in user mode, pinned to CPU 12, with one solve per input per run.
Rebuilding the same solver with each compiler at `-O2` and passing
`lib/sys/x86-64.rv` and `lib/std.rv` explicitly reproduced all three measured
executables byte for byte. The 334-case wall times above use the standalone
Makefile and cover rivr through `0a2f6dfa`.

## License

The rivr port is licensed under [GPL-2.0-only](COPYING). The original
[PicoSAT MIT notice](picosat/LICENSE) is preserved with the solver.
