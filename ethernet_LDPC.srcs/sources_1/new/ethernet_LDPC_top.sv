`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/25/2026 08:35:49 AM
// Design Name: 
// Module Name: ethernet_LDPC_top
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module ethernet_LDPC_top #(
    parameter int N = 50,
    parameter int max_steps = 10,
    parameter logic [47:0] fpga_mac = 48'h02_00_00_00_00_01,
    parameter logic [47:0] pc_mac = 48'h02_00_00_00_00_02,
    parameter int fpga_ip = 32'hC0A8010A, // 192.168.1.10
    parameter int pc_ip = 32'hC0A80114,  // 192.168.1.20
    parameter logic [15:0] fpga_port = 5000,
    parameter logic [15:0] pc_port = 5001
    )(
    
    input logic clk, reset,
    input logic [1:0] eth_rxd,
    input logic eth_crs_dv, eth_rx_er,
    
    output logic [1:0] eth_txd,
    output logic eth_tx_en
    
    );
    
    logic [7:0] ip_rx_data;
    logic ip_rx_valid, ip_rx_last, ip_rx_ready;
    
    logic [7:0] udp_rx_data;
    logic udp_rx_valid, udp_rx_last, udp_rx_ready;
    
    logic [7:0] rx_data;
    logic rx_valid, rx_last, rx_ready;    
    
    logic signed [31:0] L [0:N-1]; // all N LLRs received
    logic input_full, input_clear; // clear buffer for next packet
    
    logic start, busy, done;
    logic [N-1:0] decoded;
    logic parity_ok;
    logic [7:0] step;
    
    logic [7:0] tx_index;
    logic [7:0] tx_data;
    
    logic [7:0] udp_tx_data;
    logic udp_tx_valid, udp_tx_last, udp_tx_ready;
    
    logic [7:0] ip_tx_data;
    logic ip_tx_valid, ip_tx_last, ip_tx_ready;
    
////////////////////////////////////////////////////////////////////////////////////
    
    ethernet_rx #(
        .N(N),
        .fpga_mac(fpga_mac),
        .pc_mac(pc_mac)
    ) eth_rx (
        .clk(clk),
        .reset(reset),
        .eth_rxd(eth_rxd),
        .eth_crs_dv(eth_crs_dv)
    );
    
    
    
    
    
    
endmodule
