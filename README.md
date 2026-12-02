# Advent of Code 2026 in Structured Text on a PLC

Solutions for [Advent of Code 2026](https://adventofcode.com/2026) written in **IEC 61131-3 Structured Text** and run on a real industrial controller: a **WAGO Compact Controller 100 (CC100)**.

The goal is simple: see how far a PLC and ST get before the puzzles win.

- **Hardware:** WAGO CC100, firmware 32 (a PFC300 or EC300 is on standby if the CC100 runs out of steam)
- **IDE:** CODESYS V3.5 SP22
- **Libraries:** WAGO libraries where reasonable (WagoAppFileDir, WagoAppString), own code where nothing fits or 64-bit integers are needed

This repo contains the source as plain `.st` text files so it can be read on GitHub.
The complete CODESYS project, versioned with CODESYS Git, is in
[aoc2026-codesys-project](https://github.com/Rikardagren/aoc2026-codesys-project).

## Progress

| Day | Title | Part 1 | Part 2 | Runtime (CC100) | Approach |
|----:|-------|:------:|:------:|----------------:|----------|
| 1 | Dusty Shed | ⭐ | ⭐ | 9 ms¹ | Sort + count runs, keep top/bottom three |
| 2 | Fulminating Farmland | ⭐ | ⭐ | 0.82 ms | Modular distance on a 6-colour cycle; part 2 greedy with colour counts. **Also solved in ladder**, see below |

Runtime is the pure computation time of the solver (`lrCpuMs`).
¹ Measured before `lrCpuMs` existed: wall-clock time with 1 ms resolution.

## Structure

```
src/
├─ PRG_Runner.st              Runs a selected day: loads input, calls the solver, checks example answers
├─ Common/
│  ├─ FB_SolverBase.st        Abstract base: Parse() -> SolvePart1() -> SolvePart2()
│  ├─ FB_InputFile.st         Reads a whole file into a 256 KiB byte buffer (WagoAppFileDir)
│  ├─ FB_TextReader.st        Cursor-based parser: NextInt, ReadLine, ReadWord, Peek, SkipLine, ...
│  ├─ FB_Grid.st              Modifiable 2D character grid
│  ├─ FUN_SortLint.st         Non-recursive heapsort for LINT arrays
│  └─ FUN_SortLintSiftDown.st
└─ Days/
   ├─ Day01/FB_Day01.st
   └─ Day02/
      ├─ FB_Day02.st
      └─ FB_Day02_LD.xml      Ladder version (PLCopenXML, import into CODESYS)
tools/
└─ ladder/                    Python generator for the ladder PLCopenXML
```

Each day is a function block extending `FB_SolverBase` with three methods:

- `Parse()` reads the input into the day's own data structures,
- `SolvePart1()` is left untouched once part 1 is accepted,
- `SolvePart2()` is added when part 2 unlocks.

`ExampleAnswers(iExample)` holds the expected results for every example in the puzzle text, so the runner can verify a solution against all of them before running the real input. No answers are computed outside the PLC.

## Running it

1. Upload `dayNN.txt` (your input) and the examples (`dayNN_example.txt`, `dayNN_example2.txt`, ...) to `PlcLogic/aoc/` on the controller.
2. In online mode, set `PRG_Runner.iDay`, `PRG_Runner.xExample` and `PRG_Runner.iExample`, then write `PRG_Runner.xRun := TRUE`.
3. Read `lPart1`, `lPart2`, `tElapsed`, `xExampleOk1`/`xExampleOk2` and `sStatus`.

`PRG_Runner` runs in its own task (cyclic 100 ms, low priority, **watchdog disabled**), so a slow solution can't trip the watchdog or disturb the main task.

Puzzle inputs and puzzle texts are **not** included, as requested by the Advent of Code author.

## Ladder (LD) edition

Some days are also solved in **genuine ladder logic**: no jumps, no loops, no ST. Ladder has no loops, so the
function block does **one step per PLC cycle**, the way a PLC is meant to work, and keeps its state between cycles.

**Day 2 in ladder** (`FB_Day02_LD`, 28 networks):

| Networks | Phase | What happens each PLC cycle |
|---|---|---|
| 1 | Start | `xStart` clears everything through a chain of `MOVE` boxes; set coils enter the scan phase |
| 2–13 | Scan + part 1 | One character per cycle: six `EQ` networks map the letter to a colour, `ADD` → `SUB` → `MOD` gives the distance (0 becomes 6), accumulate, count colours for part 2 |
| 14–28 | Part 2 | One instruction per cycle: six candidate colours in order of distance, six `GT` networks check availability, then a classic **interlock chain** of negated contacts picks the best one |

Measured on the CC100 with the real input, `SolverTask` at 1 ms:

| | ST | Ladder |
|---|---|---|
| Model | everything in one call | one character / instruction per PLC cycle |
| Wall-clock time | 1 ms | 1.85 s (1 821 PLC cycles) |
| **Computation time** | **0.82 ms** | **17.2 ms** (about 9.4 µs per cycle) |
| Size | 3 methods | 28 networks |

The wall-clock time is almost entirely waiting for the next cycle. In pure computation, ladder is about 20 times
slower than ST: every cycle evaluates all 28 networks (also those of the inactive phase), all six `EQ` boxes test
every character where ST uses one `CASE`, and all six part-2 candidates are recomputed every cycle where ST stops
at the first available one.

Both versions give the same, accepted answers and pass the same eight puzzle examples.

**How it's made.** The CODESYS MCP server can't edit ladder (yet), so the networks are written as
[PLCopenXML](https://www.plcopen.org/) by a small Python generator in `tools/ladder/` and imported with
*Project → Import PLCopenXML* (select *Application* as the target). The XML dialect was calibrated against a
ladder sample exported from CODESYS V3.5 SP22: element positions can all be zero, CODESYS lays out the rungs itself.

**Running it.** Set `PRG_Runner.xLadder := TRUE` and run as usual. `udiLadderCycles` shows how many PLC cycles
the run took. `lrCpuMs` is the pure computation time (sum of all solver calls, measured with the nanosecond
clock `SysTimeGetNs`), `tElapsed` the wall-clock time.

## Lessons learned (so far)

- **255-character strings.** The standard string functions stop at 255 characters. The input is therefore read into a byte buffer and parsed byte by byte with `FB_TextReader`.
- **File paths on the CC100.** The runtime only allows file access below `FilePath=/home/codesys` (see `/etc/codesys3.d/RtsCore.cfg`). `/home/codesys` is a symlink to `/home/codesys_root`, but the symlinked path is rejected, and relative paths in WagoAppFileDir resolve against a different working directory. WAGO's `HOME://` prefix (`HOME://PlcLogic/aoc/`) works and is portable across WAGO controllers.
- **No hash maps.** Counting is done by sorting and counting runs. The OSCAT `_ARRAY_SORT` only sorts `REAL`, which loses precision for integers above 2^24, so there is an own `LINT` heapsort.
- **Abstract FBs and methods** in CODESYS make it easy to give every day the same interface, so the runner selects a solver through a `POINTER TO FB_SolverBase`.

## Author

Rikard Ågren, with help from Claude (Anthropic), who wrote most of the code via the CODESYS MCP server.
