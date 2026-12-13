
### Overview
Synchronous FIFO. Follows AXI-Stream protocol with slave side (s_\*) acting as an input and master side (m_\*) being an output of FIFO. 

### Parameters

- W
datawidth, supports any value, but for inference of BRAM should be <=72
- DEPTH
depth of FIFO, actual depth is +1 to due to buffer on output side. Unsure how BRAM inference happens and is there upper limit on DEPTH
- TYPE
accepts "CIRCULAR" and "LINEAR-SHIFT", former being standard start_/end_pointer based design, and latter being linear shift register array, which should save some space for cases without BRAM, more on it in Notes below. Measurements are to be done.

### Characteristics

For 32bit data width and 1024 FIFO depth CIRCULAR

Slice LUTs*             |     31
Slice Registers         |     23
Unique Control Sets     |     3
RAMB36E1 only           |     1

at 100MHz (10ns) synthesized in out_of_context without pnr
WNS(ns)                 | 5.474

Power use               | 0.088 at Medium confidence level


For 32bit data width and 1024 FIFO depth LINEAR-SHIFT

Slice LUTs*             |     29587
Slice Registers         |     32850
Unique Control Sets     |     1025
RAMB36E1 only           |     0

at 100MHz (10ns) synthesized in out_of_context without pnr
WNS(ns)                 | 4.898

Power use               | 0.480 at Medium confidence level


For 32bit data width and 8 FIFO depth CIRCULAR

Slice LUTs*             |     36
  LUT as Logic              |   12
  LUT as Memory             |   24
Slice Registers         |     41
Unique Control Sets     |     5
RAMB36E1 only           |     0

at 100MHz (10ns) synthesized in out_of_context without pnr
WNS(ns)                 | 6.548

Power use               | 0.085 at Medium confidence level


For 32bit data width and 8 FIFO depth LINEAR-SHIFT

Slice LUTs*             |     167
Slice Registers         |     260
Unique Control Sets     |     9
RAMB36E1 only           |     0

at 100MHz (10ns) synthesized in out_of_context without pnr
WNS(ns)                 | 7.347

Power use               | 0.088 at Medium confidence level


### Notes

I wanted to test different architectures, circular and linear-shift. I hope the latter will require less LUTs than former due to only one MUX. It should work only for small sizes, as for bigger sizes inferred BRAM will cover all needs. Also linear-shift should take more dynamic power, but this requires power consumption estimation which is not currently done. Later here the section with comparison of two archs will appear.

Turns out in LUTs when they transform to LUTRAM they still more effetive than direct registers. Possibly the no reset of memory will allow to also infer LUTRAM in LINEAR-SHIFT, which will allow it to win few more LUTs.

Also quite expectedly power usage is over the roof on big sizes of LINEAR-SHIFT. Maybe SAIF will give more accurate data, as I suspected that even in lower sizes LINEAR-SHIFT will take more power than CIRCULAR. 