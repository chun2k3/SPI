
`timescale 1ns / 1ps

module SPI_M_CU
  #(parameter SPI_MODE = 0,
    parameter CLKS_PER_HALF_BIT = 2)
  (
   input        i_Clk,
   input        i_Rst_L,
   input [1:0]  i_Slave_Select,
   input        i_TX_DV,
   output reg   o_TX_Ready,
   output reg [3:0] o_SPI_CS,
   output reg   o_SPI_Clk,
   output       c_load_tx,
   output       c_shift_tx,
   output       c_sample_rx,
   output       c_tx_ready,
   output       c_tx_dv_reg
   );

  wire w_CPOL = (SPI_MODE == 2) | (SPI_MODE == 3);
  wire w_CPHA = (SPI_MODE == 1) | (SPI_MODE == 3);

  reg [$clog2(CLKS_PER_HALF_BIT*2)-1:0] r_SPI_Clk_Count;
  reg r_SPI_Clk;
  reg [4:0] r_SPI_Clk_Edges;
  reg r_Leading_Edge;
  reg r_Trailing_Edge;
  reg r_TX_DV;

  always @(posedge i_Clk or negedge i_Rst_L) begin
    if (~i_Rst_L) begin
      o_TX_Ready      <= 1'b0;
      o_SPI_CS        <= 4'b1111;
      r_SPI_Clk_Edges <= 0;
      r_Leading_Edge  <= 1'b0;
      r_Trailing_Edge <= 1'b0;
      r_SPI_Clk       <= w_CPOL;
      r_SPI_Clk_Count <= 0;
    end else begin
      r_Leading_Edge  <= 1'b0;
      r_Trailing_Edge <= 1'b0;

      if (i_TX_DV) begin
        o_TX_Ready      <= 1'b0;
        r_SPI_Clk_Edges <= 16;
        case (i_Slave_Select)
          2'b00: o_SPI_CS <= 4'b1110;
          2'b01: o_SPI_CS <= 4'b1101;
          2'b10: o_SPI_CS <= 4'b1011;
          2'b11: o_SPI_CS <= 4'b0111;
          default: o_SPI_CS <= 4'b1111;
        endcase
      end else if (r_SPI_Clk_Edges > 0) begin
        o_TX_Ready <= 1'b0;

        if (r_SPI_Clk_Count == CLKS_PER_HALF_BIT*2-1) begin
          r_SPI_Clk_Edges <= r_SPI_Clk_Edges - 1;
          r_Trailing_Edge <= 1'b1;
          r_SPI_Clk_Count <= 0;
          r_SPI_Clk       <= ~r_SPI_Clk;
        end else if (r_SPI_Clk_Count == CLKS_PER_HALF_BIT-1) begin
          r_SPI_Clk_Edges <= r_SPI_Clk_Edges - 1;
          r_Leading_Edge  <= 1'b1;
          r_SPI_Clk_Count <= r_SPI_Clk_Count + 1;
          r_SPI_Clk       <= ~r_SPI_Clk;
        end else begin
          r_SPI_Clk_Count <= r_SPI_Clk_Count + 1;
        end
      end else begin
        o_TX_Ready <= 1'b1;
        o_SPI_CS   <= 4'b1111;
      end
    end
  end

  always @(posedge i_Clk or negedge i_Rst_L) begin
    if (~i_Rst_L) o_SPI_Clk <= w_CPOL;
    else          o_SPI_Clk <= r_SPI_Clk;
  end

  always @(posedge i_Clk or negedge i_Rst_L) begin
    if (~i_Rst_L) r_TX_DV <= 1'b0;
    else          r_TX_DV <= i_TX_DV;
  end

  assign c_tx_ready  = o_TX_Ready;
  assign c_tx_dv_reg = r_TX_DV;
  assign c_load_tx   = i_TX_DV;
  assign c_shift_tx  = (r_TX_DV & ~w_CPHA) | (r_Leading_Edge & w_CPHA) | (r_Trailing_Edge & ~w_CPHA);
  assign c_sample_rx = (r_Leading_Edge & ~w_CPHA) | (r_Trailing_Edge & w_CPHA);

endmodule


`timescale 1ns / 1ps

module SPI_M_DP
  #(parameter SPI_MODE = 0)
  (
   input        i_Clk,
   input        i_Rst_L,
   input [7:0]  i_TX_Byte,
   input        i_SPI_MISO,
   output reg   o_SPI_MOSI,
   output reg [7:0] o_RX_Byte,
   output reg   o_RX_DV,
   input        c_load_tx,
   input        c_shift_tx,
   input        c_sample_rx,
   input        c_tx_ready,
   input        c_tx_dv_reg
   );

  wire w_CPHA = (SPI_MODE == 1) | (SPI_MODE == 3);
  
  reg [7:0] r_TX_Byte;
  reg [2:0] r_TX_Bit_Count;
  reg [2:0] r_RX_Bit_Count;

  always @(posedge i_Clk or negedge i_Rst_L) begin
    if (~i_Rst_L)       r_TX_Byte <= 8'h00;
    else if (c_load_tx) r_TX_Byte <= i_TX_Byte;
  end

  always @(posedge i_Clk or negedge i_Rst_L) begin
    if (~i_Rst_L) begin
      o_SPI_MOSI     <= 1'b0;
      r_TX_Bit_Count <= 3'b111;
    end else begin
      if (c_tx_ready) begin
        r_TX_Bit_Count <= 3'b111;
      end else if (c_shift_tx) begin
        if (c_tx_dv_reg & ~w_CPHA & (r_TX_Bit_Count == 3'b111)) begin
          o_SPI_MOSI     <= r_TX_Byte[3'b111];
          r_TX_Bit_Count <= 3'b110;
        end else begin
          r_TX_Bit_Count <= r_TX_Bit_Count - 1;
          o_SPI_MOSI     <= r_TX_Byte[r_TX_Bit_Count];
        end
      end
    end
  end

  always @(posedge i_Clk or negedge i_Rst_L) begin
    if (~i_Rst_L) begin
      o_RX_Byte      <= 8'h00;
      o_RX_DV        <= 1'b0;
      r_RX_Bit_Count <= 3'b111;
    end else begin
      o_RX_DV <= 1'b0;
      if (c_tx_ready) begin
        r_RX_Bit_Count <= 3'b111;
      end else if (c_sample_rx) begin
        o_RX_Byte[r_RX_Bit_Count] <= i_SPI_MISO;
        r_RX_Bit_Count            <= r_RX_Bit_Count - 1;
        if (r_RX_Bit_Count == 3'b000) begin
          o_RX_DV <= 1'b1;
        end
      end
    end
  end

endmodule


`timescale 1ns / 1ps

module SPI_M
  #(parameter SPI_MODE = 0,
    parameter CLKS_PER_HALF_BIT = 2)
  (
   input        i_Rst_L,
   input        i_Clk,
   input [1:0]  i_Slave_Select,
   input [7:0]  i_TX_Byte,
   input        i_TX_DV,
   output       o_TX_Ready,
   output       o_RX_DV,
   output [7:0] o_RX_Byte,
   output [3:0] o_SPI_CS,
   output       o_SPI_Clk,
   input        i_SPI_MISO,
   output       o_SPI_MOSI
   );

  wire c_load_tx, c_shift_tx, c_sample_rx, c_tx_ready, c_tx_dv_reg;

  SPI_M_CU #(
    .SPI_MODE(SPI_MODE),
    .CLKS_PER_HALF_BIT(CLKS_PER_HALF_BIT)
  ) U_Master_CU (
    .i_Clk(i_Clk),
    .i_Rst_L(i_Rst_L),
    .i_Slave_Select(i_Slave_Select),
    .i_TX_DV(i_TX_DV),
    .o_TX_Ready(o_TX_Ready),
    .o_SPI_CS(o_SPI_CS),
    .o_SPI_Clk(o_SPI_Clk),
    .c_load_tx(c_load_tx),
    .c_shift_tx(c_shift_tx),
    .c_sample_rx(c_sample_rx),
    .c_tx_ready(c_tx_ready),
    .c_tx_dv_reg(c_tx_dv_reg)
  );

  SPI_M_DP #(
    .SPI_MODE(SPI_MODE)
  ) U_Master_DP (
    .i_Clk(i_Clk),
    .i_Rst_L(i_Rst_L),
    .i_TX_Byte(i_TX_Byte),
    .i_SPI_MISO(i_SPI_MISO),
    .o_SPI_MOSI(o_SPI_MOSI),
    .o_RX_Byte(o_RX_Byte),
    .o_RX_DV(o_RX_DV),
    .c_load_tx(c_load_tx),
    .c_shift_tx(c_shift_tx),
    .c_sample_rx(c_sample_rx),
    .c_tx_ready(c_tx_ready),
    .c_tx_dv_reg(c_tx_dv_reg)
  );

endmodule