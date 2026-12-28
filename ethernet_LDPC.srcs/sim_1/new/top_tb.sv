`timescale 1ns / 1ps

module top_tb;

    // Board clock and reset
    logic clk = 0;
    logic resetn = 0;

    // Ethernet receiver
    logic [1:0] eth_rxd = 0;     // incoming two bits
    logic eth_crs_dv = 0;        // incoming data valid
    logic eth_rx_er = 0;         // receive error

    // Ethernet transmitter
    logic [1:0] eth_txd;         // outgoing two bits
    wire eth_tx_en;              // transmit enable

    // Ethernet PHY
    wire eth_refclk;             // 50 MHz clock with 45 degree shift
    wire eth_rstn;               // active-low PHY reset

    // Instantiate top module
    ethernet_LDPC_pipelined_top #(
    .N(64)
    ) dut (
        .clk(clk),
        .resetn(resetn),

        .eth_rxd(eth_rxd),
        .eth_crs_dv(eth_crs_dv),
        .eth_rx_er(eth_rx_er),

        .eth_txd(eth_txd),
        .eth_tx_en(eth_tx_en),

        .eth_refclk(eth_refclk),
        .eth_rstn(eth_rstn)
    );

    // 100 MHz board clock
    always #5 clk = ~clk;


    //////////////////////////////////////////////////////////////
    // Ethernet + IPv4 + UDP headers
    //////////////////////////////////////////////////////////////

    localparam logic [335:0] HEADER = {

        // Ethernet header: 14 bytes
        48'h02_00_00_00_00_01,  // FPGA destination MAC
        48'h02_00_00_00_00_02,  // PC source MAC
        16'h0800,                // IPv4

        // IPv4 header: 20 bytes
        8'h45,                   // IPv4, 20-byte header
        8'h00,                   // type of service
//        16'd228,                 // total IPv4 length N 50
        16'd284,                 // N 64
        16'h0000,                // identification
        16'h4000,                // don't fragment
        8'd64,                   // time to live
        8'd17,                   // UDP protocol
//        16'hB69A,                // IPv4 header checksum N 50
        16'hB662,     // N 64
        32'hC0A80114,            // PC IP: 192.168.1.20
        32'hC0A8010A,            // FPGA IP: 192.168.1.10

        // UDP header: 8 bytes
        16'd5001,                // PC source port
        16'd5000,                // FPGA destination port
//        16'd208,                 // UDP length N 50
        16'd264,                 // N 64
        16'h0000                 // UDP checksum disabled
    };

    logic [31:0] crc;            // running Ethernet CRC32
    logic [31:0] fcs;            // final frame check sequence

    logic [7:0] reply [0:71];    // received Ethernet frame
    int pairs = 0;               // number of received two-bit pairs


    //////////////////////////////////////////////////////////////
    // Send one byte through RMII
    //////////////////////////////////////////////////////////////

    task automatic send_byte(input logic [7:0] data);

        // Send two bits every clock cycle
        for (int i = 0; i < 8; i += 2) begin

            @(negedge eth_refclk);

            eth_crs_dv = 1;
            eth_rxd = data[i +: 2];

        end

        // Update Ethernet CRC32
        for (int i = 0; i < 8; i++) begin

            crc = (crc >> 1) ^
                  ((crc[0] ^ data[i]) ? 32'hEDB88320 : 0);

        end

    endtask


    //////////////////////////////////////////////////////////////
    // Transmit Ethernet packet from simulated PC
    //////////////////////////////////////////////////////////////

    initial begin

        // Release board reset
        repeat (10) @(negedge clk);
        resetn = 1;

        // Wait until FPGA releases Ethernet PHY reset
        wait (eth_rstn === 1);

        repeat (10) @(negedge eth_refclk);


        // Ethernet preamble
        repeat (7) send_byte(8'h55);

        // Start frame delimiter
        send_byte(8'hD5);


        // Initialize CRC after preamble and SFD
        crc = 32'hFFFFFFFF;


        // Send all 42 header bytes
        for (int i = 0; i < 42; i++) begin

            send_byte(HEADER[335-8*i -: 8]);

        end


        // Send 50 positive LLRs
        // +1.5 in Q8.24 = 32'h01800000
//        repeat (50) begin

//            send_byte(8'h01);
//            send_byte(8'h80);
//            send_byte(8'h00);
//            send_byte(8'h00);

//        end
        
        for (int i = 0; i < 64; i++) begin

        logic [31:0] llr; // current Q8.24 LLR
    
        case (i)
    
            // Four erroneous LLRs (-0.25)
            0, 1, 24, 40:
                llr = 32'hFFC00000;
    
            // Correct LLRs (+1.5)
            default:
                llr = 32'h01800000;
    
        endcase
    
        send_byte(llr[31:24]);
        send_byte(llr[23:16]);
        send_byte(llr[15:8]);
        send_byte(llr[7:0]);
    
        end
        

        // Calculate final Ethernet checksum
        fcs = ~crc;

        // Send FCS, least significant byte first
        for (int i = 0; i < 4; i++) begin

            send_byte(fcs[8*i +: 8]);

        end


        // End of Ethernet frame
        @(negedge eth_refclk);

        eth_crs_dv = 0;
        eth_rxd = 0;

    end


    //////////////////////////////////////////////////////////////
    // Receive Ethernet packet from FPGA
    //////////////////////////////////////////////////////////////

    initial begin

        // Wait until FPGA starts transmitting
        wait (eth_tx_en);

        @(posedge eth_refclk);

        while (eth_tx_en) begin

            // Prevent writing outside reply array
            if (pairs >= 288)
                $fatal(1, "Frame too long");

            // Assemble four two-bit pairs into one byte
            reply[pairs/4][2*(pairs%4) +: 2] = eth_txd;

            pairs++;

            @(posedge eth_refclk);

        end


//        // Check frame length and start frame delimiter
//        if (pairs != 288 || reply[7] !== 8'hD5)
//            $fatal(1, "Bad Ethernet frame");


//        // Check all seven decoded bytes
//        for (int i = 50; i < 57; i++) begin

//            if (reply[i] !== 0)
//                $fatal(1, "Wrong decoded byte %0d", i);

//        end


//        // Check parity flag
//        if (reply[57] !== 1)
//            $fatal(1, "Parity failed");


//        // Check iteration count
//        if (reply[58] !== 0)
//            $fatal(1, "Unexpected iteration count");


//        $display("PASS, steps = %0d", reply[58]);

//        $finish;
    
    // Check frame length and SFD
    if (pairs != 288 || reply[7] !== 8'hD5)
        $fatal(1, "Bad Ethernet frame");
    
    // Check all 64 decoded bits
    for (int i = 50; i < 58; i++) begin
    
        if (reply[i] !== 0)
            $fatal(1, "Wrong decoded byte %0d", i);
    
    end
    
    // Check parity
    if (reply[58] !== 1)
        $fatal(1, "Parity failed");
    
    // Check iteration count
    if (reply[59] !== 1)
        $fatal(1, "Unexpected iteration count");
    
    $display("PASS, steps = %0d", reply[59]);
    
    $finish;
    
    end


    //////////////////////////////////////////////////////////////
    // Timeout protection
    //////////////////////////////////////////////////////////////

    initial begin

        #1000000; // 1 ms

        $fatal(1, "Timeout");

    end

endmodule