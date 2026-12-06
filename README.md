# 5-Stage Pipelined MIPS Processor

## Project Overview
This project implements a simplified 5-stage pipelined MIPS processor using Verilog HDL.

## Pipeline Stages
1. **IF – Instruction Fetch**
2. **ID – Instruction Decode**
3. **EX – Execute**
4. **MEM – Memory Access**
5. **WB – Write Back**

## Features
- 5-stage pipelined architecture
- ALU operations
- Register file
- Instruction and data memory
- Data forwarding signals
- Pipeline stall signal
- Testbench-based simulation

## Tools Used
- Verilog HDL
- Visual Studio Code
- Icarus Verilog
- GTKWave

## Project Files
- `mips_top.v` – Processor design
- `mips_tb.v` – Testbench
- `mips.vcd` – Simulation waveform data
- `mips_waveform.png` – Waveform screenshot

## Simulation Results
The simulation completed successfully.

| Register | Result |
|---|---:|
| R1 | 10 |
| R2 | 5 |
| R3 | 15 |
| R4 | -5 |
| R5 | 15 |
| R6 | 25 |
| R7 | 0 |
| R8 | 15 |
| Memory[0] | 15 |

## Conclusion
A simplified 5-stage pipelined MIPS processor was implemented and simulated using Verilog HDL. The testbench displayed the register and memory results successfully.