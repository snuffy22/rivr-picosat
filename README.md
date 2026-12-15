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

## License

The rivr port is licensed under [GPL-2.0-only](COPYING). The original
[PicoSAT MIT notice](picosat/LICENSE) is preserved with the solver.
