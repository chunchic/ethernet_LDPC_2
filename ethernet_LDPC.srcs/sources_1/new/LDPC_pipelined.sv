`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/27/2026 05:51:38 AM
// Design Name: 
// Module Name: LDPC_pipelined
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


module LDPC_pipelined #(
    parameter int N = 50,
    parameter int max_steps = 10,
    parameter int M = N/2
    )(
    input logic clk, reset, start,
    input logic signed [31:0] L [0:N-1],
    output logic [N-1:0] decoded,
    output logic busy, done, parity_ok,
    output logic [$clog2(max_steps+1):0] step
    );
    //                                           check nodes  var nodes
    typedef enum logic [2:0] {IDLE, INIT, DECODE, CHECK_ROWS, UPDATE, FINISH} state_t; 
    state_t state, next_state;
    assign busy = state != IDLE;
    assign done = state == FINISH;
    
    logic signed [N-1:0] L_saved [0:N-1]; // original LLRs
    logic signed [31:0] r [0:N-1][0:2]; // check to var messages
    logic signed [31:0] q [0:N-1][0:2]; // var to check messages
    logic [N-1:0] bit_out; // current decoded bits
    logic [M-1:0] syndrome; // parity check results
    logic valid;
    
    
    // check node pipelined
    
    
    
    
    // syndrome checker
    syndrome_check #(
        .N(N),
        .M(M)
    ) sc
    (
        .bit_out(bit_out),
        .syndrome(syndrome),
        .parity_ok(valid)
    );
    
endmodule
