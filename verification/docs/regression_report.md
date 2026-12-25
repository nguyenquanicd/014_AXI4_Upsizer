# Regression report

- Date: 2026-12-25
- Tool: Verilator 5.055 devel rev v5.054-681-gd0b4a4a45 (mod)
- Revision: 7ff078b-dirty
- Seeds: 1,2,3

| Configuration | Seed | Result | Tests | Assertion failures |
|---|---|---|---|---|
| axi4_def | 1 | PASS | 20 run, 0 failed | 0 |
| axi4_def | 2 | PASS | 20 run, 0 failed | 0 |
| axi4_def | 3 | PASS | 20 run, 0 failed | 0 |
| axi3_def | 1 | PASS | 24 run, 0 failed | 0 |
| axi3_def | 2 | PASS | 24 run, 0 failed | 0 |
| axi3_def | 3 | PASS | 24 run, 0 failed | 0 |
| axi3_il4 | 1 | PASS | 24 run, 0 failed | 0 |
| axi3_il4 | 2 | PASS | 24 run, 0 failed | 0 |
| axi3_il4 | 3 | PASS | 24 run, 0 failed | 0 |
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
| axi3_id16 | 1 | PASS | 24 run, 0 failed | 0 |
| axi3_id16 | 2 | PASS | 24 run, 0 failed | 0 |
| axi3_id16 | 3 | PASS | 24 run, 0 failed | 0 |
| axi3_r128 | 1 | PASS | 24 run, 0 failed | 0 |
| axi3_r128 | 2 | PASS | 24 run, 0 failed | 0 |
| axi3_r128 | 3 | PASS | 24 run, 0 failed | 0 |
| axi3_r2 | 1 | PASS | 23 run, 0 failed | 0 |
| axi3_r2 | 2 | PASS | 23 run, 0 failed | 0 |
| axi3_r2 | 3 | PASS | 23 run, 0 failed | 0 |

## Latency and throughput (TEST-014, first seed)

| Configuration | Measurement |
|---|---|
| axi4_def | latency: AW 1 after the AW, AR 1, W 1, B 1, R 2 |
| axi4_def | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi4_def | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi4_def | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 32 cycles |
| axi3_def | latency: AW 2 after the W beat, AR 1, W 2, B 1, R 2 |
| axi3_def | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_def | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_def | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 32 cycles |
| axi3_il4 | latency: AW 2 after the W beat, AR 1, W 2, B 1, R 2 |
| axi3_il4 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_il4 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_il4 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 32 cycles |
| min_ratio | latency: AW 1 after the AW, AR 1, W 1, B 1, R 2 |
| min_ratio | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| min_ratio | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| min_ratio | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 32 cycles |
| max_ratio | latency: AW 1 after the AW, AR 1, W 1, B 1, R 2 |
| max_ratio | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| max_ratio | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| max_ratio | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 32 cycles |
| depth2 | latency: AW 1 after the AW, AR 1, W 1, B 1, R 2 |
| depth2 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| depth2 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| depth2 | throughput single beats: W 32 beats in 47 cycles, R 32 beats in 62 cycles |
| id1_a12 | latency: AW 1 after the AW, AR 1, W 1, B 1, R 2 |
| id1_a12 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| id1_a12 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| id1_a12 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 32 cycles |
| id1_a64 | latency: AW 1 after the AW, AR 1, W 1, B 1, R 2 |
| id1_a64 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| id1_a64 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| id1_a64 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 32 cycles |
| r8 | latency: AW 1 after the AW, AR 1, W 1, B 1, R 2 |
| r8 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| r8 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| r8 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 32 cycles |
| r16 | latency: AW 1 after the AW, AR 1, W 1, B 1, R 2 |
| r16 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| r16 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| r16 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 32 cycles |
| r32 | latency: AW 1 after the AW, AR 1, W 1, B 1, R 2 |
| r32 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| r32 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| r32 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 32 cycles |
| r64 | latency: AW 1 after the AW, AR 1, W 1, B 1, R 2 |
| r64 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| r64 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| r64 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 32 cycles |
| id16 | latency: AW 1 after the AW, AR 1, W 1, B 1, R 2 |
| id16 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| id16 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| id16 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 32 cycles |
| axi3_id16 | latency: AW 2 after the W beat, AR 1, W 2, B 1, R 2 |
| axi3_id16 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_id16 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_id16 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 32 cycles |
| axi3_r128 | latency: AW 2 after the W beat, AR 1, W 2, B 1, R 2 |
| axi3_r128 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_r128 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_r128 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 32 cycles |
| axi3_r2 | latency: AW 2 after the W beat, AR 1, W 2, B 1, R 2 |
| axi3_r2 | throughput packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_r2 | throughput not packed 8 beats: W 128 beats in 128 cycles, R 128 beats in 128 cycles |
| axi3_r2 | throughput single beats: W 32 beats in 32 cycles, R 32 beats in 32 cycles |

## Coverage (sum of all runs)

| Goal | AXI4 | AXI3 | Result |
|---|---|---|---|
| COV-001.class0 | 16174 | 7296 | hit |
| COV-001.class1 | 546 | 337 | hit |
| COV-001.class2 | 2008 | 573 | hit |
| COV-001.class3 | 8485 | 3908 | hit |
| COV-001.class4 | 7251 | 3713 | hit |
| COV-001.class5 | 4446 | 1942 | hit |
| COV-001.class6 | 2991 | 1330 | hit |
| COV-001.class7 | 1374 | 715 | hit |
| COV-002.first_word_partial | 10729 | 4394 | hit |
| COV-002.last_word_partial | 12430 | 5064 | hit |
| COV-002.start_slots | 33 | 15 | hit |
| COV-002.ratio2 | 3 | 3 | hit |
| COV-002.ratio4 | 15 | 9 | hit |
| COV-002.ratio8 | 3 | - | hit |
| COV-002.ratio16 | 3 | - | hit |
| COV-002.ratio32 | 3 | - | hit |
| COV-002.ratio64 | 3 | - | hit |
| COV-002.ratio128 | 3 | 3 | hit |
| COV-003.r_back_to_back | 13739 | 6088 | hit |
| COV-003.read_queue_full | 321198 | 95460 | hit |
| COV-003.w_before_aw | 399 | 216 | hit |
| COV-003.write_queue_full | 315863 | 84120 | hit |
| COV-004.skid_ar | 2161 | 947 | hit |
| COV-004.skid_aw | 1594 | 1052 | hit |
| COV-004.skid_b | 4611 | 2469 | hit |
| COV-004.skid_r | 82967 | 24423 | hit |
| COV-004.skid_w | 95988 | 43782 | hit |
| COV-005.b_decerr | 393 | 162 | hit |
| COV-005.b_slverr | 344 | 177 | hit |
| COV-005.r_not_packed_decerr | 2836 | 939 | hit |
| COV-005.r_not_packed_slverr | 2813 | 915 | hit |
| COV-005.r_packed_decerr | 440 | 211 | hit |
| COV-005.r_packed_slverr | 413 | 183 | hit |
| COV-006.contexts1 | - | 29498 | hit |
| COV-006.contexts2 | - | 21761 | hit |
| COV-006.contexts3 | - | 5928 | hit |
| COV-006.contexts4 | - | 4596 | hit |
| COV-006.switch | - | 17806 | hit |
| COV-006.wid_without_aw | - | 121 | hit |

All coverage goals are hit.
