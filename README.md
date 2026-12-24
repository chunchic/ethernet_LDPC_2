FPGA to PC transmission sequence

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
| After byte 36 | IDLE | IDLE | 0 | None — `tx_done` signals completion |


