# FPGA LDPC decoder over Ethernet

A PC sends one signed 32-bit fixed-point log-likelihood ratio (LLR) per bit to the Nexys A7 over UDP/IPv4. The FPGA returns the full decoded codeword, a parity flag, and the iteration count.

## Using the pipelined decoder

Edit [`ethernet_LDPC_top.sv`](ethernet_LDPC.srcs/sources_1/new/ethernet_LDPC_top.sv) before building the bitstream.

1. At the `LDPC_module` instance, replace `LDPC #(` with `LDPC_pipelined #(`. Keep the parameters and port connections unchanged. Include `LDPC_pipelined`, `check_node_pipelined`, and `variable_node_pipelined` in the Vivado project.
2. Set `pc_mac` to the MAC address of the PC's Ethernet adapter connected to the board. For example, the placeholder `02:00:00:00:00:02` is written as `48'h02_00_00_00_00_02`. Keep your adapter address local. Use `fpga_mac` as the destination MAC in the PC sender.
3. Match the sender's IP addresses, UDP ports, and number of LLRs to the top-level parameters. The defaults are `N = 50` and `max_steps = 32`. For the 256-bit example, set `N = 256` and `max_steps = 64`, then send 256 LLRs per packet.

## How LDPC decoding works

Each LLR gives the decoder an initial guess for one bit. Positive values favor 0, negative values favor 1, and a larger magnitude means more confidence. Each parity check requires an even number of ones in a small group of bits.

The decoder first checks the initial guesses. If any check fails, it repeats two **min-sum** updates.

1. **Check nodes** send each bit a recommendation based on the other bits in its group. Their signs determine which bit value would satisfy the check. The smallest magnitude among those bits sets the confidence.
2. **Variable nodes** add the incoming recommendations to the original LLR and use the sign of the sum to decide the bit. When sending a message back to a check, they leave out that check's own contribution.

Decoding stops when all checks pass or the decoder reaches `max_steps`. A result with `parity_ok = 1` satisfies every check but can still differ from the original codeword.

## FPGA to PC transmission sequence

`result_load` captures the decoder output. During `LOAD`, `ethernet_tx` buffers the entire IPv4 packet. `tx_done` marks the end of the UDP handoff. The Ethernet transmitter then sends the buffered packet with its own header and frame check sequence (FCS).

The table uses the default **50-bit codeword**. Frame byte 0 is the first destination MAC byte. The seven preamble bytes (`55`) and start frame delimiter (`D5`) precede it. The IPv4 and UDP columns show the states during buffering. The Ethernet column shows the later transmission.

| Frame byte | Ethernet TX | IP byte | IPv4 TX | UDP TX | Buffer index | Bytes sent |
|---|---|---|---|---|---|---|
| 0–5 | HEADER | — | — | — | — | Destination MAC (`pc_mac`) |
| 6–11 | HEADER | — | — | — | — | Source MAC (`fpga_mac`) |
| 12–13 | HEADER | — | — | — | — | EtherType `08 00` (IPv4) |
| 14–33 | PAYLOAD | 0–19 | HEADER | HEADER (waiting at 0) | 0 | IPv4 header, total length 37 bytes |
| 34–35 | PAYLOAD | 20–21 | PAYLOAD | HEADER (0–1) | 0 | Source port 5000 (`13 88`) |
| 36–37 | PAYLOAD | 22–23 | PAYLOAD | HEADER (2–3) | 0 | Destination port 5001 (`13 89`) |
| 38–39 | PAYLOAD | 24–25 | PAYLOAD | HEADER (4–5) | 0 | UDP length 17 bytes (`00 11`) |
| 40–41 | PAYLOAD | 26–27 | PAYLOAD | HEADER (6–7) | 0 | UDP checksum disabled (`00 00`) |
| 42 | PAYLOAD | 28 | PAYLOAD | PAYLOAD | 0 | Six zero bits followed by `decoded[49:48]` |
| 43–48 | PAYLOAD | 29–34 | PAYLOAD | PAYLOAD | 1–6 | `decoded[47:40]` through `decoded[7:0]`, most significant byte first |
| 49 | PAYLOAD | 35 | PAYLOAD | PAYLOAD | 7 | `parity_ok` (`00` or `01`) |
| 50 | PAYLOAD | 36 | PAYLOAD | PAYLOAD | 8 | `step` with `udp_last = 1` |
| 51–59 | PAYLOAD | — | — | — | — | Nine zero bytes to reach the minimum Ethernet payload of 46 bytes |
| 60–63 | FCS | — | — | — | — | Ethernet CRC-32 |

For **256 bits**, the UDP payload starts at the same offset. Frame bytes 42–73 carry `decoded[255:0]`, byte 74 carries `parity_ok`, and byte 75 carries `step`. The UDP length is 42 bytes and the IPv4 total length is 62 bytes. No Ethernet padding is needed. The FCS occupies bytes 76–79.
