`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/22/2026 10:34:55 AM
// Design Name: 
// Module Name: output_buffer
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


module output_buffer #(
    parameter int N = 50
    )(
        input logic clk, reset,
        
        input logic result_load, // save decoder results
        
        input logic [N-1:0] decoded,
        input logic parity_ok,
        input logic [7:0] step,
        
        // for UDP transmitter interface
        input logic [7:0] tx_index, // requested byte index
        output logic [7:0] tx_data
    );
    
    localparam int byte_size = (N+7)/8; // bytes for decoded bits
    localparam int pad = 8 * byte_size - N; // padding bits with zero to make it fit ethernet (size % 8 == 0)
    localparam int total_bytes = byte_size + 2;
    
    logic [0:total_bytes-1][7:0] buffer; // buffer containing decoded answer, success flag, number of steps
    
    always_ff @(posedge clk) begin
        if (reset) begin
            buffer <= 'b0;
        end else if (result_load) begin
            
            buffer <= {{pad{1'b0}}, decoded, 7'b0, parity_ok, step};
        end
    end 
    
    assign tx_data = (tx_index < total_bytes) ? buffer[tx_index] : 8'b0;
    
endmodule
