`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/27/2026 05:51:38 AM
// Design Name: 
// Module Name: LDPC_pipelined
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


module LDPC_pipelined #(
    parameter int N = 50,
    parameter int max_steps = 10,
    parameter int M = N/2
    )(
    input logic clk, reset, start,
    input logic signed [31:0] L [0:N-1],
    output logic [N-1:0] decoded,
    output logic busy, done, parity_ok,
    output logic [$clog2(max_steps+1):0] step
    );
    //                                           check nodes  var nodes
    typedef enum logic [2:0] {IDLE, INIT, DECODE, CHECK_ROWS, UPDATE, FINISH} state_t; 
    state_t state, next_state;
    assign busy = state != IDLE;
    assign done = state == FINISH;
    
    logic signed [31:0] L_saved [0:N-1]; // original LLRs
    logic signed [31:0] r [0:N-1][0:2]; // check to var messages
    logic signed [31:0] q [0:N-1][0:2]; // var to check messages
    logic [N-1:0] bit_out; // current decoded bits
    logic [M-1:0] syndrome; // parity check results
    logic valid;
    
    
    // check node pipelined
    localparam int check_width = $clog2(M);
    logic [check_width:0] q_sent; // number of check nodes sent
    logic [check_width:0] q_received; // number of check nodes received
    logic check_valid_in, check_valid_out;
    logic signed [31:0] q_in [0:5];
    logic signed [31:0] r_out [0:5];
    logic signed [31:0] q_rows [0:M-1][0:5];
    
    assign check_valid_in = (state == CHECK_ROWS) && (q_sent < M);
    
    always_ff @(posedge clk) begin
        if (reset) begin
            q_sent <= 0;
            q_received <= 0;
        end else begin
            if (state == DECODE) begin
                q_sent <= 0;
                q_received <= 0;
            end else begin
                if (check_valid_in) begin
                    q_sent <= q_sent + 1;
                end
                if (check_valid_out) begin
                    q_received <= q_received + 1;                
                end
            end
        end
    end
     
    genvar gi; 
    generate
        for (gi = 0; gi < 6; gi++) begin
            assign q_in[gi] = check_valid_in ? q_rows[q_sent][gi] : 0;
        end
    endgenerate
    
    genvar gj;
    generate
        for (gi = 0; gi < M; gi++) begin
            for (gj = 0; gj < 6; gj++) begin
                localparam int v = ldpc_graph::variable_index(gi,gj,M);
                localparam int s = gj%3; // 0 1 2 0 1 2
                assign q_rows[gi][gj] = q[v][s];
                
                always_ff @(posedge clk) begin
                    if (check_valid_out && q_received == gi) begin
                        r[v][s] <= r_out[gj];
                    end
                end
                
            end
        end
    endgenerate
    
    check_node_pipelined cnp (
        .clk(clk),
        .reset(reset),
        .valid_in(check_valid_in),
        .q(q_in),
        .r(r_out),
        .valid_out(check_valid_out)
    );
    
    // variable node
    localparam int var_width = $clog2(N);
    logic [var_width:0] v_sent; // number of variables sent
    logic [var_width:0] v_received; // variables received
    logic variable_valid_in;
    logic variable_valid_out;
    logic v_last;
    logic signed [31:0] v_L;
    logic signed [31:0] v_r [0:2];
    logic signed [31:0] v_q [0:2];
    
    assign variable_valid_in = (state == UPDATE) && (v_sent < N);
    assign v_last = (variable_valid_out == 1) && (v_received == N - 1);
    assign v_L = variable_valid_in ? L_saved[v_sent] : 0;
    
    generate 
        for (gi = 0; gi < 3; gi++) begin
            assign v_r[gi] = variable_valid_in ? r[v_sent][gi] : 0;
        end
    endgenerate
    
    logic v_bit;
    variable_node_pipelined vnp (
        .clk(clk),
        .reset(reset),
        .valid_in(variable_valid_in),
        .L(v_L),
        .r(v_r),
        .q(v_q),
        .bit_out(v_bit),
        .valid_out(variable_valid_out)
    );
    
    always_ff @(posedge clk) begin
        if (reset) begin
            v_sent <= 0;
            v_received <= 0;
        end else begin
            if (state == DECODE) begin
                v_sent <= 0;
                v_received <= 0;
            end else begin
                if (variable_valid_in) begin
                    v_sent <= v_sent + 1;
                end 
                
                if (variable_valid_out) begin
                    v_received <= v_received + 1;
                end
            end
        end
    end
    
    // initializing q
    always_ff @(posedge clk) begin
        if (state == INIT) begin
            for (int j = 0; j < N; j++) begin
                bit_out[j] <= L_saved[j][31];
                for (int k = 0; k < 3; k++) begin
                    q[j][k] <= L_saved[j];
                end 
            end
        end else if (variable_valid_out) begin
            bit_out[v_received] <= v_bit;
            for (int k = 0; k < 3; k++) begin
                q[v_received][k] <= v_q[k];
            end
        end
    end
    
    // syndrome checker
    syndrome_check #(
        .N(N),
        .M(M)
    ) sc
    (
        .bit_out(bit_out),
        .syndrome(syndrome),
        .parity_ok(valid)
    );
    
    localparam int step_width = $clog2(max_steps+1)+1;
    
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
                end else begin
                    next_state = CHECK_ROWS;
                end
            end
            
            CHECK_ROWS: begin
                if (check_valid_out && q_received == M-1) begin
                    next_state = UPDATE;
                end
            end
            
            UPDATE: begin
                if (v_last) begin
                    next_state = DECODE;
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
            decoded <= 0;
            parity_ok <= 1'b0;
        end else begin
            
            case(state)
            
            IDLE: begin
                if (start) begin
                    step <= 0;
                    parity_ok <= 0;
                    for (int i = 0; i < N; i++) begin
                        L_saved[i] <= L[i];
                    end
                end
            end
            
            DECODE: begin
                if (next_state == FINISH) begin
                    decoded <= bit_out;
                    parity_ok <= valid;
                end
            end
            
            UPDATE: begin
                if (v_last) begin
                    step <= step + 1;
                end
            end
            
            FINISH: begin
                step <= 0;
            end
            
            default: begin
            end
            
            endcase
        end
    end
    
    
endmodule
