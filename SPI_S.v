
`timescale 1ns / 1ps

module SPI_S_CU (
   input        i_Clk,      
   input        i_Rst_L,    
   input        dp_RX_Done,
   output reg   o_RX_DV
);
  reg r2_RX_Done, r3_RX_Done;

  always @(posedge i_Clk or negedge i_Rst_L) begin
    if (~i_Rst_L) begin
      r2_RX_Done <= 1'b0;
      r3_RX_Done <= 1'b0;
      o_RX_DV    <= 1'b0;
    end else begin
      r2_RX_Done <= dp_RX_Done;
      r3_RX_Done <= r2_RX_Done;
      if (r3_RX_Done == 1'b0 && r2_RX_Done == 1'b1) begin
        o_RX_DV <= 1'b1;
      end else begin
        o_RX_DV <= 1'b0;
      end
    end
  end 

endmodule


`timescale 1ns / 1ps

module SPI_S_DP
  #(parameter SPI_MODE = 0)
  (
   input            i_Clk,
   input            i_Rst_L,
   input            i_TX_DV,
   input  [7:0]     i_TX_Byte,
   output reg [7:0] o_RX_Byte,
   output reg       dp_RX_Done,
   input      i_SPI_Clk,
   output     o_SPI_MISO,
   input      i_SPI_MOSI,
   input      i_SPI_CS_n
   );
   
  wire w_CPHA = (SPI_MODE == 1) | (SPI_MODE == 3);
  wire w_SPI_Clk = w_CPHA ? ~i_SPI_Clk : i_SPI_Clk;

  reg [2:0] r_RX_Bit_Count;
  reg [2:0] r_TX_Bit_Count;
  reg [7:0] r_Temp_RX_Byte;
  reg [7:0] r_TX_Byte;
  reg r_SPI_MISO_Bit, r_Preload_MISO;

  always @(posedge w_SPI_Clk or posedge i_SPI_CS_n or negedge i_Rst_L) begin
    if (~i_Rst_L) begin
      r_RX_Bit_Count <= 3'b000;
      dp_RX_Done     <= 1'b0;
      o_RX_Byte      <= 8'h00;
      r_Temp_RX_Byte <= 8'h00;
    end else if (i_SPI_CS_n) begin
      r_RX_Bit_Count <= 3'b000;
      dp_RX_Done     <= 1'b0;
    end else begin
      r_RX_Bit_Count <= r_RX_Bit_Count + 1;
      r_Temp_RX_Byte <= {r_Temp_RX_Byte[6:0], i_SPI_MOSI};
      if (r_RX_Bit_Count == 3'b111) begin
        dp_RX_Done <= 1'b1;
        o_RX_Byte  <= {r_Temp_RX_Byte[6:0], i_SPI_MOSI};
      end else if (r_RX_Bit_Count == 3'b010) begin
        dp_RX_Done <= 1'b0;
      end
    end 
  end 

  always @(posedge w_SPI_Clk or posedge i_SPI_CS_n or negedge i_Rst_L) begin
    if (~i_Rst_L)         r_Preload_MISO <= 1'b1;
    else if (i_SPI_CS_n)  r_Preload_MISO <= 1'b1;
    else                  r_Preload_MISO <= 1'b0;
  end

  always @(posedge w_SPI_Clk or posedge i_SPI_CS_n or negedge i_Rst_L) begin
    if (~i_Rst_L) begin
      r_TX_Bit_Count <= 3'b111;
      r_SPI_MISO_Bit <= 1'b0;
    end else if (i_SPI_CS_n) begin
      r_TX_Bit_Count <= 3'b111;
      r_SPI_MISO_Bit <= r_TX_Byte[3'b111];
    end else begin
      r_TX_Bit_Count <= r_TX_Bit_Count - 1;
      r_SPI_MISO_Bit <= r_TX_Byte[r_TX_Bit_Count];
    end 
  end 

  always @(posedge i_Clk or negedge i_Rst_L) begin
    if (~i_Rst_L)       r_TX_Byte <= 8'h00;
    else if (i_TX_DV)   r_TX_Byte <= i_TX_Byte;
  end 

  wire w_SPI_MISO_Mux = r_Preload_MISO ? r_TX_Byte[3'b111] : r_SPI_MISO_Bit;
  assign o_SPI_MISO = i_SPI_CS_n ? 1'bZ : w_SPI_MISO_Mux;

endmodule


`timescale 1ns / 1ps

module SPI_S
  #(parameter SPI_MODE = 0)
  (
   input            i_Rst_L,    
   input            i_Clk,      
   output           o_RX_DV, 
   output [7:0]     o_RX_Byte,  
   input            i_TX_DV,
   input  [7:0]     i_TX_Byte,  
   input            i_SPI_Clk,
   output           o_SPI_MISO,
   input            i_SPI_MOSI,
   input            i_SPI_CS_n
   );

  wire w_dp_RX_Done;

  SPI_S_CU U_Slave_CU (
    .i_Clk(i_Clk),
    .i_Rst_L(i_Rst_L),
    .dp_RX_Done(w_dp_RX_Done),
    .o_RX_DV(o_RX_DV)
  );

  SPI_S_DP #(
    .SPI_MODE(SPI_MODE)
  ) U_Slave_DP (
    .i_Clk(i_Clk),
    .i_Rst_L(i_Rst_L),
    .i_TX_DV(i_TX_DV),
    .i_TX_Byte(i_TX_Byte),
    .o_RX_Byte(o_RX_Byte),
    .dp_RX_Done(w_dp_RX_Done),
    .i_SPI_Clk(i_SPI_Clk),
    .o_SPI_MISO(o_SPI_MISO),
    .i_SPI_MOSI(i_SPI_MOSI),
    .i_SPI_CS_n(i_SPI_CS_n)
  );

endmodule