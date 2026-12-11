module sync_fifo_formal #(
  parameter W = 32,
  parameter DEPTH = 8,
  parameter TYPE = "CIRCULAR"
)(
  input logic clk,
  input logic rst_n,
  input logic [W-1:0] s_axis_tdata,
  input logic s_axis_tvalid,
  input logic s_axis_tready,
  input logic [W-1:0] m_axis_tdata,
  input logic m_axis_tvalid,
  input logic m_axis_tready,
  input logic full,
  input logic empty
);
  localparam TOTAL_DEPTH = (TYPE == "CIRCULAR") ? (DEPTH + 1) : (TYPE == "LINEAR-SHIFT") ? DEPTH : 0;

  logic f_past_valid = 1'b0;
  logic was_full = 0, was_empty = 0;

  logic [5:0] word_idx_write = 0;
  logic [5:0] word_idx_read = 0;
  logic [5:0] idx_diff = 0;

  wire write_trig = s_axis_tvalid && s_axis_tready;
  wire read_trig = m_axis_tvalid && m_axis_tready;

  always_ff @(posedge clk) begin
    f_past_valid <= 1'b1;
    if(!rst_n) begin
      was_full <= 0;
      word_idx_write <= 0;
      word_idx_read <= 0;
    end else begin
      if(full) was_full <= 1;
      if(empty) was_empty <= 1;
      if(write_trig) word_idx_write <= word_idx_write + 1;
      if(read_trig) word_idx_read <= word_idx_read + 1;
    end
  end

  always @(posedge clk) begin
    if(f_past_valid && rst_n && $past(rst_n)) begin
      if($past(s_axis_tvalid && !s_axis_tready)) begin
        assume(s_axis_tvalid == 1);
        assume(s_axis_tdata  == $past(s_axis_tdata));
      end

      if($past(m_axis_tvalid && !m_axis_tready)) begin
        assert(m_axis_tvalid == 1);
        assert(m_axis_tdata == $past(m_axis_tdata));
      end

      if(full) assert(write_trig != 1);
      if(empty) assert(read_trig != 1);

    end
  end

  always_comb begin
    if(!f_past_valid) assume(rst_n == 0);
    else assume(rst_n == 1);

    idx_diff = word_idx_write - word_idx_read;  // in different variable to limit bits after substraction, cause
                                                // if word_idx_write overflows, for some cycles differnce may go in to 2's
                                                // complement negatives, this should prevent this

    assert ((idx_diff) <= TOTAL_DEPTH);
    if(idx_diff == TOTAL_DEPTH) assert(full == 1);
    else assert(full == 0);
    if(word_idx_write == word_idx_read) assert(empty == 1);
    else assert(empty == 0);

    assert(!(full && empty));
    cover(was_full && empty);
    cover(was_empty && full);
    cover(was_empty && was_full);
    cover(write_trig && read_trig);
  end

`ifdef SCOREBOARD
  localparam MAX_WORDS = 32;
  logic [W-1:0] f_mem [MAX_WORDS];

  always_ff @(posedge clk) begin
    if(rst_n && write_trig && (word_idx_write < MAX_WORDS))
      f_mem[word_idx_write] <= s_axis_tdata;
  end

  always_comb begin
    assume(word_idx_write < MAX_WORDS);

    assert(word_idx_write >= word_idx_read);  // interesting behavior is that prove mode overflowed word_idx_write,
                                              // so this was not holding true. So this thing is kept in here,
                                              // where input is already bounded by MAX_WORDS.
  end

  always @(posedge clk) begin
    if(f_past_valid && rst_n && $past(rst_n) && read_trig)
      assert(m_axis_tdata == f_mem[word_idx_read]);
  end
`endif

`ifdef ANYCONST
  (* anyconst *) logic [5:0] f_idx_1;
  (* anyconst *) logic [5:0] f_idx_2;
  logic [W-1:0] f_saved_1, f_saved_2;
  logic f_seen_1,  f_seen_2;

  always_ff @(posedge clk) begin
    if(!rst_n) begin
      f_seen_1 <= 0;
      f_seen_2 <= 0;
    end else if(write_trig) begin
      if(word_idx_write == f_idx_1) begin
        f_saved_1 <= s_axis_tdata;
        f_seen_1  <= 1;
      end
      if(word_idx_write == f_idx_2) begin
        f_saved_2 <= s_axis_tdata;
        f_seen_2  <= 1;
      end
    end
  end

  always_comb begin
    assume(f_idx_1 < f_idx_2);
  end

  always @(posedge clk) begin
    if(f_past_valid && rst_n && $past(rst_n) && read_trig) begin
      if(word_idx_read == f_idx_1) begin
        assert(f_seen_1);
        assert(m_axis_tdata == f_saved_1);
      end
      if(word_idx_read == f_idx_2) begin
        assert(f_seen_2);
        assert(m_axis_tdata == f_saved_2);
      end
    end
  end
`endif
endmodule

module sync_fifo_formal_top #(
  parameter W     = 32,
  parameter DEPTH = 8,
  parameter TYPE  = "CIRCULAR"
)(
  input logic clk,
  input logic rst_n,

  input  logic [W-1:0] s_axis_tdata,
  input  logic         s_axis_tvalid,
  output logic         s_axis_tready,

  output logic [W-1:0] m_axis_tdata,
  output logic         m_axis_tvalid,
  input  logic         m_axis_tready,

  output logic         full,
  output logic         empty
);

  sync_fifo #(
    .W     (W),
    .DEPTH (DEPTH),
    .TYPE  (TYPE)
  ) u_dut (
    .*
  );

  sync_fifo_formal #(
    .W     (W),
    .DEPTH (DEPTH),
    .TYPE  (TYPE)
  ) u_formal (
    .*
  );

endmodule