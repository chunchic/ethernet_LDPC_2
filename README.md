# Ethernet LDPC — transmit timing

**While IPv4 sends its 20-byte header, UDP holds its first header byte ready.** Both FSMs are in `HEADER`, but only IPv4 advances. The output buffer has no FSM: it holds the decoder result and continuously presents the byte selected by `tx_index`.

## One packet, side by side

This is the **intended** timing for `N = 50`, a 20-byte IPv4 header without options, and all nine buffer bytes. [ipv4_tx.sv](ethernet_LDPC.srcs/sources_1/new/ipv4_tx.sv) is still a stub. The chart assumes both transmitters start together and IPv4 forwards UDP bytes directly after its header.

Offsets count accepted bytes at the IPv4 output, starting at zero. They exclude the Ethernet header. A stall adds clock cycles, not bytes.

| IP byte | IPv4 TX | UDP TX | Buffer index | Byte sent by IPv4 |
|---|---|---|---|---|
| Before start | IDLE | IDLE | 0 | None — `result_load` captures the result |
| 0–19 | HEADER | HEADER (waiting at 0) | 0 | IPv4 header |
| 20–21 | PAYLOAD | HEADER (0–1) | 0 | Source port 5000: `13 88` |
| 22–23 | PAYLOAD | HEADER (2–3) | 0 | Destination port 5001: `13 89` |
| 24–25 | PAYLOAD | HEADER (4–5) | 0 | UDP length 17: `00 11` |
| 26–27 | PAYLOAD | HEADER (6–7) | 0 | UDP checksum disabled: `00 00` |
| 28 | PAYLOAD | PAYLOAD | 0 | Six zero bits followed by `decoded[49:48]` |
| 29–34 | PAYLOAD | PAYLOAD | 1–6 | `decoded[47:40]` through `decoded[7:0]`, MSB first |
| 35 | PAYLOAD | PAYLOAD | 7 | `parity_ok` as `00` or `01` |
| 36 | PAYLOAD | PAYLOAD | 8 | `step` with `udp_last = 1` |
| After byte 36 | DONE | DONE | 0 | None — `tx_done` signals completion |

### What makes the FSMs advance?

1. **Capture:** [LDPC_controller.sv](ethernet_LDPC.srcs/sources_1/new/LDPC_controller.sv) asserts `result_load` when decoding finishes, then enters `SEND` and asserts `result_valid`.
2. **Wait:** During IP bytes 0–19, IPv4 keeps `udp_ready = 0`. UDP asserts `udp_valid` and presents `13`, but IPv4 sends its own header. That same `13` becomes IP byte 20.
3. **Forward:** IPv4 passes downstream readiness to UDP. UDP advances only on a rising clock edge with `udp_valid && udp_ready`. Accepting byte 27 switches UDP to `PAYLOAD`; accepting byte 28 advances the buffer index from 0 to 1.

### Current RTL vs. the chart

[output_buffer.sv](ethernet_LDPC.srcs/sources_1/new/output_buffer.sv) stores **9 bytes**, but [UDP_tx.sv](ethernet_LDPC.srcs/sources_1/new/UDP_tx.sv) advertises **7 payload bytes** (UDP length 15). It asserts `udp_last` at index 6 (IP byte 34), yet waits for a transfer at index 7 to enter `DONE`. If IPv4 stops accepting bytes at `udp_last`, UDP stalls. If readiness stays high, UDP sends `parity_ok` but never sends `step`.

To match the chart, use `payload_bytes = (N + 7) / 8 + 2` for the payload count. Set UDP length to `8 + payload_bytes` and IPv4 total length to `20 + 8 + payload_bytes` (37 bytes here). Assert `udp_last` at `payload_bytes - 1` and enter `DONE` when that same byte is accepted.
