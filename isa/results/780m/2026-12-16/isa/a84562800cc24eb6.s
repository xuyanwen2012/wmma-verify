disasm:
BB0:
	s_mov_b32 s0, s3                                            ; be800003
	s_movk_i32 s3, 0x8000                                       ; b0038000
	s_load_b128 s[16:19], s[2:3], 0x140                         ; f4080401 f8000140
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_buffer_load_b128 s[16:19], s[16:19], null                 ; f4280408 f8000000
	s_mul_i32 s12, s12, s8                                      ; 960c080c
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_add_u32 s11, s11, s12                                     ; 800b0c0b
	s_lshl_b32 s11, s11, 5                                      ; 840b850b
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_mul_i32 s17, s16, s17                                     ; 96111110
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_cmp_lt_u32 s11, s17                                       ; bf0a110b
	s_cbranch_scc0 BB16                                         ; bfa10796
BB1:
	s_clause 0x1                                                ; bf850001
	s_load_b256 s[24:31], s[2:3], 0x120                         ; f40c0601 f8000120
	s_load_b256 s[32:39], s[2:3], 0x20                          ; f40c0801 f8000020
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_buffer_load_b64 s[8:9], s[28:31], null                    ; f424020e f8000000
	v_min_u32_e32 v1, 0x7f, v0                                  ; 260200ff 0000007f
	s_add_u32 s1, s17, -1                                       ; 8001c111
	v_cvt_f32_u32_e32 v4, s16                                   ; 7e080c10
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870112
	v_and_b32_e32 v2, 31, v1                                    ; 3604029f
	v_rcp_f32_e32 v4, v4                                        ; 7e085504
	v_add_nc_u32_e32 v3, s11, v2                                ; 4a06040b
	v_lshrrev_b32_e32 v1, 5, v1                                 ; 32020285
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870152
	v_min_u32_e32 v3, s1, v3                                    ; 26060601
	v_lshlrev_b32_e32 v11, 1, v1                                ; 30160281
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_mul_f32_e32 v4, 0x4f7ffffe, v4                            ; 100808ff 4f7ffffe
	v_and_b32_e32 v12, -8, v11                                  ; 361816c8
	v_cvt_u32_f32_e32 v4, v4                                    ; 7e080f04
	v_sub_nc_u32_e32 v13, v11, v12                              ; 4c1a190b
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_readfirstlane_b32 s7, v4                                  ; 7e0e0504
	v_add_nc_u32_e32 v22, 1, v11                                ; 4a2c1681
	v_lshlrev_b32_e32 v16, 2, v13                               ; 30201a82
	s_mul_i32 s12, s16, s7                                      ; 960c0710
	v_and_b32_e32 v23, -8, v22                                  ; 362e2cc8
	v_add_nc_u32_e32 v17, 1, v16                                ; 4a222081
	s_sub_i32 s12, 0, s12                                       ; 818c0c80
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_mul_hi_u32 s12, s7, s12                                   ; 968c0c07
	s_add_u32 s7, s7, s12                                       ; 80070c07
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_mul_hi_u32 v5, v3, s7                                     ; d72d0005 00000f03
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	v_lshrrev_b32_e32 v14, 3, v11                               ; 321c1683
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	v_cmp_gt_u32_e64 s15, 31, v16                               ; d44c000f 0002209f
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_cndmask_b32_e32 v5, v5, v9, vcc_lo                        ; 020a1305
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870243
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v18, 2, v16 ; ca600f03 03122082
	v_cmp_gt_u32_e32 vcc_lo, 3, v14                             ; 7c981c83
	v_sub_nc_u32_e32 v23, v22, v23                              ; 4c2e2f16
	v_add_nc_u32_e32 v10, 1, v5                                 ; 4a140a81
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_lshlrev_b32_e32 v25, 2, v23                               ; 30322e82
	v_cmp_gt_u32_e64 s19, 31, v17                               ; d44c0013 0002229f
	v_cmp_gt_u32_e64 s20, 31, v18                               ; d44c0014 0002249f
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c2
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_lshrrev_b32_e32 v22, 3, v22                               ; 322c2c83
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_mad_u32_u24 v15, 3, v14, v5                               ; d60b000f 04161c83
	v_mad_u32_u24 v24, 3, v22, v5                               ; d60b0018 04162c83
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e64 s22, s8, v3                                ; d44c0016 00020608
	v_cmp_gt_u32_e64 s29, 31, v25                               ; d44c001d 0002329f
	v_cmp_gt_u32_e64 s23, s9, v15                               ; d44c0017 00021e09
	s_and_b32 s23, s23, s22                                     ; 8b171617
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 vcc_lo, s23, vcc_lo                               ; 8b6a6a17
	s_and_b32 s15, vcc_lo, s15                                  ; 8b0f0f6a
	s_and_b32 s19, vcc_lo, s19                                  ; 8b13136a
	v_dual_cndmask_b32 v19, 0, v3 :: v_dual_add_nc_u32 v26, 1, v25 ; ca600680 131a3281
	v_dual_cndmask_b32 v20, 0, v15 :: v_dual_add_nc_u32 v27, 2, v25 ; ca601e80 141a3282
	v_dual_cndmask_b32 v21, 0, v13 :: v_dual_add_nc_u32 v16, 3, v16 ; ca601a80 15102083
	s_and_b32 s20, vcc_lo, s20                                  ; 8b14146a
	v_cmp_gt_u32_e64 s30, 31, v26                               ; d44c001e 0002349f
	v_cmp_gt_u32_e64 s31, 31, v27                               ; d44c001f 0002369f
	v_cmp_gt_u32_e64 s21, 31, v16                               ; d44c0015 0002209f
	s_and_b32 s21, vcc_lo, s21                                  ; 8b15156a
	v_cmp_gt_u32_e32 vcc_lo, s9, v24                            ; 7c983009
	s_and_b32 s28, vcc_lo, s22                                  ; 8b1c166a
	v_cmp_gt_u32_e32 vcc_lo, 3, v22                             ; 7c982c83
	s_and_b32 vcc_lo, s28, vcc_lo                               ; 8b6a6a1c
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v28, 0, v3 :: v_dual_add_nc_u32 v25, 3, v25 ; ca600680 1c183283
	v_dual_cndmask_b32 v29, 0, v24 :: v_dual_cndmask_b32 v30, 0, v23 ; ca523080 1d1e2e80
	s_clause 0x1                                                ; bf850001
	image_load v[6:7], v[19:21], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080613
	image_load v[8:9], v[28:30], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008081c
	v_add_nc_u32_e32 v31, 64, v0                                ; 4a3e00c0
	s_and_b32 s29, vcc_lo, s29                                  ; 8b1d1d6a
	s_and_b32 s30, vcc_lo, s30                                  ; 8b1e1e6a
	s_and_b32 s31, vcc_lo, s31                                  ; 8b1f1f6a
	v_cmp_gt_u32_e64 s40, 31, v25                               ; d44c0028 0002329f
	v_min_u32_e32 v32, 0x7f, v31                                ; 26403eff 0000007f
	s_and_b32 s40, vcc_lo, s40                                  ; 8b28286a
	v_and_b32_e32 v33, 31, v32                                  ; 3642409f
	v_lshrrev_b32_e32 v32, 5, v32                               ; 32404085
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_add_nc_u32_e32 v34, s11, v33                              ; 4a44420b
	v_lshlrev_b32_e32 v41, 1, v32                               ; 30524081
	v_min_u32_e32 v34, s1, v34                                  ; 26444401
	v_and_b32_e32 v42, -8, v41                                  ; 365452c8
	v_add_nc_u32_e32 v52, 1, v41                                ; 4a685281
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a3
	v_mul_hi_u32 v35, v34, s7                                   ; d72d0023 00000f22
	v_sub_nc_u32_e32 v43, v41, v42                              ; 4c565529
	v_lshlrev_b32_e32 v46, 2, v43                               ; 305c5682
	v_mul_lo_u32 v36, v35, s16                                  ; d72c0024 00002123
	v_add_nc_u32_e32 v39, 1, v35                                ; 4a4e4681
	v_cmp_gt_u32_e64 s44, 31, v46                               ; d44c002c 00025c9f
	v_add_nc_u32_e32 v48, 2, v46                                ; 4a605c82
	v_add_nc_u32_e32 v47, 1, v46                                ; 4a5e5c81
	v_add_nc_u32_e32 v46, 3, v46                                ; 4a5c5c83
	v_sub_nc_u32_e32 v34, v34, v36                              ; 4c444922
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_subrev_nc_u32_e32 v37, s16, v34                           ; 4e4a4410
	v_cmp_le_u32_e32 vcc_lo, s16, v34                           ; 7c964410
	v_cndmask_b32_e32 v35, v35, v39, vcc_lo                     ; 02464f23
	v_dual_cndmask_b32 v34, v34, v37 :: v_dual_and_b32 v53, -8, v52 ; ca644b22 223468c8
	v_lshrrev_b32_e32 v44, 3, v41                               ; 32585283
	v_add_nc_u32_e32 v40, 1, v35                                ; 4a504681
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_4) ; bf870253
	v_cmp_le_u32_e64 s41, s16, v34                              ; d44b0029 00024410
	v_sub_nc_u32_e32 v53, v52, v53                              ; 4c6a6b34
	v_subrev_nc_u32_e32 v38, s16, v34                           ; 4e4c4410
	v_cmp_gt_u32_e64 s43, 3, v44                                ; d44c002b 00025883
	v_cndmask_b32_e64 v35, v35, v40, s41                        ; d5010023 00a65123
	v_lshlrev_b32_e32 v55, 2, v53                               ; 306e6a82
	v_cmp_gt_u32_e64 s45, 31, v47                               ; d44c002d 00025e9f
	v_cndmask_b32_e64 v34, v34, v38, s41                        ; d5010022 00a64d22
	v_cmp_gt_u32_e64 s46, 31, v48                               ; d44c002e 0002609f
	v_mul_lo_u32 v35, v35, s0                                   ; d72c0023 00000123
	v_add_nc_u32_e32 v56, 1, v55                                ; 4a706e81
	v_cmp_gt_u32_e64 s50, 31, v55                               ; d44c0032 00026e9f
	v_add_nc_u32_e32 v57, 2, v55                                ; 4a726e82
	v_add_nc_u32_e32 v55, 3, v55                                ; 4a6e6e83
	v_mul_lo_u32 v34, v34, s4                                   ; d72c0022 00000922
	v_cmp_gt_u32_e64 s47, 31, v46                               ; d44c002f 00025c9f
	v_subrev_nc_u32_e32 v35, s5, v35                            ; 4e464605
	v_lshrrev_b32_e32 v52, 3, v52                               ; 32686883
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_mad_u32_u24 v45, 3, v44, v35                              ; d60b002d 048e5883
	v_subrev_nc_u32_e32 v34, s6, v34                            ; 4e444406
	v_mad_u32_u24 v54, 3, v52, v35                              ; d60b0036 048e6883
	v_cmp_gt_u32_e64 s49, 3, v52                                ; d44c0031 00026883
	v_cmp_gt_u32_e64 s51, 31, v56                               ; d44c0033 0002709f
	v_cmp_gt_u32_e64 s42, s9, v45                               ; d44c002a 00025a09
	v_cmp_gt_u32_e32 vcc_lo, s8, v34                            ; 7c984408
	v_cmp_gt_u32_e64 s52, 31, v57                               ; d44c0034 0002729f
	v_cmp_gt_u32_e64 s48, s9, v54                               ; d44c0030 00026c09
	v_cmp_gt_u32_e64 s53, 31, v55                               ; d44c0035 00026e9f
	s_and_b32 s42, s42, vcc_lo                                  ; 8b2a6a2a
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s42, s42, s43                                     ; 8b2a2b2a
	s_and_b32 s44, s42, s44                                     ; 8b2c2c2a
	v_cndmask_b32_e64 v51, 0, v43, s42                          ; d5010033 00aa5680
	s_and_b32 s45, s42, s45                                     ; 8b2d2d2a
	s_and_b32 s46, s42, s46                                     ; 8b2e2e2a
	s_and_b32 s47, s42, s47                                     ; 8b2f2f2a
	s_and_b32 s48, s48, vcc_lo                                  ; 8b306a30
	v_cndmask_b32_e64 v49, 0, v34, s42                          ; d5010031 00aa4480
	v_cndmask_b32_e64 v50, 0, v45, s42                          ; d5010032 00aa5a80
	s_and_b32 s48, s48, s49                                     ; 8b303130
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v58, 0, v34, s48                          ; d501003a 00c24480
	v_cndmask_b32_e64 v59, 0, v54, s48                          ; d501003b 00c26c80
	v_cndmask_b32_e64 v60, 0, v53, s48                          ; d501003c 00c26a80
	s_clause 0x1                                                ; bf850001
	image_load v[14:15], v[49:51], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080e31
	image_load v[16:17], v[58:60], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008103a
	s_movk_i32 s54, 0xff                                        ; b03600ff
	s_and_b32 s50, s48, s50                                     ; 8b323230
	s_and_b32 s51, s48, s51                                     ; 8b333330
	s_and_b32 s52, s48, s52                                     ; 8b343430
	s_and_b32 s53, s48, s53                                     ; 8b353530
	v_add_nc_u32_e32 v76, 0x80, v0                              ; 4a9800ff 00000080
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_min_u32_e32 v61, s54, v0                                  ; 267a0036
	v_min_u32_e32 v31, s54, v31                                 ; 263e3e36
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	v_min_u32_e32 v76, s54, v76                                 ; 26989836
	v_and_b32_e32 v63, 3, v61                                   ; 367e7a83
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_lshrrev_b32_e32 v62, 5, v61                               ; 327c7a85
	v_bfe_u32 v61, v61, 2, 3                                    ; d610003d 020d053d
	v_lshrrev_b32_e32 v69, 5, v31                               ; 328a3e85
	v_and_b32_e32 v70, 3, v31                                   ; 368c3e83
	v_bfe_u32 v31, v31, 2, 3                                    ; d610001f 020d051f
	v_and_b32_e32 v78, 3, v76                                   ; 369c9883
	s_add_u32 s55, s18, -1                                      ; 8037c112
	v_lshrrev_b32_e32 v77, 5, v76                               ; 329a9885
	v_bfe_u32 v76, v76, 2, 3                                    ; d610004c 020d054c
	v_lshl_add_u32 v62, v62, 2, v63                             ; d646003e 04fd053e
	v_lshl_add_u32 v64, v61, 1, s10                             ; d6460040 0029033d
	v_lshl_add_u32 v71, v31, 1, s10                             ; d6460047 0029031f
	v_lshl_add_u32 v69, v69, 2, v70                             ; d6460045 05190545
	v_lshl_add_u32 v79, v76, 1, s10                             ; d646004f 0029034c
	v_add_nc_u32_e32 v84, 0xc0, v0                              ; 4aa800ff 000000c0
	v_and_b32_e32 v67, 3, v62                                   ; 36867c83
	v_lshrrev_b32_e32 v65, 2, v62                               ; 32827c82
	v_min_u32_e32 v66, s55, v64                                 ; 26848037
	v_add_nc_u32_e32 v64, 1, v64                                ; 4a808081
	v_min_u32_e32 v73, s55, v71                                 ; 26928e37
	v_add_nc_u32_e32 v71, 1, v71                                ; 4a8e8e81
	v_and_b32_e32 v74, 3, v69                                   ; 36948a83
	v_lshrrev_b32_e32 v72, 2, v69                               ; 32908a82
	v_min_u32_e32 v81, s55, v79                                 ; 26a29e37
	v_add_nc_u32_e32 v79, 1, v79                                ; 4a9e9e81
	v_min_u32_e32 v84, s54, v84                                 ; 26a8a836
	v_mul_lo_u32 v65, v65, s18                                  ; d72c0041 00002541
	v_min_u32_e32 v64, s55, v64                                 ; 26808037
	v_min_u32_e32 v71, s55, v71                                 ; 268e8e37
	v_mul_lo_u32 v72, v72, s18                                  ; d72c0048 00002548
	v_and_b32_e32 v86, 3, v84                                   ; 36aca883
	v_lshrrev_b32_e32 v85, 5, v84                               ; 32aaa885
	v_bfe_u32 v84, v84, 2, 3                                    ; d6100054 020d0554
	v_lshl_add_u32 v77, v77, 2, v78                             ; d646004d 0539054d
	v_add_lshl_u32 v68, v65, v66, 2                             ; d6470044 020a8541
	v_add_lshl_u32 v65, v65, v64, 2                             ; d6470041 020a8141
	v_lshl_add_u32 v85, v85, 2, v86                             ; d6460055 05590555
	v_lshl_add_u32 v87, v84, 1, s10                             ; d6460057 00290354
	v_min_u32_e32 v79, s55, v79                                 ; 269e9e37
	v_add_lshl_u32 v75, v72, v73, 2                             ; d647004b 020a9348
	v_add_lshl_u32 v72, v72, v71, 2                             ; d6470048 020a8f48
	v_lshrrev_b32_e32 v80, 2, v77                               ; 32a09a82
	v_and_b32_e32 v82, 3, v77                                   ; 36a49a83
	v_add_lshl_u32 v68, v68, v67, 3                             ; d6470044 020e8744
	v_add_lshl_u32 v65, v65, v67, 3                             ; d6470041 020e8741
	v_and_b32_e32 v90, 3, v85                                   ; 36b4aa83
	v_lshrrev_b32_e32 v88, 2, v85                               ; 32b0aa82
	v_min_u32_e32 v89, s55, v87                                 ; 26b2ae37
	v_add_nc_u32_e32 v87, 1, v87                                ; 4aaeae81
	v_add_lshl_u32 v75, v75, v74, 3                             ; d647004b 020e954b
	v_add_lshl_u32 v72, v72, v74, 3                             ; d6470048 020e9548
	v_mul_lo_u32 v80, v80, s18                                  ; d72c0050 00002550
	v_mul_lo_u32 v88, v88, s18                                  ; d72c0058 00002558
	v_min_u32_e32 v87, s55, v87                                 ; 26aeae37
	v_add_lshl_u32 v83, v80, v81, 2                             ; d6470053 020aa350
	v_add_lshl_u32 v80, v80, v79, 2                             ; d6470050 020a9f50
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870244
	v_add_lshl_u32 v91, v88, v89, 2                             ; d647005b 020ab358
	v_add_lshl_u32 v88, v88, v87, 2                             ; d6470058 020aaf58
	v_add_lshl_u32 v83, v83, v82, 3                             ; d6470053 020ea553
	v_add_lshl_u32 v80, v80, v82, 3                             ; d6470050 020ea550
	v_add_lshl_u32 v91, v91, v90, 3                             ; d647005b 020eb55b
	v_add_lshl_u32 v88, v88, v90, 3                             ; d6470058 020eb558
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[20:21], v68, s[24:27], 0 offen            ; e0540000 80461444
	buffer_load_b64 v[22:23], v65, s[24:27], 0 offen            ; e0540000 80461641
	buffer_load_b64 v[24:25], v75, s[24:27], 0 offen            ; e0540000 8046184b
	buffer_load_b64 v[26:27], v72, s[24:27], 0 offen            ; e0540000 80461a48
	buffer_load_b64 v[36:37], v83, s[24:27], 0 offen            ; e0540000 80462453
	buffer_load_b64 v[38:39], v80, s[24:27], 0 offen            ; e0540000 80462650
	buffer_load_b64 v[44:45], v91, s[24:27], 0 offen            ; e0540000 80462c5b
	buffer_load_b64 v[46:47], v88, s[24:27], 0 offen            ; e0540000 80462e58
	v_add_nc_u32_e32 v92, 8, v12                                ; 4ab81888
	v_add_nc_u32_e32 v93, 8, v11                                ; 4aba1688
	v_add_nc_u32_e32 v101, 9, v11                               ; 4aca1689
	v_add_nc_u32_e32 v110, 8, v42                               ; 4adc5488
	v_add_nc_u32_e32 v111, 8, v41                               ; 4ade5288
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b4
	v_sub_nc_u32_e32 v92, v93, v92                              ; 4cb8b95d
	v_lshrrev_b32_e32 v93, 3, v93                               ; 32baba83
	v_and_b32_e32 v102, -8, v101                                ; 36cccac8
	v_lshlrev_b32_e32 v95, 2, v92                               ; 30beb882
	v_mad_u32_u24 v94, 3, v93, v5                               ; d60b005e 0416ba83
	v_sub_nc_u32_e32 v110, v111, v110                           ; 4cdcdd6f
	v_cmp_gt_u32_e64 s57, 3, v93                                ; d44c0039 0002ba83
	v_sub_nc_u32_e32 v102, v101, v102                           ; 4ccccd65
	v_add_nc_u32_e32 v96, 1, v95                                ; 4ac0be81
	v_cmp_gt_u32_e64 s58, 31, v95                               ; d44c003a 0002be9f
	v_add_nc_u32_e32 v97, 2, v95                                ; 4ac2be82
	v_add_nc_u32_e32 v95, 3, v95                                ; 4abebe83
	v_cmp_gt_u32_e64 s56, s9, v94                               ; d44c0038 0002bc09
	v_lshlrev_b32_e32 v113, 2, v110                             ; 30e2dc82
	v_lshlrev_b32_e32 v104, 2, v102                             ; 30d0cc82
	v_cmp_gt_u32_e64 s59, 31, v96                               ; d44c003b 0002c09f
	v_cmp_gt_u32_e64 s60, 31, v97                               ; d44c003c 0002c29f
	v_cmp_gt_u32_e64 s61, 31, v95                               ; d44c003d 0002be9f
	s_and_b32 s56, s56, s22                                     ; 8b381638
	v_cmp_gt_u32_e64 s70, 31, v113                              ; d44c0046 0002e29f
	v_add_nc_u32_e32 v114, 1, v113                              ; 4ae4e281
	v_add_nc_u32_e32 v115, 2, v113                              ; 4ae6e282
	v_add_nc_u32_e32 v113, 3, v113                              ; 4ae2e283
	v_cmp_gt_u32_e64 s64, 31, v104                              ; d44c0040 0002d09f
	v_add_nc_u32_e32 v119, 9, v41                               ; 4aee5289
	v_add_nc_u32_e32 v106, 2, v104                              ; 4ad4d082
	v_add_nc_u32_e32 v105, 1, v104                              ; 4ad2d081
	v_add_nc_u32_e32 v104, 3, v104                              ; 4ad0d083
	s_and_b32 s56, s56, s57                                     ; 8b383938
	v_lshrrev_b32_e32 v101, 3, v101                             ; 32caca83
	v_and_b32_e32 v120, -8, v119                                ; 36f0eec8
	v_cndmask_b32_e64 v98, 0, v3, s56                           ; d5010062 00e20680
	s_and_b32 s58, s56, s58                                     ; 8b3a3a38
	s_and_b32 s59, s56, s59                                     ; 8b3b3b38
	v_cndmask_b32_e64 v100, 0, v92, s56                         ; d5010064 00e2b880
	s_and_b32 s60, s56, s60                                     ; 8b3c3c38
	s_and_b32 s61, s56, s61                                     ; 8b3d3d38
	v_cndmask_b32_e64 v99, 0, v94, s56                          ; d5010063 00e2bc80
	v_cmp_gt_u32_e64 s65, 31, v105                              ; d44c0041 0002d29f
	v_mad_u32_u24 v103, 3, v101, v5                             ; d60b0067 0416ca83
	v_cmp_gt_u32_e64 s63, 3, v101                               ; d44c003f 0002ca83
	v_cmp_gt_u32_e64 s66, 31, v106                              ; d44c0042 0002d49f
	v_sub_nc_u32_e32 v120, v119, v120                           ; 4cf0f177
	v_cmp_gt_u32_e64 s67, 31, v104                              ; d44c0043 0002d09f
	v_lshrrev_b32_e32 v111, 3, v111                             ; 32dede83
	v_cmp_gt_u32_e64 s62, s9, v103                              ; d44c003e 0002ce09
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3) ; bf870194
	v_lshlrev_b32_e32 v122, 2, v120                             ; 30f4f082
	v_mad_u32_u24 v112, 3, v111, v35                            ; d60b0070 048ede83
	v_cmp_gt_u32_e64 s69, 3, v111                               ; d44c0045 0002de83
	s_and_b32 s62, s62, s22                                     ; 8b3e163e
	v_add_nc_u32_e32 v124, 2, v122                              ; 4af8f482
	v_add_nc_u32_e32 v123, 1, v122                              ; 4af6f481
	v_cmp_gt_u32_e64 s76, 31, v122                              ; d44c004c 0002f49f
	v_add_nc_u32_e32 v122, 3, v122                              ; 4af4f483
	v_cmp_gt_u32_e64 s71, 31, v114                              ; d44c0047 0002e49f
	s_and_b32 s62, s62, s63                                     ; 8b3e3f3e
	v_cmp_gt_u32_e64 s68, s9, v112                              ; d44c0044 0002e009
	v_cmp_gt_u32_e64 s72, 31, v115                              ; d44c0048 0002e69f
	v_cmp_gt_u32_e64 s73, 31, v113                              ; d44c0049 0002e29f
	v_cndmask_b32_e64 v107, 0, v3, s62                          ; d501006b 00fa0680
	v_cndmask_b32_e64 v108, 0, v103, s62                        ; d501006c 00face80
	s_and_b32 s64, s62, s64                                     ; 8b40403e
	s_and_b32 s65, s62, s65                                     ; 8b41413e
	v_cndmask_b32_e64 v109, 0, v102, s62                        ; d501006d 00facc80
	s_and_b32 s66, s62, s66                                     ; 8b42423e
	s_and_b32 s67, s62, s67                                     ; 8b43433e
	v_lshrrev_b32_e32 v119, 3, v119                             ; 32eeee83
	s_and_b32 s68, s68, vcc_lo                                  ; 8b446a44
	v_cmp_gt_u32_e64 s77, 31, v123                              ; d44c004d 0002f69f
	v_cmp_gt_u32_e64 s78, 31, v124                              ; d44c004e 0002f89f
	s_and_b32 s68, s68, s69                                     ; 8b444544
	v_cmp_gt_u32_e64 s79, 31, v122                              ; d44c004f 0002f49f
	v_mad_u32_u24 v121, 3, v119, v35                            ; d60b0079 048eee83
	v_cmp_gt_u32_e64 s75, 3, v119                               ; d44c004b 0002ee83
	v_cndmask_b32_e64 v118, 0, v110, s68                        ; d5010076 0112dc80
	v_cndmask_b32_e64 v116, 0, v34, s68                         ; d5010074 01124480
	s_and_b32 s70, s68, s70                                     ; 8b464644
	s_and_b32 s71, s68, s71                                     ; 8b474744
	s_and_b32 s72, s68, s72                                     ; 8b484844
	v_cndmask_b32_e64 v117, 0, v112, s68                        ; d5010075 0112e080
	s_and_b32 s73, s68, s73                                     ; 8b494944
	v_cmp_gt_u32_e64 s74, s9, v121                              ; d44c004a 0002f209
	s_and_b32 s74, s74, vcc_lo                                  ; 8b4a6a4a
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s74, s74, s75                                     ; 8b4a4b4a
	v_cndmask_b32_e64 v125, 0, v34, s74                         ; d501007d 012a4480
	v_cndmask_b32_e64 v127, 0, v120, s74                        ; d501007f 012af080
	v_cndmask_b32_e64 v126, 0, v121, s74                        ; d501007e 012af280
	s_clause 0x3                                                ; bf850003
	image_load v[18:19], v[98:100], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081262
	image_load v[28:29], v[107:109], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081c6b
	image_load v[48:49], v[116:118], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00083074
	image_load v[50:51], v[125:127], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008327d
	v_add_nc_u32_e32 v128, 32, v62                              ; 4b007ca0
	v_add_nc_u32_e32 v131, 32, v69                              ; 4b068aa0
	s_and_b32 s76, s74, s76                                     ; 8b4c4c4a
	s_and_b32 s77, s74, s77                                     ; 8b4d4d4a
	s_and_b32 s78, s74, s78                                     ; 8b4e4e4a
	s_and_b32 s79, s74, s79                                     ; 8b4f4f4a
	v_add_nc_u32_e32 v134, 32, v77                              ; 4b0c9aa0
	v_add_nc_u32_e32 v137, 32, v85                              ; 4b12aaa0
	v_lshrrev_b32_e32 v129, 2, v128                             ; 33030082
	v_and_b32_e32 v128, 3, v128                                 ; 37010083
	v_lshrrev_b32_e32 v132, 2, v131                             ; 33090682
	v_and_b32_e32 v131, 3, v131                                 ; 37070683
	v_lshrrev_b32_e32 v135, 2, v134                             ; 330f0c82
	v_and_b32_e32 v134, 3, v134                                 ; 370d0c83
	v_lshrrev_b32_e32 v138, 2, v137                             ; 33151282
	v_and_b32_e32 v137, 3, v137                                 ; 37131283
	v_mul_lo_u32 v129, v129, s18                                ; d72c0081 00002581
	v_mul_lo_u32 v132, v132, s18                                ; d72c0084 00002584
	v_mul_lo_u32 v135, v135, s18                                ; d72c0087 00002587
	v_mul_lo_u32 v138, v138, s18                                ; d72c008a 0000258a
	v_add_lshl_u32 v130, v129, v66, 2                           ; d6470082 020a8581
	v_add_lshl_u32 v129, v129, v64, 2                           ; d6470081 020a8181
	v_add_lshl_u32 v133, v132, v73, 2                           ; d6470085 020a9384
	v_add_lshl_u32 v132, v132, v71, 2                           ; d6470084 020a8f84
	v_add_lshl_u32 v136, v135, v81, 2                           ; d6470088 020aa387
	v_add_lshl_u32 v135, v135, v79, 2                           ; d6470087 020a9f87
	v_add_lshl_u32 v130, v130, v128, 3                          ; d6470082 020f0182
	v_add_lshl_u32 v129, v129, v128, 3                          ; d6470081 020f0181
	v_add_lshl_u32 v133, v133, v131, 3                          ; d6470085 020f0785
	v_add_lshl_u32 v139, v138, v89, 2                           ; d647008b 020ab38a
	v_add_lshl_u32 v138, v138, v87, 2                           ; d647008a 020aaf8a
	v_add_lshl_u32 v132, v132, v131, 3                          ; d6470084 020f0784
	v_add_lshl_u32 v136, v136, v134, 3                          ; d6470088 020f0d88
	v_add_lshl_u32 v135, v135, v134, 3                          ; d6470087 020f0d87
	v_add_lshl_u32 v139, v139, v137, 3                          ; d647008b 020f138b
	v_add_lshl_u32 v138, v138, v137, 3                          ; d647008a 020f138a
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[52:53], v130, s[24:27], 0 offen           ; e0540000 80463482
	buffer_load_b64 v[54:55], v129, s[24:27], 0 offen           ; e0540000 80463681
	buffer_load_b64 v[56:57], v133, s[24:27], 0 offen           ; e0540000 80463885
	buffer_load_b64 v[58:59], v132, s[24:27], 0 offen           ; e0540000 80463a84
	buffer_load_b64 v[92:93], v136, s[24:27], 0 offen           ; e0540000 80465c88
	buffer_load_b64 v[94:95], v135, s[24:27], 0 offen           ; e0540000 80465e87
	buffer_load_b64 v[96:97], v139, s[24:27], 0 offen           ; e0540000 8046608b
	buffer_load_b64 v[98:99], v138, s[24:27], 0 offen           ; e0540000 8046628a
	v_add_nc_u32_e32 v12, 16, v12                               ; 4a181890
	v_add_nc_u32_e32 v144, 16, v11                              ; 4b201690
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v12, v144, v12                             ; 4c181990
	v_lshrrev_b32_e32 v144, 3, v144                             ; 33212083
	v_lshlrev_b32_e32 v146, 2, v12                              ; 31241882
	v_mad_u32_u24 v145, 3, v144, v5                             ; d60b0091 04172083
	v_cmp_gt_u32_e64 s81, 3, v144                               ; d44c0051 00032083
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_4) ; bf870253
	v_cmp_gt_u32_e64 s82, 31, v146                              ; d44c0052 0003249f
	v_dual_mov_b32 v140, 0xffff :: v_dual_add_nc_u32 v147, 1, v146 ; ca2000ff 8c932481 0000ffff
	v_add_nc_u32_e32 v148, 2, v146                              ; 4b292482
	v_add_nc_u32_e32 v146, 3, v146                              ; 4b252483
	v_cmp_gt_u32_e64 s80, s9, v145                              ; d44c0050 00032209
	v_cmp_gt_u32_e64 s83, 31, v147                              ; d44c0053 0003269f
	v_cndmask_b32_e64 v142, 0, v140, s15                        ; d501008e 003f1880
	s_and_b32 s80, s80, s22                                     ; 8b501650
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s80, s80, s81                                     ; 8b505150
	v_cndmask_b32_e64 v150, 0, v145, s80                        ; d5010096 01432280
	v_cndmask_b32_e64 v149, 0, v3, s80                          ; d5010095 01420680
	v_cndmask_b32_e64 v151, 0, v12, s80                         ; d5010097 01421880
	image_load v[12:13], v[149:151], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080c95
	v_cndmask_b32_e64 v143, 0, v140, s21                        ; d501008f 00571880
	v_cndmask_b32_e64 v141, 0, v140, s19                        ; d501008d 004f1880
	v_cmp_gt_u32_e64 s84, 31, v148                              ; d44c0054 0003289f
	v_cmp_gt_u32_e64 s85, 31, v146                              ; d44c0055 0003249f
	v_add_nc_u32_e32 v11, 17, v11                               ; 4a161691
	s_and_b32 s82, s80, s82                                     ; 8b525250
	s_and_b32 s83, s80, s83                                     ; 8b535350
	v_cndmask_b32_e64 v152, 0, v140, s20                        ; d5010098 00531880
	v_cndmask_b32_e64 v153, 0, v140, s30                        ; d5010099 007b1880
	v_cndmask_b32_e64 v154, 0, v140, s29                        ; d501009a 00771880
	v_cndmask_b32_e64 v155, 0, v140, s40                        ; d501009b 00a31880
	v_lshl_or_b32 v141, v141, 16, v142                          ; d656008d 0639218d
	s_and_b32 s84, s80, s84                                     ; 8b545450
	v_cndmask_b32_e64 v156, 0, v140, s31                        ; d501009c 007f1880
	s_and_b32 s85, s80, s85                                     ; 8b555550
	v_and_b32_e32 v157, -8, v11                                 ; 373a16c8
	v_lshl_or_b32 v143, v143, 16, v152                          ; d656008f 0661218f
	v_lshl_or_b32 v153, v153, 16, v154                          ; d6560099 06692199
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870123
	v_sub_nc_u32_e32 v157, v11, v157                            ; 4d3b3b0b
	v_lshrrev_b32_e32 v11, 3, v11                               ; 32161683
	v_lshlrev_b32_e32 v158, 2, v157                             ; 313d3a82
	v_mad_u32_u24 v5, 3, v11, v5                                ; d60b0005 04161683
	v_cmp_gt_u32_e64 s87, 3, v11                                ; d44c0057 00021683
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d3
	v_cmp_gt_u32_e64 s88, 31, v158                              ; d44c0058 00033c9f
	v_add_nc_u32_e32 v160, 2, v158                              ; 4b413c82
	v_add_nc_u32_e32 v159, 1, v158                              ; 4b3f3c81
	v_cmp_gt_u32_e64 s86, s9, v5                                ; d44c0056 00020a09
	s_and_b32 s86, s86, s22                                     ; 8b561656
	s_and_b32 s86, s86, s87                                     ; 8b565756
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v163, 0, v157, s86                        ; d50100a3 015b3a80
	v_cndmask_b32_e64 v161, 0, v3, s86                          ; d50100a1 015a0680
	v_cndmask_b32_e64 v162, 0, v5, s86                          ; d50100a2 015a0a80
	image_load v[4:5], v[161:163], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000804a1
	v_add_nc_u32_e32 v158, 3, v158                              ; 4b3d3c83
	v_add_nc_u32_e32 v42, 16, v42                               ; 4a545490
	v_add_nc_u32_e32 v168, 16, v41                              ; 4b505290
	v_cmp_gt_u32_e64 s90, 31, v160                              ; d44c005a 0003409f
	v_cmp_gt_u32_e64 s89, 31, v159                              ; d44c0059 00033e9f
	s_and_b32 s88, s86, s88                                     ; 8b585856
	v_lshl_or_b32 v155, v155, 16, v156                          ; d656009b 0671219b
	v_cndmask_b32_e64 v164, 0, v140, s45                        ; d50100a4 00b71880
	v_cndmask_b32_e64 v165, 0, v140, s44                        ; d50100a5 00b31880
	v_cndmask_b32_e64 v166, 0, v140, s47                        ; d50100a6 00bf1880
	v_cmp_gt_u32_e64 s91, 31, v158                              ; d44c005b 00033c9f
	v_cndmask_b32_e64 v167, 0, v140, s46                        ; d50100a7 00bb1880
	v_sub_nc_u32_e32 v42, v168, v42                             ; 4c5455a8
	v_lshrrev_b32_e32 v168, 3, v168                             ; 33515083
	s_and_b32 s89, s86, s89                                     ; 8b595956
	s_and_b32 s90, s86, s90                                     ; 8b5a5a56
	v_lshl_or_b32 v164, v164, 16, v165                          ; d65600a4 069521a4
	s_and_b32 s91, s86, s91                                     ; 8b5b5b56
	v_lshl_or_b32 v166, v166, 16, v167                          ; d65600a6 069d21a6
	v_lshlrev_b32_e32 v170, 2, v42                              ; 31545482
	v_mad_u32_u24 v169, 3, v168, v35                            ; d60b00a9 048f5083
	v_cmp_gt_u32_e64 s93, 3, v168                               ; d44c005d 00035083
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d3
	v_add_nc_u32_e32 v171, 1, v170                              ; 4b575481
	v_add_nc_u32_e32 v172, 2, v170                              ; 4b595482
	v_cmp_gt_u32_e64 s94, 31, v170                              ; d44c005e 0003549f
	v_cmp_gt_u32_e64 s92, s9, v169                              ; d44c005c 00035209
	s_and_b32 s92, s92, vcc_lo                                  ; 8b5c6a5c
	s_and_b32 s92, s92, s93                                     ; 8b5c5d5c
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v173, 0, v34, s92                         ; d50100ad 01724480
	v_cndmask_b32_e64 v175, 0, v42, s92                         ; d50100af 01725480
	v_cndmask_b32_e64 v174, 0, v169, s92                        ; d50100ae 01735280
	image_load v[10:11], v[173:175], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080aad
	v_add_nc_u32_e32 v170, 3, v170                              ; 4b555483
	v_add_nc_u32_e32 v41, 17, v41                               ; 4a525291
	v_cmp_gt_u32_e64 s95, 31, v171                              ; d44c005f 0003569f
	v_cmp_gt_u32_e64 s96, 31, v172                              ; d44c0060 0003589f
	s_and_b32 s94, s92, s94                                     ; 8b5e5e5c
	v_cmp_gt_u32_e64 s97, 31, v170                              ; d44c0061 0003549f
	v_and_b32_e32 v180, -8, v41                                 ; 376852c8
	v_cndmask_b32_e64 v176, 0, v140, s51                        ; d50100b0 00cf1880
	s_and_b32 s95, s92, s95                                     ; 8b5f5f5c
	v_cndmask_b32_e64 v177, 0, v140, s50                        ; d50100b1 00cb1880
	s_and_b32 s96, s92, s96                                     ; 8b60605c
	v_cndmask_b32_e64 v178, 0, v140, s53                        ; d50100b2 00d71880
	v_cndmask_b32_e64 v179, 0, v140, s52                        ; d50100b3 00d31880
	s_and_b32 s97, s92, s97                                     ; 8b61615c
	v_sub_nc_u32_e32 v180, v41, v180                            ; 4d696929
	v_lshrrev_b32_e32 v41, 3, v41                               ; 32525283
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_lshl_or_b32 v176, v176, 16, v177                          ; d65600b0 06c521b0
	v_lshl_or_b32 v178, v178, 16, v179                          ; d65600b2 06cd21b2
	v_lshlrev_b32_e32 v181, 2, v180                             ; 316b6882
	v_mad_u32_u24 v35, 3, v41, v35                              ; d60b0023 048e5283
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_nc_u32_e32 v182, 1, v181                              ; 4b6d6a81
	v_add_nc_u32_e32 v183, 2, v181                              ; 4b6f6a82
	v_cmp_gt_u32_e64 s98, 31, v181                              ; d44c0062 00036a9f
	v_cmp_gt_u32_e64 s9, s9, v35                                ; d44c0009 00024609
	s_and_b32 s9, s9, vcc_lo                                    ; 8b096a09
	v_cmp_gt_u32_e32 vcc_lo, 3, v41                             ; 7c985283
	s_and_b32 vcc_lo, s9, vcc_lo                                ; 8b6a6a09
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(VALU_DEP_1) ; bf8700d9
	v_dual_cndmask_b32 v184, 0, v34 :: v_dual_add_nc_u32 v181, 3, v181 ; ca604480 b8b56a83
	v_dual_cndmask_b32 v186, 0, v180 :: v_dual_cndmask_b32 v185, 0, v35 ; ca536880 bab84680
	image_load v[34:35], v[184:186], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000822b8
	v_mad_u32_u24 v61, 9, v62, v61                              ; d60b003d 04f67c89
	v_add_nc_u32_e32 v62, 64, v62                               ; 4a7c7cc0
	v_lshrrev_b32_e32 v187, 2, v62                              ; 33767c82
	v_and_b32_e32 v62, 3, v62                                   ; 367c7c83
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v187, v187, s18                                ; d72c00bb 000025bb
	v_add_lshl_u32 v66, v187, v66, 2                            ; d6470042 020a85bb
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_add_lshl_u32 v66, v66, v62, 3                             ; d6470042 020e7d42
	buffer_load_b64 v[40:41], v66, s[24:27], 0 offen            ; e0540000 80462842
	v_cmp_gt_u32_e64 s99, 31, v182                              ; d44c0063 00036c9f
	v_cmp_gt_u32_e64 s100, 31, v183                             ; d44c0064 00036e9f
	s_and_b32 s98, vcc_lo, s98                                  ; 8b62626a
	v_cmp_gt_u32_e64 s101, 31, v181                             ; d44c0065 00036a9f
	v_mad_u32_u24 v31, 9, v69, v31                              ; d60b001f 047e8a89
	v_add_nc_u32_e32 v69, 64, v69                               ; 4a8a8ac0
	v_mad_u32_u24 v76, 9, v77, v76                              ; d60b004c 05329a89
	v_add_nc_u32_e32 v77, 64, v77                               ; 4a9a9ac0
	v_mad_u32_u24 v84, 9, v85, v84                              ; d60b0054 0552aa89
	v_add_nc_u32_e32 v85, 64, v85                               ; 4aaaaac0
	v_add_lshl_u32 v187, v187, v64, 2                           ; d64700bb 020a81bb
	s_and_b32 s99, vcc_lo, s99                                  ; 8b63636a
	s_and_b32 s100, vcc_lo, s100                                ; 8b64646a
	s_and_b32 s101, vcc_lo, s101                                ; 8b65656a
	v_lshrrev_b32_e32 v188, 2, v69                              ; 33788a82
	v_and_b32_e32 v69, 3, v69                                   ; 368a8a83
	v_lshrrev_b32_e32 v189, 2, v77                              ; 337a9a82
	v_and_b32_e32 v77, 3, v77                                   ; 369a9a83
	v_lshrrev_b32_e32 v190, 2, v85                              ; 337caa82
	v_and_b32_e32 v85, 3, v85                                   ; 36aaaa83
	v_add_lshl_u32 v187, v187, v62, 3                           ; d64700bb 020e7dbb
	v_mul_lo_u32 v188, v188, s18                                ; d72c00bc 000025bc
	v_mul_lo_u32 v189, v189, s18                                ; d72c00bd 000025bd
	v_mul_lo_u32 v190, v190, s18                                ; d72c00be 000025be
	v_add_lshl_u32 v73, v188, v73, 2                            ; d6470049 020a93bc
	v_add_lshl_u32 v188, v188, v71, 2                           ; d64700bc 020a8fbc
	v_add_lshl_u32 v81, v189, v81, 2                            ; d6470051 020aa3bd
	v_add_lshl_u32 v189, v189, v79, 2                           ; d64700bd 020a9fbd
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_add_lshl_u32 v73, v73, v69, 3                             ; d6470049 020e8b49
	v_add_lshl_u32 v188, v188, v69, 3                           ; d64700bc 020e8bbc
	v_add_lshl_u32 v89, v190, v89, 2                            ; d6470059 020ab3be
	v_add_lshl_u32 v190, v190, v87, 2                           ; d64700be 020aafbe
	v_add_lshl_u32 v81, v81, v77, 3                             ; d6470051 020e9b51
	v_add_lshl_u32 v189, v189, v77, 3                           ; d64700bd 020e9bbd
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_add_lshl_u32 v89, v89, v85, 3                             ; d6470059 020eab59
	v_add_lshl_u32 v190, v190, v85, 3                           ; d64700be 020eabbe
	s_clause 0x6                                                ; bf850006
	buffer_load_b64 v[42:43], v187, s[24:27], 0 offen           ; e0540000 80462abb
	buffer_load_b64 v[64:65], v73, s[24:27], 0 offen            ; e0540000 80464049
	buffer_load_b64 v[66:67], v188, s[24:27], 0 offen           ; e0540000 804642bc
	buffer_load_b64 v[68:69], v81, s[24:27], 0 offen            ; e0540000 80464451
	buffer_load_b64 v[70:71], v189, s[24:27], 0 offen           ; e0540000 804646bd
	buffer_load_b64 v[72:73], v89, s[24:27], 0 offen            ; e0540000 80464859
	buffer_load_b64 v[74:75], v190, s[24:27], 0 offen           ; e0540000 80464abe
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_mad_u32_u24 v33, 5, v33, v32                              ; d60b0021 04824285
	v_lshlrev_b32_e32 v61, 4, v61                               ; 307a7a84
	v_lshlrev_b32_e32 v76, 4, v76                               ; 30989884
	v_lshlrev_b32_e32 v31, 4, v31                               ; 303e3e84
	v_lshlrev_b32_e32 v84, 4, v84                               ; 30a8a884
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v80, v6, v141                                 ; 36a11b06
	v_and_b32_e32 v81, v7, v143                                 ; 36a31f07
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v82, v8, v153                                 ; 36a53308
	v_and_b32_e32 v83, v9, v155                                 ; 36a73709
	v_cndmask_b32_e64 v191, 0, v140, s59                        ; d50100bf 00ef1880
	v_cndmask_b32_e64 v192, 0, v140, s58                        ; d50100c0 00eb1880
	v_cndmask_b32_e64 v193, 0, v140, s61                        ; d50100c1 00f71880
	v_cndmask_b32_e64 v194, 0, v140, s60                        ; d50100c2 00f31880
	v_lshlrev_b32_e32 v33, 4, v33                               ; 30424284
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3) ; bf870194
	v_lshl_or_b32 v191, v191, 16, v192                          ; d65600bf 070121bf
	v_lshl_or_b32 v193, v193, 16, v194                          ; d65600c1 070921c1
	ds_store_b128 v2, v[80:83]                                  ; db7c0000 00005002
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v80, v14, v164                                ; 36a1490e
	v_and_b32_e32 v81, v15, v166                                ; 36a34d0f
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v82, v16, v176                                ; 36a56110
	v_and_b32_e32 v83, v17, v178                                ; 36a76511
	v_cndmask_b32_e64 v195, 0, v140, s65                        ; d50100c3 01071880
	v_cndmask_b32_e64 v196, 0, v140, s64                        ; d50100c4 01031880
	v_cndmask_b32_e64 v197, 0, v140, s67                        ; d50100c5 010f1880
	v_cndmask_b32_e64 v198, 0, v140, s66                        ; d50100c6 010b1880
	v_cndmask_b32_e64 v199, 0, v140, s71                        ; d50100c7 011f1880
	v_cndmask_b32_e64 v200, 0, v140, s70                        ; d50100c8 011b1880
	v_cndmask_b32_e64 v201, 0, v140, s73                        ; d50100c9 01271880
	v_cndmask_b32_e64 v202, 0, v140, s72                        ; d50100ca 01231880
	v_cndmask_b32_e64 v203, 0, v140, s77                        ; d50100cb 01371880
	v_cndmask_b32_e64 v204, 0, v140, s76                        ; d50100cc 01331880
	v_cndmask_b32_e64 v205, 0, v140, s79                        ; d50100cd 013f1880
	v_cndmask_b32_e64 v206, 0, v140, s78                        ; d50100ce 013b1880
	v_lshl_or_b32 v195, v195, 16, v196                          ; d65600c3 071121c3
	v_mbcnt_lo_u32_b32 v207, -1, 0                              ; d71f00cf 000100c1
	v_lshl_or_b32 v197, v197, 16, v198                          ; d65600c5 071921c5
	v_lshl_or_b32 v199, v199, 16, v200                          ; d65600c7 072121c7
	v_lshl_or_b32 v201, v201, 16, v202                          ; d65600c9 072921c9
	v_lshl_or_b32 v203, v203, 16, v204                          ; d65600cb 073121cb
	v_lshl_or_b32 v205, v205, 16, v206                          ; d65600cd 073921cd
	ds_store_b128 v33, v[80:83]                                 ; db7c0000 00005021
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v61, v[20:23] offset:5120                     ; db7c1400 0000143d
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v31, v[24:27] offset:5120                     ; db7c1400 0000181f
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v76, v[36:39] offset:5120                     ; db7c1400 0000244c
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v84, v[44:47] offset:5120                     ; db7c1400 00002c54
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_bfe_u32 s102, s13, 0x40015                                ; 9366ff0d 00040015
	v_and_b32_e32 v208, 15, v207                                ; 37a19e8f
	s_mul_i32 s103, s102, 0xa00                                 ; 9667ff66 00000a00
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1) ; bf8704b1
	v_lshlrev_b32_e32 v210, 1, v208                             ; 31a5a081
	v_mad_u32_u24 v209, 0x50, v208, s103                        ; d60b00d1 019fa0ff 00000050
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_lshr_b32 s104, s13, 3                                     ; 8568830d
	v_lshl_add_u32 v211, s104, 4, v210                          ; d64600d3 07490868
	ds_load_b64 v[104:105], v209                                ; d9d80000 680000d1
	ds_load_b64 v[106:107], v209 offset:8                       ; d9d80008 6a0000d1
	ds_load_b64 v[108:109], v209 offset:16                      ; d9d80010 6c0000d1
	ds_load_b64 v[110:111], v209 offset:24                      ; d9d80018 6e0000d1
	ds_load_b64 v[112:113], v209 offset:1280                    ; d9d80500 700000d1
	ds_load_b64 v[114:115], v209 offset:1288                    ; d9d80508 720000d1
	ds_load_b64 v[116:117], v209 offset:1296                    ; d9d80510 740000d1
	ds_load_b64 v[118:119], v209 offset:1304                    ; d9d80518 760000d1
	ds_load_u16_d16 v120, v211 offset:5120                      ; da981400 780000d3
	ds_load_u16_d16_hi v120, v211 offset:5264                   ; da9c1490 780000d3
	ds_load_u16_d16 v121, v211 offset:5408                      ; da981520 790000d3
	ds_load_u16_d16_hi v121, v211 offset:5552                   ; da9c15b0 790000d3
	ds_load_u16_d16 v122, v211 offset:5696                      ; da981640 7a0000d3
	ds_load_u16_d16_hi v122, v211 offset:5840                   ; da9c16d0 7a0000d3
	ds_load_u16_d16 v123, v211 offset:5984                      ; da981760 7b0000d3
	ds_load_u16_d16_hi v123, v211 offset:6128                   ; da9c17f0 7b0000d3
	ds_load_u16_d16 v124, v211 offset:6272                      ; da981880 7c0000d3
	ds_load_u16_d16_hi v124, v211 offset:6416                   ; da9c1910 7c0000d3
	ds_load_u16_d16 v125, v211 offset:6560                      ; da9819a0 7d0000d3
	ds_load_u16_d16_hi v125, v211 offset:6704                   ; da9c1a30 7d0000d3
	ds_load_u16_d16 v126, v211 offset:6848                      ; da981ac0 7e0000d3
	ds_load_u16_d16_hi v126, v211 offset:6992                   ; da9c1b50 7e0000d3
	ds_load_u16_d16 v127, v211 offset:7136                      ; da981be0 7f0000d3
	ds_load_u16_d16_hi v127, v211 offset:7280                   ; da9c1c70 7f0000d3
	s_add_u32 s105, s13, 16                                     ; 8069900d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_lshr_b32 vcc_lo, s105, 3                                  ; 856a8369
	v_lshl_add_u32 v210, vcc_lo, 4, v210                        ; d64600d2 0749086a
	ds_load_u16_d16 v128, v210 offset:5120                      ; da981400 800000d2
	ds_load_u16_d16_hi v128, v210 offset:5264                   ; da9c1490 800000d2
	ds_load_u16_d16 v129, v210 offset:5408                      ; da981520 810000d2
	ds_load_u16_d16_hi v129, v210 offset:5552                   ; da9c15b0 810000d2
	ds_load_u16_d16 v130, v210 offset:5696                      ; da981640 820000d2
	ds_load_u16_d16_hi v130, v210 offset:5840                   ; da9c16d0 820000d2
	ds_load_u16_d16 v131, v210 offset:5984                      ; da981760 830000d2
	ds_load_u16_d16_hi v131, v210 offset:6128                   ; da9c17f0 830000d2
	ds_load_u16_d16 v132, v210 offset:6272                      ; da981880 840000d2
	ds_load_u16_d16_hi v132, v210 offset:6416                   ; da9c1910 840000d2
	ds_load_u16_d16 v133, v210 offset:6560                      ; da9819a0 850000d2
	ds_load_u16_d16_hi v133, v210 offset:6704                   ; da9c1a30 850000d2
	ds_load_u16_d16 v134, v210 offset:6848                      ; da981ac0 860000d2
	ds_load_u16_d16_hi v134, v210 offset:6992                   ; da9c1b50 860000d2
	ds_load_u16_d16 v135, v210 offset:7136                      ; da981be0 870000d2
	ds_load_u16_d16_hi v135, v210 offset:7280                   ; da9c1c70 870000d2
	ds_load_b64 v[144:145], v209 offset:32                      ; d9d80020 900000d1
	ds_load_b64 v[146:147], v209 offset:40                      ; d9d80028 920000d1
	ds_load_b64 v[148:149], v209 offset:48                      ; d9d80030 940000d1
	ds_load_b64 v[150:151], v209 offset:56                      ; d9d80038 960000d1
	ds_load_b64 v[152:153], v209 offset:1312                    ; d9d80520 980000d1
	ds_load_b64 v[154:155], v209 offset:1320                    ; d9d80528 9a0000d1
	ds_load_b64 v[156:157], v209 offset:1328                    ; d9d80530 9c0000d1
	ds_load_b64 v[158:159], v209 offset:1336                    ; d9d80538 9e0000d1
	ds_load_u16_d16 v160, v211 offset:7424                      ; da981d00 a00000d3
	ds_load_u16_d16_hi v160, v211 offset:7568                   ; da9c1d90 a00000d3
	ds_load_u16_d16 v161, v211 offset:7712                      ; da981e20 a10000d3
	ds_load_u16_d16_hi v161, v211 offset:7856                   ; da9c1eb0 a10000d3
	ds_load_u16_d16 v162, v211 offset:8000                      ; da981f40 a20000d3
	ds_load_u16_d16_hi v162, v211 offset:8144                   ; da9c1fd0 a20000d3
	ds_load_u16_d16 v163, v211 offset:8288                      ; da982060 a30000d3
	ds_load_u16_d16_hi v163, v211 offset:8432                   ; da9c20f0 a30000d3
	ds_load_u16_d16 v164, v211 offset:8576                      ; da982180 a40000d3
	ds_load_u16_d16_hi v164, v211 offset:8720                   ; da9c2210 a40000d3
	ds_load_u16_d16 v165, v211 offset:8864                      ; da9822a0 a50000d3
	ds_load_u16_d16_hi v165, v211 offset:9008                   ; da9c2330 a50000d3
	ds_load_u16_d16 v166, v211 offset:9152                      ; da9823c0 a60000d3
	ds_load_u16_d16_hi v166, v211 offset:9296                   ; da9c2450 a60000d3
	ds_load_u16_d16 v167, v211 offset:9440                      ; da9824e0 a70000d3
	ds_load_u16_d16_hi v167, v211 offset:9584                   ; da9c2570 a70000d3
	ds_load_u16_d16 v168, v210 offset:7424                      ; da981d00 a80000d2
	ds_load_u16_d16_hi v168, v210 offset:7568                   ; da9c1d90 a80000d2
	ds_load_u16_d16 v169, v210 offset:7712                      ; da981e20 a90000d2
	ds_load_u16_d16_hi v169, v210 offset:7856                   ; da9c1eb0 a90000d2
	ds_load_u16_d16 v170, v210 offset:8000                      ; da981f40 aa0000d2
	ds_load_u16_d16_hi v170, v210 offset:8144                   ; da9c1fd0 aa0000d2
	ds_load_u16_d16 v171, v210 offset:8288                      ; da982060 ab0000d2
	ds_load_u16_d16_hi v171, v210 offset:8432                   ; da9c20f0 ab0000d2
	ds_load_u16_d16 v172, v210 offset:8576                      ; da982180 ac0000d2
	ds_load_u16_d16_hi v172, v210 offset:8720                   ; da9c2210 ac0000d2
	ds_load_u16_d16 v173, v210 offset:8864                      ; da9822a0 ad0000d2
	ds_load_u16_d16_hi v173, v210 offset:9008                   ; da9c2330 ad0000d2
	ds_load_u16_d16 v174, v210 offset:9152                      ; da9823c0 ae0000d2
	ds_load_u16_d16_hi v174, v210 offset:9296                   ; da9c2450 ae0000d2
	ds_load_u16_d16 v175, v210 offset:9440                      ; da9824e0 af0000d2
	ds_load_u16_d16_hi v175, v210 offset:9584                   ; da9c2570 af0000d2
	s_waitcnt vmcnt(23)                                         ; bf895ff7
	v_and_b32_e32 v20, v18, v191                                ; 36297f12
	v_and_b32_e32 v21, v19, v193                                ; 362b8313
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	v_and_b32_e32 v22, v28, v195                                ; 362d871c
	v_and_b32_e32 v23, v29, v197                                ; 362f8b1d
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[176:183], v[104:111], v[120:127], 0 ; cc4040b0 1a02f168
	v_wmma_f32_16x16x16_f16 v[216:223], v[112:119], v[120:127], 0 ; cc4040d8 1a02f170
	ds_store_b128 v2, v[20:23] offset:2560                      ; db7c0a00 00001402
	s_waitcnt vmcnt(21)                                         ; bf8957f7
	v_and_b32_e32 v24, v48, v199                                ; 36318f30
	v_and_b32_e32 v25, v49, v201                                ; 36339331
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	v_and_b32_e32 v26, v50, v203                                ; 36359732
	v_and_b32_e32 v27, v51, v205                                ; 36379b33
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[16:23], v[104:111], v[128:135], 0 ; cc404010 1a030168
	v_wmma_f32_16x16x16_f16 v[104:111], v[112:119], v[128:135], 0 ; cc404068 1a030170
	ds_store_b128 v33, v[24:27] offset:2560                     ; db7c0a00 00001821
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v61, v[52:55] offset:9728                     ; db7c2600 0000343d
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v31, v[56:59] offset:9728                     ; db7c2600 0000381f
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v76, v[92:95] offset:9728                     ; db7c2600 00005c4c
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v84, v[96:99] offset:9728                     ; db7c2600 00006054
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_wmma_f32_16x16x16_f16 v[176:183], v[144:151], v[160:167], v[176:183] ; cc4040b0 1ec34190
	v_wmma_f32_16x16x16_f16 v[216:223], v[152:159], v[160:167], v[216:223] ; cc4040d8 1f634198
	v_cndmask_b32_e64 v212, 0, v140, s83                        ; d50100d4 014f1880
	ds_load_b64 v[48:49], v209 offset:2560                      ; d9d80a00 300000d1
	ds_load_b64 v[50:51], v209 offset:2568                      ; d9d80a08 320000d1
	ds_load_b64 v[52:53], v209 offset:2576                      ; d9d80a10 340000d1
	ds_load_b64 v[54:55], v209 offset:2584                      ; d9d80a18 360000d1
	ds_load_b64 v[88:89], v209 offset:3840                      ; d9d80f00 580000d1
	ds_load_b64 v[90:91], v209 offset:3848                      ; d9d80f08 5a0000d1
	ds_load_b64 v[92:93], v209 offset:3856                      ; d9d80f10 5c0000d1
	ds_load_b64 v[94:95], v209 offset:3864                      ; d9d80f18 5e0000d1
	ds_load_u16_d16 v96, v211 offset:9728                       ; da982600 600000d3
	ds_load_u16_d16_hi v96, v211 offset:9872                    ; da9c2690 600000d3
	ds_load_u16_d16 v97, v211 offset:10016                      ; da982720 610000d3
	ds_load_u16_d16_hi v97, v211 offset:10160                   ; da9c27b0 610000d3
	ds_load_u16_d16 v98, v211 offset:10304                      ; da982840 620000d3
	ds_load_u16_d16_hi v98, v211 offset:10448                   ; da9c28d0 620000d3
	ds_load_u16_d16 v99, v211 offset:10592                      ; da982960 630000d3
	ds_load_u16_d16_hi v99, v211 offset:10736                   ; da9c29f0 630000d3
	ds_load_u16_d16 v100, v211 offset:10880                     ; da982a80 640000d3
	ds_load_u16_d16_hi v100, v211 offset:11024                  ; da9c2b10 640000d3
	ds_load_u16_d16 v101, v211 offset:11168                     ; da982ba0 650000d3
	ds_load_u16_d16_hi v101, v211 offset:11312                  ; da9c2c30 650000d3
	ds_load_u16_d16 v102, v211 offset:11456                     ; da982cc0 660000d3
	ds_load_u16_d16_hi v102, v211 offset:11600                  ; da9c2d50 660000d3
	ds_load_u16_d16 v103, v211 offset:11744                     ; da982de0 670000d3
	ds_load_u16_d16_hi v103, v211 offset:11888                  ; da9c2e70 670000d3
	ds_load_u16_d16 v112, v210 offset:9728                      ; da982600 700000d2
	ds_load_u16_d16_hi v112, v210 offset:9872                   ; da9c2690 700000d2
	ds_load_u16_d16 v113, v210 offset:10016                     ; da982720 710000d2
	ds_load_u16_d16_hi v113, v210 offset:10160                  ; da9c27b0 710000d2
	ds_load_u16_d16 v114, v210 offset:10304                     ; da982840 720000d2
	ds_load_u16_d16_hi v114, v210 offset:10448                  ; da9c28d0 720000d2
	ds_load_u16_d16 v115, v210 offset:10592                     ; da982960 730000d2
	ds_load_u16_d16_hi v115, v210 offset:10736                  ; da9c29f0 730000d2
	ds_load_u16_d16 v116, v210 offset:10880                     ; da982a80 740000d2
	ds_load_u16_d16_hi v116, v210 offset:11024                  ; da9c2b10 740000d2
	ds_load_u16_d16 v117, v210 offset:11168                     ; da982ba0 750000d2
	ds_load_u16_d16_hi v117, v210 offset:11312                  ; da9c2c30 750000d2
	ds_load_u16_d16 v118, v210 offset:11456                     ; da982cc0 760000d2
	ds_load_u16_d16_hi v118, v210 offset:11600                  ; da9c2d50 760000d2
	ds_load_u16_d16 v119, v210 offset:11744                     ; da982de0 770000d2
	ds_load_u16_d16_hi v119, v210 offset:11888                  ; da9c2e70 770000d2
	ds_load_b64 v[120:121], v209 offset:2592                    ; d9d80a20 780000d1
	ds_load_b64 v[122:123], v209 offset:2600                    ; d9d80a28 7a0000d1
	ds_load_b64 v[124:125], v209 offset:2608                    ; d9d80a30 7c0000d1
	ds_load_b64 v[126:127], v209 offset:2616                    ; d9d80a38 7e0000d1
	ds_load_b64 v[128:129], v209 offset:3872                    ; d9d80f20 800000d1
	ds_load_b64 v[130:131], v209 offset:3880                    ; d9d80f28 820000d1
	ds_load_b64 v[132:133], v209 offset:3888                    ; d9d80f30 840000d1
	ds_load_b64 v[134:135], v209 offset:3896                    ; d9d80f38 860000d1
	v_cndmask_b32_e64 v213, 0, v140, s82                        ; d50100d5 014b1880
	v_cndmask_b32_e64 v214, 0, v140, s85                        ; d50100d6 01571880
	v_cndmask_b32_e64 v215, 0, v140, s84                        ; d50100d7 01531880
	v_wmma_f32_16x16x16_f16 v[16:23], v[144:151], v[168:175], v[16:23] ; cc404010 1c435190
	v_wmma_f32_16x16x16_f16 v[104:111], v[152:159], v[168:175], v[104:111] ; cc404068 1da35198
	v_lshl_or_b32 v212, v212, 16, v213                          ; d65600d4 075521d4
	v_lshl_or_b32 v214, v214, 16, v215                          ; d65600d6 075d21d6
	ds_load_u16_d16 v144, v211 offset:12032                     ; da982f00 900000d3
	ds_load_u16_d16_hi v144, v211 offset:12176                  ; da9c2f90 900000d3
	ds_load_u16_d16 v145, v211 offset:12320                     ; da983020 910000d3
	ds_load_u16_d16_hi v145, v211 offset:12464                  ; da9c30b0 910000d3
	ds_load_u16_d16 v146, v211 offset:12608                     ; da983140 920000d3
	ds_load_u16_d16_hi v146, v211 offset:12752                  ; da9c31d0 920000d3
	ds_load_u16_d16 v147, v211 offset:12896                     ; da983260 930000d3
	ds_load_u16_d16_hi v147, v211 offset:13040                  ; da9c32f0 930000d3
	ds_load_u16_d16 v148, v211 offset:13184                     ; da983380 940000d3
	ds_load_u16_d16_hi v148, v211 offset:13328                  ; da9c3410 940000d3
	ds_load_u16_d16 v149, v211 offset:13472                     ; da9834a0 950000d3
	ds_load_u16_d16_hi v149, v211 offset:13616                  ; da9c3530 950000d3
	ds_load_u16_d16 v150, v211 offset:13760                     ; da9835c0 960000d3
	ds_load_u16_d16_hi v150, v211 offset:13904                  ; da9c3650 960000d3
	ds_load_u16_d16 v151, v211 offset:14048                     ; da9836e0 970000d3
	ds_load_u16_d16_hi v151, v211 offset:14192                  ; da9c3770 970000d3
	ds_load_u16_d16 v152, v210 offset:12032                     ; da982f00 980000d2
	ds_load_u16_d16_hi v152, v210 offset:12176                  ; da9c2f90 980000d2
	ds_load_u16_d16 v153, v210 offset:12320                     ; da983020 990000d2
	ds_load_u16_d16_hi v153, v210 offset:12464                  ; da9c30b0 990000d2
	ds_load_u16_d16 v154, v210 offset:12608                     ; da983140 9a0000d2
	ds_load_u16_d16_hi v154, v210 offset:12752                  ; da9c31d0 9a0000d2
	ds_load_u16_d16 v155, v210 offset:12896                     ; da983260 9b0000d2
	ds_load_u16_d16_hi v155, v210 offset:13040                  ; da9c32f0 9b0000d2
	ds_load_u16_d16 v156, v210 offset:13184                     ; da983380 9c0000d2
	ds_load_u16_d16_hi v156, v210 offset:13328                  ; da9c3410 9c0000d2
	ds_load_u16_d16 v157, v210 offset:13472                     ; da9834a0 9d0000d2
	ds_load_u16_d16_hi v157, v210 offset:13616                  ; da9c3530 9d0000d2
	ds_load_u16_d16 v158, v210 offset:13760                     ; da9835c0 9e0000d2
	ds_load_u16_d16_hi v158, v210 offset:13904                  ; da9c3650 9e0000d2
	ds_load_u16_d16 v159, v210 offset:14048                     ; da9836e0 9f0000d2
	ds_load_u16_d16_hi v159, v210 offset:14192                  ; da9c3770 9f0000d2
	v_cndmask_b32_e64 v224, 0, v140, s89                        ; d50100e0 01671880
	v_cndmask_b32_e64 v225, 0, v140, s88                        ; d50100e1 01631880
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v24, v12, v212                                ; 3631a90c
	v_and_b32_e32 v25, v13, v214                                ; 3633ad0d
	v_cndmask_b32_e64 v226, 0, v140, s91                        ; d50100e2 016f1880
	v_cndmask_b32_e64 v227, 0, v140, s90                        ; d50100e3 016b1880
	v_cndmask_b32_e64 v228, 0, v140, s95                        ; d50100e4 017f1880
	v_cndmask_b32_e64 v229, 0, v140, s94                        ; d50100e5 017b1880
	v_cndmask_b32_e64 v230, 0, v140, s97                        ; d50100e6 01871880
	v_cndmask_b32_e64 v231, 0, v140, s96                        ; d50100e7 01831880
	v_cndmask_b32_e64 v232, 0, v140, s99                        ; d50100e8 018f1880
	v_cndmask_b32_e64 v233, 0, v140, s98                        ; d50100e9 018b1880
	v_cndmask_b32_e64 v234, 0, v140, s101                       ; d50100ea 01971880
	v_cndmask_b32_e64 v140, 0, v140, s100                       ; d501008c 01931880
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[176:183], v[48:55], v[96:103], v[176:183] ; cc4040b0 1ec2c130
	v_lshl_or_b32 v224, v224, 16, v225                          ; d65600e0 078521e0
	v_wmma_f32_16x16x16_f16 v[216:223], v[88:95], v[96:103], v[216:223] ; cc4040d8 1f62c158
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[16:23], v[48:55], v[112:119], v[16:23] ; cc404010 1c42e130
	v_wmma_f32_16x16x16_f16 v[104:111], v[88:95], v[112:119], v[104:111] ; cc404068 1da2e158
	v_lshl_or_b32 v226, v226, 16, v227                          ; d65600e2 078d21e2
	v_lshl_or_b32 v228, v228, 16, v229                          ; d65600e4 079521e4
	v_lshl_or_b32 v230, v230, 16, v231                          ; d65600e6 079d21e6
	v_lshl_or_b32 v232, v232, 16, v233                          ; d65600e8 07a521e8
	v_lshl_or_b32 v234, v234, 16, v140                          ; d65600ea 063121ea
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v26, v4, v224                                 ; 3635c104
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[176:183], v[120:127], v[144:151], v[176:183] ; cc4040b0 1ec32178
	v_wmma_f32_16x16x16_f16 v[216:223], v[128:135], v[144:151], v[216:223] ; cc4040d8 1f632180
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[16:23], v[120:127], v[152:159], v[16:23] ; cc404010 1c433178
	v_and_b32_e32 v27, v5, v226                                 ; 3637c505
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v4, v10, v228                                 ; 3609c90a
	v_and_b32_e32 v5, v11, v230                                 ; 360bcd0b
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v6, v34, v232                                 ; 360dd122
	v_and_b32_e32 v7, v35, v234                                 ; 360fd523
	v_wmma_f32_16x16x16_f16 v[104:111], v[128:135], v[152:159], v[104:111] ; cc404068 1da33180
	ds_store_b128 v2, v[24:27]                                  ; db7c0000 00001802
	ds_store_b128 v33, v[4:7]                                   ; db7c0000 00000421
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v61, v[40:43] offset:5120                     ; db7c1400 0000283d
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v31, v[64:67] offset:5120                     ; db7c1400 0000401f
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v76, v[68:71] offset:5120                     ; db7c1400 0000444c
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v84, v[72:75] offset:5120                     ; db7c1400 00004854
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v209                                    ; d9d80000 080000d1
	ds_load_b64 v[10:11], v209 offset:8                         ; d9d80008 0a0000d1
	ds_load_b64 v[12:13], v209 offset:16                        ; d9d80010 0c0000d1
	ds_load_b64 v[14:15], v209 offset:24                        ; d9d80018 0e0000d1
	ds_load_b64 v[24:25], v209 offset:1280                      ; d9d80500 180000d1
	ds_load_b64 v[26:27], v209 offset:1288                      ; d9d80508 1a0000d1
	ds_load_b64 v[28:29], v209 offset:1296                      ; d9d80510 1c0000d1
	ds_load_b64 v[30:31], v209 offset:1304                      ; d9d80518 1e0000d1
	ds_load_u16_d16 v32, v211 offset:5120                       ; da981400 200000d3
	ds_load_u16_d16_hi v32, v211 offset:5264                    ; da9c1490 200000d3
	ds_load_u16_d16 v33, v211 offset:5408                       ; da981520 210000d3
	ds_load_u16_d16_hi v33, v211 offset:5552                    ; da9c15b0 210000d3
	ds_load_u16_d16 v34, v211 offset:5696                       ; da981640 220000d3
	ds_load_u16_d16_hi v34, v211 offset:5840                    ; da9c16d0 220000d3
	ds_load_u16_d16 v35, v211 offset:5984                       ; da981760 230000d3
	ds_load_u16_d16_hi v35, v211 offset:6128                    ; da9c17f0 230000d3
	ds_load_u16_d16 v36, v211 offset:6272                       ; da981880 240000d3
	ds_load_u16_d16_hi v36, v211 offset:6416                    ; da9c1910 240000d3
	ds_load_u16_d16 v37, v211 offset:6560                       ; da9819a0 250000d3
	ds_load_u16_d16_hi v37, v211 offset:6704                    ; da9c1a30 250000d3
	ds_load_u16_d16 v38, v211 offset:6848                       ; da981ac0 260000d3
	ds_load_u16_d16_hi v38, v211 offset:6992                    ; da9c1b50 260000d3
	ds_load_u16_d16 v39, v211 offset:7136                       ; da981be0 270000d3
	ds_load_u16_d16_hi v39, v211 offset:7280                    ; da9c1c70 270000d3
	ds_load_u16_d16 v40, v210 offset:5120                       ; da981400 280000d2
	ds_load_u16_d16_hi v40, v210 offset:5264                    ; da9c1490 280000d2
	ds_load_u16_d16 v41, v210 offset:5408                       ; da981520 290000d2
	ds_load_u16_d16_hi v41, v210 offset:5552                    ; da9c15b0 290000d2
	ds_load_u16_d16 v42, v210 offset:5696                       ; da981640 2a0000d2
	ds_load_u16_d16_hi v42, v210 offset:5840                    ; da9c16d0 2a0000d2
	ds_load_u16_d16 v43, v210 offset:5984                       ; da981760 2b0000d2
	ds_load_u16_d16_hi v43, v210 offset:6128                    ; da9c17f0 2b0000d2
	ds_load_u16_d16 v44, v210 offset:6272                       ; da981880 2c0000d2
	ds_load_u16_d16_hi v44, v210 offset:6416                    ; da9c1910 2c0000d2
	ds_load_u16_d16 v45, v210 offset:6560                       ; da9819a0 2d0000d2
	ds_load_u16_d16_hi v45, v210 offset:6704                    ; da9c1a30 2d0000d2
	ds_load_u16_d16 v46, v210 offset:6848                       ; da981ac0 2e0000d2
	ds_load_u16_d16_hi v46, v210 offset:6992                    ; da9c1b50 2e0000d2
	ds_load_u16_d16 v47, v210 offset:7136                       ; da981be0 2f0000d2
	ds_load_u16_d16_hi v47, v210 offset:7280                    ; da9c1c70 2f0000d2
	ds_load_b64 v[48:49], v209 offset:32                        ; d9d80020 300000d1
	ds_load_b64 v[50:51], v209 offset:40                        ; d9d80028 320000d1
	ds_load_b64 v[52:53], v209 offset:48                        ; d9d80030 340000d1
	ds_load_b64 v[54:55], v209 offset:56                        ; d9d80038 360000d1
	ds_load_b64 v[56:57], v209 offset:1312                      ; d9d80520 380000d1
	ds_load_b64 v[58:59], v209 offset:1320                      ; d9d80528 3a0000d1
	ds_load_b64 v[60:61], v209 offset:1328                      ; d9d80530 3c0000d1
	ds_load_b64 v[62:63], v209 offset:1336                      ; d9d80538 3e0000d1
	ds_load_u16_d16 v64, v211 offset:7424                       ; da981d00 400000d3
	ds_load_u16_d16_hi v64, v211 offset:7568                    ; da9c1d90 400000d3
	ds_load_u16_d16 v65, v211 offset:7712                       ; da981e20 410000d3
	ds_load_u16_d16_hi v65, v211 offset:7856                    ; da9c1eb0 410000d3
	ds_load_u16_d16 v66, v211 offset:8000                       ; da981f40 420000d3
	ds_load_u16_d16_hi v66, v211 offset:8144                    ; da9c1fd0 420000d3
	ds_load_u16_d16 v67, v211 offset:8288                       ; da982060 430000d3
	ds_load_u16_d16_hi v67, v211 offset:8432                    ; da9c20f0 430000d3
	ds_load_u16_d16 v68, v211 offset:8576                       ; da982180 440000d3
	ds_load_u16_d16_hi v68, v211 offset:8720                    ; da9c2210 440000d3
	ds_load_u16_d16 v69, v211 offset:8864                       ; da9822a0 450000d3
	ds_load_u16_d16_hi v69, v211 offset:9008                    ; da9c2330 450000d3
	ds_load_u16_d16 v70, v211 offset:9152                       ; da9823c0 460000d3
	ds_load_u16_d16_hi v70, v211 offset:9296                    ; da9c2450 460000d3
	ds_load_u16_d16 v71, v211 offset:9440                       ; da9824e0 470000d3
	ds_load_u16_d16_hi v71, v211 offset:9584                    ; da9c2570 470000d3
	ds_load_u16_d16 v72, v210 offset:7424                       ; da981d00 480000d2
	ds_load_u16_d16_hi v72, v210 offset:7568                    ; da9c1d90 480000d2
	ds_load_u16_d16 v73, v210 offset:7712                       ; da981e20 490000d2
	ds_load_u16_d16_hi v73, v210 offset:7856                    ; da9c1eb0 490000d2
	ds_load_u16_d16 v74, v210 offset:8000                       ; da981f40 4a0000d2
	ds_load_u16_d16_hi v74, v210 offset:8144                    ; da9c1fd0 4a0000d2
	ds_load_u16_d16 v75, v210 offset:8288                       ; da982060 4b0000d2
	ds_load_u16_d16_hi v75, v210 offset:8432                    ; da9c20f0 4b0000d2
	ds_load_u16_d16 v76, v210 offset:8576                       ; da982180 4c0000d2
	ds_load_u16_d16_hi v76, v210 offset:8720                    ; da9c2210 4c0000d2
	ds_load_u16_d16 v77, v210 offset:8864                       ; da9822a0 4d0000d2
	ds_load_u16_d16_hi v77, v210 offset:9008                    ; da9c2330 4d0000d2
	ds_load_u16_d16 v78, v210 offset:9152                       ; da9823c0 4e0000d2
	ds_load_u16_d16_hi v78, v210 offset:9296                    ; da9c2450 4e0000d2
	ds_load_u16_d16 v79, v210 offset:9440                       ; da9824e0 4f0000d2
	ds_load_u16_d16_hi v79, v210 offset:9584                    ; da9c2570 4f0000d2
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[176:183], v[8:15], v[32:39], v[176:183] ; cc4040b0 1ec24108
	v_wmma_f32_16x16x16_f16 v[216:223], v[24:31], v[32:39], v[216:223] ; cc4040d8 1f624118
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v207, -16, v207                               ; 379f9ed0
	v_lshlrev_b32_e32 v208, 2, v208                             ; 31a1a082
	s_lshl_b32 s102, s102, 10                                   ; 84668a66
	v_wmma_f32_16x16x16_f16 v[16:23], v[8:15], v[40:47], v[16:23] ; cc404010 1c425108
	v_wmma_f32_16x16x16_f16 v[104:111], v[24:31], v[40:47], v[104:111] ; cc404068 1da25118
	s_add_u32 vcc_hi, s102, s13                                 ; 806b0d66
	v_lshlrev_b32_e32 v236, 4, v207                             ; 31d99e84
	v_wmma_f32_16x16x16_f16 v[176:183], v[48:55], v[64:71], v[176:183] ; cc4040b0 1ec28130
	s_lshr_b32 vcc_hi, vcc_hi, 2                                ; 856b826b
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_lshl_add_u32 v237, vcc_hi, 4, v236                        ; d64600ed 07b1086b
	v_wmma_f32_16x16x16_f16 v[216:223], v[56:63], v[64:71], v[216:223] ; cc4040d8 1f628138
	v_add_lshl_u32 v235, vcc_hi, v207, 4                        ; d64700eb 02139e6b
	s_add_u32 vcc_hi, s102, s105                                ; 806b6966
	v_add_nc_u32_e32 v237, v237, v208                           ; 4bdba1ed
	s_lshr_b32 vcc_hi, vcc_hi, 2                                ; 856b826b
	s_addk_i32 s102, 0x400                                      ; b7e60400
	v_add_nc_u32_e32 v235, v235, v208                           ; 4bd7a1eb
	v_add_lshl_u32 v238, vcc_hi, v207, 4                        ; d64700ee 02139e6b
	v_lshl_add_u32 v239, vcc_hi, 4, v236                        ; d64600ef 07b1086b
	s_add_u32 s13, s102, s13                                    ; 800d0d66
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_add_nc_u32_e32 v238, v238, v208                           ; 4bdda1ee
	v_add_nc_u32_e32 v239, v239, v208                           ; 4bdfa1ef
	v_add_lshl_u32 v240, s13, v207, 4                           ; d64700f0 02139e0d
	s_add_u32 s102, s102, s105                                  ; 80666966
	v_wmma_f32_16x16x16_f16 v[16:23], v[48:55], v[72:79], v[16:23] ; cc404010 1c429130
	v_wmma_f32_16x16x16_f16 v[104:111], v[56:63], v[72:79], v[104:111] ; cc404068 1da29138
	v_lshl_add_u32 v241, s13, 4, v236                           ; d64600f1 07b1080d
	s_lshr_b32 s102, s102, 2                                    ; 85668266
	v_add_nc_u32_e32 v240, v240, v208                           ; 4be1a1f0
	v_add_lshl_u32 v207, s102, v207, 4                          ; d64700cf 02139e66
	v_lshl_add_u32 v236, s102, 4, v236                          ; d64600ec 07b10866
	v_add_nc_u32_e32 v241, v241, v208                           ; 4be3a1f1
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_add_nc_u32_e32 v207, v207, v208                           ; 4b9fa1cf
	v_add_nc_u32_e32 v236, v236, v208                           ; 4bd9a1ec
	ds_store_2addr_stride64_b32 v235, v176, v177 offset1:2      ; d83c0200 00b1b0eb
	ds_store_2addr_stride64_b32 v237, v178, v179 offset0:4 offset1:6 ; d83c0604 00b3b2ed
	ds_store_2addr_stride64_b32 v237, v180, v181 offset0:8 offset1:10 ; d83c0a08 00b5b4ed
	ds_store_2addr_stride64_b32 v237, v182, v183 offset0:12 offset1:14 ; d83c0e0c 00b7b6ed
	ds_store_2addr_stride64_b32 v238, v16, v17 offset1:2        ; d83c0200 001110ee
	ds_store_2addr_stride64_b32 v239, v18, v19 offset0:4 offset1:6 ; d83c0604 001312ef
	ds_store_2addr_stride64_b32 v239, v20, v21 offset0:8 offset1:10 ; d83c0a08 001514ef
	ds_store_2addr_stride64_b32 v239, v22, v23 offset0:12 offset1:14 ; d83c0e0c 001716ef
	ds_store_2addr_stride64_b32 v240, v216, v217 offset1:2      ; d83c0200 00d9d8f0
	ds_store_2addr_stride64_b32 v241, v218, v219 offset0:4 offset1:6 ; d83c0604 00dbdaf1
	ds_store_2addr_stride64_b32 v241, v220, v221 offset0:8 offset1:10 ; d83c0a08 00dddcf1
	ds_store_2addr_stride64_b32 v241, v222, v223 offset0:12 offset1:14 ; d83c0e0c 00dfdef1
	ds_store_2addr_stride64_b32 v207, v104, v105 offset1:2      ; d83c0200 006968cf
	ds_store_2addr_stride64_b32 v236, v106, v107 offset0:4 offset1:6 ; d83c0604 006b6aec
	ds_store_2addr_stride64_b32 v236, v108, v109 offset0:8 offset1:10 ; d83c0a08 006d6cec
	ds_store_2addr_stride64_b32 v236, v110, v111 offset0:12 offset1:14 ; d83c0e0c 006f6eec
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_mov_b32 s0, exec_lo                                       ; be80007e
BB2:
	v_cmpx_le_u32_e32 0x200, v0                                 ; 7d9600ff 00000200
BB3:
	s_and_not1_b32 s0, s0, exec_lo                              ; 91007e00
	s_cbranch_scc0 BB16                                         ; bfa100f2
BB7:
	s_mov_b32 exec_lo, s0                                       ; befe0000
	v_lshrrev_b32_e32 v1, 4, v0                                 ; 32020084
	v_lshrrev_b32_e32 v3, 8, v0                                 ; 32060088
	v_and_b32_e32 v4, 15, v0                                    ; 3608008f
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870113
	v_and_b32_e32 v2, 15, v1                                    ; 3604028f
	v_add_nc_u32_e32 v6, s10, v4                                ; 4a0c080a
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870112
	v_lshl_add_u32 v3, v3, 4, v2                                ; d6460003 04090903
	v_cmp_gt_u32_e64 s1, s18, v6                                ; d44c0001 00020c12
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v3, s11, v3                                ; 4a06060b
	v_cmp_gt_u32_e32 vcc_lo, s17, v3                            ; 7c980611
	s_and_b32 s1, vcc_lo, s1                                    ; 8b01016a
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_and_b32 exec_lo, s1, exec_lo                              ; 8b7e7e01
	s_cbranch_execz BB13                                        ; bfa500dc
BB8:
	s_load_b256 s[24:31], s[2:3], 0x60                          ; f40c0601 f8000060
	v_lshlrev_b32_e32 v4, 2, v4                                 ; 30080882
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshl_add_u32 v1, v1, 6, v4                                ; d6460001 04110d01
	v_lshrrev_b32_e32 v1, 2, v1                                 ; 32020282
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_lshlrev_b32_e32 v1, 4, v1                                 ; 30020284
	ds_load_b64 v[4:5], v1                                      ; d9d80000 04000001
	ds_load_b64 v[8:9], v1 offset:8                             ; d9d80008 08000001
	s_load_b256 s[32:39], s[2:3], null                          ; f40c0801 f8000000
	v_mov_b32_e32 v7, 0                                         ; 7e0e0280
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	image_load v[12:15], v[6:7], s[24:31] dmask:0xf dim:SQ_RSRC_IMG_2D unorm ; f0000f84 00060c06
	v_mul_hi_u32 v1, v3, s7                                     ; d72d0001 00000f03
	s_movk_i32 s1, 0xfff                                        ; b0010fff
	s_mov_b32 s4, 0x38800000                                    ; be8400ff 38800000
	s_movk_i32 s5, 0xe000                                       ; b005e000
	s_mov_b32 s6, 0x4b800000                                    ; be8600ff 4b800000
	s_mov_b32 s8, 0x33800000                                    ; be8800ff 33800000
	s_mov_b32 s9, 0x477fe000                                    ; be8900ff 477fe000
	s_brev_b32 s12, 1                                           ; be8c0481
	s_bfm_b32 s13, 8, 23                                        ; 950d9788
	v_add_nc_u32_e32 v11, 1, v1                                 ; 4a160281
	v_mul_lo_u32 v2, v1, s16                                    ; d72c0002 00002101
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_sub_nc_u32_e32 v3, v3, v2                                 ; 4c060503
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_cndmask_b32_e32 v1, v1, v11, vcc_lo                       ; 02021701
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v16, 1, v1 ; ca600f03 03100281
	v_subrev_nc_u32_e32 v10, s16, v3                            ; 4e140610
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870152
	v_cndmask_b32_e64 v3, v3, v10, s14                          ; d5010003 003a1503
	v_cndmask_b32_e64 v1, v1, v16, s14                          ; d5010001 003a2101
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	v_add_f32_e32 v5, v5, v13                                   ; 060a1b05
	v_dual_add_f32 v9, v9, v15 :: v_dual_add_f32 v4, v4, v12    ; c9081f09 09041904
	v_bfe_u32 v18, v5, 13, 1                                    ; d6100012 02051b05
	v_bfe_u32 v17, v4, 13, 1                                    ; d6100011 02051b04
	v_dual_mul_f32 v21, s6, v4 :: v_dual_mul_f32 v22, s6, v5    ; c8c60806 15160a06
	v_cmp_gt_f32_e64 vcc_lo, s4, |v4|                           ; d414026a 00020804
	v_bfe_u32 v20, v9, 13, 1                                    ; d6100014 02051b09
	v_add3_u32 v18, v18, s1, v5                                 ; d6550012 04140312
	v_add3_u32 v17, v17, s1, v4                                 ; d6550011 04100311
	v_rndne_f32_e32 v22, v22                                    ; 7e2c4716
	v_rndne_f32_e32 v21, v21                                    ; 7e2a4715
	v_add3_u32 v20, v20, s1, v9                                 ; d6550014 04240314
	v_and_or_b32 v25, s12, v4, s13                              ; d6570019 0036080c
	v_dual_add_f32 v8, v8, v14 :: v_dual_and_b32 v17, s5, v17   ; c9241d08 08102205
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3) ; bf8701a4
	v_dual_mul_f32 v21, s8, v21 :: v_dual_and_b32 v18, s5, v18  ; c8e42a08 15122405
	v_and_or_b32 v26, s12, v5, s13                              ; d657001a 00360a0c
	v_bfe_u32 v19, v8, 13, 1                                    ; d6100013 02051b08
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870153
	v_dual_cndmask_b32 v17, v17, v21 :: v_dual_and_b32 v20, s5, v20 ; ca642b11 11142805
	v_cmp_gt_f32_e64 vcc_lo, s4, |v5|                           ; d414026a 00020a04
	v_and_or_b32 v27, s12, v8, s13                              ; d657001b 0036100c
	v_add3_u32 v19, v19, s1, v8                                 ; d6550013 04200313
	v_and_or_b32 v28, s12, v9, s13                              ; d657001c 0036120c
	v_dual_mul_f32 v22, s8, v22 :: v_dual_and_b32 v19, s5, v19  ; c8e42c08 16122605
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_dual_mul_f32 v23, s6, v8 :: v_dual_cndmask_b32 v18, v18, v22 ; c8d21006 17122d12
	v_cmp_gt_f32_e64 vcc_lo, s4, |v8|                           ; d414026a 00021004
	v_rndne_f32_e32 v23, v23                                    ; 7e2e4717
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_dual_mul_f32 v24, s6, v9 :: v_dual_mul_f32 v23, s8, v23   ; c8c61206 18162e08
	v_rndne_f32_e32 v24, v24                                    ; 7e304718
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_dual_mul_f32 v24, s8, v24 :: v_dual_cndmask_b32 v19, v19, v23 ; c8d23008 18122f13
	v_cmp_gt_f32_e64 vcc_lo, s4, |v9|                           ; d414026a 00021204
	v_cndmask_b32_e32 v20, v20, v24, vcc_lo                     ; 02283114
	v_cmp_lt_f32_e64 vcc_lo, s9, |v17|                          ; d411026a 00022209
	v_cndmask_b32_e32 v17, v17, v25, vcc_lo                     ; 02223311
	v_cmp_lt_f32_e64 vcc_lo, s9, |v18|                          ; d411026a 00022409
	v_cndmask_b32_e32 v18, v18, v26, vcc_lo                     ; 02243512
	v_cmp_lt_f32_e64 vcc_lo, s9, |v19|                          ; d411026a 00022609
	v_cndmask_b32_e32 v19, v19, v27, vcc_lo                     ; 02263713
	v_cmp_lt_f32_e64 vcc_lo, s9, |v20|                          ; d411026a 00022809
	v_cndmask_b32_e32 v20, v20, v28, vcc_lo                     ; 02283914
	v_cmp_neq_f32_e32 vcc_lo, v4, v4                            ; 7c3a0904
	v_cndmask_b32_e32 v17, v17, v4, vcc_lo                      ; 02220911
	v_cmp_neq_f32_e32 vcc_lo, v5, v5                            ; 7c3a0b05
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870242
	v_bfe_u32 v33, v17, 13, 1                                   ; d6100021 02051b11
	v_cvt_f16_f32_e32 v29.l, v17                                ; 7e3a1511
	v_cndmask_b32_e32 v18, v18, v5, vcc_lo                      ; 02240b12
	v_cmp_neq_f32_e32 vcc_lo, v8, v8                            ; 7c3a1108
	v_add3_u32 v33, v33, s1, v17                                ; d6550021 04440321
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_4) ; bf870253
	v_cvt_f16_f32_e32 v30.l, v18                                ; 7e3c1512
	v_bfe_u32 v34, v18, 13, 1                                   ; d6100022 02051b12
	v_cndmask_b32_e32 v19, v19, v8, vcc_lo                      ; 02261113
	v_cmp_neq_f32_e32 vcc_lo, v9, v9                            ; 7c3a1309
	v_and_b32_e32 v33, s5, v33                                  ; 36424205
	v_add3_u32 v34, v34, s1, v18                                ; d6550022 04480322
	v_bfe_u32 v35, v19, 13, 1                                   ; d6100023 02051b13
	v_cvt_f16_f32_e32 v31.l, v19                                ; 7e3e1513
	v_cndmask_b32_e32 v20, v20, v9, vcc_lo                      ; 02281314
	v_cmp_gt_f32_e64 vcc_lo, s4, |v17|                          ; d414026a 00022204
	v_dual_mul_f32 v37, s6, v17 :: v_dual_and_b32 v34, s5, v34  ; c8e42206 25224405
	v_add3_u32 v35, v35, s1, v19                                ; d6550023 044c0323
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870244
	v_bfe_u32 v36, v20, 13, 1                                   ; d6100024 02051b14
	v_cvt_f16_f32_e32 v32.l, v20                                ; 7e401514
	v_and_or_b32 v41, s12, v17, s13                             ; d6570029 0036220c
	v_rndne_f32_e32 v37, v37                                    ; 7e4a4725
	v_add3_u32 v36, v36, s1, v20                                ; d6550024 04500324
	v_and_or_b32 v42, s12, v18, s13                             ; d657002a 0036240c
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3) ; bf870193
	v_dual_mul_f32 v38, s6, v18 :: v_dual_mul_f32 v37, s8, v37  ; c8c62406 26244a08
	v_dual_mul_f32 v39, s6, v19 :: v_dual_and_b32 v36, s5, v36  ; c8e42606 27244805
	v_and_or_b32 v43, s12, v19, s13                             ; d657002b 0036260c
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3) ; bf870193
	v_rndne_f32_e32 v38, v38                                    ; 7e4c4726
	v_rndne_f32_e32 v39, v39                                    ; 7e4e4727
	v_and_or_b32 v44, s12, v20, s13                             ; d657002c 0036280c
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_dual_mul_f32 v38, s8, v38 :: v_dual_cndmask_b32 v33, v33, v37 ; c8d24c08 26204b21
	v_cmp_gt_f32_e64 vcc_lo, s4, |v18|                          ; d414026a 00022404
	v_dual_mul_f32 v40, s6, v20 :: v_dual_mul_f32 v39, s8, v39  ; c8c62806 28264e08
	v_dual_cndmask_b32 v34, v34, v38 :: v_dual_and_b32 v35, s5, v35 ; ca644d22 22224605
	v_cmp_gt_f32_e64 vcc_lo, s4, |v19|                          ; d414026a 00022604
	v_rndne_f32_e32 v40, v40                                    ; 7e504728
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_dual_mul_f32 v40, s8, v40 :: v_dual_cndmask_b32 v35, v35, v39 ; c8d25008 28224f23
	v_cmp_gt_f32_e64 vcc_lo, s4, |v20|                          ; d414026a 00022804
	v_cndmask_b32_e32 v36, v36, v40, vcc_lo                     ; 02485124
	v_cmp_lt_f32_e64 vcc_lo, s9, |v33|                          ; d411026a 00024209
	v_cndmask_b32_e32 v33, v33, v41, vcc_lo                     ; 02425321
	v_cmp_lt_f32_e64 vcc_lo, s9, |v34|                          ; d411026a 00024409
	v_cndmask_b32_e32 v34, v34, v42, vcc_lo                     ; 02445522
	v_cmp_lt_f32_e64 vcc_lo, s9, |v35|                          ; d411026a 00024609
	v_cndmask_b32_e32 v35, v35, v43, vcc_lo                     ; 02465723
	v_cmp_lt_f32_e64 vcc_lo, s9, |v36|                          ; d411026a 00024809
	v_cndmask_b32_e32 v36, v36, v44, vcc_lo                     ; 02485924
	v_cmp_neq_f16_e32 vcc_lo, v29.l, v29.l                      ; 7c1a3b1d
	v_cndmask_b32_e32 v8, v33, v17, vcc_lo                      ; 02102321
	v_cmp_neq_f16_e32 vcc_lo, v30.l, v30.l                      ; 7c1a3d1e
	v_cndmask_b32_e32 v9, v34, v18, vcc_lo                      ; 02122522
	v_cmp_neq_f16_e32 vcc_lo, v31.l, v31.l                      ; 7c1a3f1f
	v_cndmask_b32_e32 v10, v35, v19, vcc_lo                     ; 02142723
	v_cmp_neq_f16_e32 vcc_lo, v32.l, v32.l                      ; 7c1a4120
	v_cndmask_b32_e32 v11, v36, v20, vcc_lo                     ; 02162924
	image_store v[8:11], [v3, v1, v6], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm ; f0180f89 00080803 00000601
BB13:
	s_mov_b32 exec_lo, s0                                       ; befe0000
	v_add_nc_u32_e32 v0, 64, v0                                 ; 4a0000c0
	s_branch BB2                                                ; bfa0ff0a
BB16:
	s_nop 0                                                     ; bf800000
	s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)                        ; bfb60003
	s_endpgm                                                    ; bfb00000
