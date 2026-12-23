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
    parameter int max_steps = 10,
    parameter int M = N/2
    )
    (
    input logic clk, reset, start,
    input logic signed [31:0] L [0:N-1],
     
    output logic [N-1:0] decoded,
    output logic busy, done, parity_ok,
    output logic [$clog2(max_steps+1):0] step
    );
    
    typedef enum logic [1:0] {IDLE, INIT, DECODE, FINISH} state_t;
    state_t state;
    state_t next_state;
    
    assign busy = (state != IDLE);
    assign done = (state == FINISH);
    
    logic signed [31:0] L_saved[0:N-1];
    logic signed [31:0] r [0:N-1][0:2];
    logic signed [31:0] q [0:N-1][0:2]; // double arrays since each var connected to 3 nodes
//    logic signed [31:0] q_next [0:N-1][0:2];
    // example: q[7][0] = L[7] + r[7][1] + r[7][2]
    logic [N-1:0] bit_out; 
    logic [M-1:0] syndrome; // parity check results
    logic valid; // if all parity checks correct
    logic init, iterate; // for var nodes
    assign init = (state == INIT);
    assign iterate = (state == DECODE) && (step < max_steps) && (valid == 0);
    
    
    genvar v;
    generate
        for(v = 0; v < N; v++) begin
            variable_node vn (
                .clk(clk),
                .reset(reset),
                .initialize(init),
                .iterate(iterate),
                .L(L_saved[v]),
                .r(r[v]),
                .q(q[v]),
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
            
            check_node cn(
                .q(q_in),
                .r(r_out)
            );
            
        end
    endgenerate
    
    
    syndrome_check #(
        .N(N)
    ) sc
    (
        .bit_out(bit_out),
        .syndrome(syndrome),
        .parity_ok(valid)
    );
    
    
    always_ff @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
        end else begin
            state <= next_state;
        end
    end
    
    
    always_comb begin
        next_state = state;
        
        case(state) 
            
            IDLE: begin
                if (start) begin
                    next_state = INIT;
                end
            end
            
            INIT: begin
                next_state = DECODE;
            end
            
            DECODE: begin
                if (valid || step == max_steps) begin
                    next_state = FINISH;
                end
            end
            
            FINISH: begin
                next_state = IDLE;
            end
            
            default: begin
                next_state = IDLE;
            end
            
        endcase
    end
    
    
    
    always_ff @(posedge clk) begin
        if (reset) begin
            step <= 0;
            decoded <= 1'b0;
            parity_ok <= 0;
        end else begin
            
            case (state)
            IDLE: begin
                if (start) begin
                    step <= 0;
                    parity_ok <= 0;
                    
                    for (int i = 0; i < N; i++) begin // saving L in memory
                        L_saved[i] <= L[i];
                    end                  
                    
                end
            end
            
            INIT: begin
                step <= 0;
            end
            
            DECODE: begin
                
                if (next_state == FINISH) begin
                    decoded <= bit_out;
                    parity_ok <= valid;
                end else begin
                    step <= step + 1;
                end
                
            end
            
            FINISH: begin
                step <= 0;
            end
            
            default: begin
                step <= 0;
            end
            
            endcase
        end
    end
    
endmodule
