`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/26/2026 03:32:56 AM
// Design Name: 
// Module Name: check_node_pipelined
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

// 1 - abs q_j, sign q_j, XOR of sign of q_j
// 2 - min of pairs of q_0, q_1, q_2, q_3, q_4, q_5 (min(q_0, q_1))
// 3 - min between pairs above (min(q_0, q_1, q_2, q_3)
// 4 - min between above and last var (min(q_0, q_1, q_2, q_3, q_5)
// 5 - restore signs (combine stages 1 and 4)

module check_node_pipelined(
    
    input logic clk, reset,
    input logic valid_in,
    input logic signed [31:0] q [0:5],
    output logic signed [31:0] r [0:5],
    output logic valid_out
    
    );
    
    function automatic logic [31:0] min2(
        input logic [31:0] a, b
    );
        min2 = (a < b) ? a : b;
    endfunction
    
    // pipelining valid
    logic [4:0] valid;
    logic [5:0] signs;
    
    always_ff @(posedge clk) begin
        if (reset) begin // no reset needed for other registers
            valid <= 5'b0; // only care about valid
        end else begin
            valid <= {valid[3:0],valid_in};
        end
    end
    assign valid_out = valid[4];
    
    
    // stage 1
    logic [5:0] signs;
    logic [31:0] abs_q_1 [0:5];
    logic [5:0] total_sign_1;
    genvar i, j;
    generate
        for (i = 0; i < 6; i++) begin
            assign signs[i] = q[i][31];
            always_ff @(posedge clk) begin
                abs_q_1[i] <= signs[i] ? -$unsigned(q[i]) : $unsigned(q[i]);
                total_sign_1[i] <= (^signs) ^ signs[i]; // to XOR all but i-th bit, use i XOR i = 0
            end
        end
    endgenerate
    
    
    // stage 2
    logic [31:0] pair_2 [0:2];
    logic [31:0] abs_q_2 [0:5];
    logic [5:0] total_sign_2;
    generate
        for (i = 0; i < 3; i++) begin
            always_ff @(posedge clk) begin
                pair_2[i] <= min2(abs_q_1[i*2],abs_q_1[i*2+1]);
            end
        end
        
        for (j = 0; j < 6; j++) begin
            always_ff @(posedge clk) begin
                abs_q_2[j] <= abs_q_1[j]; 
                total_sign_2[j] <= total_sign_1[i];
            end
        end
    endgenerate
    
    
    // stage 3
    // min between all pairs
    logic [31:0] quad_3 [0:2];
    logic [31:0] abs_q_3 [0:5];
    logic [5:0] total_sign_3;
    generate 
        for (i = 0; i < 3; i++) begin
            always_ff @(posedge clk) begin
                quad_3[i] <= min2(pair_2[(i+1)%3],pair_2[(i+2)%3]);
            end
        end
    
        for (j = 0; j < 6; j++) begin
            always_ff @(posedge clk) begin
                abs_q_3[j] <= abs_q_2[j]; 
                total_sign_3[j] <= total_sign_2[i];
            end
        end
    endgenerate
    
    
    // stage 4
    logic [31:0] min [0:5];
    logic [5:0] total_sign_4;
    generate
        always_ff @(posedge clk) begin
            min[0] <= min2(quad_3[0], abs_q_3[1]);
            min[1] <= min2(quad_3[0], abs_q_3[0]);
            min[2] <= min2(quad_3[1], abs_q_3[3]);
            min[3] <= min2(quad_3[1], abs_q_3[2]);
            min[4] <= min2(quad_3[2], abs_q_3[5]);
            min[5] <= min2(quad_3[2], abs_q_3[4]);
        end
        
        for (j = 0; j < 6; j++) begin
            always_ff @(posedge clk) begin
                total_sign_4[j] <= total_sign_3[j];
            end
        end
    endgenerate
    
    
    // stage 5
    generate
        for (i = 0; i < 6; i++) begin
            always_ff @(posedge clk) begin
                r[i] <= total_sign_4[i] ? -$signed(min[i]) : $signed(min[i]);
            end
        end
    endgenerate
    
    
endmodule
