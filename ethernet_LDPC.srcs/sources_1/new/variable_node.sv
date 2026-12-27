`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/20/2026 01:49:53 AM
// Design Name: 
// Module Name: variable_node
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


module variable_node(
        input logic clk, reset, initialize, iterate,
        input logic signed [31:0] L,
        input logic signed [31:0] r [0:2],
        output logic signed [31:0] q [0:2],
        output logic signed bit_out
    );
    
    logic signed [33:0] q_temp [0:2];
    logic signed [33:0] L_total;
    
    always_comb begin
        q_temp[0] = L + r[1] + r[2];
        q_temp[1] = L + r[0] + r[2];
        q_temp[2] = L + r[0] + r[1];
        
        L_total = L + r[0] + r[1] + r[2];
    end
    
    function automatic logic signed [31:0] saturate (
        input logic signed [33:0] value // fitting a big Q10.24 number into Q8.24 range
    );
    
        if (value > 34'sd2147483647) begin
            saturate = 32'sh7FFFFFFF;
        end else if (value < -34'sd2147483648) begin
            saturate = 32'sh80000000;
        end else begin
            saturate = value[31:0];
        end
        
    endfunction
    
    always_ff @(posedge clk) begin
        if (reset) begin
            q[0] <= '0;
            q[1] <= '0;
            q[2] <= '0;
        end else if (initialize) begin
            q[0] <= L;
            q[1] <= L;
            q[2] <= L;
            bit_out <= L[31]; // initial sign-based decision
        end else if (iterate) begin
            q[0] <= saturate(q_temp[0]);
            q[1] <= saturate(q_temp[1]);
            q[2] <= saturate(q_temp[2]);
            bit_out <= L_total[33]; // sign of bit_out of full sum
        end
    end
    
    
    
endmodule
