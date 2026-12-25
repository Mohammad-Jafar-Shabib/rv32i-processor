# RV32I Processor — Computer Architecture & Organization (401331)

Team RISC-V · Fall 2026/2027 · Project weight: 20% of course grade

**Team:** Mohammad Shabib · Raad Hammad

Design, implementation (Verilog), and verification of a 32-bit RISC-V (RV32I
base subset) processor, culminating in benchmark execution and performance
analysis. See `docs/Phase1_Proposal.docx` for the architectural plan and
`docs/ISA_Spec.docx` for the complete instruction set specification.

## Repository layout

```
riscv-cpu/
├── docs/                 # Phase deliverables
│   ├── Phase1_Proposal.docx
│   ├── ISA_Spec.docx
│   ├── Phase2_Report.docx / .pdf
│   └── figures/          # Report figures and the script that draws them
├── sim/                  # Verilog source + testbenches
│   ├── top.v             # Single-cycle processor (datapath and next-PC logic)
│   ├── alu.v  regfile.v  control.v  imm_gen.v  imem.v  dmem.v
│   ├── tb_phase1.v       # Phase 1 smoke test (reset, sequential PC)
│   ├── tb_alu.v  tb_regfile.v  tb_control.v   # Module testbenches
│   ├── tb_trap.v         # Illegal instructions, bad accesses, EBREAK, FENCE
│   └── tb_cpu.v          # Runs a program; writes trace, waveform and final state
├── asm/                  # Test programs: smoke, alu_ops, load_store, branches, fibonacci
└── run_tests.sh          # Runs everything and compares each program with RARS
```

## Toolchain setup (Ubuntu/Debian)

```bash
sudo apt install -y iverilog      # Icarus Verilog (simulation)
sudo apt install -y default-jre   # Java runtime, for RARS
# RARS 1.6 (golden reference simulator):
wget https://github.com/TheThirdOne/rars/releases/download/v1.6/rars1_6.jar
```

## How to run

**All tests:**

```bash
./run_tests.sh                               # expects rars1_6.jar in the repo root
RARS_JAR=/path/to/rars1_6.jar ./run_tests.sh # or anywhere else
# Expected last line: ALL TESTS PASSED
```

For each program in `asm/`, the script compares console output, instruction
count, registers x1-x31 and all of data RAM with RARS. Results go to `work/`:
`<name>.trace.txt` is the instruction trace and `<name>.vcd` the waveform
(open it with GTKWave).

**One module testbench:**

```bash
iverilog -g2005 -o tb_alu.vvp sim/tb_alu.v sim/alu.v && vvp tb_alu.vvp
```

**Memory map:** instruction RAM 0x0000-0x0FFF, data RAM 0x2000-0x3FFF. This is
the RARS "Compact, Text at Address 0" configuration; select it when running a
program in the RARS GUI.

## Phase roadmap

| Phase | Due | Status | Deliverables |
|-------|-----|--------|--------------|
| 1 — Spec & setup | Wk 4 | done | Proposal, ISA spec, testbench, toolchain |
| 2 — Datapath | Wk 7 | done | ALU, register file, control unit, single-cycle datapath |
| 3 — Cache & pipeline | Wk 10 | — | Direct-mapped cache, 5-stage pipeline, hazard/forwarding |
| 4 — Benchmarks & defense | Wk 13 | — | Sort/Fib/matrix-mul runs, CPI & miss-rate analysis, IEEE report, demo video |

Oral defense: Week 14.
