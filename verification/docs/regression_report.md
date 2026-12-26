# Regression report

- Date: 2026-12-26
- Tool: Verilator 5.055 devel rev v5.054-681-gd0b4a4a45 (mod)
- Revision: d3a7364-dirty
- Seeds: 1,2,3

| Configuration | Seed | Result | Tests | Assertion failures |
|---|---|---|---|---|
| axi4_def | 1 | PASS | 20 run, 0 failed | 0 |
| axi4_def | 2 | PASS | 20 run, 0 failed | 0 |
| axi4_def | 3 | PASS | 20 run, 0 failed | 0 |
| axi3_def | 1 | PASS | 25 run, 0 failed | 0 |
| axi3_def | 2 | PASS | 25 run, 0 failed | 0 |
| axi3_def | 3 | PASS | 25 run, 0 failed | 0 |
| axi3_il4 | 1 | PASS | 25 run, 0 failed | 0 |
| axi3_il4 | 2 | PASS | 25 run, 0 failed | 0 |
| axi3_il4 | 3 | PASS | 25 run, 0 failed | 0 |
| min_ratio | 1 | PASS | 20 run, 0 failed | 0 |
| min_ratio | 2 | PASS | 20 run, 0 failed | 0 |
| min_ratio | 3 | PASS | 20 run, 0 failed | 0 |
| max_ratio | 1 | PASS | 20 run, 0 failed | 0 |
| max_ratio | 2 | PASS | 20 run, 0 failed | 0 |
| max_ratio | 3 | PASS | 20 run, 0 failed | 0 |
| depth2 | 1 | PASS | 20 run, 0 failed | 0 |
| depth2 | 2 | PASS | 20 run, 0 failed | 0 |
| depth2 | 3 | PASS | 20 run, 0 failed | 0 |
| id1_a12 | 1 | PASS | 20 run, 0 failed | 0 |
| id1_a12 | 2 | PASS | 20 run, 0 failed | 0 |
| id1_a12 | 3 | PASS | 20 run, 0 failed | 0 |
| id1_a64 | 1 | PASS | 20 run, 0 failed | 0 |
| id1_a64 | 2 | PASS | 20 run, 0 failed | 0 |
| id1_a64 | 3 | PASS | 20 run, 0 failed | 0 |
| r8 | 1 | PASS | 20 run, 0 failed | 0 |
| r8 | 2 | PASS | 20 run, 0 failed | 0 |
| r8 | 3 | PASS | 20 run, 0 failed | 0 |
| r16 | 1 | PASS | 20 run, 0 failed | 0 |
| r16 | 2 | PASS | 20 run, 0 failed | 0 |
| r16 | 3 | PASS | 20 run, 0 failed | 0 |
| r32 | 1 | PASS | 20 run, 0 failed | 0 |
| r32 | 2 | PASS | 20 run, 0 failed | 0 |
| r32 | 3 | PASS | 20 run, 0 failed | 0 |
| r64 | 1 | PASS | 20 run, 0 failed | 0 |
| r64 | 2 | PASS | 20 run, 0 failed | 0 |
| r64 | 3 | PASS | 20 run, 0 failed | 0 |
| id16 | 1 | PASS | 20 run, 0 failed | 0 |
| id16 | 2 | PASS | 20 run, 0 failed | 0 |
| id16 | 3 | PASS | 20 run, 0 failed | 0 |
| axi3_id16 | 1 | PASS | 25 run, 0 failed | 0 |
| axi3_id16 | 2 | PASS | 25 run, 0 failed | 0 |
| axi3_id16 | 3 | PASS | 25 run, 0 failed | 0 |
| axi3_r128 | 1 | PASS | 25 run, 0 failed | 0 |
| axi3_r128 | 2 | PASS | 25 run, 0 failed | 0 |
| axi3_r128 | 3 | PASS | 25 run, 0 failed | 0 |
| axi3_r2 | 1 | PASS | 24 run, 0 failed | 0 |
| axi3_r2 | 2 | PASS | 24 run, 0 failed | 0 |
| axi3_r2 | 3 | PASS | 24 run, 0 failed | 0 |

## Latency and throughput (TEST-014, first seed)

| Configuration | Measurement |
|---|---|
| axi4_def | latency: AW 2 after the AW, AR 2, W 1, B 1, R 2 |
| axi4_def | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi4_def | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi4_def | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 39 cycles |
| axi3_def | latency: AW 3 after the W beat, AR 2, W 3, B 1, R 2 |
| axi3_def | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_def | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_def | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 39 cycles |
| axi3_il4 | latency: AW 3 after the W beat, AR 2, W 3, B 1, R 2 |
| axi3_il4 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_il4 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_il4 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 39 cycles |
| min_ratio | latency: AW 2 after the AW, AR 2, W 1, B 1, R 2 |
| min_ratio | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| min_ratio | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| min_ratio | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 39 cycles |
| max_ratio | latency: AW 2 after the AW, AR 2, W 1, B 1, R 2 |
| max_ratio | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| max_ratio | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| max_ratio | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 39 cycles |
| depth2 | latency: AW 2 after the AW, AR 2, W 1, B 1, R 2 |
| depth2 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| depth2 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| depth2 | throughput single beats: W 32 beats in 62 cycles, R 32 beats in 77 cycles |
| id1_a12 | latency: AW 2 after the AW, AR 2, W 1, B 1, R 2 |
| id1_a12 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| id1_a12 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| id1_a12 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 39 cycles |
| id1_a64 | latency: AW 2 after the AW, AR 2, W 1, B 1, R 2 |
| id1_a64 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| id1_a64 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| id1_a64 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 39 cycles |
| r8 | latency: AW 2 after the AW, AR 2, W 1, B 1, R 2 |
| r8 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| r8 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| r8 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 39 cycles |
| r16 | latency: AW 2 after the AW, AR 2, W 1, B 1, R 2 |
| r16 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| r16 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| r16 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 39 cycles |
| r32 | latency: AW 2 after the AW, AR 2, W 1, B 1, R 2 |
| r32 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| r32 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| r32 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 39 cycles |
| r64 | latency: AW 2 after the AW, AR 2, W 1, B 1, R 2 |
| r64 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| r64 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| r64 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 39 cycles |
| id16 | latency: AW 2 after the AW, AR 2, W 1, B 1, R 2 |
| id16 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| id16 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| id16 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 39 cycles |
| axi3_id16 | latency: AW 3 after the W beat, AR 2, W 3, B 1, R 2 |
| axi3_id16 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_id16 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_id16 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 39 cycles |
| axi3_r128 | latency: AW 3 after the W beat, AR 2, W 3, B 1, R 2 |
| axi3_r128 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_r128 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_r128 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 39 cycles |
| axi3_r2 | latency: AW 3 after the W beat, AR 2, W 3, B 1, R 2 |
| axi3_r2 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_r2 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_r2 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 39 cycles |

## Coverage (sum of all runs)

| Goal | AXI4 | AXI3 | Result |
|---|---|---|---|
| COV-001.class0 | 16268 | 7380 | hit |
| COV-001.class1 | 545 | 393 | hit |
| COV-001.class2 | 2022 | 559 | hit |
| COV-001.class3 | 8519 | 3961 | hit |
| COV-001.class4 | 7347 | 3704 | hit |
| COV-001.class5 | 4307 | 2021 | hit |
| COV-001.class6 | 2977 | 1314 | hit |
| COV-001.class7 | 1283 | 738 | hit |
| COV-002.first_word_partial | 10770 | 4395 | hit |
| COV-002.last_word_partial | 12525 | 5160 | hit |
| COV-002.start_slots | 33 | 15 | hit |
| COV-002.ratio2 | 3 | 3 | hit |
| COV-002.ratio4 | 15 | 9 | hit |
| COV-002.ratio8 | 3 | - | hit |
| COV-002.ratio16 | 3 | - | hit |
| COV-002.ratio32 | 3 | - | hit |
| COV-002.ratio64 | 3 | - | hit |
| COV-002.ratio128 | 3 | 3 | hit |
| COV-003.r_back_to_back | 13543 | 5956 | hit |
| COV-003.read_queue_full | 326100 | 96769 | hit |
| COV-003.w_before_aw | 276 | 121 | hit |
| COV-003.write_queue_full | 321341 | 77896 | hit |
| COV-004.skid_ar | 2359 | 989 | hit |
| COV-004.skid_ar_in | 211 | 144 | hit |
| COV-004.skid_aw | 1782 | 1321 | hit |
| COV-004.skid_aw_in | 193 | - | hit |
| COV-004.skid_b | 4581 | 2285 | hit |
| COV-004.skid_r | 86444 | 25081 | hit |
| COV-004.skid_w | 95410 | 45114 | hit |
| COV-005.b_decerr | 345 | 146 | hit |
| COV-005.b_slverr | 359 | 176 | hit |
| COV-005.r_not_packed_decerr | 2809 | 915 | hit |
| COV-005.r_not_packed_slverr | 2772 | 906 | hit |
| COV-005.r_packed_decerr | 417 | 171 | hit |
| COV-005.r_packed_slverr | 434 | 185 | hit |
| COV-006.contexts1 | - | 28127 | hit |
| COV-006.contexts2 | - | 23909 | hit |
| COV-006.contexts3 | - | 5741 | hit |
| COV-006.contexts4 | - | 4182 | hit |
| COV-006.skid_w_in | - | 30578 | hit |
| COV-006.switch | - | 18507 | hit |
| COV-006.wid_without_aw | - | 93 | hit |

All coverage goals are hit.
