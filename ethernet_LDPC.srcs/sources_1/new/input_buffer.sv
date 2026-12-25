`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/22/2026 10:34:45 AM
// Design Name: 
// Module Name: input_buffer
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


module input_buffer #(
    
    parameter N = 50
    
    )( // shift register style
    
    input logic clk, reset,
    input logic input_clear, // clear buffer
    output logic input_full, // all N bits received
    
    input logic [7:0] rx_data, // full byte
    input logic rx_valid, // byte valid
    input logic rx_last, // last byte of UDP payload
    output logic rx_ready, // ready to receive
    
    output logic signed [31:0] L [0:N-1]    
    );
    
    localparam int total_bits = 32*N; // 32 bit words
    localparam int total_bytes = 4*N;
    localparam int counter_size = $clog2(total_bytes+1);
    
    logic [total_bits-1:0] buffer;
    logic [counter_size-1:0] byte_counter;
    assign rx_ready = (input_full == 0) && (input_clear == 0) && (reset == 0);
    always_ff @(posedge clk) begin
        if (reset || input_clear) begin
//            buffer <= 'b0; // check this part. might be unnecessary for synth. only for simulation
            byte_counter <= 'b0;
            input_full <= 1'b0;
        end else if (rx_valid && rx_ready) begin
            
            buffer <= {buffer[total_bits-9:0], rx_data};
            
            if (rx_last) begin
                input_full <= (byte_counter == total_bytes-1);
                byte_counter <= 'b0;
            end else if (byte_counter < total_bytes) begin
                byte_counter <= byte_counter + 1;
            end
            
        end
    end
    
    
    genvar i;
    
    generate
        for (i = 0; i < N; i++) begin
            assign L[i] = buffer[total_bits-32*i-1 : total_bits-32*i-32];
        end
    endgenerate
    
endmodule
