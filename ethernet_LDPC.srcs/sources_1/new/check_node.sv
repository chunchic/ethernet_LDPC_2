`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/20/2026 05:29:05 AM
// Design Name: 
// Module Name: check_node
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


module check_node(
        input logic signed [31:0] q [0:5],// var-to-check messages
        output logic signed [31:0] r [0:5] // check-to-var messages
    );
    
    logic [31:0] magnitude [0:5]; // abs values of inouts
    
    genvar i, k;
    generate
        
        for (k = 0; k < 6; k++) begin // get abs value
            assign magnitude[k] = q[k][31] ? -$unsigned(q[k]) : $unsigned(q[k]);
        end
        
        for (i = 0; i < 6; i++) begin
            logic mul_all_signs; // sign of abs
            logic [31:0] minimum; // min abs
            
            always_comb begin
                mul_all_signs = 1'b0;
                minimum = 32'hFFFF_FFFF;
                
                for (int j = 0; j < 6; j++) begin
                    if (i != j) begin
                        mul_all_signs = mul_all_signs ^ q[j][31]; // multiplication of signs == XOR
                        if (magnitude[j] < minimum) begin
                            minimum = magnitude[j]; // finding minimum
                        end
                    end
                end
                
            end
            
            assign r[i] = mul_all_signs ? -$signed(minimum) : $signed(minimum);
            
            
        end
        
        
    endgenerate
    
    
endmodule
