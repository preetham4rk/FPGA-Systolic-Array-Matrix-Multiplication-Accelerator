# FPGA-Based Systolic Array Accelerator for Matrix Multiplication

A parameterized, pipelined **Output-Stationary Systolic Array** accelerator for $N \times N$ signed matrix multiplication, implemented in Verilog/SystemVerilog with a self-checking verification suite, Python reference model, and Vivado synthesis scripts.

## Architecture Overview

```
          B[0]  B[1]  B[2]
           |     |     |
A[0] ---> [PE]--[PE]--[PE]
           |     |     |
A[1] ---> [PE]--[PE]--[PE]
           |     |     |
A[2] ---> [PE]--[PE]--[PE]
```

### RTL Modules (`rtl/`)
| Module | Responsibility |
| :--- | :--- |
| `processing_element.v` | Signed MAC unit with optional 1-stage multiplier pipeline (`PIPE_STAGE`) |
| `systolic_array.v` | Parameterized $N \times N$ PE grid |
| `input_buffer.v` | Latches input matrices $A$ and $B$ |
| `data_controller.v` | Streams skewed $A$ and $B$ elements into the array |
| `control_fsm.v` | `IDLE` $\rightarrow$ `COMPUTE` $\rightarrow$ `DONE` execution controller |
| `output_buffer.v` | Captures resulting matrix $C$ |
| `matrix_accelerator_top.v` | Top-level accelerator wrapper |
| `sequential_mac.v` | Baseline single-MAC sequential multiplier for benchmarking |

### Verification & Scripts (`tb/`, `scripts/`)
- `tb/tb_pe.sv`: Unit testbench for `processing_element`
- `tb/tb_systolic_array.sv`: $3 \times 3$ systolic array testbench
- `tb/tb_top.sv`: End-to-end top-level accelerator testbench
- `scripts/ref_matmul.py`: Python reference model & cycle-count benchmark
- `scripts/vivado_synth.tcl`: Vivado batch synthesis & utilization/timing report generator

## Running Simulation & Benchmarks
```bash
# Python reference & cycle comparison
python scripts/ref_matmul.py

# Vivado synthesis & bitstream (requires Xilinx Vivado)
vivado -mode batch -source scripts/vivado_synth.tcl
```

## Benchmark Comparison (Basys-3 `xc7a35tcpg236-1`)
> **Note:** All rows below are **Post-Route** (`opt_design` $\rightarrow$ `place_design` $\rightarrow$ `route_design`) results from Vivado 2023.2.

| Configuration | Stage | Cycles | LUTs | FFs | DSPs | $F_{\text{max}}$ (MHz) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| `sequential_mac` ($3\times3$ Baseline) | Post-Route | 27 | 190 (0.91%) | 328 (0.79%) | 2 | 102.21 |
| `systolic_array` $2\times 2$ (`PIPE=0`) | Post-Route | 4 | 176 (0.85%) | 332 (0.80%) | 4 | 107.50 |
| `systolic_array` $3\times 3$ (`PIPE=0`) | Post-Route | 7 | 592 (2.85%) | 782 (1.88%) | 9 | 101.44 |
| `systolic_array` $3\times 3$ (`PIPE=1`) | Post-Route | 8 | 742 (3.57%) | 1074 (2.58%) | 9 | 100.62 |
| `systolic_array` $3\times 3$ (`PIPE=1`, UART Top) | **Post-Route** | 8 | 732 (3.52%) | 1216 (2.92%) | 9 | 106.25 |
| `systolic_array` $4\times 4$ (`PIPE=0`) | Post-Route | 10 | 738 (3.55%) | 1423 (3.42%) | 16 | 104.98 |

## MicroBlaze SoC Integration (`sw/`, `scripts/vivado_microblaze_bd.tcl`)
- [`scripts/vivado_microblaze_bd.tcl`](scripts/vivado_microblaze_bd.tcl): Vivado IP Integrator script that instantiates **MicroBlaze** + `axi_interconnect` + `axi_systolic_wrapper` mapped at `0x44A00000`.
- `sw/systolic_driver.h` & `sw/main.c`: Bare-metal C driver for MicroBlaze/Vitis to load matrices, trigger `start`, poll `done`, and read results from `0x44A00000`.

