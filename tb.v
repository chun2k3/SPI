
`timescale 1ns / 1ps

module tb ();
  
  parameter SPI_MODE = 3; 
  parameter MAIN_CLK_DELAY = 2;

  reg r_Clk = 1'b0;
  reg r_Rst_L = 1'b1;

  wire w_SPI_Clk;
  wire w_SPI_MOSI;
  wire w_SPI_MISO;
  wire [3:0] w_SPI_CS;

  reg [1:0] r_Slave_Select;
  reg [7:0] r_Master_TX_Byte = 8'h00;
  reg r_Master_TX_DV = 1'b0;
  wire w_Master_TX_Ready;
  wire w_Master_RX_DV;
  wire [7:0] w_Master_RX_Byte;
  
  wire w_Slave_RX_DV;
  wire [7:0] w_Slave_RX_Byte;
  reg r_Slave_TX_DV = 1'b0;
  reg [7:0] r_Slave_TX_Byte = 8'h00;

  always #(MAIN_CLK_DELAY) r_Clk = ~r_Clk;

  SPI_M #(
    .SPI_MODE(SPI_MODE),
    .CLKS_PER_HALF_BIT(2)
  ) uut_master (
    .i_Clk(r_Clk),
    .i_Rst_L(r_Rst_L),
    .i_Slave_Select(r_Slave_Select),
    .i_TX_Byte(r_Master_TX_Byte),
    .i_TX_DV(r_Master_TX_DV),
    .o_TX_Ready(w_Master_TX_Ready),
    .o_RX_DV(w_Master_RX_DV),
    .o_RX_Byte(w_Master_RX_Byte),
    .o_SPI_CS(w_SPI_CS),
    .o_SPI_Clk(w_SPI_Clk),
    .i_SPI_MISO(w_SPI_MISO),
    .o_SPI_MOSI(w_SPI_MOSI)
  );

  SPI_S #(
    .SPI_MODE(SPI_MODE)
  ) uut_slave (
    .i_Clk(r_Clk),
    .i_Rst_L(r_Rst_L),
    .o_RX_DV(w_Slave_RX_DV),
    .o_RX_Byte(w_Slave_RX_Byte),
    .i_TX_DV(r_Slave_TX_DV),
    .i_TX_Byte(r_Slave_TX_Byte),
    .i_SPI_Clk(w_SPI_Clk),
    .o_SPI_MISO(w_SPI_MISO),
    .i_SPI_MOSI(w_SPI_MOSI),
    .i_SPI_CS_n(w_SPI_CS[0])
  );

  task SendSingleByte(input [7:0] data, input [1:0] slave_id);
    begin
      @(posedge r_Clk);
      r_Slave_Select   <= slave_id;
      r_Master_TX_Byte <= data;
      r_Master_TX_DV   <= 1'b1;
      @(posedge r_Clk);
      r_Master_TX_DV   <= 1'b0;
      @(posedge w_Master_TX_Ready);
    end
  endtask 

  initial begin
    r_Slave_Select <= 2'b00;
    r_Rst_L = 1'b0;
    repeat(10) @(posedge r_Clk);
    r_Rst_L = 1'b1;
    
    r_Slave_TX_Byte <= 8'h5A;
    r_Slave_TX_DV   <= 1'b1;
    @(posedge r_Clk);
    r_Slave_TX_DV   <= 1'b0;
    SendSingleByte(8'hC1, 2'b00);
    $display("\n Master nhan duoc 8 bit: %8b", w_Master_RX_Byte);
    $display("\n Slave nhan duoc 8 bit: %8b", w_Slave_RX_Byte);
    repeat(20) @(posedge r_Clk);

    r_Slave_TX_Byte <= 8'hB5;
    r_Slave_TX_DV   <= 1'b1;
    @(posedge r_Clk);
    r_Slave_TX_DV   <= 1'b0;
    SendSingleByte(8'hA1, 2'b10);
    $display("\n Master nhan duoc 8 bit: %8b", w_Master_RX_Byte);
    $display("\n Slave nhan duoc 8 bit: %8b", w_Slave_RX_Byte);
    repeat(20) @(posedge r_Clk);

    r_Slave_TX_Byte <= 8'h33;
    r_Slave_TX_DV   <= 1'b1;
    @(posedge r_Clk);
    r_Slave_TX_DV   <= 1'b0;
    SendSingleByte(8'hCC, 2'b00);
    $display("\n Master nhan duoc 8 bit: %8b", w_Master_RX_Byte);
    $display("\n Slave nhan duoc 8 bit: %8b", w_Slave_RX_Byte);
    repeat(20) @(posedge r_Clk);
    
    $finish();
  end 

endmodule