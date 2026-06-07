# Prova Finale — Reti Logiche (A.A. 2023/2024)

**Politecnico di Milano** — Bachelor's Degree in Computer Science and Engineering  
**Student:** Carmine Pacilio — ID 10696566  
**Course:** Reti Logiche (Logic Networks)  
**Tool:** Xilinx Vivado (VHDL / behavioral simulation + post-synthesis)

---

## Project Overview

Design and implementation of a synchronous digital component in VHDL that processes a sequence of K words stored in RAM, computes a **credibility score** for each word, and writes the result back to memory.

The component interfaces with an external RAM through a standard read/write bus.

### Algorithm

For each word W at address `i_add + n` in the input sequence:

| Word value | Written word | Credibility |
|------------|-------------|-------------|
| W ≠ 0 | W | 31 |
| W = 0 | last valid word seen | previous credibility − 1 (min 0) |

The result pairs `(word, credibility)` are written to memory starting at `i_add`, interleaved as `[W₀, C₀, W₁, C₁, …, W_{K-1}, C_{K-1}]`.

### Entity Interface

```vhdl
entity project_reti_logiche is
    port(
        i_clk   : in  std_logic;                       -- 50 MHz clock (20 ns period)
        i_rst   : in  std_logic;                       -- synchronous reset (active high)
        i_start : in  std_logic;                       -- start signal
        i_add   : in  std_logic_vector(15 downto 0);   -- base address in RAM
        i_k     : in  std_logic_vector(9 downto 0);    -- sequence length (0–1023)

        o_done     : out std_logic;                    -- raised when processing is complete

        o_mem_addr : out std_logic_vector(15 downto 0);
        i_mem_data : in  std_logic_vector(7 downto 0);
        o_mem_data : out std_logic_vector(7 downto 0);
        o_mem_we   : out std_logic;
        o_mem_en   : out std_logic
    );
end project_reti_logiche;
```

---

## FSM Design

The component is implemented as a **Moore/Mealy hybrid FSM** with the following states:

```
RESET → IDLE → ASK_WORD → READ_WORD → COMPUTE → WRITE_W → WRITE_C
                 ↑___________________________________|  (loop while K > 0)
                                                      → DONE → IDLE
```

| State | Description |
|-------|-------------|
| `RESET` | Waits for `i_rst` to go low |
| `IDLE` | Waits for `i_start`; latches `i_add` and `i_k` |
| `ASK_WORD` | Asserts `o_mem_en`, puts current address on `o_mem_addr` |
| `READ_WORD` | Waits one cycle for RAM read latency |
| `COMPUTE` | Evaluates the word and prepares `(word, credibility)` outputs |
| `WRITE_W` | Writes the word to memory |
| `WRITE_C` | Writes the credibility to memory; decrements K; loops or goes to DONE |
| `DONE` | Holds `o_done = '1'` until `i_start` goes low; resets internal state |

### Internal Registers

| Register | Width | Purpose |
|----------|-------|---------|
| `add_reg` | 16-bit | Current RAM address pointer |
| `k_reg` | 10-bit | Remaining words to process |
| `lwrd_reg` | 8-bit | Last valid (non-zero) word seen |
| `cred_reg` | 5-bit (0–31) | Current credibility score |

---

## Repository Structure

```
.
├── 10696566.vhd                        # Main VHDL source (top-level entity)
├── 10696566.pdf                        # Project report
├── schematic.pdf                       # RTL schematic (exported from Vivado)
├── prova_finale_reti_logiche.xpr       # Vivado project file
├── Makefile                            # Shortcuts for simulation and synthesis
├── script/
│   ├── sim_script.tcl                  # Behavioral simulation script
│   ├── synth_script.tcl                # Synthesis script
│   └── post_synth_script.tcl           # Post-synthesis functional simulation script
└── prova_finale_reti_logiche.srcs/
    ├── sources_1/new/10696566.vhd      # VHDL source (Vivado managed copy)
    ├── constrs_1/new/timing.xdc        # Timing constraint (50 MHz clock)
    └── sim_1/                          # Testbenches
        ├── new/project_tb_6.vhd        # Custom testbench
        └── imports/                    # Official and extra testbenches (tb1–tb5, edge cases)
```

---

## How to Run

### Prerequisites

- [Xilinx Vivado](https://www.xilinx.com/support/download.html) (any recent version supporting VHDL-2008)

### Behavioral Simulation

```bash
make run-sim
```

### Synthesis

```bash
make synth
```

### Post-Synthesis Functional Simulation

```bash
make run-post-synth
```

> All three commands invoke Vivado in batch mode using the TCL scripts in `script/`.

---

## Test Coverage

The project was validated against multiple testbenches covering:

- Normal sequences with non-zero words
- Sequences containing zeros (credibility decay)
- Multiple consecutive runs (`i_start` toggled)
- Reset during read operation
- Start asserted during reset
- Empty sequences (`i_k = 0`)
- Edge cases at address boundaries

---

## Results

The design passed all provided testbenches under both behavioral and post-synthesis simulation.  
Full details, waveforms, and analysis are in the [project report](10696566.pdf).

---

## License

Academic project — Politecnico di Milano, 2023/2024.
