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
| 1 | Dusty Shed | ⭐ | ⭐ | 9 ms | Sort + count runs, keep top/bottom three |
| 2 | Fulminating Farmland | ⭐ | ⭐ | 1 ms | Modular distance on a 6-colour cycle; part 2 greedy with colour counts |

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
   └─ Day02/FB_Day02.st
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

## Lessons learned (so far)

- **255-character strings.** The standard string functions stop at 255 characters. The input is therefore read into a byte buffer and parsed byte by byte with `FB_TextReader`.
- **File paths on the CC100.** The runtime only allows file access below `FilePath=/home/codesys` (see `/etc/codesys3.d/RtsCore.cfg`). `/home/codesys` is a symlink to `/home/codesys_root`, but the symlinked path is rejected, and relative paths in WagoAppFileDir resolve against a different working directory. WAGO's `HOME://` prefix (`HOME://PlcLogic/aoc/`) works and is portable across WAGO controllers.
- **No hash maps.** Counting is done by sorting and counting runs. The OSCAT `_ARRAY_SORT` only sorts `REAL`, which loses precision for integers above 2^24, so there is an own `LINT` heapsort.
- **Abstract FBs and methods** in CODESYS make it easy to give every day the same interface, so the runner selects a solver through a `POINTER TO FB_SolverBase`.

## Author

Rikard Ågren, with help from Claude (Anthropic), who wrote most of the code via the CODESYS MCP server.
