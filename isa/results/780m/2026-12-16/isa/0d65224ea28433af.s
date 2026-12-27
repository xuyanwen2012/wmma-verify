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
	s_cbranch_scc0 BB20                                         ; bfa1064a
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
	v_and_b32_e32 v12, -16, v11                                 ; 361816d0
	v_cvt_u32_f32_e32 v4, v4                                    ; 7e080f04
	v_add_nc_u32_e32 v22, 1, v11                                ; 4a2c1681
	v_sub_nc_u32_e32 v12, v11, v12                              ; 4c18190b
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d3
	v_readfirstlane_b32 s7, v4                                  ; 7e0e0504
	v_and_b32_e32 v23, -16, v22                                 ; 362e2cd0
	s_mul_i32 s12, s16, s7                                      ; 960c0710
	v_sub_nc_u32_e32 v23, v22, v23                              ; 4c2e2f16
	s_sub_i32 s12, 0, s12                                       ; 818c0c80
	s_mul_hi_u32 s12, s7, s12                                   ; 968c0c07
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a1
	v_lshlrev_b32_e32 v26, 2, v23                               ; 30342e82
	s_add_u32 s7, s7, s12                                       ; 80070c07
	v_mul_hi_u32 v5, v3, s7                                     ; d72d0005 00000f03
	v_add_nc_u32_e32 v27, 1, v26                                ; 4a363481
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c2
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	s_mov_b32 s15, 0xaaaaaaab                                   ; be8f00ff aaaaaaab
	v_lshrrev_b32_e32 v13, 4, v11                               ; 321a1684
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870242
	v_mul_hi_u32 v14, v13, s15                                  ; d72d000e 00001f0d
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_cndmask_b32_e32 v5, v5, v9, vcc_lo                        ; 020a1305
	v_lshrrev_b32_e32 v15, 1, v14                               ; 321e1c81
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_lshlrev_b32 v16, 2, v12 ; ca620f03 03101882
	v_and_b32_e32 v14, -2, v14                                  ; 361c1cc2
	v_add_nc_u32_e32 v10, 1, v5                                 ; 4a140a81
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshl_add_u32 v15, v15, 1, v15                             ; d646000f 043d030f
	v_cmp_gt_u32_e64 s19, 64, v16                               ; d44c0013 000220c0
	v_cmp_gt_u32_e32 vcc_lo, 9, v13                             ; 7c981a89
	v_add_nc_u32_e32 v18, 2, v16                                ; 4a242082
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_add_nc_u32_e32 v17, 1, v16                                ; 4a222081
	v_add_nc_u32_e32 v16, 3, v16                                ; 4a202083
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_sub_nc_u32_e32 v15, v13, v15                              ; 4c1e1f0d
	v_lshrrev_b32_e32 v22, 4, v22                               ; 322c2c84
	v_cmp_gt_u32_e64 s20, 64, v17                               ; d44c0014 000222c0
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_cmp_gt_u32_e64 s21, 64, v18                               ; d44c0015 000224c0
	v_mul_hi_u32 v24, v22, s15                                  ; d72d0018 00001f16
	v_cmp_gt_u32_e64 s22, 64, v16                               ; d44c0016 000220c0
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_lshrrev_b32_e32 v25, 1, v24                               ; 32323081
	v_and_b32_e32 v24, -2, v24                                  ; 363030c2
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_lshl_add_u32 v25, v25, 1, v25                             ; d6460019 04650319
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	v_add_nc_u32_e32 v14, v5, v14                               ; 4a1c1d05
	v_sub_nc_u32_e32 v25, v22, v25                              ; 4c323316
	v_lshl_add_u32 v15, v15, 1, v3                              ; d646000f 040d030f
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e64 s28, s9, v14                               ; d44c001c 00021c09
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c3
	v_lshl_add_u32 v25, v25, 1, v3                              ; d6460019 040d0319
	v_cmp_gt_u32_e64 s30, 64, v26                               ; d44c001e 000234c0
	v_cmp_gt_u32_e64 s23, s8, v15                               ; d44c0017 00021e08
	s_and_b32 s28, s28, s23                                     ; 8b1c171c
	s_and_b32 vcc_lo, s28, vcc_lo                               ; 8b6a6a1c
	v_cmp_gt_u32_e64 s31, 64, v27                               ; d44c001f 000236c0
	v_dual_cndmask_b32 v21, 0, v12 :: v_dual_add_nc_u32 v28, 2, v26 ; ca601880 151c3482
	v_cndmask_b32_e32 v20, 0, v14, vcc_lo                       ; 02281c80
	v_dual_cndmask_b32 v19, 0, v15 :: v_dual_add_nc_u32 v24, v5, v24 ; ca601e80 13183105
	s_and_b32 s19, vcc_lo, s19                                  ; 8b13136a
	s_and_b32 s20, vcc_lo, s20                                  ; 8b14146a
	s_and_b32 s21, vcc_lo, s21                                  ; 8b15156a
	s_and_b32 s22, vcc_lo, s22                                  ; 8b16166a
	v_cmp_gt_u32_e32 vcc_lo, s8, v25                            ; 7c983208
	v_cmp_gt_u32_e64 s29, s9, v24                               ; d44c001d 00023009
	s_and_b32 s29, s29, vcc_lo                                  ; 8b1d6a1d
	v_cmp_gt_u32_e32 vcc_lo, 9, v22                             ; 7c982c89
	s_and_b32 vcc_lo, s29, vcc_lo                               ; 8b6a6a1d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v30, 0, v24 :: v_dual_cndmask_b32 v31, 0, v23 ; ca523080 1e1e2e80
	v_dual_cndmask_b32 v29, 0, v25 :: v_dual_add_nc_u32 v26, 3, v26 ; ca603280 1d1a3483
	s_clause 0x1                                                ; bf850001
	image_load v[6:7], v[19:21], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080613
	image_load v[8:9], v[29:31], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008081d
	v_cmp_gt_u32_e64 s40, 64, v28                               ; d44c0028 000238c0
	v_add_nc_u32_e32 v32, 64, v0                                ; 4a4000c0
	s_and_b32 s30, vcc_lo, s30                                  ; 8b1e1e6a
	s_and_b32 s31, vcc_lo, s31                                  ; 8b1f1f6a
	v_cmp_gt_u32_e64 s41, 64, v26                               ; d44c0029 000234c0
	s_and_b32 s40, vcc_lo, s40                                  ; 8b28286a
	v_min_u32_e32 v33, 0x7f, v32                                ; 264240ff 0000007f
	s_and_b32 s41, vcc_lo, s41                                  ; 8b29296a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_and_b32_e32 v34, 31, v33                                  ; 3644429f
	v_lshrrev_b32_e32 v33, 5, v33                               ; 32424285
	v_add_nc_u32_e32 v35, s11, v34                              ; 4a46440b
	v_lshlrev_b32_e32 v42, 1, v33                               ; 30544281
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_min_u32_e32 v35, s1, v35                                  ; 26464601
	v_add_nc_u32_e32 v53, 1, v42                                ; 4a6a5481
	v_and_b32_e32 v43, -16, v42                                 ; 365654d0
	v_mul_hi_u32 v36, v35, s7                                   ; d72d0024 00000f23
	v_and_b32_e32 v54, -16, v53                                 ; 366c6ad0
	v_sub_nc_u32_e32 v43, v42, v43                              ; 4c56572a
	v_lshrrev_b32_e32 v44, 4, v42                               ; 32585484
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_sub_nc_u32_e32 v54, v53, v54                              ; 4c6c6d35
	v_lshlrev_b32_e32 v47, 2, v43                               ; 305e5682
	v_add_nc_u32_e32 v40, 1, v36                                ; 4a504881
	v_mul_lo_u32 v37, v36, s16                                  ; d72c0025 00002124
	v_mul_hi_u32 v45, v44, s15                                  ; d72d002d 00001f2c
	v_lshlrev_b32_e32 v57, 2, v54                               ; 30726c82
	v_add_nc_u32_e32 v48, 1, v47                                ; 4a605e81
	v_sub_nc_u32_e32 v35, v35, v37                              ; 4c464b23
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshrrev_b32_e32 v46, 1, v45                               ; 325c5a81
	v_and_b32_e32 v45, -2, v45                                  ; 365a5ac2
	v_add_nc_u32_e32 v49, 2, v47                                ; 4a625e82
	v_cmp_le_u32_e32 vcc_lo, s16, v35                           ; 7c964610
	v_subrev_nc_u32_e32 v38, s16, v35                           ; 4e4c4610
	v_cmp_gt_u32_e64 s44, 64, v47                               ; d44c002c 00025ec0
	v_add_nc_u32_e32 v47, 3, v47                                ; 4a5e5e83
	v_lshl_add_u32 v46, v46, 1, v46                             ; d646002e 04b9032e
	v_cndmask_b32_e32 v36, v36, v40, vcc_lo                     ; 02485124
	v_dual_cndmask_b32 v35, v35, v38 :: v_dual_add_nc_u32 v58, 1, v57 ; ca604d23 233a7281
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_4) ; bf870253
	v_sub_nc_u32_e32 v46, v44, v46                              ; 4c5c5d2c
	v_add_nc_u32_e32 v41, 1, v36                                ; 4a524881
	v_cmp_le_u32_e64 s42, s16, v35                              ; d44b002a 00024610
	v_subrev_nc_u32_e32 v39, s16, v35                           ; 4e4e4610
	v_lshrrev_b32_e32 v53, 4, v53                               ; 326a6a84
	v_cndmask_b32_e64 v36, v36, v41, s42                        ; d5010024 00aa5324
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_cndmask_b32_e64 v35, v35, v39, s42                        ; d5010023 00aa4f23
	v_mul_hi_u32 v55, v53, s15                                  ; d72d0037 00001f35
	v_mul_lo_u32 v36, v36, s0                                   ; d72c0024 00000124
	v_mul_lo_u32 v35, v35, s4                                   ; d72c0023 00000923
	v_cmp_gt_u32_e64 s45, 64, v48                               ; d44c002d 000260c0
	v_lshrrev_b32_e32 v56, 1, v55                               ; 32706e81
	v_and_b32_e32 v55, -2, v55                                  ; 366e6ec2
	v_cmp_gt_u32_e64 s46, 64, v49                               ; d44c002e 000262c0
	v_cmp_gt_u32_e64 s47, 64, v47                               ; d44c002f 00025ec0
	v_subrev_nc_u32_e32 v36, s5, v36                            ; 4e484805
	v_lshl_add_u32 v56, v56, 1, v56                             ; d6460038 04e10338
	v_subrev_nc_u32_e32 v35, s6, v35                            ; 4e464606
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_add_nc_u32_e32 v45, v36, v45                              ; 4a5a5b24
	v_sub_nc_u32_e32 v56, v53, v56                              ; 4c707135
	v_lshl_add_u32 v46, v46, 1, v35                             ; d646002e 048d032e
	v_cmp_gt_u32_e64 s43, s9, v45                               ; d44c002b 00025a09
	v_lshl_add_u32 v56, v56, 1, v35                             ; d6460038 048d0338
	v_cmp_gt_u32_e32 vcc_lo, s8, v46                            ; 7c985c08
	v_cmp_gt_u32_e64 s49, 64, v57                               ; d44c0031 000272c0
	s_and_b32 s43, s43, vcc_lo                                  ; 8b2b6a2b
	v_cmp_gt_u32_e32 vcc_lo, 9, v44                             ; 7c985889
	s_and_b32 vcc_lo, s43, vcc_lo                               ; 8b6a6a2b
	v_cmp_gt_u32_e64 s50, 64, v58                               ; d44c0032 000274c0
	v_dual_cndmask_b32 v50, 0, v46 :: v_dual_add_nc_u32 v55, v36, v55 ; ca605c80 32366f24
	v_dual_cndmask_b32 v52, 0, v43 :: v_dual_add_nc_u32 v59, 2, v57 ; ca605680 343a7282
	s_and_b32 s44, vcc_lo, s44                                  ; 8b2c2c6a
	s_and_b32 s45, vcc_lo, s45                                  ; 8b2d2d6a
	s_and_b32 s46, vcc_lo, s46                                  ; 8b2e2e6a
	s_and_b32 s47, vcc_lo, s47                                  ; 8b2f2f6a
	v_cndmask_b32_e32 v51, 0, v45, vcc_lo                       ; 02665a80
	v_cmp_gt_u32_e32 vcc_lo, s8, v56                            ; 7c987008
	v_cmp_gt_u32_e64 s48, s9, v55                               ; d44c0030 00026e09
	s_and_b32 s48, s48, vcc_lo                                  ; 8b306a30
	v_cmp_gt_u32_e32 vcc_lo, 9, v53                             ; 7c986a89
	s_and_b32 vcc_lo, s48, vcc_lo                               ; 8b6a6a30
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v60, 0, v56 :: v_dual_add_nc_u32 v57, 3, v57 ; ca607080 3c387283
	v_dual_cndmask_b32 v61, 0, v55 :: v_dual_cndmask_b32 v62, 0, v54 ; ca526e80 3d3e6c80
	s_clause 0x1                                                ; bf850001
	image_load v[12:13], v[50:52], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080c32
	image_load v[14:15], v[60:62], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080e3c
	v_cmp_gt_u32_e64 s51, 64, v59                               ; d44c0033 000276c0
	s_movk_i32 s53, 0xff                                        ; b03500ff
	s_and_b32 s49, vcc_lo, s49                                  ; 8b31316a
	s_and_b32 s50, vcc_lo, s50                                  ; 8b32326a
	v_add_nc_u32_e32 v78, 0x80, v0                              ; 4a9c00ff 00000080
	v_cmp_gt_u32_e64 s52, 64, v57                               ; d44c0034 000272c0
	v_min_u32_e32 v63, s53, v0                                  ; 267e0035
	v_min_u32_e32 v32, s53, v32                                 ; 26404035
	s_and_b32 s51, vcc_lo, s51                                  ; 8b33336a
	s_and_b32 s52, vcc_lo, s52                                  ; 8b34346a
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_lshrrev_b32_e32 v64, 5, v63                               ; 32807e85
	v_and_b32_e32 v65, 3, v63                                   ; 36827e83
	v_bfe_u32 v63, v63, 2, 3                                    ; d610003f 020d053f
	v_and_b32_e32 v72, 3, v32                                   ; 36904083
	v_lshrrev_b32_e32 v71, 5, v32                               ; 328e4085
	v_min_u32_e32 v78, s53, v78                                 ; 269c9c35
	v_bfe_u32 v32, v32, 2, 3                                    ; d6100020 020d0520
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	v_lshl_add_u32 v64, v64, 2, v65                             ; d6460040 05050540
	v_lshl_add_u32 v66, v63, 1, s10                             ; d6460042 0029033f
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_lshrrev_b32_e32 v79, 5, v78                               ; 329e9c85
	v_and_b32_e32 v80, 3, v78                                   ; 36a09c83
	v_bfe_u32 v78, v78, 2, 3                                    ; d610004e 020d054e
	v_lshl_add_u32 v73, v32, 1, s10                             ; d6460049 00290320
	s_add_u32 s54, s18, -1                                      ; 8036c112
	v_lshrrev_b32_e32 v67, 2, v64                               ; 32868082
	v_and_b32_e32 v69, 3, v64                                   ; 368a8083
	v_lshl_add_u32 v71, v71, 2, v72                             ; d6460047 05210547
	v_min_u32_e32 v68, s54, v66                                 ; 26888436
	v_add_nc_u32_e32 v66, 1, v66                                ; 4a848481
	v_add_nc_u32_e32 v86, 0xc0, v0                              ; 4aac00ff 000000c0
	v_lshl_add_u32 v81, v78, 1, s10                             ; d6460051 0029034e
	v_min_u32_e32 v75, s54, v73                                 ; 26969236
	v_add_nc_u32_e32 v73, 1, v73                                ; 4a929281
	v_mul_lo_u32 v67, v67, s18                                  ; d72c0043 00002543
	v_and_b32_e32 v76, 3, v71                                   ; 36988e83
	v_lshrrev_b32_e32 v74, 2, v71                               ; 32948e82
	v_min_u32_e32 v66, s54, v66                                 ; 26848436
	v_min_u32_e32 v86, s53, v86                                 ; 26acac35
	v_min_u32_e32 v83, s54, v81                                 ; 26a6a236
	v_add_nc_u32_e32 v81, 1, v81                                ; 4aa2a281
	v_min_u32_e32 v73, s54, v73                                 ; 26929236
	v_mul_lo_u32 v74, v74, s18                                  ; d72c004a 0000254a
	v_lshl_add_u32 v79, v79, 2, v80                             ; d646004f 0541054f
	v_add_lshl_u32 v70, v67, v68, 2                             ; d6470046 020a8943
	v_add_lshl_u32 v67, v67, v66, 2                             ; d6470043 020a8543
	v_and_b32_e32 v88, 3, v86                                   ; 36b0ac83
	v_lshrrev_b32_e32 v87, 5, v86                               ; 32aeac85
	v_bfe_u32 v86, v86, 2, 3                                    ; d6100056 020d0556
	v_and_b32_e32 v84, 3, v79                                   ; 36a89e83
	v_lshrrev_b32_e32 v82, 2, v79                               ; 32a49e82
	v_add_lshl_u32 v70, v70, v69, 3                             ; d6470046 020e8b46
	v_min_u32_e32 v81, s54, v81                                 ; 26a2a236
	v_add_lshl_u32 v77, v74, v75, 2                             ; d647004d 020a974a
	v_add_lshl_u32 v74, v74, v73, 2                             ; d647004a 020a934a
	v_add_lshl_u32 v67, v67, v69, 3                             ; d6470043 020e8b43
	v_lshl_add_u32 v87, v87, 2, v88                             ; d6460057 05610557
	v_lshl_add_u32 v89, v86, 1, s10                             ; d6460059 00290356
	v_mul_lo_u32 v82, v82, s18                                  ; d72c0052 00002552
	v_add_lshl_u32 v77, v77, v76, 3                             ; d647004d 020e994d
	v_add_lshl_u32 v74, v74, v76, 3                             ; d647004a 020e994a
	v_lshrrev_b32_e32 v90, 2, v87                               ; 32b4ae82
	v_and_b32_e32 v92, 3, v87                                   ; 36b8ae83
	v_min_u32_e32 v91, s54, v89                                 ; 26b6b236
	v_add_nc_u32_e32 v89, 1, v89                                ; 4ab2b281
	v_add_lshl_u32 v85, v82, v83, 2                             ; d6470055 020aa752
	v_mul_lo_u32 v90, v90, s18                                  ; d72c005a 0000255a
	v_add_lshl_u32 v82, v82, v81, 2                             ; d6470052 020aa352
	v_min_u32_e32 v89, s54, v89                                 ; 26b2b236
	v_add_lshl_u32 v85, v85, v84, 3                             ; d6470055 020ea955
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870133
	v_add_lshl_u32 v82, v82, v84, 3                             ; d6470052 020ea952
	v_add_lshl_u32 v93, v90, v91, 2                             ; d647005d 020ab75a
	v_add_lshl_u32 v90, v90, v89, 2                             ; d647005a 020ab35a
	v_add_lshl_u32 v93, v93, v92, 3                             ; d647005d 020eb95d
	v_add_lshl_u32 v90, v90, v92, 3                             ; d647005a 020eb95a
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[16:17], v70, s[24:27], 0 offen            ; e0540000 80461046
	buffer_load_b64 v[18:19], v67, s[24:27], 0 offen            ; e0540000 80461243
	buffer_load_b64 v[20:21], v77, s[24:27], 0 offen            ; e0540000 8046144d
	buffer_load_b64 v[22:23], v74, s[24:27], 0 offen            ; e0540000 8046164a
	buffer_load_b64 v[24:25], v85, s[24:27], 0 offen            ; e0540000 80461855
	buffer_load_b64 v[26:27], v82, s[24:27], 0 offen            ; e0540000 80461a52
	buffer_load_b64 v[28:29], v93, s[24:27], 0 offen            ; e0540000 80461c5d
	buffer_load_b64 v[30:31], v90, s[24:27], 0 offen            ; e0540000 80461e5a
	v_mov_b32_e32 v94, 0xffff                                   ; 7ebc02ff 0000ffff
	v_mad_u32_u24 v34, 5, v34, v33                              ; d60b0022 04864485
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v63, 9, v64, v63                              ; d60b003f 04fe8089
	v_mad_u32_u24 v32, 9, v71, v32                              ; d60b0020 04828e89
	v_mad_u32_u24 v78, 9, v79, v78                              ; d60b004e 053a9e89
	v_mad_u32_u24 v86, 9, v87, v86                              ; d60b0056 055aae89
	v_cndmask_b32_e64 v99, 0, v94, s31                          ; d5010063 007ebc80
	v_cndmask_b32_e64 v95, 0, v94, s20                          ; d501005f 0052bc80
	v_cndmask_b32_e64 v96, 0, v94, s19                          ; d5010060 004ebc80
	v_cndmask_b32_e64 v98, 0, v94, s21                          ; d5010062 0056bc80
	v_cndmask_b32_e64 v97, 0, v94, s22                          ; d5010061 005abc80
	v_cndmask_b32_e64 v100, 0, v94, s30                         ; d5010064 007abc80
	v_lshlrev_b32_e32 v111, 4, v34                              ; 30de4484
	v_lshlrev_b32_e32 v110, 4, v2                               ; 30dc0484
	v_lshlrev_b32_e32 v112, 4, v63                              ; 30e07e84
	v_cndmask_b32_e64 v101, 0, v94, s41                         ; d5010065 00a6bc80
	v_cndmask_b32_e64 v102, 0, v94, s40                         ; d5010066 00a2bc80
	v_lshlrev_b32_e32 v113, 4, v32                              ; 30e24084
	v_lshlrev_b32_e32 v114, 4, v78                              ; 30e49c84
	v_lshlrev_b32_e32 v115, 4, v86                              ; 30e6ac84
	v_cndmask_b32_e64 v103, 0, v94, s45                         ; d5010067 00b6bc80
	v_cndmask_b32_e64 v104, 0, v94, s44                         ; d5010068 00b2bc80
	v_lshl_or_b32 v95, v95, 16, v96                             ; d656005f 0581215f
	v_cndmask_b32_e64 v105, 0, v94, s47                         ; d5010069 00bebc80
	v_cndmask_b32_e64 v106, 0, v94, s46                         ; d501006a 00babc80
	v_lshl_or_b32 v97, v97, 16, v98                             ; d6560061 05892161
	v_lshl_or_b32 v99, v99, 16, v100                            ; d6560063 05912163
	v_cndmask_b32_e64 v107, 0, v94, s50                         ; d501006b 00cabc80
	v_cndmask_b32_e64 v108, 0, v94, s49                         ; d501006c 00c6bc80
	v_cndmask_b32_e64 v109, 0, v94, s52                         ; d501006d 00d2bc80
	v_cndmask_b32_e64 v94, 0, v94, s51                          ; d501005e 00cebc80
	v_lshl_or_b32 v101, v101, 16, v102                          ; d6560065 05992165
	v_mbcnt_lo_u32_b32 v116, -1, 0                              ; d71f0074 000100c1
	v_lshl_or_b32 v103, v103, 16, v104                          ; d6560067 05a12167
	s_bfe_u32 s55, s13, 0x50014                                 ; 9337ff0d 00050014
	v_lshl_or_b32 v105, v105, 16, v106                          ; d6560069 05a92169
	v_lshl_or_b32 v107, v107, 16, v108                          ; d656006b 05b1216b
	v_lshl_or_b32 v109, v109, 16, v94                           ; d656006d 0579216d
	s_and_b32 s55, s55, 1                                       ; 8b378137
	s_bfe_u32 s13, s13, 0x40015                                 ; 930dff0d 00040015
	v_and_b32_e32 v117, 15, v116                                ; 36eae88f
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v45, v7, v97                                  ; 365ac307
	v_and_b32_e32 v44, v6, v95                                  ; 3658bf06
	s_lshl_b32 s55, s55, 5                                      ; 84378537
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v47, v9, v101                                 ; 365ecb09
	v_and_b32_e32 v46, v8, v99                                  ; 365cc708
	s_lshr_b32 s56, s55, 3                                      ; 85388337
	v_lshlrev_b32_e32 v119, 1, v117                             ; 30eeea81
	s_add_u32 s57, s55, 16                                      ; 80399037
	v_mul_u32_u24_e32 v118, 0x50, v117                          ; 16eceaff 00000050
	s_lshr_b32 s58, s57, 3                                      ; 853a8339
	ds_store_b128 v110, v[44:47]                                ; db7c0000 00002c6e
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v45, v13, v105                                ; 365ad30d
	v_and_b32_e32 v44, v12, v103                                ; 3658cf0c
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v47, v15, v109                                ; 365edb0f
	v_and_b32_e32 v46, v14, v107                                ; 365cd70e
	ds_store_b128 v111, v[44:47]                                ; db7c0000 00002c6f
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v112, v[16:19] offset:5120                    ; db7c1400 00001070
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v113, v[20:23] offset:5120                    ; db7c1400 00001471
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v114, v[24:27] offset:5120                    ; db7c1400 00001872
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v115, v[28:31] offset:5120                    ; db7c1400 00001c73
	v_dual_mov_b32 v17, 0 :: v_dual_mov_b32 v16, 0              ; ca100080 11100080
	v_dual_mov_b32 v19, 0 :: v_dual_mov_b32 v18, 0              ; ca100080 13120080
	v_dual_mov_b32 v21, 0 :: v_dual_mov_b32 v20, 0              ; ca100080 15140080
	v_dual_mov_b32 v23, 0 :: v_dual_mov_b32 v22, 0              ; ca100080 17160080
	v_dual_mov_b32 v25, 0 :: v_dual_mov_b32 v24, 0              ; ca100080 19180080
	v_dual_mov_b32 v27, 0 :: v_dual_mov_b32 v26, 0              ; ca100080 1b1a0080
	v_dual_mov_b32 v29, 0 :: v_dual_mov_b32 v28, 0              ; ca100080 1d1c0080
	s_bfm_b64 s[0:1], 1, 32                                     ; 9580a081
	v_dual_mov_b32 v31, 0 :: v_dual_mov_b32 v30, 0              ; ca100080 1f1e0080
	v_dual_mov_b32 v49, 0 :: v_dual_mov_b32 v48, 0              ; ca100080 31300080
	v_dual_mov_b32 v51, 0 :: v_dual_mov_b32 v50, 0              ; ca100080 33320080
	v_dual_mov_b32 v53, 0 :: v_dual_mov_b32 v52, 0              ; ca100080 35340080
	v_dual_mov_b32 v55, 0 :: v_dual_mov_b32 v54, 0              ; ca100080 37360080
	v_dual_mov_b32 v97, 0 :: v_dual_mov_b32 v96, 0              ; ca100080 61600080
	v_dual_mov_b32 v99, 0 :: v_dual_mov_b32 v98, 0              ; ca100080 63620080
	v_dual_mov_b32 v101, 0 :: v_dual_mov_b32 v100, 0            ; ca100080 65640080
	v_dual_mov_b32 v103, 0 :: v_dual_mov_b32 v102, 0            ; ca100080 67660080
	s_branch BB2                                                ; bfa0000a
	s_nop 0                                                     ; bf800000
	(then repeated 5 times)
BB4:
	s_xor_b32 s1, s1, s0                                        ; 8d010001
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_xor_b32 s0, s1, s0                                        ; 8d000001
	s_xor_b32 s1, s1, s0                                        ; 8d010001
BB2:
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1) ; bf8704b9
	s_lshl_b32 s4, s1, 5                                        ; 84048501
	s_mov_b32 s6, 0xaaaaaaab                                    ; be8600ff aaaaaaab
	s_lshr_b32 s5, s4, 2                                        ; 85058204
	v_add_nc_u32_e32 v1, s5, v11                                ; 4a021605
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_and_b32_e32 v4, -16, v1                                   ; 360802d0
	v_lshrrev_b32_e32 v6, 4, v1                                 ; 320c0284
	v_sub_nc_u32_e32 v4, v1, v4                                 ; 4c080901
	v_mul_hi_u32 v7, v6, s6                                     ; d72d0007 00000d06
	v_lshlrev_b32_e32 v9, 2, v4                                 ; 30120882
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_add_nc_u32_e32 v10, 1, v9                                 ; 4a141281
	v_add_nc_u32_e32 v12, 2, v9                                 ; 4a181282
	v_cmp_gt_u32_e64 s14, 64, v9                                ; d44c000e 000212c0
	v_add_nc_u32_e32 v9, 3, v9                                  ; 4a121283
	v_lshrrev_b32_e32 v8, 1, v7                                 ; 32100e81
	v_and_b32_e32 v7, -2, v7                                    ; 360e0ec2
	v_cmp_gt_u32_e64 s15, 64, v10                               ; d44c000f 000214c0
	v_cmp_gt_u32_e64 s19, 64, v12                               ; d44c0013 000218c0
	v_cmp_gt_u32_e64 s20, 64, v9                                ; d44c0014 000212c0
	v_lshl_add_u32 v8, v8, 1, v8                                ; d6460008 04210308
	v_add_nc_u32_e32 v7, v5, v7                                 ; 4a0e0f05
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v8, v6, v8                                 ; 4c101106
	v_cmp_gt_u32_e64 s12, s9, v7                                ; d44c000c 00020e09
	v_lshl_add_u32 v8, v8, 1, v3                                ; d6460008 040d0308
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v8                             ; 7c981008
	s_and_b32 s12, s12, vcc_lo                                  ; 8b0c6a0c
	v_cmp_gt_u32_e32 vcc_lo, 9, v6                              ; 7c980c89
	s_and_b32 vcc_lo, s12, vcc_lo                               ; 8b6a6a0c
	v_cndmask_b32_e32 v13, 0, v8, vcc_lo                        ; 021a1080
	v_dual_cndmask_b32 v15, 0, v4 :: v_dual_cndmask_b32 v14, 0, v7 ; ca520880 0f0e0e80
	image_load v[6:7], v[13:15], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008060d
	v_add_nc_u32_e32 v1, 1, v1                                  ; 4a020281
	s_and_b32 s14, vcc_lo, s14                                  ; 8b0e0e6a
	s_and_b32 s15, vcc_lo, s15                                  ; 8b0f0f6a
	s_and_b32 s19, vcc_lo, s19                                  ; 8b13136a
	s_and_b32 s20, vcc_lo, s20                                  ; 8b14146a
	v_and_b32_e32 v33, -16, v1                                  ; 364202d0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v33, v1, v33                               ; 4c424301
	v_lshrrev_b32_e32 v1, 4, v1                                 ; 32020284
	v_lshlrev_b32_e32 v39, 2, v33                               ; 304e4282
	v_mul_hi_u32 v37, v1, s6                                    ; d72d0025 00000d01
	v_add_nc_u32_e32 v40, 1, v39                                ; 4a504e81
	v_add_nc_u32_e32 v41, 2, v39                                ; 4a524e82
	v_cmp_gt_u32_e64 s22, 64, v39                               ; d44c0016 00024ec0
	v_add_nc_u32_e32 v39, 3, v39                                ; 4a4e4e83
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4) ; bf870254
	v_cmp_gt_u32_e64 s23, 64, v40                               ; d44c0017 000250c0
	v_lshrrev_b32_e32 v38, 1, v37                               ; 324c4a81
	v_and_b32_e32 v37, -2, v37                                  ; 364a4ac2
	v_cmp_gt_u32_e64 s28, 64, v41                               ; d44c001c 000252c0
	v_cmp_gt_u32_e64 s29, 64, v39                               ; d44c001d 00024ec0
	v_lshl_add_u32 v38, v38, 1, v38                             ; d6460026 04990326
	v_add_nc_u32_e32 v37, v5, v37                               ; 4a4a4b05
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v38, v1, v38                               ; 4c4c4d01
	v_cmp_gt_u32_e64 s21, s9, v37                               ; d44c0015 00024a09
	v_lshl_add_u32 v38, v38, 1, v3                              ; d6460026 040d0326
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v38                            ; 7c984c08
	s_and_b32 s21, s21, vcc_lo                                  ; 8b156a15
	v_cmp_gt_u32_e32 vcc_lo, 9, v1                              ; 7c980289
	s_and_b32 vcc_lo, s21, vcc_lo                               ; 8b6a6a15
	v_cndmask_b32_e32 v45, 0, v33, vcc_lo                       ; 025a4280
	v_dual_cndmask_b32 v43, 0, v38 :: v_dual_cndmask_b32 v44, 0, v37 ; ca524c80 2b2c4a80
	image_load v[8:9], v[43:45], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008082b
	v_add_nc_u32_e32 v46, s5, v42                               ; 4a5c5405
	s_and_b32 s22, vcc_lo, s22                                  ; 8b16166a
	s_and_b32 s23, vcc_lo, s23                                  ; 8b17176a
	s_and_b32 s28, vcc_lo, s28                                  ; 8b1c1c6a
	s_and_b32 s29, vcc_lo, s29                                  ; 8b1d1d6a
	v_and_b32_e32 v47, -16, v46                                 ; 365e5cd0
	v_lshrrev_b32_e32 v56, 4, v46                               ; 32705c84
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b2
	v_sub_nc_u32_e32 v47, v46, v47                              ; 4c5e5f2e
	v_mul_hi_u32 v57, v56, s6                                   ; d72d0039 00000d38
	v_lshlrev_b32_e32 v59, 2, v47                               ; 30765e82
	v_add_nc_u32_e32 v61, 2, v59                                ; 4a7a7682
	v_add_nc_u32_e32 v60, 1, v59                                ; 4a787681
	v_cmp_gt_u32_e64 s31, 64, v59                               ; d44c001f 000276c0
	v_lshrrev_b32_e32 v58, 1, v57                               ; 32747281
	v_and_b32_e32 v57, -2, v57                                  ; 367272c2
	v_cmp_gt_u32_e64 s41, 64, v61                               ; d44c0029 00027ac0
	v_cmp_gt_u32_e64 s40, 64, v60                               ; d44c0028 000278c0
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870124
	v_lshl_add_u32 v58, v58, 1, v58                             ; d646003a 04e9033a
	v_add_nc_u32_e32 v57, v36, v57                              ; 4a727324
	v_sub_nc_u32_e32 v58, v56, v58                              ; 4c747538
	v_cmp_gt_u32_e64 s30, s9, v57                               ; d44c001e 00027209
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_lshl_add_u32 v58, v58, 1, v35                             ; d646003a 048d033a
	v_cmp_gt_u32_e32 vcc_lo, s8, v58                            ; 7c987408
	s_and_b32 s30, s30, vcc_lo                                  ; 8b1e6a1e
	v_cmp_gt_u32_e32 vcc_lo, 9, v56                             ; 7c987089
	s_and_b32 vcc_lo, s30, vcc_lo                               ; 8b6a6a1e
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v92, 0, v58 :: v_dual_add_nc_u32 v59, 3, v59 ; ca607480 5c3a7683
	v_dual_cndmask_b32 v93, 0, v57 :: v_dual_cndmask_b32 v94, 0, v47 ; ca527280 5d5e5e80
	image_load v[12:13], v[92:94], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080c5c
	v_add_nc_u32_e32 v46, 1, v46                                ; 4a5c5c81
	s_and_b32 s31, vcc_lo, s31                                  ; 8b1f1f6a
	s_and_b32 s40, vcc_lo, s40                                  ; 8b28286a
	s_and_b32 s41, vcc_lo, s41                                  ; 8b29296a
	v_cmp_gt_u32_e64 s42, 64, v59                               ; d44c002a 000276c0
	v_and_b32_e32 v95, -16, v46                                 ; 36be5cd0
	s_and_b32 s42, vcc_lo, s42                                  ; 8b2a2a6a
	v_sub_nc_u32_e32 v95, v46, v95                              ; 4cbebf2e
	v_lshrrev_b32_e32 v46, 4, v46                               ; 325c5c84
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_3) ; bf8701d2
	v_lshlrev_b32_e32 v106, 2, v95                              ; 30d4be82
	v_mul_hi_u32 v104, v46, s6                                  ; d72d0068 00000d2e
	v_add_nc_u32_e32 v107, 1, v106                              ; 4ad6d481
	v_add_nc_u32_e32 v108, 2, v106                              ; 4ad8d482
	v_cmp_gt_u32_e64 s44, 64, v106                              ; d44c002c 0002d4c0
	v_cmp_gt_u32_e64 s45, 64, v107                              ; d44c002d 0002d6c0
	v_cmp_gt_u32_e64 s46, 64, v108                              ; d44c002e 0002d8c0
	v_lshrrev_b32_e32 v105, 1, v104                             ; 32d2d081
	v_and_b32_e32 v104, -2, v104                                ; 36d0d0c2
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshl_add_u32 v105, v105, 1, v105                          ; d6460069 05a50369
	v_add_nc_u32_e32 v104, v36, v104                            ; 4ad0d124
	v_sub_nc_u32_e32 v105, v46, v105                            ; 4cd2d32e
	v_cmp_gt_u32_e64 s43, s9, v104                              ; d44c002b 0002d009
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_lshl_add_u32 v105, v105, 1, v35                           ; d6460069 048d0369
	v_cmp_gt_u32_e32 vcc_lo, s8, v105                           ; 7c98d208
	s_and_b32 s43, s43, vcc_lo                                  ; 8b2b6a2b
	v_cmp_gt_u32_e32 vcc_lo, 9, v46                             ; 7c985c89
	s_and_b32 vcc_lo, s43, vcc_lo                               ; 8b6a6a2b
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v110, 0, v104 :: v_dual_cndmask_b32 v111, 0, v95 ; ca52d080 6e6ebe80
	v_dual_cndmask_b32 v109, 0, v105 :: v_dual_add_nc_u32 v106, 3, v106 ; ca60d280 6d6ad483
	image_load v[14:15], v[109:111], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080e6d
	v_add_nc_u32_e32 v112, s4, v64                              ; 4ae08004
	v_add_nc_u32_e32 v115, s4, v71                              ; 4ae68e04
	v_add_nc_u32_e32 v122, s4, v79                              ; 4af49e04
	v_add_nc_u32_e32 v125, s4, v87                              ; 4afaae04
	s_and_b32 s44, vcc_lo, s44                                  ; 8b2c2c6a
	s_and_b32 s45, vcc_lo, s45                                  ; 8b2d2d6a
	s_and_b32 s46, vcc_lo, s46                                  ; 8b2e2e6a
	v_cmp_gt_u32_e64 s47, 64, v106                              ; d44c002f 0002d4c0
	v_lshrrev_b32_e32 v113, 2, v112                             ; 32e2e082
	v_and_b32_e32 v112, 3, v112                                 ; 36e0e083
	v_lshrrev_b32_e32 v120, 2, v115                             ; 32f0e682
	v_and_b32_e32 v115, 3, v115                                 ; 36e6e683
	v_lshrrev_b32_e32 v123, 2, v122                             ; 32f6f482
	v_and_b32_e32 v122, 3, v122                                 ; 36f4f483
	v_lshrrev_b32_e32 v126, 2, v125                             ; 32fcfa82
	v_and_b32_e32 v125, 3, v125                                 ; 36fafa83
	s_and_b32 s47, vcc_lo, s47                                  ; 8b2f2f6a
	v_mul_lo_u32 v113, v113, s18                                ; d72c0071 00002571
	v_mul_lo_u32 v120, v120, s18                                ; d72c0078 00002578
	v_mul_lo_u32 v123, v123, s18                                ; d72c007b 0000257b
	v_mul_lo_u32 v126, v126, s18                                ; d72c007e 0000257e
	v_add_lshl_u32 v114, v113, v68, 2                           ; d6470072 020a8971
	v_add_lshl_u32 v113, v113, v66, 2                           ; d6470071 020a8571
	v_add_lshl_u32 v121, v120, v75, 2                           ; d6470079 020a9778
	v_add_lshl_u32 v120, v120, v73, 2                           ; d6470078 020a9378
	v_add_lshl_u32 v124, v123, v83, 2                           ; d647007c 020aa77b
	v_add_lshl_u32 v123, v123, v81, 2                           ; d647007b 020aa37b
	v_add_lshl_u32 v114, v114, v112, 3                          ; d6470072 020ee172
	v_add_lshl_u32 v113, v113, v112, 3                          ; d6470071 020ee171
	v_add_lshl_u32 v121, v121, v115, 3                          ; d6470079 020ee779
	v_add_lshl_u32 v127, v126, v91, 2                           ; d647007f 020ab77e
	v_add_lshl_u32 v126, v126, v89, 2                           ; d647007e 020ab37e
	v_add_lshl_u32 v120, v120, v115, 3                          ; d6470078 020ee778
	v_add_lshl_u32 v124, v124, v122, 3                          ; d647007c 020ef57c
	v_add_lshl_u32 v123, v123, v122, 3                          ; d647007b 020ef57b
	v_add_lshl_u32 v127, v127, v125, 3                          ; d647007f 020efb7f
	v_add_lshl_u32 v126, v126, v125, 3                          ; d647007e 020efb7e
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[44:45], v114, s[24:27], 0 offen           ; e0540000 80462c72
	buffer_load_b64 v[46:47], v113, s[24:27], 0 offen           ; e0540000 80462e71
	buffer_load_b64 v[56:57], v121, s[24:27], 0 offen           ; e0540000 80463879
	buffer_load_b64 v[58:59], v120, s[24:27], 0 offen           ; e0540000 80463a78
	buffer_load_b64 v[92:93], v124, s[24:27], 0 offen           ; e0540000 80465c7c
	buffer_load_b64 v[94:95], v123, s[24:27], 0 offen           ; e0540000 80465e7b
	buffer_load_b64 v[104:105], v127, s[24:27], 0 offen         ; e0540000 8046687f
	buffer_load_b64 v[106:107], v126, s[24:27], 0 offen         ; e0540000 80466a7e
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_mov_b32_e32 v128, 0xffff                                  ; 7f0002ff 0000ffff
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_cndmask_b32_e64 v135, 0, v128, s29                        ; d5010087 00770080
	v_cndmask_b32_e64 v137, 0, v128, s40                        ; d5010089 00a30080
	v_cndmask_b32_e64 v139, 0, v128, s42                        ; d501008b 00ab0080
	v_cndmask_b32_e64 v136, 0, v128, s28                        ; d5010088 00730080
	v_cndmask_b32_e64 v129, 0, v128, s15                        ; d5010081 003f0080
	v_cndmask_b32_e64 v138, 0, v128, s31                        ; d501008a 007f0080
	v_cndmask_b32_e64 v131, 0, v128, s20                        ; d5010083 00530080
	v_cndmask_b32_e64 v133, 0, v128, s23                        ; d5010085 005f0080
	v_cndmask_b32_e64 v132, 0, v128, s19                        ; d5010084 004f0080
	v_cndmask_b32_e64 v130, 0, v128, s14                        ; d5010082 003b0080
	v_cndmask_b32_e64 v134, 0, v128, s22                        ; d5010086 005b0080
	v_cndmask_b32_e64 v140, 0, v128, s41                        ; d501008c 00a70080
	v_cndmask_b32_e64 v141, 0, v128, s45                        ; d501008d 00b70080
	v_cndmask_b32_e64 v142, 0, v128, s44                        ; d501008e 00b30080
	v_cndmask_b32_e64 v143, 0, v128, s47                        ; d501008f 00bf0080
	v_cndmask_b32_e64 v128, 0, v128, s46                        ; d5010080 00bb0080
	s_and_b32 s0, s0, 1                                         ; 8b008100
	v_lshl_or_b32 v135, v135, 16, v136                          ; d6560087 06212187
	v_lshl_or_b32 v137, v137, 16, v138                          ; d6560089 06292189
	v_lshl_or_b32 v131, v131, 16, v132                          ; d6560083 06112183
	s_add_u32 s48, s0, s13                                      ; 80300d00
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_mad_u32_u24 v144, s48, 0xa00, v118                        ; d60b0090 05d9fe30 00000a00
	ds_load_b64 v[120:121], v144                                ; d9d80000 78000090
	ds_load_b64 v[122:123], v144 offset:8                       ; d9d80008 7a000090
	ds_load_b64 v[124:125], v144 offset:16                      ; d9d80010 7c000090
	ds_load_b64 v[126:127], v144 offset:24                      ; d9d80018 7e000090
	ds_load_b64 v[152:153], v144 offset:1280                    ; d9d80500 98000090
	ds_load_b64 v[154:155], v144 offset:1288                    ; d9d80508 9a000090
	ds_load_b64 v[156:157], v144 offset:1296                    ; d9d80510 9c000090
	ds_load_b64 v[158:159], v144 offset:1304                    ; d9d80518 9e000090
	v_lshl_or_b32 v129, v129, 16, v130                          ; d6560081 06092181
	v_lshl_or_b32 v133, v133, 16, v134                          ; d6560085 06192185
	v_lshl_or_b32 v139, v139, 16, v140                          ; d656008b 0631218b
	v_lshl_or_b32 v141, v141, 16, v142                          ; d656008d 0639218d
	s_mulk_i32 s0, 0x120                                        ; b8000120
	v_lshl_or_b32 v143, v143, 16, v128                          ; d656008f 0601218f
	s_add_u32 s49, s0, s56                                      ; 80313800
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_lshl_add_u32 v145, s49, 4, v119                           ; d6460091 05dd0831
	ds_load_u16_d16 v160, v145 offset:5120                      ; da981400 a0000091
	ds_load_u16_d16_hi v160, v145 offset:5264                   ; da9c1490 a0000091
	ds_load_u16_d16 v161, v145 offset:5408                      ; da981520 a1000091
	ds_load_u16_d16_hi v161, v145 offset:5552                   ; da9c15b0 a1000091
	ds_load_u16_d16 v162, v145 offset:5696                      ; da981640 a2000091
	ds_load_u16_d16_hi v162, v145 offset:5840                   ; da9c16d0 a2000091
	ds_load_u16_d16 v163, v145 offset:5984                      ; da981760 a3000091
	ds_load_u16_d16_hi v163, v145 offset:6128                   ; da9c17f0 a3000091
	ds_load_u16_d16 v164, v145 offset:6272                      ; da981880 a4000091
	ds_load_u16_d16_hi v164, v145 offset:6416                   ; da9c1910 a4000091
	ds_load_u16_d16 v165, v145 offset:6560                      ; da9819a0 a5000091
	ds_load_u16_d16_hi v165, v145 offset:6704                   ; da9c1a30 a5000091
	ds_load_u16_d16 v166, v145 offset:6848                      ; da981ac0 a6000091
	ds_load_u16_d16_hi v166, v145 offset:6992                   ; da9c1b50 a6000091
	ds_load_u16_d16 v167, v145 offset:7136                      ; da981be0 a7000091
	ds_load_u16_d16_hi v167, v145 offset:7280                   ; da9c1c70 a7000091
	s_add_u32 s0, s0, s58                                       ; 80003a00
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_lshl_add_u32 v146, s0, 4, v119                            ; d6460092 05dd0800
	ds_load_u16_d16 v168, v146 offset:5120                      ; da981400 a8000092
	ds_load_u16_d16_hi v168, v146 offset:5264                   ; da9c1490 a8000092
	ds_load_u16_d16 v169, v146 offset:5408                      ; da981520 a9000092
	ds_load_u16_d16_hi v169, v146 offset:5552                   ; da9c15b0 a9000092
	ds_load_u16_d16 v170, v146 offset:5696                      ; da981640 aa000092
	ds_load_u16_d16_hi v170, v146 offset:5840                   ; da9c16d0 aa000092
	ds_load_u16_d16 v171, v146 offset:5984                      ; da981760 ab000092
	ds_load_u16_d16_hi v171, v146 offset:6128                   ; da9c17f0 ab000092
	ds_load_u16_d16 v172, v146 offset:6272                      ; da981880 ac000092
	ds_load_u16_d16_hi v172, v146 offset:6416                   ; da9c1910 ac000092
	ds_load_u16_d16 v173, v146 offset:6560                      ; da9819a0 ad000092
	ds_load_u16_d16_hi v173, v146 offset:6704                   ; da9c1a30 ad000092
	ds_load_u16_d16 v174, v146 offset:6848                      ; da981ac0 ae000092
	ds_load_u16_d16_hi v174, v146 offset:6992                   ; da9c1b50 ae000092
	ds_load_u16_d16 v175, v146 offset:7136                      ; da981be0 af000092
	ds_load_u16_d16_hi v175, v146 offset:7280                   ; da9c1c70 af000092
	ds_load_b64 v[176:177], v144 offset:32                      ; d9d80020 b0000090
	ds_load_b64 v[178:179], v144 offset:40                      ; d9d80028 b2000090
	ds_load_b64 v[180:181], v144 offset:48                      ; d9d80030 b4000090
	ds_load_b64 v[182:183], v144 offset:56                      ; d9d80038 b6000090
	ds_load_b64 v[184:185], v144 offset:1312                    ; d9d80520 b8000090
	ds_load_b64 v[186:187], v144 offset:1320                    ; d9d80528 ba000090
	ds_load_b64 v[188:189], v144 offset:1328                    ; d9d80530 bc000090
	ds_load_b64 v[190:191], v144 offset:1336                    ; d9d80538 be000090
	ds_load_u16_d16 v192, v145 offset:7424                      ; da981d00 c0000091
	ds_load_u16_d16_hi v192, v145 offset:7568                   ; da9c1d90 c0000091
	ds_load_u16_d16 v193, v145 offset:7712                      ; da981e20 c1000091
	ds_load_u16_d16_hi v193, v145 offset:7856                   ; da9c1eb0 c1000091
	ds_load_u16_d16 v194, v145 offset:8000                      ; da981f40 c2000091
	ds_load_u16_d16_hi v194, v145 offset:8144                   ; da9c1fd0 c2000091
	ds_load_u16_d16 v195, v145 offset:8288                      ; da982060 c3000091
	ds_load_u16_d16_hi v195, v145 offset:8432                   ; da9c20f0 c3000091
	ds_load_u16_d16 v196, v145 offset:8576                      ; da982180 c4000091
	ds_load_u16_d16_hi v196, v145 offset:8720                   ; da9c2210 c4000091
	ds_load_u16_d16 v197, v145 offset:8864                      ; da9822a0 c5000091
	ds_load_u16_d16_hi v197, v145 offset:9008                   ; da9c2330 c5000091
	ds_load_u16_d16 v198, v145 offset:9152                      ; da9823c0 c6000091
	ds_load_u16_d16_hi v198, v145 offset:9296                   ; da9c2450 c6000091
	ds_load_u16_d16 v199, v145 offset:9440                      ; da9824e0 c7000091
	ds_load_u16_d16_hi v199, v145 offset:9584                   ; da9c2570 c7000091
	ds_load_u16_d16 v200, v146 offset:7424                      ; da981d00 c8000092
	ds_load_u16_d16_hi v200, v146 offset:7568                   ; da9c1d90 c8000092
	ds_load_u16_d16 v201, v146 offset:7712                      ; da981e20 c9000092
	ds_load_u16_d16_hi v201, v146 offset:7856                   ; da9c1eb0 c9000092
	ds_load_u16_d16 v202, v146 offset:8000                      ; da981f40 ca000092
	ds_load_u16_d16_hi v202, v146 offset:8144                   ; da9c1fd0 ca000092
	ds_load_u16_d16 v203, v146 offset:8288                      ; da982060 cb000092
	ds_load_u16_d16_hi v203, v146 offset:8432                   ; da9c20f0 cb000092
	ds_load_u16_d16 v204, v146 offset:8576                      ; da982180 cc000092
	ds_load_u16_d16_hi v204, v146 offset:8720                   ; da9c2210 cc000092
	ds_load_u16_d16 v205, v146 offset:8864                      ; da9822a0 cd000092
	ds_load_u16_d16_hi v205, v146 offset:9008                   ; da9c2330 cd000092
	ds_load_u16_d16 v206, v146 offset:9152                      ; da9823c0 ce000092
	ds_load_u16_d16_hi v206, v146 offset:9296                   ; da9c2450 ce000092
	ds_load_u16_d16 v207, v146 offset:9440                      ; da9824e0 cf000092
	ds_load_u16_d16_hi v207, v146 offset:9584                   ; da9c2570 cf000092
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v108, v6, v129                                ; 36d90306
	v_and_b32_e32 v109, v7, v131                                ; 36db0707
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v110, v8, v133                                ; 36dd0b08
	v_and_b32_e32 v111, v9, v135                                ; 36df0f09
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[16:23], v[120:127], v[160:167], v[16:23] ; cc404010 1c434178
	v_wmma_f32_16x16x16_f16 v[24:31], v[152:159], v[160:167], v[24:31] ; cc404018 1c634198
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[48:55], v[120:127], v[168:175], v[48:55] ; cc404030 1cc35178
	v_wmma_f32_16x16x16_f16 v[96:103], v[152:159], v[168:175], v[96:103] ; cc404060 1d835198
	s_and_b32 s50, s1, 1                                        ; 8b328101
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_mul_i32 s51, s50, 0xa0                                    ; 9633ff32 000000a0
	v_add_lshl_u32 v147, s51, v2, 4                             ; d6470093 02120433
	ds_store_b128 v147, v[108:111]                              ; db7c0000 00006c93
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v109, v13, v139                               ; 36db170d
	v_and_b32_e32 v108, v12, v137                               ; 36d9130c
	s_add_u32 s0, s1, 1                                         ; 80008101
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v111, v15, v143                               ; 36df1f0f
	v_and_b32_e32 v110, v14, v141                               ; 36dd1b0e
	s_mul_i32 s52, s50, 0x120                                   ; 9634ff32 00000120
	v_add_lshl_u32 v148, s51, v34, 4                            ; d6470094 02124433
	s_waitcnt lgkmcnt(17)                                       ; bf89fd17
	v_wmma_f32_16x16x16_f16 v[16:23], v[176:183], v[192:199], v[16:23] ; cc404010 1c4381b0
	v_wmma_f32_16x16x16_f16 v[24:31], v[184:191], v[192:199], v[24:31] ; cc404018 1c6381b8
	s_cmp_ge_u32 s0, 18                                         ; bf099200
	v_add_lshl_u32 v149, s52, v63, 4                            ; d6470095 02127e34
	v_add_lshl_u32 v150, s52, v32, 4                            ; d6470096 02124034
	v_add_lshl_u32 v151, s52, v78, 4                            ; d6470097 02129c34
	v_add_lshl_u32 v152, s52, v86, 4                            ; d6470098 0212ac34
	ds_store_b128 v148, v[108:111]                              ; db7c0000 00006c94
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v149, v[44:47] offset:5120                    ; db7c1400 00002c95
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v150, v[56:59] offset:5120                    ; db7c1400 00003896
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v151, v[92:95] offset:5120                    ; db7c1400 00005c97
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v152, v[104:107] offset:5120                  ; db7c1400 00006898
	s_waitcnt lgkmcnt(6)                                        ; bf89fc67
	v_wmma_f32_16x16x16_f16 v[48:55], v[176:183], v[200:207], v[48:55] ; cc404030 1cc391b0
	v_wmma_f32_16x16x16_f16 v[96:103], v[184:191], v[200:207], v[96:103] ; cc404060 1d8391b8
	s_cbranch_scc0 BB4                                          ; bfa1fdd5
BB5:
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_add_u32 s50, s50, s13                                     ; 80320d32
	s_add_u32 s56, s52, s56                                     ; 80383834
	v_mad_u32_u24 v118, s50, 0xa00, v118                        ; d60b0076 05d9fe32 00000a00
	v_lshl_add_u32 v1, s56, 4, v119                             ; d6460001 05dd0838
	ds_load_b64 v[8:9], v118                                    ; d9d80000 08000076
	ds_load_b64 v[10:11], v118 offset:8                         ; d9d80008 0a000076
	ds_load_b64 v[12:13], v118 offset:16                        ; d9d80010 0c000076
	ds_load_b64 v[14:15], v118 offset:24                        ; d9d80018 0e000076
	ds_load_b64 v[32:33], v118 offset:1280                      ; d9d80500 20000076
	ds_load_b64 v[34:35], v118 offset:1288                      ; d9d80508 22000076
	ds_load_b64 v[36:37], v118 offset:1296                      ; d9d80510 24000076
	ds_load_b64 v[38:39], v118 offset:1304                      ; d9d80518 26000076
	ds_load_u16_d16 v40, v1 offset:5120                         ; da981400 28000001
	ds_load_u16_d16_hi v40, v1 offset:5264                      ; da9c1490 28000001
	ds_load_u16_d16 v41, v1 offset:5408                         ; da981520 29000001
	ds_load_u16_d16_hi v41, v1 offset:5552                      ; da9c15b0 29000001
	ds_load_u16_d16 v42, v1 offset:5696                         ; da981640 2a000001
	ds_load_u16_d16_hi v42, v1 offset:5840                      ; da9c16d0 2a000001
	ds_load_u16_d16 v43, v1 offset:5984                         ; da981760 2b000001
	ds_load_u16_d16_hi v43, v1 offset:6128                      ; da9c17f0 2b000001
	ds_load_u16_d16 v44, v1 offset:6272                         ; da981880 2c000001
	ds_load_u16_d16_hi v44, v1 offset:6416                      ; da9c1910 2c000001
	ds_load_u16_d16 v45, v1 offset:6560                         ; da9819a0 2d000001
	ds_load_u16_d16_hi v45, v1 offset:6704                      ; da9c1a30 2d000001
	ds_load_u16_d16 v46, v1 offset:6848                         ; da981ac0 2e000001
	ds_load_u16_d16_hi v46, v1 offset:6992                      ; da9c1b50 2e000001
	ds_load_u16_d16 v47, v1 offset:7136                         ; da981be0 2f000001
	ds_load_u16_d16_hi v47, v1 offset:7280                      ; da9c1c70 2f000001
	s_add_u32 s52, s52, s58                                     ; 80343a34
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_lshl_add_u32 v119, s52, 4, v119                           ; d6460077 05dd0834
	ds_load_u16_d16 v56, v119 offset:5120                       ; da981400 38000077
	ds_load_u16_d16_hi v56, v119 offset:5264                    ; da9c1490 38000077
	ds_load_u16_d16 v57, v119 offset:5408                       ; da981520 39000077
	ds_load_u16_d16_hi v57, v119 offset:5552                    ; da9c15b0 39000077
	ds_load_u16_d16 v58, v119 offset:5696                       ; da981640 3a000077
	ds_load_u16_d16_hi v58, v119 offset:5840                    ; da9c16d0 3a000077
	ds_load_u16_d16 v59, v119 offset:5984                       ; da981760 3b000077
	ds_load_u16_d16_hi v59, v119 offset:6128                    ; da9c17f0 3b000077
	ds_load_u16_d16 v60, v119 offset:6272                       ; da981880 3c000077
	ds_load_u16_d16_hi v60, v119 offset:6416                    ; da9c1910 3c000077
	ds_load_u16_d16 v61, v119 offset:6560                       ; da9819a0 3d000077
	ds_load_u16_d16_hi v61, v119 offset:6704                    ; da9c1a30 3d000077
	ds_load_u16_d16 v62, v119 offset:6848                       ; da981ac0 3e000077
	ds_load_u16_d16_hi v62, v119 offset:6992                    ; da9c1b50 3e000077
	ds_load_u16_d16 v63, v119 offset:7136                       ; da981be0 3f000077
	ds_load_u16_d16_hi v63, v119 offset:7280                    ; da9c1c70 3f000077
	ds_load_b64 v[64:65], v118 offset:32                        ; d9d80020 40000076
	ds_load_b64 v[66:67], v118 offset:40                        ; d9d80028 42000076
	ds_load_b64 v[68:69], v118 offset:48                        ; d9d80030 44000076
	ds_load_b64 v[70:71], v118 offset:56                        ; d9d80038 46000076
	ds_load_b64 v[72:73], v118 offset:1312                      ; d9d80520 48000076
	ds_load_b64 v[74:75], v118 offset:1320                      ; d9d80528 4a000076
	ds_load_b64 v[76:77], v118 offset:1328                      ; d9d80530 4c000076
	ds_load_b64 v[78:79], v118 offset:1336                      ; d9d80538 4e000076
	ds_load_u16_d16 v80, v1 offset:7424                         ; da981d00 50000001
	ds_load_u16_d16_hi v80, v1 offset:7568                      ; da9c1d90 50000001
	ds_load_u16_d16 v81, v1 offset:7712                         ; da981e20 51000001
	ds_load_u16_d16_hi v81, v1 offset:7856                      ; da9c1eb0 51000001
	ds_load_u16_d16 v82, v1 offset:8000                         ; da981f40 52000001
	ds_load_u16_d16_hi v82, v1 offset:8144                      ; da9c1fd0 52000001
	ds_load_u16_d16 v83, v1 offset:8288                         ; da982060 53000001
	ds_load_u16_d16_hi v83, v1 offset:8432                      ; da9c20f0 53000001
	ds_load_u16_d16 v84, v1 offset:8576                         ; da982180 54000001
	ds_load_u16_d16_hi v84, v1 offset:8720                      ; da9c2210 54000001
	ds_load_u16_d16 v85, v1 offset:8864                         ; da9822a0 55000001
	ds_load_u16_d16_hi v85, v1 offset:9008                      ; da9c2330 55000001
	ds_load_u16_d16 v86, v1 offset:9152                         ; da9823c0 56000001
	ds_load_u16_d16_hi v86, v1 offset:9296                      ; da9c2450 56000001
	ds_load_u16_d16 v87, v1 offset:9440                         ; da9824e0 57000001
	ds_load_u16_d16_hi v87, v1 offset:9584                      ; da9c2570 57000001
	ds_load_u16_d16 v88, v119 offset:7424                       ; da981d00 58000077
	ds_load_u16_d16_hi v88, v119 offset:7568                    ; da9c1d90 58000077
	ds_load_u16_d16 v89, v119 offset:7712                       ; da981e20 59000077
	ds_load_u16_d16_hi v89, v119 offset:7856                    ; da9c1eb0 59000077
	ds_load_u16_d16 v90, v119 offset:8000                       ; da981f40 5a000077
	ds_load_u16_d16_hi v90, v119 offset:8144                    ; da9c1fd0 5a000077
	ds_load_u16_d16 v91, v119 offset:8288                       ; da982060 5b000077
	ds_load_u16_d16_hi v91, v119 offset:8432                    ; da9c20f0 5b000077
	ds_load_u16_d16 v92, v119 offset:8576                       ; da982180 5c000077
	ds_load_u16_d16_hi v92, v119 offset:8720                    ; da9c2210 5c000077
	ds_load_u16_d16 v93, v119 offset:8864                       ; da9822a0 5d000077
	ds_load_u16_d16_hi v93, v119 offset:9008                    ; da9c2330 5d000077
	ds_load_u16_d16 v94, v119 offset:9152                       ; da9823c0 5e000077
	ds_load_u16_d16_hi v94, v119 offset:9296                    ; da9c2450 5e000077
	ds_load_u16_d16 v95, v119 offset:9440                       ; da9824e0 5f000077
	ds_load_u16_d16_hi v95, v119 offset:9584                    ; da9c2570 5f000077
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[16:23], v[8:15], v[40:47], v[16:23] ; cc404010 1c425108
	v_wmma_f32_16x16x16_f16 v[24:31], v[32:39], v[40:47], v[24:31] ; cc404018 1c625120
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v116, -16, v116                               ; 36e8e8d0
	v_lshlrev_b32_e32 v117, 2, v117                             ; 30eaea82
	s_lshl_b32 s13, s13, 10                                     ; 840d8a0d
	v_wmma_f32_16x16x16_f16 v[48:55], v[8:15], v[56:63], v[48:55] ; cc404030 1cc27108
	v_wmma_f32_16x16x16_f16 v[96:103], v[32:39], v[56:63], v[96:103] ; cc404060 1d827120
	s_add_u32 s0, s13, s55                                      ; 8000370d
	v_lshlrev_b32_e32 v3, 4, v116                               ; 3006e884
	v_wmma_f32_16x16x16_f16 v[16:23], v[64:71], v[80:87], v[16:23] ; cc404010 1c42a140
	s_lshr_b32 s0, s0, 2                                        ; 85008200
	s_add_u32 s1, s13, s57                                      ; 8001390d
	v_wmma_f32_16x16x16_f16 v[24:31], v[72:79], v[80:87], v[24:31] ; cc404018 1c62a148
	v_add_lshl_u32 v2, s0, v116, 4                              ; d6470002 0212e800
	v_lshl_add_u32 v4, s0, 4, v3                                ; d6460004 040d0800
	s_lshr_b32 s1, s1, 2                                        ; 85018201
	s_addk_i32 s13, 0x400                                       ; b78d0400
	v_add_lshl_u32 v5, s1, v116, 4                              ; d6470005 0212e801
	v_lshl_add_u32 v6, s1, 4, v3                                ; d6460006 040d0801
	s_add_u32 s55, s13, s55                                     ; 8037370d
	v_add_nc_u32_e32 v2, v2, v117                               ; 4a04eb02
	v_add_nc_u32_e32 v4, v4, v117                               ; 4a08eb04
	s_lshr_b32 s55, s55, 2                                      ; 85378237
	v_add_nc_u32_e32 v5, v5, v117                               ; 4a0aeb05
	v_add_nc_u32_e32 v6, v6, v117                               ; 4a0ceb06
	v_add_lshl_u32 v7, s55, v116, 4                             ; d6470007 0212e837
	s_add_u32 s13, s13, s57                                     ; 800d390d
	v_wmma_f32_16x16x16_f16 v[48:55], v[64:71], v[88:95], v[48:55] ; cc404030 1cc2b140
	v_lshl_add_u32 v8, s55, 4, v3                               ; d6460008 040d0837
	v_wmma_f32_16x16x16_f16 v[96:103], v[72:79], v[88:95], v[96:103] ; cc404060 1d82b148
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_add_nc_u32_e32 v7, v7, v117                               ; 4a0eeb07
	v_add_nc_u32_e32 v8, v8, v117                               ; 4a10eb08
	v_lshl_add_u32 v3, s13, 4, v3                               ; d6460003 040d080d
	v_add_lshl_u32 v116, s13, v116, 4                           ; d6470074 0212e80d
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_nc_u32_e32 v3, v3, v117                               ; 4a06eb03
	v_add_nc_u32_e32 v116, v116, v117                           ; 4ae8eb74
	ds_store_2addr_stride64_b32 v2, v16, v17 offset1:2          ; d83c0200 00111002
	ds_store_2addr_stride64_b32 v4, v18, v19 offset0:4 offset1:6 ; d83c0604 00131204
	ds_store_2addr_stride64_b32 v4, v20, v21 offset0:8 offset1:10 ; d83c0a08 00151404
	ds_store_2addr_stride64_b32 v4, v22, v23 offset0:12 offset1:14 ; d83c0e0c 00171604
	ds_store_2addr_stride64_b32 v5, v48, v49 offset1:2          ; d83c0200 00313005
	ds_store_2addr_stride64_b32 v6, v50, v51 offset0:4 offset1:6 ; d83c0604 00333206
	ds_store_2addr_stride64_b32 v6, v52, v53 offset0:8 offset1:10 ; d83c0a08 00353406
	ds_store_2addr_stride64_b32 v6, v54, v55 offset0:12 offset1:14 ; d83c0e0c 00373606
	ds_store_2addr_stride64_b32 v7, v24, v25 offset1:2          ; d83c0200 00191807
	ds_store_2addr_stride64_b32 v8, v26, v27 offset0:4 offset1:6 ; d83c0604 001b1a08
	ds_store_2addr_stride64_b32 v8, v28, v29 offset0:8 offset1:10 ; d83c0a08 001d1c08
	ds_store_2addr_stride64_b32 v8, v30, v31 offset0:12 offset1:14 ; d83c0e0c 001f1e08
	ds_store_2addr_stride64_b32 v116, v96, v97 offset1:2        ; d83c0200 00616074
	ds_store_2addr_stride64_b32 v3, v98, v99 offset0:4 offset1:6 ; d83c0604 00636203
	ds_store_2addr_stride64_b32 v3, v100, v101 offset0:8 offset1:10 ; d83c0a08 00656403
	ds_store_2addr_stride64_b32 v3, v102, v103 offset0:12 offset1:14 ; d83c0e0c 00676603
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_mov_b32 s0, exec_lo                                       ; be80007e
BB6:
	v_cmpx_le_u32_e32 0x200, v0                                 ; 7d9600ff 00000200
BB7:
	s_and_not1_b32 s0, s0, exec_lo                              ; 91007e00
	s_cbranch_scc0 BB20                                         ; bfa100f2
BB11:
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
	s_cbranch_execz BB17                                        ; bfa500dc
BB12:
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
BB17:
	s_mov_b32 exec_lo, s0                                       ; befe0000
	v_add_nc_u32_e32 v0, 64, v0                                 ; 4a0000c0
	s_branch BB6                                                ; bfa0ff0a
BB20:
	s_nop 0                                                     ; bf800000
	s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)                        ; bfb60003
	s_endpgm                                                    ; bfb00000
