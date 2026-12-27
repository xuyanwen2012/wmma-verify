disasm:
BB0:
	v_and_b32_e32 v1, 7, v0                                     ; 36020087
	v_lshrrev_b32_e32 v0, 10, v0                                ; 3200008a
	s_add_u32 s0, s3, 3                                         ; 80008303
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870139
	s_ashr_i32 s0, s0, 2                                        ; 86008200
	v_lshl_add_u32 v1, s8, 3, v1                                ; d6460001 04050608
	v_lshl_add_u32 v0, s9, 3, v0                                ; d6460000 04010609
	v_cmp_le_i32_e32 vcc, s0, v1                                ; 7c860200
	v_cmp_le_i32_e64 s[8:9], s7, v0                             ; d4430008 00020007
	s_nor_b64 exec, vcc, s[8:9]                                 ; 8ffe086a
	s_cbranch_execz BB102                                       ; bfa501ff
BB1:
	s_add_u32 s1, s4, 3                                         ; 80018304
	v_sub_nc_u32_e32 v4, 0, v0                                  ; 4c080080
	s_ashr_i32 s1, s1, 2                                        ; 86018201
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(VALU_DEP_1) ; bf8700d9
	v_xor_b32_e32 v2, s1, v0                                    ; 3a040001
	s_abs_i32 s7, s1                                            ; be871501
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_max_i32_e32 v4, v0, v4                                    ; 24080900
	v_cvt_f32_u32_e32 v3, s7                                    ; 7e060c07
	v_rcp_f32_e32 v3, v3                                        ; 7e065503
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_mul_f32_e32 v3, 0x4f7ffffe, v3                            ; 100606ff 4f7ffffe
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_cvt_u32_f32_e32 v3, v3                                    ; 7e060f03
	v_readfirstlane_b32 s8, v3                                  ; 7e100503
	s_mul_i32 s9, s7, s8                                        ; 96090807
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_sub_i32 s9, 0, s9                                         ; 81890980
	s_mul_hi_u32 s9, s8, s9                                     ; 96890908
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_add_u32 s8, s8, s9                                        ; 80080908
	v_mul_hi_u32 v5, v4, s8                                     ; d72d0005 00001104
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_mul_lo_u32 v6, v5, s7                                     ; d72c0006 00000f05
	v_add_nc_u32_e32 v7, 1, v5                                  ; 4a0e0a81
	v_lshlrev_b32_e32 v12, 2, v1                                ; 30180282
	v_sub_nc_u32_e32 v4, v4, v6                                 ; 4c080d04
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2) ; bf870141
	v_cmp_le_u32_e32 vcc, s7, v4                                ; 7c960807
	v_subrev_nc_u32_e32 v8, s7, v4                              ; 4e100807
	s_mul_i32 s10, s5, s6                                       ; 960a0605
	v_cndmask_b32_e32 v5, v5, v7, vcc                           ; 020a0f05
	v_cndmask_b32_e32 v4, v4, v8, vcc                           ; 02081104
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870112
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	v_cmp_le_u32_e32 vcc, s7, v4                                ; 7c960807
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_cndmask_b32_e32 v5, v5, v9, vcc                           ; 020a1305
	v_cmp_gt_i32_e32 vcc, 0, v2                                 ; 7c880480
	v_sub_nc_u32_e32 v10, 0, v5                                 ; 4c140a80
	s_waitcnt_depctr 0xfffd                                     ; bf88fffd
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_cndmask_b32_e32 v5, v5, v10, vcc                          ; 020a1505
	v_cmp_le_i32_e32 vcc, s3, v12                               ; 7c861803
	v_mul_lo_u32 v11, v5, s1                                    ; d72c000b 00000305
	v_cmp_le_i32_e64 s[12:13], s10, v5                          ; d443000c 00020a0a
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b2
	v_sub_nc_u32_e32 v11, v0, v11                               ; 4c161700
	v_mul_lo_u32 v0, v0, s0                                     ; d72c0000 00000100
	v_lshlrev_b32_e32 v11, 2, v11                               ; 30161682
	v_cmp_le_i32_e64 s[0:1], s4, v11                            ; d4430000 00021604
	s_or_b64 s[8:9], vcc, s[0:1]                                ; 8c88006a
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_or_b64 s[8:9], s[8:9], s[12:13]                           ; 8c880c08
	s_and_saveexec_b64 s[8:9], s[8:9]                           ; be882108
BB2:
	v_mov_b16_e32 v2.l, 0                                       ; 7e043880
	s_and_not1_b64 exec, s[8:9], exec                           ; 91fe7e08
	s_cbranch_execz BB7                                         ; bfa50013
BB5:
	s_mov_b32 s10, s2                                           ; be8a0002
	s_movk_i32 s11, 0x8000                                      ; b00b8000
	s_load_b128 s[16:19], s[10:11], 0x10                        ; f4080405 f8000010
	v_mul_lo_u32 v2, v12, s4                                    ; d72c0002 0000090c
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_add_nc_u32_e32 v2, v2, v11                                ; 4a041702
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_lo_u32 v2, v2, s5                                     ; d72c0002 00000b02
	v_mul_lo_u32 v2, v2, s6                                     ; d72c0002 00000d02
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_add_lshl_u32 v2, v2, v5, 1                                ; d6470002 02060b02
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	buffer_load_d16_b16 v2, v2, s[16:19], 0 offen               ; e0800000 80440202
BB7:
	s_mov_b64 exec, s[8:9]                                      ; befe0108
	v_add_nc_u32_e32 v3, 1, v12                                 ; 4a061881
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a1
	v_cmp_le_i32_e64 s[10:11], s3, v3                           ; d443000a 00020603
	s_or_b64 s[14:15], s[10:11], s[0:1]                         ; 8c8e000a
	s_or_b64 s[14:15], s[14:15], s[12:13]                       ; 8c8e0c0e
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_and_b64 exec, s[14:15], exec                              ; 8bfe7e0e
BB8:
	v_mov_b16_e32 v6.h, 0                                       ; 7f0c3880
	s_and_not1_b64 exec, s[8:9], exec                           ; 91fe7e08
	s_cbranch_execz BB13                                        ; bfa50012
BB11:
	s_mov_b32 s14, s2                                           ; be8e0002
	s_movk_i32 s15, 0x8000                                      ; b00f8000
	s_load_b128 s[16:19], s[14:15], 0x10                        ; f4080407 f8000010
	v_mul_lo_u32 v4, v3, s4                                     ; d72c0004 00000903
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e32 v4, v4, v11                                ; 4a081704
	v_mul_lo_u32 v4, v4, s5                                     ; d72c0004 00000b04
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_lo_u32 v4, v4, s6                                     ; d72c0004 00000d04
	v_add_lshl_u32 v4, v4, v5, 1                                ; d6470004 02060b04
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	buffer_load_d16_hi_b16 v6, v4, s[16:19], 0 offen            ; e08c0000 80440604
BB13:
	s_mov_b64 exec, s[8:9]                                      ; befe0108
	v_add_nc_u32_e32 v4, 2, v12                                 ; 4a081882
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a1
	v_cmp_le_i32_e64 s[14:15], s3, v4                           ; d443000e 00020803
	s_or_b64 s[16:17], s[14:15], s[0:1]                         ; 8c90000e
	s_or_b64 s[16:17], s[16:17], s[12:13]                       ; 8c900c10
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_and_b64 exec, s[16:17], exec                              ; 8bfe7e10
BB14:
	v_mov_b16_e32 v9.l, 0                                       ; 7e123880
	s_and_not1_b64 exec, s[8:9], exec                           ; 91fe7e08
	s_cbranch_execz BB19                                        ; bfa50012
BB17:
	s_mov_b32 s16, s2                                           ; be900002
	s_movk_i32 s17, 0x8000                                      ; b0118000
	s_load_b128 s[16:19], s[16:17], 0x10                        ; f4080408 f8000010
	v_mul_lo_u32 v7, v4, s4                                     ; d72c0007 00000904
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e32 v7, v7, v11                                ; 4a0e1707
	v_mul_lo_u32 v7, v7, s5                                     ; d72c0007 00000b07
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_lo_u32 v7, v7, s6                                     ; d72c0007 00000d07
	v_add_lshl_u32 v7, v7, v5, 1                                ; d6470007 02060b07
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	buffer_load_d16_b16 v9, v7, s[16:19], 0 offen               ; e0800000 80440907
BB19:
	s_mov_b64 exec, s[8:9]                                      ; befe0108
	v_add_nc_u32_e32 v7, 3, v12                                 ; 4a0e1883
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a1
	v_cmp_le_i32_e64 s[16:17], s3, v7                           ; d4430010 00020e03
	s_or_b64 s[0:1], s[16:17], s[0:1]                           ; 8c800010
	s_or_b64 s[0:1], s[0:1], s[12:13]                           ; 8c800c00
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_and_b64 exec, s[0:1], exec                                ; 8bfe7e00
BB20:
	v_mov_b16_e32 v15.h, 0                                      ; 7f1e3880
	s_and_not1_b64 exec, s[8:9], exec                           ; 91fe7e08
	s_cbranch_execz BB25                                        ; bfa50012
BB23:
	s_mov_b32 s0, s2                                            ; be800002
	s_movk_i32 s1, 0x8000                                       ; b0018000
	s_load_b128 s[20:23], s[0:1], 0x10                          ; f4080500 f8000010
	v_mul_lo_u32 v8, v7, s4                                     ; d72c0008 00000907
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e32 v8, v8, v11                                ; 4a101708
	v_mul_lo_u32 v8, v8, s5                                     ; d72c0008 00000b08
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_lo_u32 v8, v8, s6                                     ; d72c0008 00000d08
	v_add_lshl_u32 v8, v8, v5, 1                                ; d6470008 02060b08
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	buffer_load_d16_hi_b16 v15, v8, s[20:23], 0 offen           ; e08c0000 80450f08
BB25:
	s_movk_i32 s3, 0x8000                                       ; b0038000
	s_load_b128 s[20:23], s[2:3], null                          ; f4080501 f8000000
	s_mov_b64 exec, s[8:9]                                      ; befe0108
	v_add_lshl_u32 v0, v0, v1, 5                                ; d6470000 02160300
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	v_pack_b32_f16 v8, v2.l, v6.h op_sel:[0,1,0]                ; d7111008 00020d02
	v_mov_b16_e32 v9.h, v15.h                                   ; 7f12398f
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	buffer_store_b64 v[8:9], v0, s[20:23], 0 offen              ; e06c0000 80450800
	v_add_nc_u32_e32 v1, 1, v11                                 ; 4a021681
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a1
	v_cmp_le_i32_e64 s[0:1], s4, v1                             ; d4430000 00020204
	s_or_b64 s[18:19], vcc, s[0:1]                              ; 8c92006a
	s_or_b64 s[18:19], s[18:19], s[12:13]                       ; 8c920c12
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_and_b64 exec, s[18:19], exec                              ; 8bfe7e12
BB26:
	v_mov_b16_e32 v8.l, 0                                       ; 7e103880
	s_and_not1_b64 exec, s[8:9], exec                           ; 91fe7e08
	s_cbranch_execz BB31                                        ; bfa50011
BB29:
	s_load_b128 s[24:27], s[2:3], 0x10                          ; f4080601 f8000010
	v_mul_lo_u32 v2, v12, s4                                    ; d72c0002 0000090c
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_add_nc_u32_e32 v2, v2, v1                                 ; 4a040302
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_lo_u32 v2, v2, s5                                     ; d72c0002 00000b02
	v_mul_lo_u32 v2, v2, s6                                     ; d72c0002 00000d02
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_add_lshl_u32 v2, v2, v5, 1                                ; d6470002 02060b02
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	buffer_load_d16_b16 v8, v2, s[24:27], 0 offen               ; e0800000 80460802
BB31:
	s_mov_b64 exec, s[8:9]                                      ; befe0108
	s_or_b64 s[18:19], s[10:11], s[0:1]                         ; 8c92000a
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_or_b64 s[18:19], s[18:19], s[12:13]                       ; 8c920c12
	s_and_b64 exec, s[18:19], exec                              ; 8bfe7e12
BB32:
	v_mov_b16_e32 v14.h, 0                                      ; 7f1c3880
	s_and_not1_b64 exec, s[8:9], exec                           ; 91fe7e08
	s_cbranch_execz BB37                                        ; bfa50010
BB35:
	s_load_b128 s[24:27], s[2:3], 0x10                          ; f4080601 f8000010
	v_mul_lo_u32 v2, v3, s4                                     ; d72c0002 00000903
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e32 v2, v2, v1                                 ; 4a040302
	v_mul_lo_u32 v2, v2, s5                                     ; d72c0002 00000b02
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_lo_u32 v2, v2, s6                                     ; d72c0002 00000d02
	v_add_lshl_u32 v2, v2, v5, 1                                ; d6470002 02060b02
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	buffer_load_d16_hi_b16 v14, v2, s[24:27], 0 offen           ; e08c0000 80460e02
BB37:
	s_mov_b64 exec, s[8:9]                                      ; befe0108
	s_or_b64 s[18:19], s[14:15], s[0:1]                         ; 8c92000e
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_or_b64 s[18:19], s[18:19], s[12:13]                       ; 8c920c12
	s_and_b64 exec, s[18:19], exec                              ; 8bfe7e12
BB38:
	v_mov_b16_e32 v17.l, 0                                      ; 7e223880
	s_and_not1_b64 exec, s[8:9], exec                           ; 91fe7e08
	s_cbranch_execz BB43                                        ; bfa50010
BB41:
	s_load_b128 s[24:27], s[2:3], 0x10                          ; f4080601 f8000010
	v_mul_lo_u32 v2, v4, s4                                     ; d72c0002 00000904
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e32 v2, v2, v1                                 ; 4a040302
	v_mul_lo_u32 v2, v2, s5                                     ; d72c0002 00000b02
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_lo_u32 v2, v2, s6                                     ; d72c0002 00000d02
	v_add_lshl_u32 v2, v2, v5, 1                                ; d6470002 02060b02
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	buffer_load_d16_b16 v17, v2, s[24:27], 0 offen              ; e0800000 80461102
BB43:
	s_mov_b64 exec, s[8:9]                                      ; befe0108
	s_or_b64 s[0:1], s[16:17], s[0:1]                           ; 8c800010
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_or_b64 s[0:1], s[0:1], s[12:13]                           ; 8c800c00
	s_and_b64 exec, s[0:1], exec                                ; 8bfe7e00
BB44:
	v_mov_b16_e32 v19.h, 0                                      ; 7f263880
	s_and_not1_b64 exec, s[8:9], exec                           ; 91fe7e08
	s_cbranch_execz BB49                                        ; bfa50010
BB47:
	s_load_b128 s[24:27], s[2:3], 0x10                          ; f4080601 f8000010
	v_mul_lo_u32 v2, v7, s4                                     ; d72c0002 00000907
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e32 v2, v2, v1                                 ; 4a040302
	v_mul_lo_u32 v2, v2, s5                                     ; d72c0002 00000b02
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_lo_u32 v2, v2, s6                                     ; d72c0002 00000d02
	v_add_lshl_u32 v2, v2, v5, 1                                ; d6470002 02060b02
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	buffer_load_d16_hi_b16 v19, v2, s[24:27], 0 offen           ; e08c0000 80461302
BB49:
	s_mov_b64 exec, s[8:9]                                      ; befe0108
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	v_mov_b16_e32 v8.h, v14.h                                   ; 7f10398e
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_pack_b32_f16 v9, v17.l, v19.h op_sel:[0,1,0]              ; d7111009 00022711
	buffer_store_b64 v[8:9], v0, s[20:23], 0 offen offset:8     ; e06c0008 80450800
	v_add_nc_u32_e32 v1, 2, v11                                 ; 4a021682
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a1
	v_cmp_le_i32_e64 s[0:1], s4, v1                             ; d4430000 00020204
	s_or_b64 s[18:19], vcc, s[0:1]                              ; 8c92006a
	s_or_b64 s[18:19], s[18:19], s[12:13]                       ; 8c920c12
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_and_b64 exec, s[18:19], exec                              ; 8bfe7e12
BB50:
	v_mov_b16_e32 v8.l, 0                                       ; 7e103880
	s_and_not1_b64 exec, s[8:9], exec                           ; 91fe7e08
	s_cbranch_execz BB55                                        ; bfa50011
BB53:
	s_load_b128 s[24:27], s[2:3], 0x10                          ; f4080601 f8000010
	v_mul_lo_u32 v2, v12, s4                                    ; d72c0002 0000090c
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_add_nc_u32_e32 v2, v2, v1                                 ; 4a040302
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_lo_u32 v2, v2, s5                                     ; d72c0002 00000b02
	v_mul_lo_u32 v2, v2, s6                                     ; d72c0002 00000d02
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_add_lshl_u32 v2, v2, v5, 1                                ; d6470002 02060b02
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	buffer_load_d16_b16 v8, v2, s[24:27], 0 offen               ; e0800000 80460802
BB55:
	s_mov_b64 exec, s[8:9]                                      ; befe0108
	s_or_b64 s[18:19], s[10:11], s[0:1]                         ; 8c92000a
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_or_b64 s[18:19], s[18:19], s[12:13]                       ; 8c920c12
	s_and_b64 exec, s[18:19], exec                              ; 8bfe7e12
BB56:
	v_mov_b16_e32 v14.h, 0                                      ; 7f1c3880
	s_and_not1_b64 exec, s[8:9], exec                           ; 91fe7e08
	s_cbranch_execz BB61                                        ; bfa50010
BB59:
	s_load_b128 s[24:27], s[2:3], 0x10                          ; f4080601 f8000010
	v_mul_lo_u32 v2, v3, s4                                     ; d72c0002 00000903
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e32 v2, v2, v1                                 ; 4a040302
	v_mul_lo_u32 v2, v2, s5                                     ; d72c0002 00000b02
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_lo_u32 v2, v2, s6                                     ; d72c0002 00000d02
	v_add_lshl_u32 v2, v2, v5, 1                                ; d6470002 02060b02
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	buffer_load_d16_hi_b16 v14, v2, s[24:27], 0 offen           ; e08c0000 80460e02
BB61:
	s_mov_b64 exec, s[8:9]                                      ; befe0108
	s_or_b64 s[18:19], s[14:15], s[0:1]                         ; 8c92000e
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_or_b64 s[18:19], s[18:19], s[12:13]                       ; 8c920c12
	s_and_b64 exec, s[18:19], exec                              ; 8bfe7e12
BB62:
	v_mov_b16_e32 v17.l, 0                                      ; 7e223880
	s_and_not1_b64 exec, s[8:9], exec                           ; 91fe7e08
	s_cbranch_execz BB67                                        ; bfa50010
BB65:
	s_load_b128 s[24:27], s[2:3], 0x10                          ; f4080601 f8000010
	v_mul_lo_u32 v2, v4, s4                                     ; d72c0002 00000904
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e32 v2, v2, v1                                 ; 4a040302
	v_mul_lo_u32 v2, v2, s5                                     ; d72c0002 00000b02
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_lo_u32 v2, v2, s6                                     ; d72c0002 00000d02
	v_add_lshl_u32 v2, v2, v5, 1                                ; d6470002 02060b02
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	buffer_load_d16_b16 v17, v2, s[24:27], 0 offen              ; e0800000 80461102
BB67:
	s_mov_b64 exec, s[8:9]                                      ; befe0108
	s_or_b64 s[0:1], s[16:17], s[0:1]                           ; 8c800010
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_or_b64 s[0:1], s[0:1], s[12:13]                           ; 8c800c00
	s_and_b64 exec, s[0:1], exec                                ; 8bfe7e00
BB68:
	v_mov_b16_e32 v19.h, 0                                      ; 7f263880
	s_and_not1_b64 exec, s[8:9], exec                           ; 91fe7e08
	s_cbranch_execz BB73                                        ; bfa50010
BB71:
	s_load_b128 s[24:27], s[2:3], 0x10                          ; f4080601 f8000010
	v_mul_lo_u32 v2, v7, s4                                     ; d72c0002 00000907
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e32 v2, v2, v1                                 ; 4a040302
	v_mul_lo_u32 v2, v2, s5                                     ; d72c0002 00000b02
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_lo_u32 v2, v2, s6                                     ; d72c0002 00000d02
	v_add_lshl_u32 v2, v2, v5, 1                                ; d6470002 02060b02
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	buffer_load_d16_hi_b16 v19, v2, s[24:27], 0 offen           ; e08c0000 80461302
BB73:
	s_mov_b64 exec, s[8:9]                                      ; befe0108
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	v_mov_b16_e32 v8.h, v14.h                                   ; 7f10398e
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_pack_b32_f16 v9, v17.l, v19.h op_sel:[0,1,0]              ; d7111009 00022711
	buffer_store_b64 v[8:9], v0, s[20:23], 0 offen offset:16    ; e06c0010 80450800
	v_add_nc_u32_e32 v11, 3, v11                                ; 4a161683
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a1
	v_cmp_le_i32_e64 s[0:1], s4, v11                            ; d4430000 00021604
	s_or_b64 s[18:19], vcc, s[0:1]                              ; 8c92006a
	s_or_b64 s[18:19], s[18:19], s[12:13]                       ; 8c920c12
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_and_b64 exec, s[18:19], exec                              ; 8bfe7e12
BB74:
	v_mov_b16_e32 v8.l, 0                                       ; 7e103880
	s_and_not1_b64 exec, s[8:9], exec                           ; 91fe7e08
	s_cbranch_execz BB79                                        ; bfa50011
BB77:
	s_load_b128 s[24:27], s[2:3], 0x10                          ; f4080601 f8000010
	v_mul_lo_u32 v12, v12, s4                                   ; d72c000c 0000090c
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_add_nc_u32_e32 v12, v12, v11                              ; 4a18170c
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_lo_u32 v12, v12, s5                                   ; d72c000c 00000b0c
	v_mul_lo_u32 v12, v12, s6                                   ; d72c000c 00000d0c
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_add_lshl_u32 v12, v12, v5, 1                              ; d647000c 02060b0c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	buffer_load_d16_b16 v8, v12, s[24:27], 0 offen              ; e0800000 8046080c
BB79:
	s_mov_b64 exec, s[8:9]                                      ; befe0108
	s_or_b64 s[10:11], s[10:11], s[0:1]                         ; 8c8a000a
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_or_b64 s[10:11], s[10:11], s[12:13]                       ; 8c8a0c0a
	s_and_b64 exec, s[10:11], exec                              ; 8bfe7e0a
BB80:
	v_mov_b16_e32 v2.h, 0                                       ; 7f043880
	s_and_not1_b64 exec, s[8:9], exec                           ; 91fe7e08
	s_cbranch_execz BB85                                        ; bfa50010
BB83:
	s_load_b128 s[24:27], s[2:3], 0x10                          ; f4080601 f8000010
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e32 v3, v3, v11                                ; 4a061703
	v_mul_lo_u32 v3, v3, s5                                     ; d72c0003 00000b03
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_lo_u32 v3, v3, s6                                     ; d72c0003 00000d03
	v_add_lshl_u32 v3, v3, v5, 1                                ; d6470003 02060b03
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	buffer_load_d16_hi_b16 v2, v3, s[24:27], 0 offen            ; e08c0000 80460203
BB85:
	s_mov_b64 exec, s[8:9]                                      ; befe0108
	s_or_b64 s[10:11], s[14:15], s[0:1]                         ; 8c8a000e
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_or_b64 s[10:11], s[10:11], s[12:13]                       ; 8c8a0c0a
	s_and_b64 exec, s[10:11], exec                              ; 8bfe7e0a
BB86:
	v_mov_b16_e32 v13.l, 0                                      ; 7e1a3880
	s_and_not1_b64 exec, s[8:9], exec                           ; 91fe7e08
	s_cbranch_execz BB91                                        ; bfa50010
BB89:
	s_load_b128 s[24:27], s[2:3], 0x10                          ; f4080601 f8000010
	v_mul_lo_u32 v4, v4, s4                                     ; d72c0004 00000904
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e32 v4, v4, v11                                ; 4a081704
	v_mul_lo_u32 v4, v4, s5                                     ; d72c0004 00000b04
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_lo_u32 v4, v4, s6                                     ; d72c0004 00000d04
	v_add_lshl_u32 v4, v4, v5, 1                                ; d6470004 02060b04
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	buffer_load_d16_b16 v13, v4, s[24:27], 0 offen              ; e0800000 80460d04
BB91:
	s_mov_b64 exec, s[8:9]                                      ; befe0108
	s_or_b64 s[0:1], s[16:17], s[0:1]                           ; 8c800010
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_or_b64 s[0:1], s[0:1], s[12:13]                           ; 8c800c00
	s_and_b64 exec, s[0:1], exec                                ; 8bfe7e00
BB92:
	v_mov_b16_e32 v5.h, 0                                       ; 7f0a3880
	s_and_not1_b64 exec, s[8:9], exec                           ; 91fe7e08
	s_cbranch_execz BB97                                        ; bfa50010
BB95:
	s_load_b128 s[0:3], s[2:3], 0x10                            ; f4080001 f8000010
	v_mul_lo_u32 v7, v7, s4                                     ; d72c0007 00000907
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_add_nc_u32_e32 v7, v7, v11                                ; 4a0e1707
	v_mul_lo_u32 v7, v7, s5                                     ; d72c0007 00000b07
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_lo_u32 v7, v7, s6                                     ; d72c0007 00000d07
	v_add_lshl_u32 v7, v7, v5, 1                                ; d6470007 02060b07
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	buffer_load_d16_hi_b16 v5, v7, s[0:3], 0 offen              ; e08c0000 80400507
BB97:
	s_mov_b64 exec, s[8:9]                                      ; befe0108
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	v_mov_b16_e32 v8.h, v2.h                                    ; 7f103982
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_pack_b32_f16 v9, v13.l, v5.h op_sel:[0,1,0]               ; d7111009 00020b0d
	buffer_store_b64 v[8:9], v0, s[20:23], 0 offen offset:24    ; e06c0018 80450800
BB102:
	s_endpgm                                                    ; bfb00000
