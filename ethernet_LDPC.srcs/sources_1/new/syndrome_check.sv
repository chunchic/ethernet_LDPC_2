`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/20/2026 07:33:50 AM
// Design Name: 
// Module Name: syndrome_check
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

package ldpc_graph;

function automatic int variable_index (
// check parity check matrix. c is its row, j are the ones in that row (in this case each row has 6 ones), M - number of check nodes
    input int c, // check node index
    input int j, // connection index 0 to 5
    input int M // number of check nodes
);
    
    case (j)
        0: variable_index = c;
        1: variable_index = (c + 1) % M;
        2: variable_index = (c + 4) % M;
        3: variable_index = (M + c);
        4: variable_index = M + (c + 5) % M;
        5: variable_index = M + (c + 11) % M;
        default: variable_index = -1;
    endcase
    

endfunction

endpackage


module syndrome_check #(
    parameter int N = 50, // number of variables
    parameter int M = N/2 // number of check nodes
    )
    (
        input logic [N-1:0] bit_out, // hard decisions from variable nodes
        output logic [M-1:0] syndrome,
        output logic parity_ok 
    );
    
    genvar c; // check node index
    genvar j; // onnection index 0 to 5
    
    generate
        // make sure N is EVEN, and M > N/4
        
        for (c = 0; c < M; c++) begin
            logic [5:0] bits; // pits participating in parity check (each row has 6 bits in this case)
            for (j = 0; j < 6; j++) begin
                //variable index connected to check c and numbered j
                localparam int v = ldpc_graph::variable_index(c,j,M);
                assign bits[j] = bit_out[v];
            end
            assign syndrome[c] = ^bits; // XOR all these bits
        end
    
    endgenerate
    
    assign parity_ok = ~|syndrome; // check if all syndrome are 0
    
endmodule
