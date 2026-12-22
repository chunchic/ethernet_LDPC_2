`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/21/2026 10:55:47 PM
// Design Name: 
// Module Name: LDPC_tb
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


module LDPC_tb(
        
    );
    
    logic clk, reset;
    parameter int N = 50;
    
    initial begin
        reset = 1;
        start = 0;
        #(40);
        reset = 0;
        start = 1;
        #(20);
        start = 0;
    end
    
    always begin
        clk = 0;
        #(10);
        clk = 1;
        #(10);
    end
    
    logic start;
    logic signed [31:0] L [0:N-1];
    logic [N-1:0] decoded;
    logic done, parity_ok;
    
    LDPC LDPC_dut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .L(L),
        .decoded(decoded),
        .done(done),
        .parity_ok(parity_ok)
    );
    
    initial begin
        for (int i = 0; i < N; i++) begin
            L[i] = 32'sh01800000; // +1.5
        end
        L[0]  = -32'sh01800000; // -1.5
        L[6]  = -32'sh01800000; // -1.5
        L[11] = -32'sh01800000; // -1.5
        L[32] = -32'sh01800000; // -1.5
        L[35] = -32'sh01800000; // -1.5
        L[36] = -32'sh01800000; // -1.5
        L[0]  =  32'sh00400000; // +0.25, originally 1
        L[6]  =  32'sh00800000; // +0.50, originally 1
        L[12] = -32'sh00C00000; // -0.75, originally 0
        L[18] = -32'sh00600000; // -0.375, originally 0
    end
    
    
    
    
    
    
endmodule
