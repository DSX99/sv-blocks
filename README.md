This is a repo for basic primitives in SystemVerilog, that are tested, optimized, and well measured. Mostly I am doing this to improve my skills in writing good RTL, but also because in process of work on different projects I noticed that I am redoing some blocks, because in previous projects I over-specialized them, whether through interfaces, control, or using vendor IP blocks. Through this repo I want to create a habit of writing good code and create blocks to not do work twice. Also I hope to learn new tools, as unfortunately I never used SV coverage or proper formal verification. All blocks are done with AXI4-Stream.

Overall this is an open repo, so if you may need it you can reuse it.

### Structure
└── /"General family of blocks"             #FIFOs, Arithmetic, IO, ...
    └── /"Specific block"                   #
        └── /src                            #
        └── /verif                          #
        └── Makefile                        # includes scripts to run verification, has fast and full macros
        └── readme.md                       # Block specification and its measurements in LUTs and kGE

### Toolchain
- Simulation - Verilator with cocotb for simpler testing
- Formal verification - SymbiYosys
- FPGA synthesis - Xilinx with Digilent Arty A7-100T as a board
- ASIC synthesis - yosys with Nangate45

### Measurements
- LUTs
- kGE
- Max freq
- Cycles per operation, or other measurement that can characterize speed
- Numerical stability (where applicable)

### List of blocks

- **FIFOs**
    - [ ] sync
    - [ ] async
    - [ ] tagged
    - [ ] many input
    - [ ] ...
- **Arithmetic**
    - [ ] Karatsuba multiplier
    - [ ] bitwise multiplier
    - [ ] n-radix multiplier
    - [ ] n-radix divider
    - [ ] Multiply-And-Accumulate
    - [ ] matrix operations
    - [ ] CORDIC
    - [ ] complex multiplication
    - [ ] PWL approximation
    - [ ] Square root approximation
- **Counters** 
    - [ ] fractional
    - [ ] decimated
- **IP blocks for DSP**
    - [ ] FFT radix-4
    - [ ] Goertzel FFT
- **IO blocks**
    - [ ] ULPI-USB
    - [ ] Ethernet
    - [ ] UART
    - [ ] SPI