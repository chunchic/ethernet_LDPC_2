`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/19/2026 12:06:32 AM
// Design Name: 
// Module Name: LDPC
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


module LDPC #(
    parameter int N = 50,
    parameter int max_iter = 10,
    parameter int M = N/2
    )
    (
    input logic clk, reset, start,
    input logic signed [31:0] L [0:N-1],
     
    output logic [N-1:0] decoded,
    output logic busy, done, parity_ok
    );
    
    typedef enum logic [1:0] {IDLE, DECODE, FINISH} state_t;
    state_t state;
    state_t next_state;
    
    logic signed [31:0] L_saved[0:N-1];
    logic signed [31:0] r [0:N-1][0:2];
    logic signed [31:0] q [0:N-1][0:2]; // double arrays since each var connected to 3 nodes
    logic signed [31:0] q_next [0:N-1][0:2];
    // example: q[7][0] = L[7] + r[7][1] + r[7][2]
    logic [N-1:0] bit_out;
    logic [M-1:0] syndrome;
    logic valid;
    
    genvar v;
    generate
        for(v = 0; v < N; v++) begin
            variable_node vn (
                .L(L_saved[v]),
                .r(r[v]),
                .q(q_next[v]),
                .bit_out(bit_out[v])
            );
        end
    endgenerate
    
    genvar c, j;
    generate
        for (c = 0; c < M; c++) begin
            logic signed [31:0] q_in [0:5];
            logic signed [31:0] r_out [0:5];
            
            for (j = 0; j < 6; j++) begin
                localparam int v = ldpc_graph::variable_index(c,j,M); // variable index
                localparam int s = j%3; // variable node part
            assign q_in[j] = q[v][s];
            assign r[v][s] = r_out[j];
            end
        end
    endgenerate
    
    
endmodule
