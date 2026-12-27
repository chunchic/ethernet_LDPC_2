`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/27/2026 05:11:10 AM
// Design Name: 
// Module Name: variable_node_pipelined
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

// 1 - partial sums A = L + r_0, B = r_1 + r_2
// 2 - final sums q_0 = L + B, q_1 = A + r_2, q_2 = A + r_1, L_total = A + B
// 3 - saturation q_i and decision x = 0/1 depending on L_total

module variable_node_pipelined(
    
    input logic clk, reset,
    input logic valid_in,
    input logic signed [31:0] L,
    input logic signed [31:0] r [0:2],
    output logic signed [31:0] q [0:2],
    output logic bit_out, valid_out
    
    );
    
    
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
    
    logic [2:0] valid;
    always_ff @(posedge clk) begin
        if (reset) begin // no reset needed for other registers
            valid <= 3'b0; // only care about valid
        end else begin
            valid <= {valid[1:0], valid_in};
        end
    end
    assign valid_out = valid[2];
    
    
    // stage 1
    logic signed [32:0] a_1, b_1;
    logic signed [31:0] L_1, r1_1, r2_1;
    always_ff @(posedge clk) begin
        a_1 <= L + r[0];
        b_1 <= r[1] + r[2];
        L_1 <= L;
        r1_1 <= r[1];
        r2_1 <= r[2];
    end
    
    
    // stage 2
    logic signed [33:0] q_2 [0:2];
    logic signed [33:0] L_total;
    always_ff @(posedge clk) begin
        q_2[0] <= L_1 + b_1;
        q_2[1] <= a_1 + r2_1;
        q_2[2] <= a_1 + r1_1;
        L_total <= a_1 + b_1;
    end
    
    
    // stage 3
    genvar i;
    generate
        for (i = 0; i < 3; i++) begin
            always_ff @(posedge clk) begin
                q[i] <= saturate(q_2[i]);
            end
        end
    endgenerate
    always_ff @(posedge clk) begin
        bit_out <= L_total[33];
    end
    
endmodule
