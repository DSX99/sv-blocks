module sync_fifo #(
  // width of data
  parameter W = 32,
  // FIFO depth, is full depth for LINEAR-SHIFT, but in CIRCULAR actual depth is DEPTH+1 due to output buffer, so that BRAM/SRAM can be inferred. 
  parameter DEPTH = 8,
  // I wanted to test different types of FIFOs particularly this linear reg shift compared to standard
  // circular buffer. circular buffer should map to BRAM and SRAM, so it wins for bigger sizes, but in ASICs
  // in lower size i believe linear shift should win in area.
  // Viable options: "CIRCULAR", "LINEAR-SHIFT", ... (if i want to test some more ideas)
  parameter TYPE = "CIRCULAR",

  /* verilator lint_off UNUSEDPARAM */

  // Unused, currently

  // almost_full and almost_empty with parametrized limits as ALMOST_FULL and ALMOST_EMPTY, 0 turns off.
  parameter ALMOST_FULL = 6,
  parameter ALMOST_EMPTY = 6
  /* verilator lint_on UNUSEDPARAM */
)(
  input logic clk,
  input logic rst_n,

  input logic [W-1:0]   s_axis_tdata,
  input logic           s_axis_tvalid,
  output logic          s_axis_tready,

  output logic [W-1:0]  m_axis_tdata,
  output logic          m_axis_tvalid,
  input logic           m_axis_tready,

  output logic          full,
  output logic          empty
);
generate

/* verilator lint_off WIDTHEXPAND */
  if(TYPE == "LINEAR-SHIFT") begin : gen_linear_shift
/* verilator lint_on WIDTHEXPAND */

    logic [W-1:0] memory [DEPTH];

    localparam LOG_D = $clog2(DEPTH);
    logic [LOG_D:0] level;

    assign s_axis_tready = ~full;
    assign m_axis_tvalid = ~empty;

    assign full = level == (LOG_D+1)'(DEPTH);
    assign empty = level == 0;

    always_comb begin
      m_axis_tdata = memory[0];
    end

    always_ff @(posedge clk or negedge rst_n) begin
      if(!rst_n) begin
        for(int i=0; i<DEPTH; i++) memory[i] <= '0; // can reset because no inference of BRAM
        level <= 0;
      end else begin
        if(s_axis_tready && s_axis_tvalid) begin      // if we inputting
          if(m_axis_tready && m_axis_tvalid) begin  // and outputiing
            for(int i=0; i<DEPTH-1; i++) memory[i] <= memory[i+1];
            memory[level[LOG_D-1:0]-1] <= s_axis_tdata;
          end else begin                      // and not outputting
            memory[level[LOG_D-1:0]] <= s_axis_tdata;
            level <= level + 1;
          end
        end else if(m_axis_tready && m_axis_tvalid) begin //only output
          for(int i=0; i<DEPTH-1; i++) memory[i] <= memory[i+1];
          level <= level - 1;
          memory[DEPTH-1] <= '0;
        end
      end
    end
/* verilator lint_off WIDTHEXPAND */
  end else if(TYPE == "CIRCULAR") begin : gen_circular
/* verilator lint_on WIDTHEXPAND */
  logic [W-1:0] memory [DEPTH];
  
  localparam LOG_D = $clog2(DEPTH);
  logic [LOG_D:0] wpoint, rpoint;

  wire ram_empty = (wpoint == rpoint);
  assign empty = ram_empty && !m_axis_tvalid;
  assign full = (wpoint[LOG_D-1:0] == rpoint[LOG_D-1:0]) && (wpoint[LOG_D] != rpoint[LOG_D]); 

  assign s_axis_tready = !full;

  wire mem_we = s_axis_tready && s_axis_tvalid;
  wire mem_re = !ram_empty && (!m_axis_tvalid || m_axis_tready);

  always_ff @(posedge clk or negedge rst_n) begin
    if(rst_n == 0) begin
      wpoint <= 0;
      rpoint <= 0;
      m_axis_tvalid <= 0;
    end else begin
      if(mem_we) wpoint <= wpoint + 1;
      if(mem_re) begin
        rpoint <= rpoint + 1;
        m_axis_tvalid <= 1;
      end else if (m_axis_tready && m_axis_tvalid) begin
        m_axis_tvalid <= 0;
      end
    end
  end

  always_ff @(posedge clk) begin //turns out the 'or negedge rst_n' was prohibiting inference of BRAM, so now it is in separate always_ff
    if(mem_we) memory[wpoint[LOG_D-1:0]] <= s_axis_tdata;
    if(mem_re) m_axis_tdata <= memory[rpoint[LOG_D-1:0]];
  end

  end else begin :gen_error
    $error("wrong type of FIFO");
  end

endgenerate


endmodule :sync_fifo
