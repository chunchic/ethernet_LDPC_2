`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/22/2026 09:24:47 AM
// Design Name: 
// Module Name: LDPC_controller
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


module LDPC_controller(
    
    input logic clk, reset,
    
    // LDPC
    output logic start,
    input logic done,
    
    //output buffer
    output logic result_load,
    
    //input buffer
    input logic input_full, // received all bits (LLRs)
    output logic input_clear, // allow next packet to be received
    
    // UDP transmitter
    input logic tx_done,
    output logic result_valid
    
    );
    
    typedef enum logic [1:0] {IDLE, DECODE, SEND} state_t;
    state_t state;
    
    assign start = (state == IDLE) && input_full && (~reset);
    assign result_load = (state == DECODE) && done && (~reset);
    assign result_valid = (state == SEND) && (~reset);
    assign input_clear = result_valid && tx_done;
    
    always_ff @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
        end else begin
            
            case (state)
            
                IDLE: begin
                    if (start) begin
                        state <= DECODE;
                    end
                end
                
                DECODE: begin
                    if (result_load) begin
                        state <= SEND;
                    end
                end
                
                SEND: begin
                    if (tx_done) begin
                        state <= IDLE;
                    end
                end
                
                default: begin
                    state <= IDLE;
                end
            endcase
            
        end
    end
    
    
endmodule
