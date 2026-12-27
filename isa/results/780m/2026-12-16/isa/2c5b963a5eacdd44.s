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
	s_cbranch_scc0 BB16                                         ; bfa11147
BB1:
	s_clause 0x1                                                ; bf850001
	s_load_b256 s[24:31], s[2:3], 0x120                         ; f40c0601 f8000120
	s_load_b256 s[32:39], s[2:3], 0x20                          ; f40c0801 f8000020
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_buffer_load_b64 s[8:9], s[28:31], null                    ; f424020e f8000000
	v_min_u32_e32 v1, 0x7f, v0                                  ; 260200ff 0000007f
	s_add_u32 s1, s17, -1                                       ; 8001c111
	v_cvt_f32_u32_e32 v4, s16                                   ; 7e080c10
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870152
	v_and_b32_e32 v2, 31, v1                                    ; 3604029f
	v_lshrrev_b32_e32 v1, 5, v1                                 ; 32020285
	v_rcp_f32_e32 v4, v4                                        ; 7e085504
	v_add_nc_u32_e32 v3, s11, v2                                ; 4a06040b
	v_lshlrev_b32_e32 v11, 1, v1                                ; 30160281
	v_min_u32_e32 v3, s1, v3                                    ; 26060601
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_mul_f32_e32 v4, 0x4f7ffffe, v4                            ; 100808ff 4f7ffffe
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_cvt_u32_f32_e32 v4, v4                                    ; 7e080f04
	v_readfirstlane_b32 s7, v4                                  ; 7e0e0504
	s_mul_i32 s12, s16, s7                                      ; 960c0710
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c9
	s_sub_i32 s12, 0, s12                                       ; 818c0c80
	v_lshrrev_b32_e32 v14, 5, v11                               ; 321c1685
	v_lshrrev_b32_e32 v15, 4, v11                               ; 321e1684
	s_mul_hi_u32 s12, s7, s12                                   ; 968c0c07
	s_add_u32 s7, s7, s12                                       ; 80070c07
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_mad_i32_i24 v16, v14, -2, v15                             ; d60a0010 043d850e
	v_mul_hi_u32 v5, v3, s7                                     ; d72d0005 00000f03
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_dual_cndmask_b32 v5, v5, v9 :: v_dual_and_b32 v12, -16, v11 ; ca641305 050c16d0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_sub_nc_u32_e32 v13, v11, v12                              ; 4c1a190b
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	v_add_nc_u32_e32 v23, 1, v11                                ; 4a2e1681
	v_lshlrev_b32_e32 v17, 2, v13                               ; 30221a82
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_and_b32_e32 v24, -16, v23                                 ; 36302ed0
	v_lshrrev_b32_e32 v25, 5, v23                               ; 32322e85
	v_add_nc_u32_e32 v19, 2, v17                                ; 4a262282
	v_add_nc_u32_e32 v18, 1, v17                                ; 4a242281
	v_cmp_gt_u32_e64 s15, 64, v17                               ; d44c000f 000222c0
	v_add_nc_u32_e32 v17, 3, v17                                ; 4a222283
	v_cmp_gt_u32_e32 vcc_lo, 4, v15                             ; 7c981e84
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_sub_nc_u32_e32 v24, v23, v24                              ; 4c303117
	v_lshrrev_b32_e32 v23, 4, v23                               ; 322e2e84
	v_cmp_gt_u32_e64 s19, 64, v18                               ; d44c0013 000224c0
	v_cmp_gt_u32_e64 s20, 64, v19                               ; d44c0014 000226c0
	v_cmp_gt_u32_e64 s21, 64, v17                               ; d44c0015 000222c0
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_lshlrev_b32_e32 v27, 2, v24                               ; 30363082
	v_mad_i32_i24 v26, v25, -2, v23                             ; d60a001a 045d8519
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870114
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	v_add_nc_u32_e32 v14, v5, v14                               ; 4a1c1d05
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_add_nc_u32_e32 v26, v3, v26                               ; 4a343503
	v_add_nc_u32_e32 v16, v3, v16                               ; 4a202103
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e64 s23, s9, v14                               ; d44c0017 00021c09
	v_cmp_gt_u32_e64 s29, 64, v27                               ; d44c001d 000236c0
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a3
	v_cmp_gt_u32_e64 s22, s8, v16                               ; d44c0016 00022008
	s_and_b32 s23, s23, s22                                     ; 8b171617
	s_and_b32 vcc_lo, s23, vcc_lo                               ; 8b6a6a17
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_and_b32 s15, vcc_lo, s15                                  ; 8b0f0f6a
	v_dual_cndmask_b32 v20, 0, v16 :: v_dual_add_nc_u32 v25, v5, v25 ; ca602080 14183305
	v_dual_cndmask_b32 v21, 0, v14 :: v_dual_add_nc_u32 v28, 1, v27 ; ca601c80 151c3681
	v_dual_cndmask_b32 v22, 0, v13 :: v_dual_add_nc_u32 v29, 2, v27 ; ca601a80 161c3682
	s_and_b32 s19, vcc_lo, s19                                  ; 8b13136a
	s_and_b32 s20, vcc_lo, s20                                  ; 8b14146a
	s_and_b32 s21, vcc_lo, s21                                  ; 8b15156a
	v_cmp_gt_u32_e32 vcc_lo, s8, v26                            ; 7c983408
	v_cmp_gt_u32_e64 s28, s9, v25                               ; d44c001c 00023209
	s_and_b32 s28, s28, vcc_lo                                  ; 8b1c6a1c
	v_cmp_gt_u32_e32 vcc_lo, 4, v23                             ; 7c982e84
	s_and_b32 vcc_lo, s28, vcc_lo                               ; 8b6a6a1c
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v31, 0, v25 :: v_dual_cndmask_b32 v32, 0, v24 ; ca523280 1f203080
	v_dual_cndmask_b32 v30, 0, v26 :: v_dual_add_nc_u32 v27, 3, v27 ; ca603480 1e1a3683
	s_clause 0x1                                                ; bf850001
	image_load v[6:7], v[20:22], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080614
	image_load v[8:9], v[30:32], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008081e
	v_cmp_gt_u32_e64 s30, 64, v28                               ; d44c001e 000238c0
	v_add_nc_u32_e32 v33, 64, v0                                ; 4a4200c0
	v_cmp_gt_u32_e64 s31, 64, v29                               ; d44c001f 00023ac0
	s_and_b32 s29, vcc_lo, s29                                  ; 8b1d1d6a
	v_cmp_gt_u32_e64 s40, 64, v27                               ; d44c0028 000236c0
	s_and_b32 s30, vcc_lo, s30                                  ; 8b1e1e6a
	v_min_u32_e32 v34, 0x7f, v33                                ; 264442ff 0000007f
	s_and_b32 s31, vcc_lo, s31                                  ; 8b1f1f6a
	s_and_b32 s40, vcc_lo, s40                                  ; 8b28286a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_and_b32_e32 v35, 31, v34                                  ; 3646449f
	v_lshrrev_b32_e32 v34, 5, v34                               ; 32444485
	v_add_nc_u32_e32 v36, s11, v35                              ; 4a48460b
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_min_u32_e32 v36, s1, v36                                  ; 26484801
	v_mul_hi_u32 v37, v36, s7                                   ; d72d0025 00000f24
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_add_nc_u32_e32 v41, 1, v37                                ; 4a524a81
	v_mul_lo_u32 v38, v37, s16                                  ; d72c0026 00002125
	v_sub_nc_u32_e32 v36, v36, v38                              ; 4c484d24
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_subrev_nc_u32_e32 v39, s16, v36                           ; 4e4e4810
	v_cmp_le_u32_e32 vcc_lo, s16, v36                           ; 7c964810
	v_dual_cndmask_b32 v36, v36, v39 :: v_dual_lshlrev_b32 v43, 1, v34 ; ca624f24 242a4481
	v_cndmask_b32_e32 v37, v37, v41, vcc_lo                     ; 024a5325
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_lshrrev_b32_e32 v47, 4, v43                               ; 325e5684
	v_subrev_nc_u32_e32 v40, s16, v36                           ; 4e504810
	v_cmp_le_u32_e64 s41, s16, v36                              ; d44b0029 00024810
	v_and_b32_e32 v44, -16, v43                                 ; 365856d0
	v_lshrrev_b32_e32 v46, 5, v43                               ; 325c5685
	v_add_nc_u32_e32 v42, 1, v37                                ; 4a544a81
	v_add_nc_u32_e32 v55, 1, v43                                ; 4a6e5681
	v_cndmask_b32_e64 v36, v36, v40, s41                        ; d5010024 00a65124
	v_sub_nc_u32_e32 v45, v43, v44                              ; 4c5a592b
	v_mad_i32_i24 v48, v46, -2, v47                             ; d60a0030 04bd852e
	v_cndmask_b32_e64 v37, v37, v42, s41                        ; d5010025 00a65525
	v_lshrrev_b32_e32 v57, 5, v55                               ; 32726e85
	v_and_b32_e32 v56, -16, v55                                 ; 36706ed0
	v_mul_lo_u32 v36, v36, s4                                   ; d72c0024 00000924
	v_lshlrev_b32_e32 v49, 2, v45                               ; 30625a82
	v_mul_lo_u32 v37, v37, s0                                   ; d72c0025 00000125
	v_sub_nc_u32_e32 v56, v55, v56                              ; 4c707137
	v_lshrrev_b32_e32 v55, 4, v55                               ; 326e6e84
	v_add_nc_u32_e32 v51, 2, v49                                ; 4a666282
	v_add_nc_u32_e32 v50, 1, v49                                ; 4a646281
	v_cmp_gt_u32_e64 s43, 64, v49                               ; d44c002b 000262c0
	v_add_nc_u32_e32 v49, 3, v49                                ; 4a626283
	v_subrev_nc_u32_e32 v36, s6, v36                            ; 4e484806
	v_lshlrev_b32_e32 v59, 2, v56                               ; 30767082
	v_mad_i32_i24 v58, v57, -2, v55                             ; d60a003a 04dd8539
	v_subrev_nc_u32_e32 v37, s5, v37                            ; 4e4a4a05
	v_cmp_gt_u32_e64 s45, 64, v51                               ; d44c002d 000266c0
	v_cmp_gt_u32_e64 s44, 64, v50                               ; d44c002c 000264c0
	v_cmp_gt_u32_e64 s46, 64, v49                               ; d44c002e 000262c0
	v_add_nc_u32_e32 v48, v36, v48                              ; 4a606124
	v_add_nc_u32_e32 v58, v36, v58                              ; 4a747524
	v_add_nc_u32_e32 v46, v37, v46                              ; 4a5c5d25
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870113
	v_cmp_gt_u32_e32 vcc_lo, s8, v48                            ; 7c986008
	v_cmp_gt_u32_e64 s42, s9, v46                               ; d44c002a 00025c09
	v_cmp_gt_u32_e64 s48, 64, v59                               ; d44c0030 000276c0
	s_and_b32 s42, s42, vcc_lo                                  ; 8b2a6a2a
	v_cmp_gt_u32_e32 vcc_lo, 4, v47                             ; 7c985e84
	s_and_b32 vcc_lo, s42, vcc_lo                               ; 8b6a6a2a
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v54, 0, v45 :: v_dual_add_nc_u32 v61, 2, v59 ; ca605a80 363c7682
	v_dual_cndmask_b32 v53, 0, v46 :: v_dual_add_nc_u32 v60, 1, v59 ; ca605c80 353c7681
	v_dual_cndmask_b32 v52, 0, v48 :: v_dual_add_nc_u32 v57, v37, v57 ; ca606080 34387325
	s_and_b32 s43, vcc_lo, s43                                  ; 8b2b2b6a
	s_and_b32 s44, vcc_lo, s44                                  ; 8b2c2c6a
	s_and_b32 s45, vcc_lo, s45                                  ; 8b2d2d6a
	s_and_b32 s46, vcc_lo, s46                                  ; 8b2e2e6a
	v_cmp_gt_u32_e32 vcc_lo, s8, v58                            ; 7c987408
	v_cmp_gt_u32_e64 s47, s9, v57                               ; d44c002f 00027209
	s_and_b32 s47, s47, vcc_lo                                  ; 8b2f6a2f
	v_cmp_gt_u32_e32 vcc_lo, 4, v55                             ; 7c986e84
	s_and_b32 vcc_lo, s47, vcc_lo                               ; 8b6a6a2f
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v62, 0, v58 :: v_dual_add_nc_u32 v59, 3, v59 ; ca607480 3e3a7683
	v_dual_cndmask_b32 v63, 0, v57 :: v_dual_cndmask_b32 v64, 0, v56 ; ca527280 3f407080
	s_clause 0x1                                                ; bf850001
	image_load v[14:15], v[52:54], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080e34
	image_load v[16:17], v[62:64], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008103e
	v_cmp_gt_u32_e64 s50, 64, v61                               ; d44c0032 00027ac0
	v_cmp_gt_u32_e64 s49, 64, v60                               ; d44c0031 000278c0
	s_movk_i32 s52, 0xff                                        ; b03400ff
	s_and_b32 s48, vcc_lo, s48                                  ; 8b30306a
	v_cmp_gt_u32_e64 s51, 64, v59                               ; d44c0033 000276c0
	v_min_u32_e32 v65, s52, v0                                  ; 26820034
	s_and_b32 s49, vcc_lo, s49                                  ; 8b31316a
	s_and_b32 s50, vcc_lo, s50                                  ; 8b32326a
	v_min_u32_e32 v33, s52, v33                                 ; 26424234
	s_and_b32 s51, vcc_lo, s51                                  ; 8b33336a
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_lshrrev_b32_e32 v66, 5, v65                               ; 32848285
	v_and_b32_e32 v67, 3, v65                                   ; 36868283
	v_bfe_u32 v65, v65, 2, 3                                    ; d6100041 020d0541
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	v_lshrrev_b32_e32 v73, 5, v33                               ; 32924285
	s_movk_i32 s54, 0x80                                        ; b0360080
	v_and_b32_e32 v74, 3, v33                                   ; 36944283
	v_bfe_u32 v33, v33, 2, 3                                    ; d6100021 020d0521
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_lshl_add_u32 v66, v66, 2, v67                             ; d6460042 050d0542
	v_lshl_add_u32 v68, v65, 1, s10                             ; d6460044 00290341
	v_add_nc_u32_e32 v80, s54, v0                               ; 4aa00036
	s_add_u32 s53, s18, -1                                      ; 8035c112
	v_lshl_add_u32 v75, v33, 1, s10                             ; d646004b 00290321
	v_and_b32_e32 v71, 3, v66                                   ; 368e8483
	v_lshrrev_b32_e32 v69, 2, v66                               ; 328a8482
	v_min_u32_e32 v70, s53, v68                                 ; 268c8835
	v_add_nc_u32_e32 v68, 1, v68                                ; 4a888881
	v_min_u32_e32 v80, s52, v80                                 ; 26a0a034
	v_lshl_add_u32 v73, v73, 2, v74                             ; d6460049 05290549
	v_min_u32_e32 v77, s53, v75                                 ; 269a9635
	v_add_nc_u32_e32 v75, 1, v75                                ; 4a969681
	s_movk_i32 s55, 0xc0                                        ; b03700c0
	v_mul_lo_u32 v69, v69, s18                                  ; d72c0045 00002545
	v_min_u32_e32 v68, s53, v68                                 ; 26888835
	v_lshrrev_b32_e32 v81, 5, v80                               ; 32a2a085
	v_and_b32_e32 v82, 3, v80                                   ; 36a4a083
	v_bfe_u32 v80, v80, 2, 3                                    ; d6100050 020d0550
	v_add_nc_u32_e32 v88, s55, v0                               ; 4ab00037
	v_lshrrev_b32_e32 v76, 2, v73                               ; 32989282
	v_and_b32_e32 v78, 3, v73                                   ; 369c9283
	v_min_u32_e32 v75, s53, v75                                 ; 26969635
	v_add_lshl_u32 v72, v69, v70, 2                             ; d6470048 020a8d45
	v_add_lshl_u32 v69, v69, v68, 2                             ; d6470045 020a8945
	v_lshl_add_u32 v83, v80, 1, s10                             ; d6460053 00290350
	v_min_u32_e32 v88, s52, v88                                 ; 26b0b034
	v_mul_lo_u32 v76, v76, s18                                  ; d72c004c 0000254c
	v_lshl_add_u32 v81, v81, 2, v82                             ; d6460051 05490551
	v_add_lshl_u32 v72, v72, v71, 3                             ; d6470048 020e8f48
	v_add_lshl_u32 v69, v69, v71, 3                             ; d6470045 020e8f45
	v_min_u32_e32 v85, s53, v83                                 ; 26aaa635
	v_add_nc_u32_e32 v83, 1, v83                                ; 4aa6a681
	v_lshrrev_b32_e32 v89, 5, v88                               ; 32b2b085
	v_and_b32_e32 v90, 3, v88                                   ; 36b4b083
	v_bfe_u32 v88, v88, 2, 3                                    ; d6100058 020d0558
	v_and_b32_e32 v86, 3, v81                                   ; 36aca283
	v_lshrrev_b32_e32 v84, 2, v81                               ; 32a8a282
	v_add_lshl_u32 v79, v76, v77, 2                             ; d647004f 020a9b4c
	v_add_lshl_u32 v76, v76, v75, 2                             ; d647004c 020a974c
	v_min_u32_e32 v83, s53, v83                                 ; 26a6a635
	v_lshl_add_u32 v89, v89, 2, v90                             ; d6460059 05690559
	v_lshl_add_u32 v91, v88, 1, s10                             ; d646005b 00290358
	v_mul_lo_u32 v84, v84, s18                                  ; d72c0054 00002554
	v_add_lshl_u32 v79, v79, v78, 3                             ; d647004f 020e9d4f
	v_add_lshl_u32 v76, v76, v78, 3                             ; d647004c 020e9d4c
	v_lshrrev_b32_e32 v92, 2, v89                               ; 32b8b282
	v_and_b32_e32 v94, 3, v89                                   ; 36bcb283
	v_min_u32_e32 v93, s53, v91                                 ; 26bab635
	v_add_nc_u32_e32 v91, 1, v91                                ; 4ab6b681
	v_add_lshl_u32 v87, v84, v85, 2                             ; d6470057 020aab54
	v_add_lshl_u32 v84, v84, v83, 2                             ; d6470054 020aa754
	v_mul_lo_u32 v92, v92, s18                                  ; d72c005c 0000255c
	v_min_u32_e32 v91, s53, v91                                 ; 26b6b635
	v_add_lshl_u32 v87, v87, v86, 3                             ; d6470057 020ead57
	v_add_lshl_u32 v84, v84, v86, 3                             ; d6470054 020ead54
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870124
	v_add_lshl_u32 v95, v92, v93, 2                             ; d647005f 020abb5c
	v_add_lshl_u32 v92, v92, v91, 2                             ; d647005c 020ab75c
	v_add_lshl_u32 v95, v95, v94, 3                             ; d647005f 020ebd5f
	v_add_lshl_u32 v92, v92, v94, 3                             ; d647005c 020ebd5c
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[20:21], v72, s[24:27], 0 offen            ; e0540000 80461448
	buffer_load_b64 v[22:23], v69, s[24:27], 0 offen            ; e0540000 80461645
	buffer_load_b64 v[24:25], v79, s[24:27], 0 offen            ; e0540000 8046184f
	buffer_load_b64 v[26:27], v76, s[24:27], 0 offen            ; e0540000 80461a4c
	buffer_load_b64 v[28:29], v87, s[24:27], 0 offen            ; e0540000 80461c57
	buffer_load_b64 v[30:31], v84, s[24:27], 0 offen            ; e0540000 80461e54
	buffer_load_b64 v[48:49], v95, s[24:27], 0 offen            ; e0540000 8046305f
	buffer_load_b64 v[50:51], v92, s[24:27], 0 offen            ; e0540000 8046325c
	v_add_nc_u32_e32 v96, 8, v11                                ; 4ac01688
	v_add_nc_u32_e32 v106, 9, v11                               ; 4ad41689
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c2
	v_lshrrev_b32_e32 v98, 5, v96                               ; 32c4c085
	v_and_b32_e32 v97, -16, v96                                 ; 36c2c0d0
	v_lshrrev_b32_e32 v108, 5, v106                             ; 32d8d485
	v_and_b32_e32 v107, -16, v106                               ; 36d6d4d0
	v_sub_nc_u32_e32 v97, v96, v97                              ; 4cc2c360
	v_lshrrev_b32_e32 v96, 4, v96                               ; 32c0c084
	v_sub_nc_u32_e32 v107, v106, v107                           ; 4cd6d76a
	v_lshrrev_b32_e32 v106, 4, v106                             ; 32d4d484
	s_delay_alu instid0(VALU_DEP_4)                             ; bf870004
	v_lshlrev_b32_e32 v100, 2, v97                              ; 30c8c282
	v_mad_i32_i24 v99, v98, -2, v96                             ; d60a0063 05818562
	v_add_nc_u32_e32 v98, v5, v98                               ; 4ac4c505
	v_lshlrev_b32_e32 v110, 2, v107                             ; 30dcd682
	v_mad_i32_i24 v109, v108, -2, v106                          ; d60a006d 05a9856c
	v_add_nc_u32_e32 v108, v5, v108                             ; 4ad8d905
	v_cmp_gt_u32_e64 s57, 64, v100                              ; d44c0039 0002c8c0
	v_add_nc_u32_e32 v101, 1, v100                              ; 4acac881
	v_add_nc_u32_e32 v102, 2, v100                              ; 4accc882
	v_add_nc_u32_e32 v100, 3, v100                              ; 4ac8c883
	v_add_nc_u32_e32 v99, v3, v99                               ; 4ac6c703
	v_cmp_gt_u32_e64 s56, s9, v98                               ; d44c0038 0002c409
	v_add_nc_u32_e32 v111, 1, v110                              ; 4adedc81
	v_add_nc_u32_e32 v109, v3, v109                             ; 4adadb03
	v_cmp_gt_u32_e64 s58, 64, v101                              ; d44c003a 0002cac0
	v_cmp_gt_u32_e64 s59, 64, v102                              ; d44c003b 0002ccc0
	v_cmp_gt_u32_e64 s60, 64, v100                              ; d44c003c 0002c8c0
	v_cmp_gt_u32_e32 vcc_lo, s8, v99                            ; 7c98c608
	s_and_b32 s56, s56, vcc_lo                                  ; 8b386a38
	v_cmp_gt_u32_e32 vcc_lo, 4, v96                             ; 7c98c084
	v_add_nc_u32_e32 v126, 9, v43                               ; 4afc5689
	s_and_b32 vcc_lo, s56, vcc_lo                               ; 8b6a6a38
	v_and_b32_e32 v127, -16, v126                               ; 36fefcd0
	v_cmp_gt_u32_e64 s61, s9, v108                              ; d44c003d 0002d809
	v_dual_cndmask_b32 v105, 0, v97 :: v_dual_add_nc_u32 v116, 8, v43 ; ca60c280 69745688
	s_and_b32 s57, vcc_lo, s57                                  ; 8b39396a
	s_and_b32 s58, vcc_lo, s58                                  ; 8b3a3a6a
	s_and_b32 s59, vcc_lo, s59                                  ; 8b3b3b6a
	s_and_b32 s60, vcc_lo, s60                                  ; 8b3c3c6a
	v_dual_cndmask_b32 v103, 0, v99 :: v_dual_add_nc_u32 v112, 2, v110 ; ca60c680 6770dc82
	v_cmp_gt_u32_e64 s62, 64, v110                              ; d44c003e 0002dcc0
	v_add_nc_u32_e32 v110, 3, v110                              ; 4adcdc83
	v_lshrrev_b32_e32 v118, 5, v116                             ; 32ece885
	v_dual_cndmask_b32 v104, 0, v98 :: v_dual_and_b32 v117, -16, v116 ; ca64c480 6874e8d0
	v_cmp_gt_u32_e32 vcc_lo, s8, v109                           ; 7c98da08
	v_sub_nc_u32_e32 v127, v126, v127                           ; 4cfeff7e
	v_cmp_gt_u32_e64 s63, 64, v111                              ; d44c003f 0002dec0
	v_cmp_gt_u32_e64 s64, 64, v112                              ; d44c0040 0002e0c0
	v_cmp_gt_u32_e64 s65, 64, v110                              ; d44c0041 0002dcc0
	v_sub_nc_u32_e32 v117, v116, v117                           ; 4ceaeb74
	v_lshrrev_b32_e32 v116, 4, v116                             ; 32e8e884
	s_and_b32 s61, s61, vcc_lo                                  ; 8b3d6a3d
	v_cmp_gt_u32_e32 vcc_lo, 4, v106                            ; 7c98d484
	v_lshlrev_b32_e32 v130, 2, v127                             ; 3104fe82
	v_lshlrev_b32_e32 v120, 2, v117                             ; 30f0ea82
	v_mad_i32_i24 v119, v118, -2, v116                          ; d60a0077 05d18576
	s_and_b32 vcc_lo, s61, vcc_lo                               ; 8b6a6a3d
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_nc_u32_e32 v121, 1, v120                              ; 4af2f081
	v_cmp_gt_u32_e64 s67, 64, v120                              ; d44c0043 0002f0c0
	v_dual_cndmask_b32 v113, 0, v109 :: v_dual_add_nc_u32 v118, v37, v118 ; ca60da80 7176ed25
	v_dual_cndmask_b32 v115, 0, v107 :: v_dual_add_nc_u32 v122, 2, v120 ; ca60d680 737af082
	v_add_nc_u32_e32 v120, 3, v120                              ; 4af0f083
	s_and_b32 s62, vcc_lo, s62                                  ; 8b3e3e6a
	s_and_b32 s63, vcc_lo, s63                                  ; 8b3f3f6a
	s_and_b32 s64, vcc_lo, s64                                  ; 8b40406a
	s_and_b32 s65, vcc_lo, s65                                  ; 8b41416a
	v_dual_cndmask_b32 v114, 0, v108 :: v_dual_add_nc_u32 v131, 1, v130 ; ca60d880 72830481
	v_lshrrev_b32_e32 v128, 5, v126                             ; 3300fc85
	v_add_nc_u32_e32 v119, v36, v119                            ; 4aeeef24
	v_lshrrev_b32_e32 v126, 4, v126                             ; 32fcfc84
	v_cmp_gt_u32_e64 s68, 64, v121                              ; d44c0044 0002f2c0
	v_cmp_gt_u32_e64 s66, s9, v118                              ; d44c0042 0002ec09
	v_cmp_gt_u32_e64 s69, 64, v122                              ; d44c0045 0002f4c0
	v_cmp_gt_u32_e64 s70, 64, v120                              ; d44c0046 0002f0c0
	v_cmp_gt_u32_e32 vcc_lo, s8, v119                           ; 7c98ee08
	v_mad_i32_i24 v129, v128, -2, v126                          ; d60a0081 05f98580
	v_cmp_gt_u32_e64 s72, 64, v130                              ; d44c0048 000304c0
	s_and_b32 s66, s66, vcc_lo                                  ; 8b426a42
	v_cmp_gt_u32_e32 vcc_lo, 4, v116                            ; 7c98e884
	s_and_b32 vcc_lo, s66, vcc_lo                               ; 8b6a6a42
	v_cmp_gt_u32_e64 s73, 64, v131                              ; d44c0049 000306c0
	v_dual_cndmask_b32 v123, 0, v119 :: v_dual_add_nc_u32 v128, v37, v128 ; ca60ee80 7b810125
	v_dual_cndmask_b32 v124, 0, v118 :: v_dual_add_nc_u32 v129, v36, v129 ; ca60ec80 7c810324
	s_and_b32 s67, vcc_lo, s67                                  ; 8b43436a
	s_and_b32 s68, vcc_lo, s68                                  ; 8b44446a
	s_and_b32 s69, vcc_lo, s69                                  ; 8b45456a
	s_and_b32 s70, vcc_lo, s70                                  ; 8b46466a
	v_dual_cndmask_b32 v125, 0, v117 :: v_dual_add_nc_u32 v132, 2, v130 ; ca60ea80 7d850482
	v_cmp_gt_u32_e64 s71, s9, v128                              ; d44c0047 00030009
	v_cmp_gt_u32_e32 vcc_lo, s8, v129                           ; 7c990208
	s_and_b32 s71, s71, vcc_lo                                  ; 8b476a47
	v_cmp_gt_u32_e32 vcc_lo, 4, v126                            ; 7c98fc84
	s_and_b32 vcc_lo, s71, vcc_lo                               ; 8b6a6a47
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v134, 0, v128 :: v_dual_cndmask_b32 v135, 0, v127 ; ca530080 8686fe80
	v_dual_cndmask_b32 v133, 0, v129 :: v_dual_add_nc_u32 v130, 3, v130 ; ca610280 85830483
	s_clause 0x3                                                ; bf850003
	image_load v[18:19], v[103:105], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081267
	image_load v[38:39], v[113:115], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082671
	image_load v[40:41], v[123:125], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008287b
	image_load v[46:47], v[133:135], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082e85
	v_add_nc_u32_e32 v136, 32, v66                              ; 4b1084a0
	v_cmp_gt_u32_e64 s74, 64, v132                              ; d44c004a 000308c0
	v_add_nc_u32_e32 v139, 32, v73                              ; 4b1692a0
	s_and_b32 s72, vcc_lo, s72                                  ; 8b48486a
	s_and_b32 s73, vcc_lo, s73                                  ; 8b49496a
	v_add_nc_u32_e32 v142, 32, v81                              ; 4b1ca2a0
	v_add_nc_u32_e32 v145, 32, v89                              ; 4b22b2a0
	v_cmp_gt_u32_e64 s75, 64, v130                              ; d44c004b 000304c0
	v_lshrrev_b32_e32 v137, 2, v136                             ; 33131082
	v_and_b32_e32 v136, 3, v136                                 ; 37111083
	s_and_b32 s74, vcc_lo, s74                                  ; 8b4a4a6a
	v_lshrrev_b32_e32 v140, 2, v139                             ; 33191682
	v_and_b32_e32 v139, 3, v139                                 ; 37171683
	v_lshrrev_b32_e32 v143, 2, v142                             ; 331f1c82
	v_and_b32_e32 v142, 3, v142                                 ; 371d1c83
	v_lshrrev_b32_e32 v146, 2, v145                             ; 33252282
	v_and_b32_e32 v145, 3, v145                                 ; 37232283
	s_and_b32 s75, vcc_lo, s75                                  ; 8b4b4b6a
	v_mul_lo_u32 v137, v137, s18                                ; d72c0089 00002589
	v_mul_lo_u32 v140, v140, s18                                ; d72c008c 0000258c
	v_mul_lo_u32 v143, v143, s18                                ; d72c008f 0000258f
	v_mul_lo_u32 v146, v146, s18                                ; d72c0092 00002592
	v_add_lshl_u32 v138, v137, v70, 2                           ; d647008a 020a8d89
	v_add_lshl_u32 v137, v137, v68, 2                           ; d6470089 020a8989
	v_add_lshl_u32 v141, v140, v77, 2                           ; d647008d 020a9b8c
	v_add_lshl_u32 v140, v140, v75, 2                           ; d647008c 020a978c
	v_add_lshl_u32 v144, v143, v85, 2                           ; d6470090 020aab8f
	v_add_lshl_u32 v143, v143, v83, 2                           ; d647008f 020aa78f
	v_add_lshl_u32 v138, v138, v136, 3                          ; d647008a 020f118a
	v_add_lshl_u32 v137, v137, v136, 3                          ; d6470089 020f1189
	v_add_lshl_u32 v141, v141, v139, 3                          ; d647008d 020f178d
	v_add_lshl_u32 v147, v146, v93, 2                           ; d6470093 020abb92
	v_add_lshl_u32 v146, v146, v91, 2                           ; d6470092 020ab792
	v_add_lshl_u32 v140, v140, v139, 3                          ; d647008c 020f178c
	v_add_lshl_u32 v144, v144, v142, 3                          ; d6470090 020f1d90
	v_add_lshl_u32 v143, v143, v142, 3                          ; d647008f 020f1d8f
	v_add_lshl_u32 v147, v147, v145, 3                          ; d6470093 020f2393
	v_add_lshl_u32 v146, v146, v145, 3                          ; d6470092 020f2392
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[52:53], v138, s[24:27], 0 offen           ; e0540000 8046348a
	buffer_load_b64 v[54:55], v137, s[24:27], 0 offen           ; e0540000 80463689
	buffer_load_b64 v[56:57], v141, s[24:27], 0 offen           ; e0540000 8046388d
	buffer_load_b64 v[58:59], v140, s[24:27], 0 offen           ; e0540000 80463a8c
	buffer_load_b64 v[60:61], v144, s[24:27], 0 offen           ; e0540000 80463c90
	buffer_load_b64 v[62:63], v143, s[24:27], 0 offen           ; e0540000 80463e8f
	buffer_load_b64 v[96:97], v147, s[24:27], 0 offen           ; e0540000 80466093
	buffer_load_b64 v[98:99], v146, s[24:27], 0 offen           ; e0540000 80466292
	v_add_nc_u32_e32 v152, 16, v12                              ; 4b301890
	v_add_nc_u32_e32 v153, 16, v11                              ; 4b321690
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_lshrrev_b32_e32 v154, 5, v153                             ; 33353285
	v_sub_nc_u32_e32 v152, v153, v152                           ; 4d313199
	v_lshrrev_b32_e32 v153, 4, v153                             ; 33333284
	v_lshlrev_b32_e32 v156, 2, v152                             ; 31393082
	v_mad_i32_i24 v155, v154, -2, v153                          ; d60a009b 0665859a
	v_add_nc_u32_e32 v154, v5, v154                             ; 4b353505
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_dual_mov_b32 v148, 0xffff :: v_dual_add_nc_u32 v157, 1, v156 ; ca2000ff 949d3881 0000ffff
	v_cmp_gt_u32_e64 s77, 64, v156                              ; d44c004d 000338c0
	v_add_nc_u32_e32 v158, 2, v156                              ; 4b3d3882
	v_add_nc_u32_e32 v155, v3, v155                             ; 4b373703
	v_cmp_gt_u32_e64 s76, s9, v154                              ; d44c004c 00033409
	v_cndmask_b32_e64 v151, 0, v148, s21                        ; d5010097 00572880
	v_cmp_gt_u32_e64 s78, 64, v157                              ; d44c004e 00033ac0
	v_cndmask_b32_e64 v149, 0, v148, s19                        ; d5010095 004f2880
	v_cmp_gt_u32_e32 vcc_lo, s8, v155                           ; 7c993608
	s_and_b32 s76, s76, vcc_lo                                  ; 8b4c6a4c
	v_cmp_gt_u32_e32 vcc_lo, 4, v153                            ; 7c993284
	s_and_b32 vcc_lo, s76, vcc_lo                               ; 8b6a6a4c
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v159, 0, v155 :: v_dual_add_nc_u32 v156, 3, v156 ; ca613680 9f9d3883
	v_dual_cndmask_b32 v160, 0, v154 :: v_dual_cndmask_b32 v161, 0, v152 ; ca533480 a0a13080
	image_load v[78:79], v[159:161], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00084e9f
	v_cndmask_b32_e64 v150, 0, v148, s15                        ; d5010096 003f2880
	v_cmp_gt_u32_e64 s79, 64, v158                              ; d44c004f 00033cc0
	v_add_nc_u32_e32 v167, 17, v11                              ; 4b4e1691
	s_and_b32 s77, vcc_lo, s77                                  ; 8b4d4d6a
	s_and_b32 s78, vcc_lo, s78                                  ; 8b4e4e6a
	v_cmp_gt_u32_e64 s80, 64, v156                              ; d44c0050 000338c0
	v_cndmask_b32_e64 v162, 0, v148, s20                        ; d50100a2 00532880
	v_cndmask_b32_e64 v163, 0, v148, s30                        ; d50100a3 007b2880
	v_lshl_or_b32 v149, v149, 16, v150                          ; d6560095 06592195
	v_cndmask_b32_e64 v164, 0, v148, s29                        ; d50100a4 00772880
	s_and_b32 s79, vcc_lo, s79                                  ; 8b4f4f6a
	v_lshrrev_b32_e32 v169, 5, v167                             ; 33534e85
	v_and_b32_e32 v168, -16, v167                               ; 37514ed0
	v_cndmask_b32_e64 v165, 0, v148, s40                        ; d50100a5 00a32880
	v_cndmask_b32_e64 v166, 0, v148, s31                        ; d50100a6 007f2880
	s_and_b32 s80, vcc_lo, s80                                  ; 8b50506a
	v_lshl_or_b32 v151, v151, 16, v162                          ; d6560097 06892197
	v_lshl_or_b32 v163, v163, 16, v164                          ; d65600a3 069121a3
	v_sub_nc_u32_e32 v168, v167, v168                           ; 4d5151a7
	v_lshrrev_b32_e32 v167, 4, v167                             ; 334f4e84
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v171, 2, v168                             ; 31575082
	v_mad_i32_i24 v170, v169, -2, v167                          ; d60a00aa 069d85a9
	v_add_nc_u32_e32 v169, v5, v169                             ; 4b535305
	v_cmp_gt_u32_e64 s82, 64, v171                              ; d44c0052 000356c0
	v_add_nc_u32_e32 v172, 1, v171                              ; 4b595681
	v_add_nc_u32_e32 v173, 2, v171                              ; 4b5b5682
	v_add_nc_u32_e32 v170, v3, v170                             ; 4b555503
	v_cmp_gt_u32_e64 s81, s9, v169                              ; d44c0051 00035209
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c2
	v_cmp_gt_u32_e32 vcc_lo, s8, v170                           ; 7c995408
	s_and_b32 s81, s81, vcc_lo                                  ; 8b516a51
	v_cmp_gt_u32_e32 vcc_lo, 4, v167                            ; 7c994e84
	s_and_b32 vcc_lo, s81, vcc_lo                               ; 8b6a6a51
	v_dual_cndmask_b32 v175, 0, v169 :: v_dual_cndmask_b32 v176, 0, v168 ; ca535280 afb15080
	v_dual_cndmask_b32 v174, 0, v170 :: v_dual_add_nc_u32 v171, 3, v171 ; ca615480 aeab5683
	image_load v[86:87], v[174:176], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000856ae
	v_add_nc_u32_e32 v181, 16, v44                              ; 4b6a5890
	v_add_nc_u32_e32 v182, 16, v43                              ; 4b6c5690
	v_cmp_gt_u32_e64 s83, 64, v172                              ; d44c0053 000358c0
	v_cmp_gt_u32_e64 s84, 64, v173                              ; d44c0054 00035ac0
	s_and_b32 s82, vcc_lo, s82                                  ; 8b52526a
	v_cmp_gt_u32_e64 s85, 64, v171                              ; d44c0055 000356c0
	v_lshl_or_b32 v165, v165, 16, v166                          ; d65600a5 069921a5
	v_cndmask_b32_e64 v177, 0, v148, s44                        ; d50100b1 00b32880
	v_cndmask_b32_e64 v178, 0, v148, s43                        ; d50100b2 00af2880
	v_lshrrev_b32_e32 v183, 5, v182                             ; 336f6c85
	v_cndmask_b32_e64 v179, 0, v148, s46                        ; d50100b3 00bb2880
	v_sub_nc_u32_e32 v181, v182, v181                           ; 4d6b6bb6
	v_lshrrev_b32_e32 v182, 4, v182                             ; 336d6c84
	v_cndmask_b32_e64 v180, 0, v148, s45                        ; d50100b4 00b72880
	s_and_b32 s83, vcc_lo, s83                                  ; 8b53536a
	s_and_b32 s84, vcc_lo, s84                                  ; 8b54546a
	s_and_b32 s85, vcc_lo, s85                                  ; 8b55556a
	v_lshl_or_b32 v177, v177, 16, v178                          ; d65600b1 06c921b1
	v_lshlrev_b32_e32 v185, 2, v181                             ; 31736a82
	v_mad_i32_i24 v184, v183, -2, v182                          ; d60a00b8 06d985b7
	v_add_nc_u32_e32 v183, v37, v183                            ; 4b6f6f25
	v_lshl_or_b32 v179, v179, 16, v180                          ; d65600b3 06d121b3
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870154
	v_add_nc_u32_e32 v187, 2, v185                              ; 4b777282
	v_add_nc_u32_e32 v186, 1, v185                              ; 4b757281
	v_cmp_gt_u32_e64 s87, 64, v185                              ; d44c0057 000372c0
	v_add_nc_u32_e32 v184, v36, v184                            ; 4b717124
	v_cmp_gt_u32_e64 s86, s9, v183                              ; d44c0056 00036e09
	v_cmp_gt_u32_e32 vcc_lo, s8, v184                           ; 7c997008
	s_and_b32 s86, s86, vcc_lo                                  ; 8b566a56
	v_cmp_gt_u32_e32 vcc_lo, 4, v182                            ; 7c996c84
	s_and_b32 vcc_lo, s86, vcc_lo                               ; 8b6a6a56
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v188, 0, v184 :: v_dual_add_nc_u32 v185, 3, v185 ; ca617080 bcb97283
	v_dual_cndmask_b32 v189, 0, v183 :: v_dual_cndmask_b32 v190, 0, v181 ; ca536e80 bdbf6a80
	image_load v[94:95], v[188:190], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00085ebc
	v_add_nc_u32_e32 v195, 17, v43                              ; 4b865691
	v_cmp_gt_u32_e64 s89, 64, v187                              ; d44c0059 000376c0
	v_cmp_gt_u32_e64 s88, 64, v186                              ; d44c0058 000374c0
	s_and_b32 s87, vcc_lo, s87                                  ; 8b57576a
	v_cmp_gt_u32_e64 s90, 64, v185                              ; d44c005a 000372c0
	v_cndmask_b32_e64 v191, 0, v148, s49                        ; d50100bf 00c72880
	v_cndmask_b32_e64 v192, 0, v148, s48                        ; d50100c0 00c32880
	v_and_b32_e32 v196, -16, v195                               ; 378986d0
	v_cndmask_b32_e64 v193, 0, v148, s51                        ; d50100c1 00cf2880
	v_lshrrev_b32_e32 v197, 5, v195                             ; 338b8685
	v_cndmask_b32_e64 v194, 0, v148, s50                        ; d50100c2 00cb2880
	s_and_b32 s88, vcc_lo, s88                                  ; 8b58586a
	s_and_b32 s89, vcc_lo, s89                                  ; 8b59596a
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	s_and_b32 s90, vcc_lo, s90                                  ; 8b5a5a6a
	v_lshl_or_b32 v191, v191, 16, v192                          ; d65600bf 070121bf
	v_sub_nc_u32_e32 v196, v195, v196                           ; 4d8989c3
	v_lshrrev_b32_e32 v195, 4, v195                             ; 33878684
	v_lshl_or_b32 v193, v193, 16, v194                          ; d65600c1 070921c1
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_lshlrev_b32_e32 v199, 2, v196                             ; 318f8882
	v_mad_i32_i24 v198, v197, -2, v195                          ; d60a00c6 070d85c5
	v_add_nc_u32_e32 v197, v37, v197                            ; 4b8b8b25
	v_add_nc_u32_e32 v200, 1, v199                              ; 4b918e81
	v_add_nc_u32_e32 v201, 2, v199                              ; 4b938e82
	v_cmp_gt_u32_e64 s92, 64, v199                              ; d44c005c 00038ec0
	v_add_nc_u32_e32 v198, v36, v198                            ; 4b8d8d24
	v_cmp_gt_u32_e64 s91, s9, v197                              ; d44c005b 00038a09
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c2
	v_cmp_gt_u32_e32 vcc_lo, s8, v198                           ; 7c998c08
	s_and_b32 s91, s91, vcc_lo                                  ; 8b5b6a5b
	v_cmp_gt_u32_e32 vcc_lo, 4, v195                            ; 7c998684
	s_and_b32 vcc_lo, s91, vcc_lo                               ; 8b6a6a5b
	v_dual_cndmask_b32 v202, 0, v198 :: v_dual_add_nc_u32 v199, 3, v199 ; ca618c80 cac78e83
	v_dual_cndmask_b32 v203, 0, v197 :: v_dual_cndmask_b32 v204, 0, v196 ; ca538a80 cbcd8880
	image_load v[100:101], v[202:204], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000864ca
	v_add_nc_u32_e32 v205, 64, v66                              ; 4b9a84c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v206, 2, v205                             ; 339d9a82
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_and_b32_e32 v205, 3, v205                                 ; 379b9a83
	v_mul_lo_u32 v206, v206, s18                                ; d72c00ce 000025ce
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v207, v206, v70, 2                           ; d64700cf 020a8dce
	v_add_lshl_u32 v206, v206, v68, 2                           ; d64700ce 020a89ce
	v_add_lshl_u32 v207, v207, v205, 3                          ; d64700cf 020f9bcf
	v_add_lshl_u32 v206, v206, v205, 3                          ; d64700ce 020f9bce
	v_cmp_gt_u32_e64 s93, 64, v200                              ; d44c005d 000390c0
	v_add_nc_u32_e32 v208, 64, v73                              ; 4ba092c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v209, 2, v208                             ; 33a3a082
	v_cmp_gt_u32_e64 s94, 64, v201                              ; d44c005e 000392c0
	v_and_b32_e32 v208, 3, v208                                 ; 37a1a083
	v_mul_lo_u32 v209, v209, s18                                ; d72c00d1 000025d1
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v210, v209, v77, 2                           ; d64700d2 020a9bd1
	v_add_lshl_u32 v209, v209, v75, 2                           ; d64700d1 020a97d1
	v_add_lshl_u32 v210, v210, v208, 3                          ; d64700d2 020fa1d2
	v_add_lshl_u32 v209, v209, v208, 3                          ; d64700d1 020fa1d1
	s_and_b32 s92, vcc_lo, s92                                  ; 8b5c5c6a
	v_add_nc_u32_e32 v211, 64, v81                              ; 4ba6a2c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v212, 2, v211                             ; 33a9a682
	v_cmp_gt_u32_e64 s95, 64, v199                              ; d44c005f 00038ec0
	v_and_b32_e32 v211, 3, v211                                 ; 37a7a683
	v_mul_lo_u32 v212, v212, s18                                ; d72c00d4 000025d4
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v213, v212, v85, 2                           ; d64700d5 020aabd4
	v_add_lshl_u32 v212, v212, v83, 2                           ; d64700d4 020aa7d4
	v_add_lshl_u32 v213, v213, v211, 3                          ; d64700d5 020fa7d5
	v_add_lshl_u32 v212, v212, v211, 3                          ; d64700d4 020fa7d4
	s_and_b32 s93, vcc_lo, s93                                  ; 8b5d5d6a
	v_add_nc_u32_e32 v214, 64, v89                              ; 4bacb2c0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_lshrrev_b32_e32 v215, 2, v214                             ; 33afac82
	s_and_b32 s94, vcc_lo, s94                                  ; 8b5e5e6a
	v_and_b32_e32 v214, 3, v214                                 ; 37adac83
	v_mul_lo_u32 v215, v215, s18                                ; d72c00d7 000025d7
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v216, v215, v93, 2                           ; d64700d8 020abbd7
	v_add_lshl_u32 v215, v215, v91, 2                           ; d64700d7 020ab7d7
	v_add_lshl_u32 v216, v216, v214, 3                          ; d64700d8 020fadd8
	v_add_lshl_u32 v215, v215, v214, 3                          ; d64700d7 020fadd7
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[104:105], v207, s[24:27], 0 offen         ; e0540000 804668cf
	buffer_load_b64 v[106:107], v206, s[24:27], 0 offen         ; e0540000 80466ace
	buffer_load_b64 v[108:109], v210, s[24:27], 0 offen         ; e0540000 80466cd2
	buffer_load_b64 v[110:111], v209, s[24:27], 0 offen         ; e0540000 80466ed1
	buffer_load_b64 v[112:113], v213, s[24:27], 0 offen         ; e0540000 804670d5
	buffer_load_b64 v[114:115], v212, s[24:27], 0 offen         ; e0540000 804672d4
	buffer_load_b64 v[116:117], v216, s[24:27], 0 offen         ; e0540000 804674d8
	buffer_load_b64 v[118:119], v215, s[24:27], 0 offen         ; e0540000 804676d7
	s_and_b32 s95, vcc_lo, s95                                  ; 8b5f5f6a
	v_mad_u32_u24 v35, 5, v35, v34                              ; d60b0023 048a4685
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v120, v6, v149                                ; 36f12b06
	v_mad_u32_u24 v65, 9, v66, v65                              ; d60b0041 05068489
	v_mad_u32_u24 v80, 9, v81, v80                              ; d60b0050 0542a289
	v_and_b32_e32 v121, v7, v151                                ; 36f32f07
	v_mad_u32_u24 v88, 9, v89, v88                              ; d60b0058 0562b289
	v_mad_u32_u24 v33, 9, v73, v33                              ; d60b0021 04869289
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v122, v8, v163                                ; 36f54708
	v_and_b32_e32 v123, v9, v165                                ; 36f74b09
	v_lshlrev_b32_e32 v35, 4, v35                               ; 30464684
	v_lshlrev_b32_e32 v65, 4, v65                               ; 30828284
	v_lshlrev_b32_e32 v80, 4, v80                               ; 30a0a084
	v_lshlrev_b32_e32 v88, 4, v88                               ; 30b0b084
	v_lshlrev_b32_e32 v33, 4, v33                               ; 30424284
	ds_store_b128 v2, v[120:123]                                ; db7c0000 00007802
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v120, v14, v177                               ; 36f1630e
	v_and_b32_e32 v121, v15, v179                               ; 36f3670f
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v122, v16, v191                               ; 36f57f10
	v_and_b32_e32 v123, v17, v193                               ; 36f78311
	v_cndmask_b32_e64 v217, 0, v148, s58                        ; d50100d9 00eb2880
	v_cndmask_b32_e64 v218, 0, v148, s57                        ; d50100da 00e72880
	v_cndmask_b32_e64 v219, 0, v148, s60                        ; d50100db 00f32880
	v_cndmask_b32_e64 v220, 0, v148, s59                        ; d50100dc 00ef2880
	v_cndmask_b32_e64 v221, 0, v148, s63                        ; d50100dd 00ff2880
	v_cndmask_b32_e64 v222, 0, v148, s62                        ; d50100de 00fb2880
	v_cndmask_b32_e64 v223, 0, v148, s65                        ; d50100df 01072880
	v_cndmask_b32_e64 v224, 0, v148, s64                        ; d50100e0 01032880
	v_cndmask_b32_e64 v225, 0, v148, s68                        ; d50100e1 01132880
	v_cndmask_b32_e64 v226, 0, v148, s67                        ; d50100e2 010f2880
	v_cndmask_b32_e64 v227, 0, v148, s70                        ; d50100e3 011b2880
	v_cndmask_b32_e64 v228, 0, v148, s69                        ; d50100e4 01172880
	v_cndmask_b32_e64 v229, 0, v148, s73                        ; d50100e5 01272880
	v_cndmask_b32_e64 v230, 0, v148, s72                        ; d50100e6 01232880
	v_lshl_or_b32 v217, v217, 16, v218                          ; d65600d9 076921d9
	v_lshl_or_b32 v219, v219, 16, v220                          ; d65600db 077121db
	v_cndmask_b32_e64 v231, 0, v148, s75                        ; d50100e7 012f2880
	v_cndmask_b32_e64 v232, 0, v148, s74                        ; d50100e8 012b2880
	v_lshl_or_b32 v221, v221, 16, v222                          ; d65600dd 077921dd
	v_lshl_or_b32 v223, v223, 16, v224                          ; d65600df 078121df
	v_lshl_or_b32 v225, v225, 16, v226                          ; d65600e1 078921e1
	v_lshl_or_b32 v227, v227, 16, v228                          ; d65600e3 079121e3
	v_lshl_or_b32 v229, v229, 16, v230                          ; d65600e5 079921e5
	v_lshl_or_b32 v231, v231, 16, v232                          ; d65600e7 07a121e7
	ds_store_b128 v35, v[120:123]                               ; db7c0000 00007823
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v65, v[20:23] offset:5120                     ; db7c1400 00001441
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v33, v[24:27] offset:5120                     ; db7c1400 00001821
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v80, v[28:31] offset:5120                     ; db7c1400 00001c50
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v88, v[48:51] offset:5120                     ; db7c1400 00003058
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_mbcnt_lo_u32_b32 v233, -1, 0                              ; d71f00e9 000100c1
	s_bfe_u32 s96, s13, 0x40015                                 ; 9360ff0d 00040015
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	s_mul_i32 s97, s96, 0xa00                                   ; 9661ff60 00000a00
	v_and_b32_e32 v234, 15, v233                                ; 37d5d28f
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_lshlrev_b32_e32 v236, 1, v234                             ; 31d9d481
	v_mad_u32_u24 v235, 0x50, v234, s97                         ; d60b00eb 0187d4ff 00000050
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_lshr_b32 s98, s13, 3                                      ; 8562830d
	v_lshl_add_u32 v237, s98, 4, v236                           ; d64600ed 07b10862
	ds_load_b64 v[24:25], v235                                  ; d9d80000 180000eb
	ds_load_b64 v[26:27], v235 offset:8                         ; d9d80008 1a0000eb
	ds_load_b64 v[28:29], v235 offset:16                        ; d9d80010 1c0000eb
	ds_load_b64 v[30:31], v235 offset:24                        ; d9d80018 1e0000eb
	ds_load_b64 v[120:121], v235 offset:1280                    ; d9d80500 780000eb
	ds_load_b64 v[122:123], v235 offset:1288                    ; d9d80508 7a0000eb
	ds_load_b64 v[124:125], v235 offset:1296                    ; d9d80510 7c0000eb
	ds_load_b64 v[126:127], v235 offset:1304                    ; d9d80518 7e0000eb
	ds_load_u16_d16 v128, v237 offset:5120                      ; da981400 800000ed
	ds_load_u16_d16_hi v128, v237 offset:5264                   ; da9c1490 800000ed
	ds_load_u16_d16 v129, v237 offset:5408                      ; da981520 810000ed
	ds_load_u16_d16_hi v129, v237 offset:5552                   ; da9c15b0 810000ed
	ds_load_u16_d16 v130, v237 offset:5696                      ; da981640 820000ed
	ds_load_u16_d16_hi v130, v237 offset:5840                   ; da9c16d0 820000ed
	ds_load_u16_d16 v131, v237 offset:5984                      ; da981760 830000ed
	ds_load_u16_d16_hi v131, v237 offset:6128                   ; da9c17f0 830000ed
	ds_load_u16_d16 v132, v237 offset:6272                      ; da981880 840000ed
	ds_load_u16_d16_hi v132, v237 offset:6416                   ; da9c1910 840000ed
	ds_load_u16_d16 v133, v237 offset:6560                      ; da9819a0 850000ed
	ds_load_u16_d16_hi v133, v237 offset:6704                   ; da9c1a30 850000ed
	ds_load_u16_d16 v134, v237 offset:6848                      ; da981ac0 860000ed
	ds_load_u16_d16_hi v134, v237 offset:6992                   ; da9c1b50 860000ed
	ds_load_u16_d16 v135, v237 offset:7136                      ; da981be0 870000ed
	ds_load_u16_d16_hi v135, v237 offset:7280                   ; da9c1c70 870000ed
	s_add_u32 s99, s13, 16                                      ; 8063900d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_lshr_b32 s100, s99, 3                                     ; 85648363
	v_lshl_add_u32 v236, s100, 4, v236                          ; d64600ec 07b10864
	ds_load_u16_d16 v136, v236 offset:5120                      ; da981400 880000ec
	ds_load_u16_d16_hi v136, v236 offset:5264                   ; da9c1490 880000ec
	ds_load_u16_d16 v137, v236 offset:5408                      ; da981520 890000ec
	ds_load_u16_d16_hi v137, v236 offset:5552                   ; da9c15b0 890000ec
	ds_load_u16_d16 v138, v236 offset:5696                      ; da981640 8a0000ec
	ds_load_u16_d16_hi v138, v236 offset:5840                   ; da9c16d0 8a0000ec
	ds_load_u16_d16 v139, v236 offset:5984                      ; da981760 8b0000ec
	ds_load_u16_d16_hi v139, v236 offset:6128                   ; da9c17f0 8b0000ec
	ds_load_u16_d16 v140, v236 offset:6272                      ; da981880 8c0000ec
	ds_load_u16_d16_hi v140, v236 offset:6416                   ; da9c1910 8c0000ec
	ds_load_u16_d16 v141, v236 offset:6560                      ; da9819a0 8d0000ec
	ds_load_u16_d16_hi v141, v236 offset:6704                   ; da9c1a30 8d0000ec
	ds_load_u16_d16 v142, v236 offset:6848                      ; da981ac0 8e0000ec
	ds_load_u16_d16_hi v142, v236 offset:6992                   ; da9c1b50 8e0000ec
	ds_load_u16_d16 v143, v236 offset:7136                      ; da981be0 8f0000ec
	ds_load_u16_d16_hi v143, v236 offset:7280                   ; da9c1c70 8f0000ec
	ds_load_b64 v[152:153], v235 offset:32                      ; d9d80020 980000eb
	ds_load_b64 v[154:155], v235 offset:40                      ; d9d80028 9a0000eb
	ds_load_b64 v[156:157], v235 offset:48                      ; d9d80030 9c0000eb
	ds_load_b64 v[158:159], v235 offset:56                      ; d9d80038 9e0000eb
	ds_load_b64 v[160:161], v235 offset:1312                    ; d9d80520 a00000eb
	ds_load_b64 v[162:163], v235 offset:1320                    ; d9d80528 a20000eb
	ds_load_b64 v[164:165], v235 offset:1328                    ; d9d80530 a40000eb
	ds_load_b64 v[166:167], v235 offset:1336                    ; d9d80538 a60000eb
	v_add_nc_u32_e32 v238, 24, v11                              ; 4bdc1698
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_lshrrev_b32_e32 v240, 5, v238                             ; 33e1dc85
	v_and_b32_e32 v239, -16, v238                               ; 37dfdcd0
	v_sub_nc_u32_e32 v239, v238, v239                           ; 4ddfdfee
	v_lshrrev_b32_e32 v238, 4, v238                             ; 33dddc84
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v242, 2, v239                             ; 31e5de82
	v_mad_i32_i24 v241, v240, -2, v238                          ; d60a00f1 07b985f0
	v_add_nc_u32_e32 v240, v5, v240                             ; 4be1e105
	v_add_nc_u32_e32 v243, 1, v242                              ; 4be7e481
	v_cmp_gt_u32_e64 s102, 64, v242                             ; d44c0066 0003e4c0
	v_add_nc_u32_e32 v244, 2, v242                              ; 4be9e482
	v_add_nc_u32_e32 v241, v3, v241                             ; 4be3e303
	v_cmp_gt_u32_e64 s101, s9, v240                             ; d44c0065 0003e009
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c2
	v_cmp_gt_u32_e32 vcc_lo, s8, v241                           ; 7c99e208
	s_and_b32 s101, s101, vcc_lo                                ; 8b656a65
	v_cmp_gt_u32_e32 vcc_lo, 4, v238                            ; 7c99dc84
	s_and_b32 vcc_lo, s101, vcc_lo                              ; 8b6a6a65
	v_dual_cndmask_b32 v245, 0, v241 :: v_dual_add_nc_u32 v242, 3, v242 ; ca61e280 f5f3e483
	v_dual_cndmask_b32 v246, 0, v240 :: v_dual_cndmask_b32 v247, 0, v239 ; ca53e080 f6f7de80
	image_load v[6:7], v[245:247], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000806f5
	ds_load_u16_d16 v168, v237 offset:7424                      ; da981d00 a80000ed
	ds_load_u16_d16_hi v168, v237 offset:7568                   ; da9c1d90 a80000ed
	ds_load_u16_d16 v169, v237 offset:7712                      ; da981e20 a90000ed
	ds_load_u16_d16_hi v169, v237 offset:7856                   ; da9c1eb0 a90000ed
	ds_load_u16_d16 v170, v237 offset:8000                      ; da981f40 aa0000ed
	ds_load_u16_d16_hi v170, v237 offset:8144                   ; da9c1fd0 aa0000ed
	ds_load_u16_d16 v171, v237 offset:8288                      ; da982060 ab0000ed
	v_cmp_gt_u32_e64 s103, 64, v243                             ; d44c0067 0003e6c0
	v_cmp_gt_u32_e64 s104, 64, v244                             ; d44c0068 0003e8c0
	s_and_b32 s102, vcc_lo, s102                                ; 8b66666a
	v_add_nc_u32_e32 v248, 25, v11                              ; 4bf01699
	v_cmp_gt_u32_e64 s105, 64, v242                             ; d44c0069 0003e4c0
	s_and_b32 s103, vcc_lo, s103                                ; 8b67676a
	s_and_b32 s104, vcc_lo, s104                                ; 8b68686a
	v_and_b32_e32 v249, -16, v248                               ; 37f3f0d0
	v_lshrrev_b32_e32 v250, 5, v248                             ; 33f5f085
	s_and_b32 s105, vcc_lo, s105                                ; 8b69696a
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v249, v248, v249                           ; 4df3f3f8
	v_lshrrev_b32_e32 v248, 4, v248                             ; 33f1f084
	v_lshlrev_b32_e32 v252, 2, v249                             ; 31f9f282
	v_mad_i32_i24 v251, v250, -2, v248                          ; d60a00fb 07e185fa
	v_add_nc_u32_e32 v250, v5, v250                             ; 4bf5f505
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870243
	v_add_nc_u32_e32 v254, 2, v252                              ; 4bfdf882
	v_add_nc_u32_e32 v253, 1, v252                              ; 4bfbf881
	v_add_nc_u32_e32 v251, v3, v251                             ; 4bf7f703
	v_cmp_gt_u32_e64 vcc_hi, s9, v250                           ; d44c006b 0003f409
	v_cmp_gt_u32_e64 s1, 64, v254                               ; d44c0001 0003fcc0
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c3
	v_cmp_gt_u32_e32 vcc_lo, s8, v251                           ; 7c99f608
	s_and_b32 vcc_lo, vcc_hi, vcc_lo                            ; 8b6a6a6b
	v_cmp_gt_u32_e64 vcc_hi, 4, v248                            ; d44c006b 0003f084
	s_and_b32 vcc_lo, vcc_lo, vcc_hi                            ; 8b6a6b6a
	v_cndmask_b32_e32 v8, 0, v251, vcc_lo                       ; 0211f680
	v_dual_cndmask_b32 v10, 0, v249 :: v_dual_cndmask_b32 v9, 0, v250 ; ca53f280 0a09f480
	image_load v[8:9], v[8:10], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080808
	ds_load_u16_d16_hi v171, v237 offset:8432                   ; da9c20f0 ab0000ed
	ds_load_u16_d16 v172, v237 offset:8576                      ; da982180 ac0000ed
	ds_load_u16_d16_hi v172, v237 offset:8720                   ; da9c2210 ac0000ed
	ds_load_u16_d16 v173, v237 offset:8864                      ; da9822a0 ad0000ed
	ds_load_u16_d16_hi v173, v237 offset:9008                   ; da9c2330 ad0000ed
	ds_load_u16_d16 v174, v237 offset:9152                      ; da9823c0 ae0000ed
	ds_load_u16_d16_hi v174, v237 offset:9296                   ; da9c2450 ae0000ed
	v_cmp_gt_u32_e64 vcc_hi, 64, v252                           ; d44c006b 0003f8c0
	v_add_nc_u32_e32 v252, 3, v252                              ; 4bf9f883
	v_cmp_gt_u32_e64 s0, 64, v253                               ; d44c0000 0003fac0
	v_add_nc_u32_e32 v13, 24, v43                               ; 4a1a5698
	s_and_b32 vcc_hi, vcc_lo, vcc_hi                            ; 8b6b6b6a
	v_cmp_gt_u32_e64 s4, 64, v252                               ; d44c0004 0003f8c0
	s_and_b32 s0, vcc_lo, s0                                    ; 8b00006a
	s_and_b32 s1, vcc_lo, s1                                    ; 8b01016a
	v_and_b32_e32 v14, -16, v13                                 ; 361c1ad0
	v_lshrrev_b32_e32 v15, 5, v13                               ; 321e1a85
	s_and_b32 s4, vcc_lo, s4                                    ; 8b04046a
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v14, v13, v14                              ; 4c1c1d0d
	v_lshrrev_b32_e32 v13, 4, v13                               ; 321a1a84
	v_lshlrev_b32_e32 v17, 2, v14                               ; 30221c82
	v_mad_i32_i24 v16, v15, -2, v13                             ; d60a0010 0435850f
	v_add_nc_u32_e32 v15, v37, v15                              ; 4a1e1f25
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870153
	v_cmp_gt_u32_e64 s6, 64, v17                                ; d44c0006 000222c0
	v_add_nc_u32_e32 v21, 2, v17                                ; 4a2a2282
	v_add_nc_u32_e32 v20, 1, v17                                ; 4a282281
	v_add_nc_u32_e32 v16, v36, v16                              ; 4a202124
	v_cmp_gt_u32_e64 s5, s9, v15                                ; d44c0005 00021e09
	v_cmp_gt_u32_e32 vcc_lo, s8, v16                            ; 7c982008
	s_and_b32 s5, s5, vcc_lo                                    ; 8b056a05
	v_cmp_gt_u32_e32 vcc_lo, 4, v13                             ; 7c981a84
	s_and_b32 vcc_lo, s5, vcc_lo                                ; 8b6a6a05
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v49, 0, v15 :: v_dual_cndmask_b32 v50, 0, v14 ; ca521e80 31321c80
	v_dual_cndmask_b32 v48, 0, v16 :: v_dual_add_nc_u32 v17, 3, v17 ; ca602080 30102283
	image_load v[14:15], v[48:50], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080e30
	ds_load_u16_d16 v175, v237 offset:9440                      ; da9824e0 af0000ed
	ds_load_u16_d16_hi v175, v237 offset:9584                   ; da9c2570 af0000ed
	ds_load_u16_d16 v176, v236 offset:7424                      ; da981d00 b00000ec
	ds_load_u16_d16_hi v176, v236 offset:7568                   ; da9c1d90 b00000ec
	ds_load_u16_d16 v177, v236 offset:7712                      ; da981e20 b10000ec
	ds_load_u16_d16_hi v177, v236 offset:7856                   ; da9c1eb0 b10000ec
	ds_load_u16_d16 v178, v236 offset:8000                      ; da981f40 b20000ec
	v_cmp_gt_u32_e64 s14, 64, v21                               ; d44c000e 00022ac0
	v_cmp_gt_u32_e64 s12, 64, v20                               ; d44c000c 000228c0
	s_and_b32 s6, vcc_lo, s6                                    ; 8b06066a
	v_add_nc_u32_e32 v51, 25, v43                               ; 4a665699
	v_cmp_gt_u32_e64 s15, 64, v17                               ; d44c000f 000222c0
	s_and_b32 s12, vcc_lo, s12                                  ; 8b0c0c6a
	s_and_b32 s14, vcc_lo, s14                                  ; 8b0e0e6a
	v_and_b32_e32 v64, -16, v51                                 ; 368066d0
	v_lshrrev_b32_e32 v67, 5, v51                               ; 32866685
	s_and_b32 s15, vcc_lo, s15                                  ; 8b0f0f6a
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v64, v51, v64                              ; 4c808133
	v_lshrrev_b32_e32 v51, 4, v51                               ; 32666684
	v_lshlrev_b32_e32 v71, 2, v64                               ; 308e8082
	v_mad_i32_i24 v69, v67, -2, v51                             ; d60a0045 04cd8543
	v_add_nc_u32_e32 v67, v37, v67                              ; 4a868725
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870153
	v_add_nc_u32_e32 v74, 2, v71                                ; 4a948e82
	v_cmp_gt_u32_e64 s20, 64, v71                               ; d44c0014 00028ec0
	v_add_nc_u32_e32 v72, 1, v71                                ; 4a908e81
	v_add_nc_u32_e32 v69, v36, v69                              ; 4a8a8b24
	v_cmp_gt_u32_e64 s19, s9, v67                               ; d44c0013 00028609
	v_cmp_gt_u32_e32 vcc_lo, s8, v69                            ; 7c988a08
	s_and_b32 s19, s19, vcc_lo                                  ; 8b136a13
	v_cmp_gt_u32_e32 vcc_lo, 4, v51                             ; 7c986684
	s_and_b32 vcc_lo, s19, vcc_lo                               ; 8b6a6a13
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d9
	v_dual_cndmask_b32 v145, 0, v67 :: v_dual_cndmask_b32 v146, 0, v64 ; ca528680 91928080
	v_dual_cndmask_b32 v144, 0, v69 :: v_dual_add_nc_u32 v71, 3, v71 ; ca608a80 90468e83
	image_load v[16:17], v[144:146], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081090
	ds_load_u16_d16_hi v178, v236 offset:8144                   ; da9c1fd0 b20000ec
	s_movk_i32 s28, 0x60                                        ; b01c0060
	v_add_nc_u32_e32 v147, s28, v66                             ; 4b26841c
	v_cmp_gt_u32_e64 s22, 64, v74                               ; d44c0016 000294c0
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v149, 2, v147                             ; 332b2682
	v_and_b32_e32 v147, 3, v147                                 ; 37272683
	v_mul_lo_u32 v149, v149, s18                                ; d72c0095 00002595
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v150, v149, v70, 2                           ; d6470096 020a8d95
	v_add_lshl_u32 v149, v149, v68, 2                           ; d6470095 020a8995
	v_add_lshl_u32 v150, v150, v147, 3                          ; d6470096 020f2796
	v_cmp_gt_u32_e64 s21, 64, v72                               ; d44c0015 000290c0
	v_add_nc_u32_e32 v151, s28, v73                             ; 4b2e921c
	v_add_lshl_u32 v149, v149, v147, 3                          ; d6470095 020f2795
	s_and_b32 s20, vcc_lo, s20                                  ; 8b14146a
	v_lshrrev_b32_e32 v179, 2, v151                             ; 33672e82
	v_and_b32_e32 v151, 3, v151                                 ; 372f2e83
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v179, v179, s18                                ; d72c00b3 000025b3
	v_add_lshl_u32 v180, v179, v77, 2                           ; d64700b4 020a9bb3
	v_add_lshl_u32 v179, v179, v75, 2                           ; d64700b3 020a97b3
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v180, v180, v151, 3                          ; d64700b4 020f2fb4
	v_cmp_gt_u32_e64 s23, 64, v71                               ; d44c0017 00028ec0
	v_add_nc_u32_e32 v181, s28, v81                             ; 4b6aa21c
	v_add_lshl_u32 v179, v179, v151, 3                          ; d64700b3 020f2fb3
	s_and_b32 s21, vcc_lo, s21                                  ; 8b15156a
	v_lshrrev_b32_e32 v182, 2, v181                             ; 336d6a82
	v_and_b32_e32 v181, 3, v181                                 ; 376b6a83
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v182, v182, s18                                ; d72c00b6 000025b6
	v_add_lshl_u32 v183, v182, v85, 2                           ; d64700b7 020aabb6
	v_add_lshl_u32 v182, v182, v83, 2                           ; d64700b6 020aa7b6
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870152
	v_add_lshl_u32 v183, v183, v181, 3                          ; d64700b7 020f6bb7
	s_and_b32 s22, vcc_lo, s22                                  ; 8b16166a
	v_add_nc_u32_e32 v184, s28, v89                             ; 4b70b21c
	v_add_lshl_u32 v182, v182, v181, 3                          ; d64700b6 020f6bb6
	s_and_b32 s23, vcc_lo, s23                                  ; 8b17176a
	v_lshrrev_b32_e32 v185, 2, v184                             ; 33737082
	v_and_b32_e32 v184, 3, v184                                 ; 37717083
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v185, v185, s18                                ; d72c00b9 000025b9
	v_add_lshl_u32 v186, v185, v93, 2                           ; d64700ba 020abbb9
	v_add_lshl_u32 v185, v185, v91, 2                           ; d64700b9 020ab7b9
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v186, v186, v184, 3                          ; d64700ba 020f71ba
	v_add_lshl_u32 v185, v185, v184, 3                          ; d64700b9 020f71b9
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[20:21], v150, s[24:27], 0 offen           ; e0540000 80461496
	buffer_load_b64 v[22:23], v149, s[24:27], 0 offen           ; e0540000 80461695
	buffer_load_b64 v[48:49], v180, s[24:27], 0 offen           ; e0540000 804630b4
	buffer_load_b64 v[50:51], v179, s[24:27], 0 offen           ; e0540000 804632b3
	buffer_load_b64 v[144:145], v183, s[24:27], 0 offen         ; e0540000 804690b7
	buffer_load_b64 v[146:147], v182, s[24:27], 0 offen         ; e0540000 804692b6
	buffer_load_b64 v[180:181], v186, s[24:27], 0 offen         ; e0540000 8046b4ba
	buffer_load_b64 v[182:183], v185, s[24:27], 0 offen         ; e0540000 8046b6b9
	ds_load_u16_d16 v179, v236 offset:8288                      ; da982060 b30000ec
	ds_load_u16_d16_hi v179, v236 offset:8432                   ; da9c20f0 b30000ec
	ds_load_u16_d16 v188, v236 offset:8576                      ; da982180 bc0000ec
	ds_load_u16_d16_hi v188, v236 offset:8720                   ; da9c2210 bc0000ec
	ds_load_u16_d16 v189, v236 offset:8864                      ; da9822a0 bd0000ec
	ds_load_u16_d16_hi v189, v236 offset:9008                   ; da9c2330 bd0000ec
	ds_load_u16_d16 v190, v236 offset:9152                      ; da9823c0 be0000ec
	ds_load_u16_d16_hi v190, v236 offset:9296                   ; da9c2450 be0000ec
	ds_load_u16_d16 v191, v236 offset:9440                      ; da9824e0 bf0000ec
	ds_load_u16_d16_hi v191, v236 offset:9584                   ; da9c2570 bf0000ec
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[24:31], v[128:135], 0 ; cc4040c0 1a030118
	v_wmma_f32_16x16x16_f16 v[200:207], v[120:127], v[128:135], 0 ; cc4040c8 1a030178
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v128, v18, v217                               ; 3701b312
	v_and_b32_e32 v129, v19, v219                               ; 3703b713
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v130, v38, v221                               ; 3705bb26
	v_and_b32_e32 v131, v39, v223                               ; 3707bf27
	ds_store_b128 v2, v[128:131] offset:2560                    ; db7c0a00 00008002
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[128:135], v[24:31], v[136:143], 0 ; cc404080 1a031118
	v_wmma_f32_16x16x16_f16 v[24:31], v[120:127], v[136:143], 0 ; cc404018 1a031178
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v120, v40, v225                               ; 36f1c328
	v_and_b32_e32 v121, v41, v227                               ; 36f3c729
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v122, v46, v229                               ; 36f5cb2e
	v_and_b32_e32 v123, v47, v231                               ; 36f7cf2f
	ds_store_b128 v35, v[120:123] offset:2560                   ; db7c0a00 00007823
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v65, v[52:55] offset:9728                     ; db7c2600 00003441
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v33, v[56:59] offset:9728                     ; db7c2600 00003821
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v80, v[60:63] offset:9728                     ; db7c2600 00003c50
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v88, v[96:99] offset:9728                     ; db7c2600 00006058
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_wmma_f32_16x16x16_f16 v[192:199], v[152:159], v[168:175], v[192:199] ; cc4040c0 1f035198
	v_wmma_f32_16x16x16_f16 v[200:207], v[160:167], v[168:175], v[200:207] ; cc4040c8 1f2351a0
	v_cndmask_b32_e64 v187, 0, v148, s78                        ; d50100bb 013b2880
	ds_load_b64 v[56:57], v235 offset:2560                      ; d9d80a00 380000eb
	ds_load_b64 v[58:59], v235 offset:2568                      ; d9d80a08 3a0000eb
	ds_load_b64 v[60:61], v235 offset:2576                      ; d9d80a10 3c0000eb
	ds_load_b64 v[62:63], v235 offset:2584                      ; d9d80a18 3e0000eb
	ds_load_b64 v[120:121], v235 offset:3840                    ; d9d80f00 780000eb
	ds_load_b64 v[122:123], v235 offset:3848                    ; d9d80f08 7a0000eb
	ds_load_b64 v[124:125], v235 offset:3856                    ; d9d80f10 7c0000eb
	ds_load_b64 v[126:127], v235 offset:3864                    ; d9d80f18 7e0000eb
	ds_load_u16_d16 v136, v237 offset:9728                      ; da982600 880000ed
	ds_load_u16_d16_hi v136, v237 offset:9872                   ; da9c2690 880000ed
	ds_load_u16_d16 v137, v237 offset:10016                     ; da982720 890000ed
	ds_load_u16_d16_hi v137, v237 offset:10160                  ; da9c27b0 890000ed
	ds_load_u16_d16 v138, v237 offset:10304                     ; da982840 8a0000ed
	ds_load_u16_d16_hi v138, v237 offset:10448                  ; da9c28d0 8a0000ed
	ds_load_u16_d16 v139, v237 offset:10592                     ; da982960 8b0000ed
	ds_load_u16_d16_hi v139, v237 offset:10736                  ; da9c29f0 8b0000ed
	ds_load_u16_d16 v140, v237 offset:10880                     ; da982a80 8c0000ed
	ds_load_u16_d16_hi v140, v237 offset:11024                  ; da9c2b10 8c0000ed
	ds_load_u16_d16 v141, v237 offset:11168                     ; da982ba0 8d0000ed
	ds_load_u16_d16_hi v141, v237 offset:11312                  ; da9c2c30 8d0000ed
	ds_load_u16_d16 v142, v237 offset:11456                     ; da982cc0 8e0000ed
	ds_load_u16_d16_hi v142, v237 offset:11600                  ; da9c2d50 8e0000ed
	ds_load_u16_d16 v143, v237 offset:11744                     ; da982de0 8f0000ed
	ds_load_u16_d16_hi v143, v237 offset:11888                  ; da9c2e70 8f0000ed
	ds_load_u16_d16 v168, v236 offset:9728                      ; da982600 a80000ec
	ds_load_u16_d16_hi v168, v236 offset:9872                   ; da9c2690 a80000ec
	ds_load_u16_d16 v169, v236 offset:10016                     ; da982720 a90000ec
	ds_load_u16_d16_hi v169, v236 offset:10160                  ; da9c27b0 a90000ec
	ds_load_u16_d16 v170, v236 offset:10304                     ; da982840 aa0000ec
	ds_load_u16_d16_hi v170, v236 offset:10448                  ; da9c28d0 aa0000ec
	ds_load_u16_d16 v171, v236 offset:10592                     ; da982960 ab0000ec
	ds_load_u16_d16_hi v171, v236 offset:10736                  ; da9c29f0 ab0000ec
	ds_load_u16_d16 v172, v236 offset:10880                     ; da982a80 ac0000ec
	ds_load_u16_d16_hi v172, v236 offset:11024                  ; da9c2b10 ac0000ec
	ds_load_u16_d16 v173, v236 offset:11168                     ; da982ba0 ad0000ec
	ds_load_u16_d16_hi v173, v236 offset:11312                  ; da9c2c30 ad0000ec
	ds_load_u16_d16 v174, v236 offset:11456                     ; da982cc0 ae0000ec
	ds_load_u16_d16_hi v174, v236 offset:11600                  ; da9c2d50 ae0000ec
	ds_load_u16_d16 v175, v236 offset:11744                     ; da982de0 af0000ec
	ds_load_u16_d16_hi v175, v236 offset:11888                  ; da9c2e70 af0000ec
	ds_load_b64 v[216:217], v235 offset:2592                    ; d9d80a20 d80000eb
	ds_load_b64 v[218:219], v235 offset:2600                    ; d9d80a28 da0000eb
	ds_load_b64 v[220:221], v235 offset:2608                    ; d9d80a30 dc0000eb
	ds_load_b64 v[222:223], v235 offset:2616                    ; d9d80a38 de0000eb
	v_cndmask_b32_e64 v208, 0, v148, s77                        ; d50100d0 01372880
	v_cndmask_b32_e64 v209, 0, v148, s80                        ; d50100d1 01432880
	v_dual_mov_b32 v185, v177 :: v_dual_mov_b32 v184, v176      ; ca1001b1 b9b801b0
	v_cndmask_b32_e64 v210, 0, v148, s79                        ; d50100d2 013f2880
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870114
	v_lshl_or_b32 v187, v187, 16, v208                          ; d65600bb 074121bb
	v_lshl_or_b32 v209, v209, 16, v210                          ; d65600d1 074921d1
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a2
	v_mov_b32_e32 v1, v187                                      ; 7e0203bb
	v_dual_mov_b32 v187, v179 :: v_dual_mov_b32 v186, v178      ; ca1001b3 bbba01b2
	v_wmma_f32_16x16x16_f16 v[24:31], v[160:167], v[184:191], v[24:31] ; cc404018 1c6371a0
	v_wmma_f32_16x16x16_f16 v[128:135], v[152:159], v[184:191], v[128:135] ; cc404080 1e037198
	ds_load_b64 v[152:153], v235 offset:3872                    ; d9d80f20 980000eb
	ds_load_b64 v[154:155], v235 offset:3880                    ; d9d80f28 9a0000eb
	ds_load_b64 v[156:157], v235 offset:3888                    ; d9d80f30 9c0000eb
	ds_load_b64 v[158:159], v235 offset:3896                    ; d9d80f38 9e0000eb
	ds_load_u16_d16 v160, v237 offset:12032                     ; da982f00 a00000ed
	ds_load_u16_d16_hi v160, v237 offset:12176                  ; da9c2f90 a00000ed
	ds_load_u16_d16 v161, v237 offset:12320                     ; da983020 a10000ed
	ds_load_u16_d16_hi v161, v237 offset:12464                  ; da9c30b0 a10000ed
	ds_load_u16_d16 v162, v237 offset:12608                     ; da983140 a20000ed
	ds_load_u16_d16_hi v162, v237 offset:12752                  ; da9c31d0 a20000ed
	ds_load_u16_d16 v163, v237 offset:12896                     ; da983260 a30000ed
	ds_load_u16_d16_hi v163, v237 offset:13040                  ; da9c32f0 a30000ed
	ds_load_u16_d16 v164, v237 offset:13184                     ; da983380 a40000ed
	ds_load_u16_d16_hi v164, v237 offset:13328                  ; da9c3410 a40000ed
	ds_load_u16_d16 v165, v237 offset:13472                     ; da9834a0 a50000ed
	ds_load_u16_d16_hi v165, v237 offset:13616                  ; da9c3530 a50000ed
	ds_load_u16_d16 v166, v237 offset:13760                     ; da9835c0 a60000ed
	ds_load_u16_d16_hi v166, v237 offset:13904                  ; da9c3650 a60000ed
	ds_load_u16_d16 v167, v237 offset:14048                     ; da9836e0 a70000ed
	ds_load_u16_d16_hi v167, v237 offset:14192                  ; da9c3770 a70000ed
	ds_load_u16_d16 v184, v236 offset:12032                     ; da982f00 b80000ec
	v_cndmask_b32_e64 v4, 0, v148, s83                          ; d5010004 014f2880
	v_cndmask_b32_e64 v10, 0, v148, s82                         ; d501000a 014b2880
	v_add_nc_u32_e32 v13, 32, v12                               ; 4a1a18a0
	v_add_nc_u32_e32 v18, 32, v11                               ; 4a2416a0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_sub_nc_u32_e32 v13, v18, v13                              ; 4c1a1b12
	v_lshrrev_b32_e32 v19, 5, v18                               ; 32262485
	v_lshrrev_b32_e32 v18, 4, v18                               ; 32242484
	v_lshlrev_b32_e32 v34, 2, v13                               ; 30441a82
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3) ; bf8701a2
	v_mad_i32_i24 v32, v19, -2, v18                             ; d60a0020 04498513
	v_add_nc_u32_e32 v19, v5, v19                               ; 4a262705
	v_add_nc_u32_e32 v38, 1, v34                                ; 4a4c4481
	v_cmp_gt_u32_e64 s30, 64, v34                               ; d44c001e 000244c0
	v_add_nc_u32_e32 v39, 2, v34                                ; 4a4e4482
	v_add_nc_u32_e32 v34, 3, v34                                ; 4a444483
	v_add_nc_u32_e32 v32, v3, v32                               ; 4a404103
	v_cmp_gt_u32_e64 s29, s9, v19                               ; d44c001d 00022609
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c2
	v_cmp_gt_u32_e32 vcc_lo, s8, v32                            ; 7c984008
	s_and_b32 s29, s29, vcc_lo                                  ; 8b1d6a1d
	v_cmp_gt_u32_e32 vcc_lo, 4, v18                             ; 7c982484
	s_and_b32 vcc_lo, s29, vcc_lo                               ; 8b6a6a1d
	v_cndmask_b32_e32 v40, 0, v32, vcc_lo                       ; 02504080
	v_dual_cndmask_b32 v42, 0, v13 :: v_dual_cndmask_b32 v41, 0, v19 ; ca521a80 2a282680
	image_load v[18:19], v[40:42], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081228
	ds_load_u16_d16_hi v184, v236 offset:12176                  ; da9c2f90 b80000ec
	ds_load_u16_d16 v185, v236 offset:12320                     ; da983020 b90000ec
	ds_load_u16_d16_hi v185, v236 offset:12464                  ; da9c30b0 b90000ec
	ds_load_u16_d16 v186, v236 offset:12608                     ; da983140 ba0000ec
	ds_load_u16_d16_hi v186, v236 offset:12752                  ; da9c31d0 ba0000ec
	ds_load_u16_d16 v187, v236 offset:12896                     ; da983260 bb0000ec
	ds_load_u16_d16_hi v187, v236 offset:13040                  ; da9c32f0 bb0000ec
	v_cmp_gt_u32_e64 s31, 64, v38                               ; d44c001f 00024cc0
	v_cmp_gt_u32_e64 s40, 64, v39                               ; d44c0028 00024ec0
	v_cmp_gt_u32_e64 s41, 64, v34                               ; d44c0029 000244c0
	s_and_b32 s30, vcc_lo, s30                                  ; 8b1e1e6a
	v_add_nc_u32_e32 v45, 33, v11                               ; 4a5a16a1
	s_and_b32 s31, vcc_lo, s31                                  ; 8b1f1f6a
	s_and_b32 s40, vcc_lo, s40                                  ; 8b28286a
	s_and_b32 s41, vcc_lo, s41                                  ; 8b29296a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_lshrrev_b32_e32 v47, 5, v45                               ; 325e5a85
	v_and_b32_e32 v46, -16, v45                                 ; 365c5ad0
	v_sub_nc_u32_e32 v46, v45, v46                              ; 4c5c5d2d
	v_lshrrev_b32_e32 v45, 4, v45                               ; 325a5a84
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v53, 2, v46                               ; 306a5c82
	v_mad_i32_i24 v52, v47, -2, v45                             ; d60a0034 04b5852f
	v_add_nc_u32_e32 v47, v5, v47                               ; 4a5e5f05
	v_add_nc_u32_e32 v55, 2, v53                                ; 4a6e6a82
	v_cmp_gt_u32_e64 s43, 64, v53                               ; d44c002b 00026ac0
	v_add_nc_u32_e32 v54, 1, v53                                ; 4a6c6a81
	v_add_nc_u32_e32 v52, v3, v52                               ; 4a686903
	v_cmp_gt_u32_e64 s42, s9, v47                               ; d44c002a 00025e09
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c2
	v_cmp_gt_u32_e32 vcc_lo, s8, v52                            ; 7c986808
	s_and_b32 s42, s42, vcc_lo                                  ; 8b2a6a2a
	v_cmp_gt_u32_e32 vcc_lo, 4, v45                             ; 7c985a84
	s_and_b32 vcc_lo, s42, vcc_lo                               ; 8b6a6a2a
	v_dual_cndmask_b32 v96, 0, v52 :: v_dual_add_nc_u32 v53, 3, v53 ; ca606880 60346a83
	v_dual_cndmask_b32 v97, 0, v47 :: v_dual_cndmask_b32 v98, 0, v46 ; ca525e80 61625c80
	image_load v[38:39], v[96:98], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082660
	ds_load_u16_d16 v188, v236 offset:13184                     ; da983380 bc0000ec
	ds_load_u16_d16_hi v188, v236 offset:13328                  ; da9c3410 bc0000ec
	ds_load_u16_d16 v189, v236 offset:13472                     ; da9834a0 bd0000ec
	ds_load_u16_d16_hi v189, v236 offset:13616                  ; da9c3530 bd0000ec
	ds_load_u16_d16 v190, v236 offset:13760                     ; da9835c0 be0000ec
	ds_load_u16_d16_hi v190, v236 offset:13904                  ; da9c3650 be0000ec
	ds_load_u16_d16 v191, v236 offset:14048                     ; da9836e0 bf0000ec
	v_cmp_gt_u32_e64 s45, 64, v55                               ; d44c002d 00026ec0
	v_cmp_gt_u32_e64 s44, 64, v54                               ; d44c002c 00026cc0
	s_and_b32 s43, vcc_lo, s43                                  ; 8b2b2b6a
	v_add_nc_u32_e32 v99, 32, v44                               ; 4ac658a0
	v_cmp_gt_u32_e64 s46, 64, v53                               ; d44c002e 00026ac0
	v_add_nc_u32_e32 v102, 32, v43                              ; 4acc56a0
	s_and_b32 s44, vcc_lo, s44                                  ; 8b2c2c6a
	s_and_b32 s45, vcc_lo, s45                                  ; 8b2d2d6a
	s_and_b32 s46, vcc_lo, s46                                  ; 8b2e2e6a
	v_sub_nc_u32_e32 v99, v102, v99                             ; 4cc6c766
	v_lshrrev_b32_e32 v103, 5, v102                             ; 32cecc85
	v_lshrrev_b32_e32 v102, 4, v102                             ; 32cccc84
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870113
	v_lshlrev_b32_e32 v150, 2, v99                              ; 312cc682
	v_mad_i32_i24 v149, v103, -2, v102                          ; d60a0095 05998567
	v_add_nc_u32_e32 v103, v37, v103                            ; 4acecf25
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870153
	v_add_nc_u32_e32 v176, 2, v150                              ; 4b612c82
	v_cmp_gt_u32_e64 s48, 64, v150                              ; d44c0030 00032cc0
	v_add_nc_u32_e32 v151, 1, v150                              ; 4b2f2c81
	v_add_nc_u32_e32 v149, v36, v149                            ; 4b2b2b24
	v_cmp_gt_u32_e64 s47, s9, v103                              ; d44c002f 0002ce09
	v_cmp_gt_u32_e32 vcc_lo, s8, v149                           ; 7c992a08
	s_and_b32 s47, s47, vcc_lo                                  ; 8b2f6a2f
	v_cmp_gt_u32_e32 vcc_lo, 4, v102                            ; 7c98cc84
	s_and_b32 vcc_lo, s47, vcc_lo                               ; 8b6a6a2f
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v179, 0, v99 :: v_dual_add_nc_u32 v150, 3, v150 ; ca60c680 b3972c83
	v_dual_cndmask_b32 v177, 0, v149 :: v_dual_cndmask_b32 v178, 0, v103 ; ca532a80 b1b2ce80
	image_load v[40:41], v[177:179], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000828b1
	ds_load_u16_d16_hi v191, v236 offset:14192                  ; da9c3770 bf0000ec
	v_add_nc_u32_e32 v212, 33, v43                              ; 4ba856a1
	v_cmp_gt_u32_e64 s50, 64, v176                              ; d44c0032 000360c0
	v_cmp_gt_u32_e64 s49, 64, v151                              ; d44c0031 00032ec0
	s_and_b32 s48, vcc_lo, s48                                  ; 8b30306a
	v_cmp_gt_u32_e64 s51, 64, v150                              ; d44c0033 00032cc0
	v_lshl_or_b32 v4, v4, 16, v10                               ; d6560004 04292104
	v_cndmask_b32_e64 v208, 0, v148, s85                        ; d50100d0 01572880
	v_cndmask_b32_e64 v210, 0, v148, s84                        ; d50100d2 01532880
	v_and_b32_e32 v213, -16, v212                               ; 37aba8d0
	v_lshrrev_b32_e32 v214, 5, v212                             ; 33ada885
	v_cndmask_b32_e64 v211, 0, v148, s88                        ; d50100d3 01632880
	s_and_b32 s49, vcc_lo, s49                                  ; 8b31316a
	s_and_b32 s50, vcc_lo, s50                                  ; 8b32326a
	s_and_b32 s51, vcc_lo, s51                                  ; 8b33336a
	v_lshl_or_b32 v208, v208, 16, v210                          ; d65600d0 074921d0
	v_sub_nc_u32_e32 v213, v212, v213                           ; 4dababd4
	v_lshrrev_b32_e32 v212, 4, v212                             ; 33a9a884
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v224, 2, v213                             ; 31c1aa82
	v_mad_i32_i24 v215, v214, -2, v212                          ; d60a00d7 075185d6
	v_add_nc_u32_e32 v214, v37, v214                            ; 4badad25
	v_cmp_gt_u32_e64 s53, 64, v224                              ; d44c0035 0003c0c0
	v_add_nc_u32_e32 v226, 2, v224                              ; 4bc5c082
	v_add_nc_u32_e32 v225, 1, v224                              ; 4bc3c081
	v_add_nc_u32_e32 v215, v36, v215                            ; 4bafaf24
	v_cmp_gt_u32_e64 s52, s9, v214                              ; d44c0034 0003ac09
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c2
	v_cmp_gt_u32_e32 vcc_lo, s8, v215                           ; 7c99ae08
	s_and_b32 s52, s52, vcc_lo                                  ; 8b346a34
	v_cmp_gt_u32_e32 vcc_lo, 4, v212                            ; 7c99a884
	s_and_b32 vcc_lo, s52, vcc_lo                               ; 8b6a6a34
	v_dual_cndmask_b32 v228, 0, v214 :: v_dual_cndmask_b32 v229, 0, v213 ; ca53ac80 e4e5aa80
	v_dual_cndmask_b32 v227, 0, v215 :: v_dual_add_nc_u32 v224, 3, v224 ; ca61ae80 e3e1c083
	image_load v[46:47], v[227:229], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082ee3
	v_add_nc_u32_e32 v231, s54, v66                             ; 4bce8436
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v232, 2, v231                             ; 33d1ce82
	v_cmp_gt_u32_e64 s57, 64, v226                              ; d44c0039 0003c4c0
	v_and_b32_e32 v231, 3, v231                                 ; 37cfce83
	v_mul_lo_u32 v232, v232, s18                                ; d72c00e8 000025e8
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v238, v232, v70, 2                           ; d64700ee 020a8de8
	v_add_lshl_u32 v232, v232, v68, 2                           ; d64700e8 020a89e8
	v_add_lshl_u32 v238, v238, v231, 3                          ; d64700ee 020fcfee
	v_add_lshl_u32 v232, v232, v231, 3                          ; d64700e8 020fcfe8
	v_cmp_gt_u32_e64 s56, 64, v225                              ; d44c0038 0003c2c0
	v_add_nc_u32_e32 v239, s54, v73                             ; 4bde9236
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v240, 2, v239                             ; 33e1de82
	v_cndmask_b32_e64 v230, 0, v148, s87                        ; d50100e6 015f2880
	v_and_b32_e32 v239, 3, v239                                 ; 37dfde83
	v_mul_lo_u32 v240, v240, s18                                ; d72c00f0 000025f0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v241, v240, v77, 2                           ; d64700f1 020a9bf0
	v_add_lshl_u32 v240, v240, v75, 2                           ; d64700f0 020a97f0
	v_add_lshl_u32 v241, v241, v239, 3                          ; d64700f1 020fdff1
	v_add_lshl_u32 v240, v240, v239, 3                          ; d64700f0 020fdff0
	s_and_b32 s53, vcc_lo, s53                                  ; 8b35356a
	v_add_nc_u32_e32 v242, s54, v81                             ; 4be4a236
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v243, 2, v242                             ; 33e7e482
	v_cmp_gt_u32_e64 s58, 64, v224                              ; d44c003a 0003c0c0
	v_and_b32_e32 v242, 3, v242                                 ; 37e5e483
	v_mul_lo_u32 v243, v243, s18                                ; d72c00f3 000025f3
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v244, v243, v85, 2                           ; d64700f4 020aabf3
	v_add_lshl_u32 v243, v243, v83, 2                           ; d64700f3 020aa7f3
	v_add_lshl_u32 v244, v244, v242, 3                          ; d64700f4 020fe5f4
	v_add_lshl_u32 v243, v243, v242, 3                          ; d64700f3 020fe5f3
	s_and_b32 s56, vcc_lo, s56                                  ; 8b38386a
	v_add_nc_u32_e32 v245, s54, v89                             ; 4beab236
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_lshrrev_b32_e32 v246, 2, v245                             ; 33edea82
	s_and_b32 s57, vcc_lo, s57                                  ; 8b39396a
	v_and_b32_e32 v245, 3, v245                                 ; 37ebea83
	v_mul_lo_u32 v246, v246, s18                                ; d72c00f6 000025f6
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v247, v246, v93, 2                           ; d64700f7 020abbf6
	v_add_lshl_u32 v246, v246, v91, 2                           ; d64700f6 020ab7f6
	v_add_lshl_u32 v247, v247, v245, 3                          ; d64700f7 020febf7
	v_add_lshl_u32 v246, v246, v245, 3                          ; d64700f6 020febf6
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[52:53], v238, s[24:27], 0 offen           ; e0540000 804634ee
	buffer_load_b64 v[54:55], v232, s[24:27], 0 offen           ; e0540000 804636e8
	buffer_load_b64 v[96:97], v241, s[24:27], 0 offen           ; e0540000 804660f1
	buffer_load_b64 v[98:99], v240, s[24:27], 0 offen           ; e0540000 804662f0
	buffer_load_b64 v[176:177], v244, s[24:27], 0 offen         ; e0540000 8046b0f4
	buffer_load_b64 v[178:179], v243, s[24:27], 0 offen         ; e0540000 8046b2f3
	buffer_load_b64 v[212:213], v247, s[24:27], 0 offen         ; e0540000 8046d4f7
	buffer_load_b64 v[214:215], v246, s[24:27], 0 offen         ; e0540000 8046d6f6
	s_and_b32 s58, vcc_lo, s58                                  ; 8b3a3a6a
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[56:63], v[136:143], v[192:199] ; cc4040c0 1f031138
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[56:63], v[168:175], v[128:135] ; cc404080 1e035138
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v56, v78, v1                                  ; 3670034e
	v_and_b32_e32 v57, v79, v209                                ; 3673a34f
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v58, v86, v4                                  ; 36740956
	v_and_b32_e32 v59, v87, v208                                ; 3677a157
	v_lshl_or_b32 v211, v211, 16, v230                          ; d65600d3 079921d3
	v_cndmask_b32_e64 v248, 0, v148, s90                        ; d50100f8 016b2880
	v_cndmask_b32_e64 v249, 0, v148, s89                        ; d50100f9 01672880
	v_cndmask_b32_e64 v250, 0, v148, s93                        ; d50100fa 01772880
	v_cndmask_b32_e64 v251, 0, v148, s92                        ; d50100fb 01732880
	v_cndmask_b32_e64 v252, 0, v148, s95                        ; d50100fc 017f2880
	v_cndmask_b32_e64 v253, 0, v148, s94                        ; d50100fd 017b2880
	v_wmma_f32_16x16x16_f16 v[200:207], v[120:127], v[136:143], v[200:207] ; cc4040c8 1f231178
	v_wmma_f32_16x16x16_f16 v[24:31], v[120:127], v[168:175], v[24:31] ; cc404018 1c635178
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[192:199], v[216:223], v[160:167], v[192:199] ; cc4040c0 1f0341d8
	v_lshl_or_b32 v248, v248, 16, v249                          ; d65600f8 07e521f8
	v_lshl_or_b32 v250, v250, 16, v251                          ; d65600fa 07ed21fa
	v_lshl_or_b32 v252, v252, 16, v253                          ; d65600fc 07f521fc
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[216:223], v[184:191], v[128:135] ; cc404080 1e0371d8
	v_wmma_f32_16x16x16_f16 v[200:207], v[152:159], v[160:167], v[200:207] ; cc4040c8 1f234198
	v_wmma_f32_16x16x16_f16 v[24:31], v[152:159], v[184:191], v[24:31] ; cc404018 1c637198
	ds_store_b128 v2, v[56:59]                                  ; db7c0000 00003802
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v56, v94, v211                                ; 3671a75e
	v_and_b32_e32 v57, v95, v248                                ; 3673f15f
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v58, v100, v250                               ; 3675f564
	v_and_b32_e32 v59, v101, v252                               ; 3677f965
	ds_store_b128 v35, v[56:59]                                 ; db7c0000 00003823
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v65, v[104:107] offset:5120                   ; db7c1400 00006841
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v33, v[108:111] offset:5120                   ; db7c1400 00006c21
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v80, v[112:115] offset:5120                   ; db7c1400 00007050
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v88, v[116:119] offset:5120                   ; db7c1400 00007458
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[56:57], v235                                  ; d9d80000 380000eb
	ds_load_b64 v[58:59], v235 offset:8                         ; d9d80008 3a0000eb
	ds_load_b64 v[60:61], v235 offset:16                        ; d9d80010 3c0000eb
	ds_load_b64 v[62:63], v235 offset:24                        ; d9d80018 3e0000eb
	ds_load_b64 v[104:105], v235 offset:1280                    ; d9d80500 680000eb
	ds_load_b64 v[106:107], v235 offset:1288                    ; d9d80508 6a0000eb
	ds_load_b64 v[108:109], v235 offset:1296                    ; d9d80510 6c0000eb
	ds_load_b64 v[110:111], v235 offset:1304                    ; d9d80518 6e0000eb
	ds_load_u16_d16 v112, v237 offset:5120                      ; da981400 700000ed
	ds_load_u16_d16_hi v112, v237 offset:5264                   ; da9c1490 700000ed
	ds_load_u16_d16 v113, v237 offset:5408                      ; da981520 710000ed
	ds_load_u16_d16_hi v113, v237 offset:5552                   ; da9c15b0 710000ed
	ds_load_u16_d16 v114, v237 offset:5696                      ; da981640 720000ed
	ds_load_u16_d16_hi v114, v237 offset:5840                   ; da9c16d0 720000ed
	ds_load_u16_d16 v115, v237 offset:5984                      ; da981760 730000ed
	ds_load_u16_d16_hi v115, v237 offset:6128                   ; da9c17f0 730000ed
	ds_load_u16_d16 v116, v237 offset:6272                      ; da981880 740000ed
	ds_load_u16_d16_hi v116, v237 offset:6416                   ; da9c1910 740000ed
	ds_load_u16_d16 v117, v237 offset:6560                      ; da9819a0 750000ed
	ds_load_u16_d16_hi v117, v237 offset:6704                   ; da9c1a30 750000ed
	ds_load_u16_d16 v118, v237 offset:6848                      ; da981ac0 760000ed
	ds_load_u16_d16_hi v118, v237 offset:6992                   ; da9c1b50 760000ed
	ds_load_u16_d16 v119, v237 offset:7136                      ; da981be0 770000ed
	ds_load_u16_d16_hi v119, v237 offset:7280                   ; da9c1c70 770000ed
	ds_load_u16_d16 v120, v236 offset:5120                      ; da981400 780000ec
	ds_load_u16_d16_hi v120, v236 offset:5264                   ; da9c1490 780000ec
	ds_load_u16_d16 v121, v236 offset:5408                      ; da981520 790000ec
	ds_load_u16_d16_hi v121, v236 offset:5552                   ; da9c15b0 790000ec
	ds_load_u16_d16 v122, v236 offset:5696                      ; da981640 7a0000ec
	ds_load_u16_d16_hi v122, v236 offset:5840                   ; da9c16d0 7a0000ec
	ds_load_u16_d16 v123, v236 offset:5984                      ; da981760 7b0000ec
	ds_load_u16_d16_hi v123, v236 offset:6128                   ; da9c17f0 7b0000ec
	ds_load_u16_d16 v124, v236 offset:6272                      ; da981880 7c0000ec
	ds_load_u16_d16_hi v124, v236 offset:6416                   ; da9c1910 7c0000ec
	ds_load_u16_d16 v125, v236 offset:6560                      ; da9819a0 7d0000ec
	ds_load_u16_d16_hi v125, v236 offset:6704                   ; da9c1a30 7d0000ec
	ds_load_u16_d16 v126, v236 offset:6848                      ; da981ac0 7e0000ec
	ds_load_u16_d16_hi v126, v236 offset:6992                   ; da9c1b50 7e0000ec
	ds_load_u16_d16 v127, v236 offset:7136                      ; da981be0 7f0000ec
	ds_load_u16_d16_hi v127, v236 offset:7280                   ; da9c1c70 7f0000ec
	ds_load_b64 v[136:137], v235 offset:32                      ; d9d80020 880000eb
	ds_load_b64 v[138:139], v235 offset:40                      ; d9d80028 8a0000eb
	ds_load_b64 v[140:141], v235 offset:48                      ; d9d80030 8c0000eb
	ds_load_b64 v[142:143], v235 offset:56                      ; d9d80038 8e0000eb
	ds_load_b64 v[152:153], v235 offset:1312                    ; d9d80520 980000eb
	ds_load_b64 v[154:155], v235 offset:1320                    ; d9d80528 9a0000eb
	ds_load_b64 v[156:157], v235 offset:1328                    ; d9d80530 9c0000eb
	ds_load_b64 v[158:159], v235 offset:1336                    ; d9d80538 9e0000eb
	ds_load_u16_d16 v160, v237 offset:7424                      ; da981d00 a00000ed
	ds_load_u16_d16_hi v160, v237 offset:7568                   ; da9c1d90 a00000ed
	ds_load_u16_d16 v161, v237 offset:7712                      ; da981e20 a10000ed
	ds_load_u16_d16_hi v161, v237 offset:7856                   ; da9c1eb0 a10000ed
	ds_load_u16_d16 v162, v237 offset:8000                      ; da981f40 a20000ed
	ds_load_u16_d16_hi v162, v237 offset:8144                   ; da9c1fd0 a20000ed
	ds_load_u16_d16 v163, v237 offset:8288                      ; da982060 a30000ed
	ds_load_u16_d16_hi v163, v237 offset:8432                   ; da9c20f0 a30000ed
	ds_load_u16_d16 v164, v237 offset:8576                      ; da982180 a40000ed
	ds_load_u16_d16_hi v164, v237 offset:8720                   ; da9c2210 a40000ed
	ds_load_u16_d16 v165, v237 offset:8864                      ; da9822a0 a50000ed
	ds_load_u16_d16_hi v165, v237 offset:9008                   ; da9c2330 a50000ed
	ds_load_u16_d16 v166, v237 offset:9152                      ; da9823c0 a60000ed
	ds_load_u16_d16_hi v166, v237 offset:9296                   ; da9c2450 a60000ed
	ds_load_u16_d16 v167, v237 offset:9440                      ; da9824e0 a70000ed
	ds_load_u16_d16_hi v167, v237 offset:9584                   ; da9c2570 a70000ed
	ds_load_u16_d16 v168, v236 offset:7424                      ; da981d00 a80000ec
	ds_load_u16_d16_hi v168, v236 offset:7568                   ; da9c1d90 a80000ec
	ds_load_u16_d16 v169, v236 offset:7712                      ; da981e20 a90000ec
	ds_load_u16_d16_hi v169, v236 offset:7856                   ; da9c1eb0 a90000ec
	ds_load_u16_d16 v170, v236 offset:8000                      ; da981f40 aa0000ec
	ds_load_u16_d16_hi v170, v236 offset:8144                   ; da9c1fd0 aa0000ec
	ds_load_u16_d16 v171, v236 offset:8288                      ; da982060 ab0000ec
	ds_load_u16_d16_hi v171, v236 offset:8432                   ; da9c20f0 ab0000ec
	ds_load_u16_d16 v172, v236 offset:8576                      ; da982180 ac0000ec
	v_cndmask_b32_e64 v254, 0, v148, s103                       ; d50100fe 019f2880
	v_add_nc_u32_e32 v255, 40, v11                              ; 4bfe16a8
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1) ; bf8700a1
	v_lshrrev_b32_e32 v4, 5, v255                               ; 3209fe85
	v_and_b32_e32 v1, -16, v255                                 ; 3603fed0
	v_sub_nc_u32_e32 v1, v255, v1                               ; 4c0203ff
	v_lshrrev_b32_e32 v255, 4, v255                             ; 33fffe84
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v13, 2, v1                                ; 301a0282
	v_mad_i32_i24 v10, v4, -2, v255                             ; d60a000a 07fd8504
	v_add_nc_u32_e32 v4, v5, v4                                 ; 4a080905
	v_add_nc_u32_e32 v32, 1, v13                                ; 4a401a81
	v_add_nc_u32_e32 v34, 2, v13                                ; 4a441a82
	v_cmp_gt_u32_e64 s60, 64, v13                               ; d44c003c 00021ac0
	v_add_nc_u32_e32 v10, v3, v10                               ; 4a141503
	v_cmp_gt_u32_e64 s59, s9, v4                                ; d44c003b 00020809
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c2
	v_cmp_gt_u32_e32 vcc_lo, s8, v10                            ; 7c981408
	s_and_b32 s59, s59, vcc_lo                                  ; 8b3b6a3b
	v_cmp_gt_u32_e32 vcc_lo, 4, v255                            ; 7c99fe84
	s_and_b32 vcc_lo, s59, vcc_lo                               ; 8b6a6a3b
	v_dual_cndmask_b32 v100, 0, v10 :: v_dual_add_nc_u32 v13, 3, v13 ; ca601480 640c1a83
	v_dual_cndmask_b32 v102, 0, v1 :: v_dual_cndmask_b32 v101, 0, v4 ; ca520280 66640880
	image_load v[78:79], v[100:102], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00084e64
	ds_load_u16_d16_hi v172, v236 offset:8720                   ; da9c2210 ac0000ec
	ds_load_u16_d16 v173, v236 offset:8864                      ; da9822a0 ad0000ec
	ds_load_u16_d16_hi v173, v236 offset:9008                   ; da9c2330 ad0000ec
	ds_load_u16_d16 v174, v236 offset:9152                      ; da9823c0 ae0000ec
	v_cndmask_b32_e64 v103, 0, v148, s102                       ; d5010067 019b2880
	v_cmp_gt_u32_e64 s61, 64, v32                               ; d44c003d 000240c0
	v_cmp_gt_u32_e64 s62, 64, v34                               ; d44c003e 000244c0
	v_add_nc_u32_e32 v150, 41, v11                              ; 4b2c16a9
	s_and_b32 s60, vcc_lo, s60                                  ; 8b3c3c6a
	v_cmp_gt_u32_e64 s63, 64, v13                               ; d44c003f 00021ac0
	v_cndmask_b32_e64 v149, 0, v148, s105                       ; d5010095 01a72880
	v_lshl_or_b32 v254, v254, 16, v103                          ; d65600fe 059d21fe
	s_and_b32 s61, vcc_lo, s61                                  ; 8b3d3d6a
	s_and_b32 s62, vcc_lo, s62                                  ; 8b3e3e6a
	v_and_b32_e32 v151, -16, v150                               ; 372f2cd0
	v_lshrrev_b32_e32 v175, 5, v150                             ; 335f2c85
	s_and_b32 s63, vcc_lo, s63                                  ; 8b3f3f6a
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v151, v150, v151                           ; 4d2f2f96
	v_lshrrev_b32_e32 v150, 4, v150                             ; 332d2c84
	v_lshlrev_b32_e32 v185, 2, v151                             ; 31732e82
	v_mad_i32_i24 v184, v175, -2, v150                          ; d60a00b8 065985af
	v_add_nc_u32_e32 v175, v5, v175                             ; 4b5f5f05
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870153
	v_add_nc_u32_e32 v187, 2, v185                              ; 4b777282
	v_add_nc_u32_e32 v186, 1, v185                              ; 4b757281
	v_cmp_gt_u32_e64 s65, 64, v185                              ; d44c0041 000372c0
	v_add_nc_u32_e32 v184, v3, v184                             ; 4b717103
	v_cmp_gt_u32_e64 s64, s9, v175                              ; d44c0040 00035e09
	v_cmp_gt_u32_e32 vcc_lo, s8, v184                           ; 7c997008
	s_and_b32 s64, s64, vcc_lo                                  ; 8b406a40
	v_cmp_gt_u32_e32 vcc_lo, 4, v150                            ; 7c992c84
	s_and_b32 vcc_lo, s64, vcc_lo                               ; 8b6a6a40
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v189, 0, v175 :: v_dual_cndmask_b32 v188, 0, v184 ; ca535e80 bdbd7080
	v_dual_cndmask_b32 v190, 0, v151 :: v_dual_add_nc_u32 v185, 3, v185 ; ca612e80 beb97283
	image_load v[86:87], v[188:190], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000856bc
	ds_load_u16_d16_hi v174, v236 offset:9296                   ; da9c2450 ae0000ec
	ds_load_u16_d16 v175, v236 offset:9440                      ; da9824e0 af0000ec
	v_cndmask_b32_e64 v191, 0, v148, s104                       ; d50100bf 01a32880
	v_cmp_gt_u32_e64 s67, 64, v187                              ; d44c0043 000376c0
	v_cmp_gt_u32_e64 s66, 64, v186                              ; d44c0042 000374c0
	v_cndmask_b32_e64 v208, 0, v148, s0                         ; d50100d0 00032880
	v_cndmask_b32_e64 v209, 0, v148, vcc_hi                     ; d50100d1 01af2880
	s_and_b32 s65, vcc_lo, s65                                  ; 8b41416a
	v_add_nc_u32_e32 v210, 40, v43                              ; 4ba456a8
	v_cmp_gt_u32_e64 s68, 64, v185                              ; d44c0044 000372c0
	v_lshl_or_b32 v149, v149, 16, v191                          ; d6560095 06fd2195
	s_and_b32 s66, vcc_lo, s66                                  ; 8b42426a
	s_and_b32 s67, vcc_lo, s67                                  ; 8b43436a
	v_lshrrev_b32_e32 v216, 5, v210                             ; 33b1a485
	v_and_b32_e32 v211, -16, v210                               ; 37a7a4d0
	s_and_b32 s68, vcc_lo, s68                                  ; 8b44446a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v211, v210, v211                           ; 4da7a7d2
	v_lshrrev_b32_e32 v210, 4, v210                             ; 33a5a484
	v_lshlrev_b32_e32 v218, 2, v211                             ; 31b5a682
	v_mad_i32_i24 v217, v216, -2, v210                          ; d60a00d9 074985d8
	v_add_nc_u32_e32 v216, v37, v216                            ; 4bb1b125
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870153
	v_cmp_gt_u32_e64 s70, 64, v218                              ; d44c0046 0003b4c0
	v_add_nc_u32_e32 v219, 1, v218                              ; 4bb7b481
	v_add_nc_u32_e32 v220, 2, v218                              ; 4bb9b482
	v_add_nc_u32_e32 v217, v36, v217                            ; 4bb3b324
	v_cmp_gt_u32_e64 s69, s9, v216                              ; d44c0045 0003b009
	v_cmp_gt_u32_e32 vcc_lo, s8, v217                           ; 7c99b208
	s_and_b32 s69, s69, vcc_lo                                  ; 8b456a45
	v_cmp_gt_u32_e32 vcc_lo, 4, v210                            ; 7c99a484
	s_and_b32 vcc_lo, s69, vcc_lo                               ; 8b6a6a45
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v222, 0, v216 :: v_dual_cndmask_b32 v223, 0, v211 ; ca53b080 dedfa680
	v_dual_cndmask_b32 v221, 0, v217 :: v_dual_add_nc_u32 v218, 3, v218 ; ca61b280 dddbb483
	image_load v[94:95], v[221:223], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00085edd
	ds_load_u16_d16_hi v175, v236 offset:9584                   ; da9c2570 af0000ec
	v_add_nc_u32_e32 v227, 41, v43                              ; 4bc656a9
	v_cmp_gt_u32_e64 s71, 64, v219                              ; d44c0047 0003b6c0
	v_cmp_gt_u32_e64 s72, 64, v220                              ; d44c0048 0003b8c0
	s_and_b32 s70, vcc_lo, s70                                  ; 8b46466a
	v_cmp_gt_u32_e64 s73, 64, v218                              ; d44c0049 0003b4c0
	v_lshl_or_b32 v208, v208, 16, v209                          ; d65600d0 074521d0
	v_lshrrev_b32_e32 v229, 5, v227                             ; 33cbc685
	v_cndmask_b32_e64 v224, 0, v148, s4                         ; d50100e0 00132880
	v_and_b32_e32 v228, -16, v227                               ; 37c9c6d0
	s_and_b32 s71, vcc_lo, s71                                  ; 8b47476a
	v_cndmask_b32_e64 v225, 0, v148, s1                         ; d50100e1 00072880
	s_and_b32 s72, vcc_lo, s72                                  ; 8b48486a
	v_cndmask_b32_e64 v226, 0, v148, s12                        ; d50100e2 00332880
	s_and_b32 s73, vcc_lo, s73                                  ; 8b49496a
	v_sub_nc_u32_e32 v228, v227, v228                           ; 4dc9c9e3
	v_lshrrev_b32_e32 v227, 4, v227                             ; 33c7c684
	v_lshl_or_b32 v224, v224, 16, v225                          ; d65600e0 078521e0
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_lshlrev_b32_e32 v231, 2, v228                             ; 31cfc882
	v_mad_i32_i24 v230, v229, -2, v227                          ; d60a00e6 078d85e5
	v_add_nc_u32_e32 v229, v37, v229                            ; 4bcbcb25
	v_add_nc_u32_e32 v238, 2, v231                              ; 4bddce82
	v_add_nc_u32_e32 v232, 1, v231                              ; 4bd1ce81
	v_cmp_gt_u32_e64 s75, 64, v231                              ; d44c004b 0003cec0
	v_add_nc_u32_e32 v231, 3, v231                              ; 4bcfce83
	v_add_nc_u32_e32 v230, v36, v230                            ; 4bcdcd24
	v_cmp_gt_u32_e64 s74, s9, v229                              ; d44c004a 0003ca09
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c2
	v_cmp_gt_u32_e32 vcc_lo, s8, v230                           ; 7c99cc08
	s_and_b32 s74, s74, vcc_lo                                  ; 8b4a6a4a
	v_cmp_gt_u32_e32 vcc_lo, 4, v227                            ; 7c99c684
	s_and_b32 vcc_lo, s74, vcc_lo                               ; 8b6a6a4a
	v_dual_cndmask_b32 v241, 0, v228 :: v_dual_cndmask_b32 v240, 0, v229 ; ca53c880 f1f1ca80
	v_cndmask_b32_e32 v239, 0, v230, vcc_lo                     ; 03dfcc80
	image_load v[100:101], v[239:241], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000864ef
	s_movk_i32 s79, 0xa0                                        ; b04f00a0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_add_nc_u32_e32 v243, s79, v66                             ; 4be6844f
	v_lshrrev_b32_e32 v244, 2, v243                             ; 33e9e682
	v_cmp_gt_u32_e64 s77, 64, v238                              ; d44c004d 0003dcc0
	v_and_b32_e32 v243, 3, v243                                 ; 37e7e683
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_mul_lo_u32 v244, v244, s18                                ; d72c00f4 000025f4
	v_add_lshl_u32 v245, v244, v70, 2                           ; d64700f5 020a8df4
	v_add_lshl_u32 v244, v244, v68, 2                           ; d64700f4 020a89f4
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c2
	v_add_lshl_u32 v245, v245, v243, 3                          ; d64700f5 020fe7f5
	v_add_lshl_u32 v244, v244, v243, 3                          ; d64700f4 020fe7f4
	v_cmp_gt_u32_e64 s76, 64, v232                              ; d44c004c 0003d0c0
	v_add_nc_u32_e32 v246, s79, v73                             ; 4bec924f
	v_lshrrev_b32_e32 v247, 2, v246                             ; 33efec82
	v_cmp_gt_u32_e64 s78, 64, v231                              ; d44c004e 0003cec0
	v_and_b32_e32 v246, 3, v246                                 ; 37edec83
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_mul_lo_u32 v247, v247, s18                                ; d72c00f7 000025f7
	v_add_lshl_u32 v248, v247, v77, 2                           ; d64700f8 020a9bf7
	v_add_lshl_u32 v247, v247, v75, 2                           ; d64700f7 020a97f7
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c2
	v_add_lshl_u32 v248, v248, v246, 3                          ; d64700f8 020fedf8
	v_add_lshl_u32 v247, v247, v246, 3                          ; d64700f7 020fedf7
	v_cndmask_b32_e64 v242, 0, v148, s6                         ; d50100f2 001b2880
	v_add_nc_u32_e32 v249, s79, v81                             ; 4bf2a24f
	v_lshrrev_b32_e32 v250, 2, v249                             ; 33f5f282
	s_and_b32 s75, vcc_lo, s75                                  ; 8b4b4b6a
	v_and_b32_e32 v249, 3, v249                                 ; 37f3f283
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v250, v250, s18                                ; d72c00fa 000025fa
	v_add_lshl_u32 v251, v250, v85, 2                           ; d64700fb 020aabfa
	v_add_lshl_u32 v250, v250, v83, 2                           ; d64700fa 020aa7fa
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c2
	v_add_lshl_u32 v251, v251, v249, 3                          ; d64700fb 020ff3fb
	v_add_lshl_u32 v250, v250, v249, 3                          ; d64700fa 020ff3fa
	s_and_b32 s76, vcc_lo, s76                                  ; 8b4c4c6a
	v_add_nc_u32_e32 v252, s79, v89                             ; 4bf8b24f
	v_lshrrev_b32_e32 v253, 2, v252                             ; 33fbf882
	s_and_b32 s77, vcc_lo, s77                                  ; 8b4d4d6a
	v_and_b32_e32 v252, 3, v252                                 ; 37f9f883
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_mul_lo_u32 v253, v253, s18                                ; d72c00fd 000025fd
	v_add_lshl_u32 v255, v253, v93, 2                           ; d64700ff 020abbfd
	v_add_lshl_u32 v253, v253, v91, 2                           ; d64700fd 020ab7fd
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v255, v255, v252, 3                          ; d64700ff 020ff9ff
	v_add_lshl_u32 v253, v253, v252, 3                          ; d64700fd 020ff9fd
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[184:185], v245, s[24:27], 0 offen         ; e0540000 8046b8f5
	buffer_load_b64 v[186:187], v244, s[24:27], 0 offen         ; e0540000 8046baf4
	buffer_load_b64 v[188:189], v248, s[24:27], 0 offen         ; e0540000 8046bcf8
	buffer_load_b64 v[190:191], v247, s[24:27], 0 offen         ; e0540000 8046bef7
	buffer_load_b64 v[216:217], v251, s[24:27], 0 offen         ; e0540000 8046d8fb
	buffer_load_b64 v[218:219], v250, s[24:27], 0 offen         ; e0540000 8046dafa
	buffer_load_b64 v[220:221], v255, s[24:27], 0 offen         ; e0540000 8046dcff
	buffer_load_b64 v[222:223], v253, s[24:27], 0 offen         ; e0540000 8046defd
	s_and_b32 s78, vcc_lo, s78                                  ; 8b4e4e6a
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[56:63], v[112:119], v[192:199] ; cc4040c0 1f02e138
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[56:63], v[120:127], v[128:135] ; cc404080 1e02f138
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v56, v6, v254                                 ; 3671fd06
	v_and_b32_e32 v57, v7, v149                                 ; 36732b07
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v58, v8, v208                                 ; 3675a108
	v_and_b32_e32 v59, v9, v224                                 ; 3677c109
	v_lshl_or_b32 v226, v226, 16, v242                          ; d65600e2 07c921e2
	v_cndmask_b32_e64 v255, 0, v148, s15                        ; d50100ff 003f2880
	v_cndmask_b32_e64 v1, 0, v148, s14                          ; d5010001 003b2880
	v_cndmask_b32_e64 v4, 0, v148, s21                          ; d5010004 00572880
	v_cndmask_b32_e64 v10, 0, v148, s20                         ; d501000a 00532880
	v_cndmask_b32_e64 v13, 0, v148, s23                         ; d501000d 005f2880
	v_cndmask_b32_e64 v32, 0, v148, s22                         ; d5010020 005b2880
	v_wmma_f32_16x16x16_f16 v[200:207], v[104:111], v[112:119], v[200:207] ; cc4040c8 1f22e168
	v_wmma_f32_16x16x16_f16 v[24:31], v[104:111], v[120:127], v[24:31] ; cc404018 1c62f168
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[192:199], v[136:143], v[160:167], v[192:199] ; cc4040c0 1f034188
	v_lshl_or_b32 v255, v255, 16, v1                            ; d65600ff 040521ff
	v_lshl_or_b32 v4, v4, 16, v10                               ; d6560004 04292104
	v_lshl_or_b32 v13, v13, 16, v32                             ; d656000d 0481210d
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[136:143], v[168:175], v[128:135] ; cc404080 1e035188
	v_wmma_f32_16x16x16_f16 v[200:207], v[152:159], v[160:167], v[200:207] ; cc4040c8 1f234198
	v_wmma_f32_16x16x16_f16 v[24:31], v[152:159], v[168:175], v[24:31] ; cc404018 1c635198
	ds_store_b128 v2, v[56:59] offset:2560                      ; db7c0a00 00003802
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v56, v14, v226                                ; 3671c50e
	v_and_b32_e32 v57, v15, v255                                ; 3673ff0f
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v58, v16, v4                                  ; 36740910
	v_and_b32_e32 v59, v17, v13                                 ; 36761b11
	ds_store_b128 v35, v[56:59] offset:2560                     ; db7c0a00 00003823
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v65, v[20:23] offset:9728                     ; db7c2600 00001441
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v33, v[48:51] offset:9728                     ; db7c2600 00003021
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v80, v[144:147] offset:9728                   ; db7c2600 00009050
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v88, v[180:183] offset:9728                   ; db7c2600 0000b458
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[56:57], v235 offset:2560                      ; d9d80a00 380000eb
	ds_load_b64 v[58:59], v235 offset:2568                      ; d9d80a08 3a0000eb
	ds_load_b64 v[60:61], v235 offset:2576                      ; d9d80a10 3c0000eb
	ds_load_b64 v[62:63], v235 offset:2584                      ; d9d80a18 3e0000eb
	ds_load_b64 v[104:105], v235 offset:3840                    ; d9d80f00 680000eb
	ds_load_b64 v[106:107], v235 offset:3848                    ; d9d80f08 6a0000eb
	ds_load_b64 v[108:109], v235 offset:3856                    ; d9d80f10 6c0000eb
	ds_load_b64 v[110:111], v235 offset:3864                    ; d9d80f18 6e0000eb
	ds_load_u16_d16 v112, v237 offset:9728                      ; da982600 700000ed
	ds_load_u16_d16_hi v112, v237 offset:9872                   ; da9c2690 700000ed
	ds_load_u16_d16 v113, v237 offset:10016                     ; da982720 710000ed
	ds_load_u16_d16_hi v113, v237 offset:10160                  ; da9c27b0 710000ed
	ds_load_u16_d16 v114, v237 offset:10304                     ; da982840 720000ed
	ds_load_u16_d16_hi v114, v237 offset:10448                  ; da9c28d0 720000ed
	ds_load_u16_d16 v115, v237 offset:10592                     ; da982960 730000ed
	ds_load_u16_d16_hi v115, v237 offset:10736                  ; da9c29f0 730000ed
	ds_load_u16_d16 v116, v237 offset:10880                     ; da982a80 740000ed
	ds_load_u16_d16_hi v116, v237 offset:11024                  ; da9c2b10 740000ed
	ds_load_u16_d16 v117, v237 offset:11168                     ; da982ba0 750000ed
	ds_load_u16_d16_hi v117, v237 offset:11312                  ; da9c2c30 750000ed
	ds_load_u16_d16 v118, v237 offset:11456                     ; da982cc0 760000ed
	ds_load_u16_d16_hi v118, v237 offset:11600                  ; da9c2d50 760000ed
	ds_load_u16_d16 v119, v237 offset:11744                     ; da982de0 770000ed
	ds_load_u16_d16_hi v119, v237 offset:11888                  ; da9c2e70 770000ed
	ds_load_u16_d16 v120, v236 offset:9728                      ; da982600 780000ec
	ds_load_u16_d16_hi v120, v236 offset:9872                   ; da9c2690 780000ec
	ds_load_u16_d16 v121, v236 offset:10016                     ; da982720 790000ec
	ds_load_u16_d16_hi v121, v236 offset:10160                  ; da9c27b0 790000ec
	ds_load_u16_d16 v122, v236 offset:10304                     ; da982840 7a0000ec
	ds_load_u16_d16_hi v122, v236 offset:10448                  ; da9c28d0 7a0000ec
	ds_load_u16_d16 v123, v236 offset:10592                     ; da982960 7b0000ec
	ds_load_u16_d16_hi v123, v236 offset:10736                  ; da9c29f0 7b0000ec
	ds_load_u16_d16 v124, v236 offset:10880                     ; da982a80 7c0000ec
	ds_load_u16_d16_hi v124, v236 offset:11024                  ; da9c2b10 7c0000ec
	ds_load_u16_d16 v125, v236 offset:11168                     ; da982ba0 7d0000ec
	ds_load_u16_d16_hi v125, v236 offset:11312                  ; da9c2c30 7d0000ec
	ds_load_u16_d16 v126, v236 offset:11456                     ; da982cc0 7e0000ec
	ds_load_u16_d16_hi v126, v236 offset:11600                  ; da9c2d50 7e0000ec
	ds_load_u16_d16 v127, v236 offset:11744                     ; da982de0 7f0000ec
	ds_load_u16_d16_hi v127, v236 offset:11888                  ; da9c2e70 7f0000ec
	ds_load_b64 v[136:137], v235 offset:2592                    ; d9d80a20 880000eb
	ds_load_b64 v[138:139], v235 offset:2600                    ; d9d80a28 8a0000eb
	ds_load_b64 v[140:141], v235 offset:2608                    ; d9d80a30 8c0000eb
	ds_load_b64 v[142:143], v235 offset:2616                    ; d9d80a38 8e0000eb
	ds_load_b64 v[152:153], v235 offset:3872                    ; d9d80f20 980000eb
	ds_load_b64 v[154:155], v235 offset:3880                    ; d9d80f28 9a0000eb
	ds_load_b64 v[156:157], v235 offset:3888                    ; d9d80f30 9c0000eb
	ds_load_b64 v[158:159], v235 offset:3896                    ; d9d80f38 9e0000eb
	ds_load_u16_d16 v160, v237 offset:12032                     ; da982f00 a00000ed
	ds_load_u16_d16_hi v160, v237 offset:12176                  ; da9c2f90 a00000ed
	ds_load_u16_d16 v161, v237 offset:12320                     ; da983020 a10000ed
	ds_load_u16_d16_hi v161, v237 offset:12464                  ; da9c30b0 a10000ed
	ds_load_u16_d16 v162, v237 offset:12608                     ; da983140 a20000ed
	ds_load_u16_d16_hi v162, v237 offset:12752                  ; da9c31d0 a20000ed
	ds_load_u16_d16 v163, v237 offset:12896                     ; da983260 a30000ed
	ds_load_u16_d16_hi v163, v237 offset:13040                  ; da9c32f0 a30000ed
	ds_load_u16_d16 v164, v237 offset:13184                     ; da983380 a40000ed
	ds_load_u16_d16_hi v164, v237 offset:13328                  ; da9c3410 a40000ed
	ds_load_u16_d16 v165, v237 offset:13472                     ; da9834a0 a50000ed
	ds_load_u16_d16_hi v165, v237 offset:13616                  ; da9c3530 a50000ed
	ds_load_u16_d16 v166, v237 offset:13760                     ; da9835c0 a60000ed
	ds_load_u16_d16_hi v166, v237 offset:13904                  ; da9c3650 a60000ed
	ds_load_u16_d16 v167, v237 offset:14048                     ; da9836e0 a70000ed
	ds_load_u16_d16_hi v167, v237 offset:14192                  ; da9c3770 a70000ed
	ds_load_u16_d16 v168, v236 offset:12032                     ; da982f00 a80000ec
	ds_load_u16_d16_hi v168, v236 offset:12176                  ; da9c2f90 a80000ec
	ds_load_u16_d16 v169, v236 offset:12320                     ; da983020 a90000ec
	ds_load_u16_d16_hi v169, v236 offset:12464                  ; da9c30b0 a90000ec
	ds_load_u16_d16 v170, v236 offset:12608                     ; da983140 aa0000ec
	ds_load_u16_d16_hi v170, v236 offset:12752                  ; da9c31d0 aa0000ec
	ds_load_u16_d16 v171, v236 offset:12896                     ; da983260 ab0000ec
	ds_load_u16_d16_hi v171, v236 offset:13040                  ; da9c32f0 ab0000ec
	ds_load_u16_d16 v172, v236 offset:13184                     ; da983380 ac0000ec
	v_cndmask_b32_e64 v34, 0, v148, s31                         ; d5010022 007f2880
	v_add_nc_u32_e32 v12, 48, v12                               ; 4a1818b0
	v_add_nc_u32_e32 v42, 48, v11                               ; 4a5416b0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_sub_nc_u32_e32 v12, v42, v12                              ; 4c18192a
	v_lshrrev_b32_e32 v45, 5, v42                               ; 325a5485
	v_lshrrev_b32_e32 v42, 4, v42                               ; 32545484
	v_lshlrev_b32_e32 v49, 2, v12                               ; 30621882
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3) ; bf8701a2
	v_mad_i32_i24 v48, v45, -2, v42                             ; d60a0030 04a9852d
	v_add_nc_u32_e32 v45, v5, v45                               ; 4a5a5b05
	v_cmp_gt_u32_e64 s81, 64, v49                               ; d44c0051 000262c0
	v_add_nc_u32_e32 v51, 2, v49                                ; 4a666282
	v_add_nc_u32_e32 v50, 1, v49                                ; 4a646281
	v_add_nc_u32_e32 v48, v3, v48                               ; 4a606103
	v_cmp_gt_u32_e64 s80, s9, v45                               ; d44c0050 00025a09
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c2
	v_cmp_gt_u32_e32 vcc_lo, s8, v48                            ; 7c986008
	s_and_b32 s80, s80, vcc_lo                                  ; 8b506a50
	v_cmp_gt_u32_e32 vcc_lo, 4, v42                             ; 7c985484
	s_and_b32 vcc_lo, s80, vcc_lo                               ; 8b6a6a50
	v_dual_cndmask_b32 v145, 0, v45 :: v_dual_cndmask_b32 v146, 0, v12 ; ca525a80 91921880
	v_dual_cndmask_b32 v144, 0, v48 :: v_dual_add_nc_u32 v49, 3, v49 ; ca606080 90306283
	image_load v[6:7], v[144:146], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080690
	ds_load_u16_d16_hi v172, v236 offset:13328                  ; da9c3410 ac0000ec
	ds_load_u16_d16 v173, v236 offset:13472                     ; da9834a0 ad0000ec
	ds_load_u16_d16_hi v173, v236 offset:13616                  ; da9c3530 ad0000ec
	ds_load_u16_d16 v174, v236 offset:13760                     ; da9835c0 ae0000ec
	v_cndmask_b32_e64 v147, 0, v148, s30                        ; d5010093 007b2880
	v_cmp_gt_u32_e64 s83, 64, v51                               ; d44c0053 000266c0
	v_cmp_gt_u32_e64 s82, 64, v50                               ; d44c0052 000264c0
	v_add_nc_u32_e32 v150, 49, v11                              ; 4b2c16b1
	s_and_b32 s81, vcc_lo, s81                                  ; 8b51516a
	v_cmp_gt_u32_e64 s84, 64, v49                               ; d44c0054 000262c0
	v_cndmask_b32_e64 v149, 0, v148, s41                        ; d5010095 00a72880
	v_lshl_or_b32 v34, v34, 16, v147                            ; d6560022 064d2122
	s_and_b32 s82, vcc_lo, s82                                  ; 8b52526a
	s_and_b32 s83, vcc_lo, s83                                  ; 8b53536a
	v_and_b32_e32 v151, -16, v150                               ; 372f2cd0
	v_lshrrev_b32_e32 v175, 5, v150                             ; 335f2c85
	s_and_b32 s84, vcc_lo, s84                                  ; 8b54546a
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v151, v150, v151                           ; 4d2f2f96
	v_lshrrev_b32_e32 v150, 4, v150                             ; 332d2c84
	v_lshlrev_b32_e32 v181, 2, v151                             ; 316b2e82
	v_mad_i32_i24 v180, v175, -2, v150                          ; d60a00b4 065985af
	v_add_nc_u32_e32 v175, v5, v175                             ; 4b5f5f05
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870153
	v_cmp_gt_u32_e64 s86, 64, v181                              ; d44c0056 00036ac0
	v_add_nc_u32_e32 v183, 2, v181                              ; 4b6f6a82
	v_add_nc_u32_e32 v182, 1, v181                              ; 4b6d6a81
	v_add_nc_u32_e32 v180, v3, v180                             ; 4b696903
	v_cmp_gt_u32_e64 s85, s9, v175                              ; d44c0055 00035e09
	v_cmp_gt_u32_e32 vcc_lo, s8, v180                           ; 7c996808
	s_and_b32 s85, s85, vcc_lo                                  ; 8b556a55
	v_cmp_gt_u32_e32 vcc_lo, 4, v150                            ; 7c992c84
	s_and_b32 vcc_lo, s85, vcc_lo                               ; 8b6a6a55
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v209, 0, v175 :: v_dual_cndmask_b32 v208, 0, v180 ; ca535e80 d1d16880
	v_dual_cndmask_b32 v210, 0, v151 :: v_dual_add_nc_u32 v181, 3, v181 ; ca612e80 d2b56a83
	image_load v[8:9], v[208:210], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000808d0
	ds_load_u16_d16_hi v174, v236 offset:13904                  ; da9c3650 ae0000ec
	ds_load_u16_d16 v175, v236 offset:14048                     ; da9836e0 af0000ec
	v_cndmask_b32_e64 v211, 0, v148, s40                        ; d50100d3 00a32880
	v_cmp_gt_u32_e64 s88, 64, v183                              ; d44c0058 00036ec0
	v_cmp_gt_u32_e64 s87, 64, v182                              ; d44c0057 00036cc0
	v_cndmask_b32_e64 v224, 0, v148, s44                        ; d50100e0 00b32880
	v_cndmask_b32_e64 v225, 0, v148, s43                        ; d50100e1 00af2880
	s_and_b32 s86, vcc_lo, s86                                  ; 8b56566a
	v_add_nc_u32_e32 v44, 48, v44                               ; 4a5858b0
	v_add_nc_u32_e32 v226, 48, v43                              ; 4bc456b0
	v_cmp_gt_u32_e64 s89, 64, v181                              ; d44c0059 00036ac0
	v_lshl_or_b32 v149, v149, 16, v211                          ; d6560095 074d2195
	s_and_b32 s87, vcc_lo, s87                                  ; 8b57576a
	s_and_b32 s88, vcc_lo, s88                                  ; 8b58586a
	v_lshrrev_b32_e32 v227, 5, v226                             ; 33c7c485
	v_sub_nc_u32_e32 v44, v226, v44                             ; 4c5859e2
	v_lshrrev_b32_e32 v226, 4, v226                             ; 33c5c484
	s_and_b32 s89, vcc_lo, s89                                  ; 8b59596a
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v229, 2, v44                              ; 31ca5882
	v_mad_i32_i24 v228, v227, -2, v226                          ; d60a00e4 078985e3
	v_add_nc_u32_e32 v227, v37, v227                            ; 4bc7c725
	v_cmp_gt_u32_e64 s91, 64, v229                              ; d44c005b 0003cac0
	v_add_nc_u32_e32 v231, 2, v229                              ; 4bcfca82
	v_add_nc_u32_e32 v230, 1, v229                              ; 4bcdca81
	v_add_nc_u32_e32 v228, v36, v228                            ; 4bc9c924
	v_cmp_gt_u32_e64 s90, s9, v227                              ; d44c005a 0003c609
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c2
	v_cmp_gt_u32_e32 vcc_lo, s8, v228                           ; 7c99c808
	s_and_b32 s90, s90, vcc_lo                                  ; 8b5a6a5a
	v_cmp_gt_u32_e32 vcc_lo, 4, v226                            ; 7c99c484
	s_and_b32 vcc_lo, s90, vcc_lo                               ; 8b6a6a5a
	v_dual_cndmask_b32 v238, 0, v228 :: v_dual_add_nc_u32 v229, 3, v229 ; ca61c880 eee5ca83
	v_dual_cndmask_b32 v239, 0, v227 :: v_dual_cndmask_b32 v240, 0, v44 ; ca53c680 eff05880
	image_load v[12:13], v[238:240], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080cee
	ds_load_u16_d16_hi v175, v236 offset:14192                  ; da9c3770 af0000ec
	v_add_nc_u32_e32 v244, 49, v43                              ; 4be856b1
	v_cmp_gt_u32_e64 s93, 64, v231                              ; d44c005d 0003cec0
	v_cmp_gt_u32_e64 s92, 64, v230                              ; d44c005c 0003ccc0
	s_and_b32 s91, vcc_lo, s91                                  ; 8b5b5b6a
	v_cmp_gt_u32_e64 s94, 64, v229                              ; d44c005e 0003cac0
	v_lshl_or_b32 v224, v224, 16, v225                          ; d65600e0 078521e0
	v_cndmask_b32_e64 v241, 0, v148, s46                        ; d50100f1 00bb2880
	v_cndmask_b32_e64 v242, 0, v148, s45                        ; d50100f2 00b72880
	v_lshrrev_b32_e32 v246, 5, v244                             ; 33ede885
	v_and_b32_e32 v245, -16, v244                               ; 37ebe8d0
	v_cndmask_b32_e64 v243, 0, v148, s49                        ; d50100f3 00c72880
	s_and_b32 s92, vcc_lo, s92                                  ; 8b5c5c6a
	s_and_b32 s93, vcc_lo, s93                                  ; 8b5d5d6a
	s_and_b32 s94, vcc_lo, s94                                  ; 8b5e5e6a
	v_lshl_or_b32 v241, v241, 16, v242                          ; d65600f1 07c921f1
	v_sub_nc_u32_e32 v245, v244, v245                           ; 4debebf4
	v_lshrrev_b32_e32 v244, 4, v244                             ; 33e9e884
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v248, 2, v245                             ; 31f1ea82
	v_mad_i32_i24 v247, v246, -2, v244                          ; d60a00f7 07d185f6
	v_add_nc_u32_e32 v246, v37, v246                            ; 4beded25
	v_cmp_gt_u32_e64 s97, 64, v248                              ; d44c0061 0003f0c0
	v_add_nc_u32_e32 v250, 2, v248                              ; 4bf5f082
	v_add_nc_u32_e32 v249, 1, v248                              ; 4bf3f081
	v_add_nc_u32_e32 v247, v36, v247                            ; 4befef24
	v_cmp_gt_u32_e64 s95, s9, v246                              ; d44c005f 0003ec09
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c2
	v_cmp_gt_u32_e32 vcc_lo, s8, v247                           ; 7c99ee08
	s_and_b32 s95, s95, vcc_lo                                  ; 8b5f6a5f
	v_cmp_gt_u32_e32 vcc_lo, 4, v244                            ; 7c99e884
	s_and_b32 vcc_lo, s95, vcc_lo                               ; 8b6a6a5f
	v_dual_cndmask_b32 v251, 0, v247 :: v_dual_add_nc_u32 v248, 3, v248 ; ca61ee80 fbf9f083
	v_dual_cndmask_b32 v252, 0, v246 :: v_dual_cndmask_b32 v253, 0, v245 ; ca53ec80 fcfdea80
	image_load v[14:15], v[251:253], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080efb
	v_add_nc_u32_e32 v255, s55, v66                             ; 4bfe8437
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v1, 2, v255                               ; 3203fe82
	v_cmp_gt_u32_e64 s100, 64, v250                             ; d44c0064 0003f4c0
	v_and_b32_e32 v255, 3, v255                                 ; 37fffe83
	v_mul_lo_u32 v1, v1, s18                                    ; d72c0001 00002501
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v4, v1, v70, 2                               ; d6470004 020a8d01
	v_add_lshl_u32 v1, v1, v68, 2                               ; d6470001 020a8901
	v_add_lshl_u32 v4, v4, v255, 3                              ; d6470004 020fff04
	v_add_lshl_u32 v1, v1, v255, 3                              ; d6470001 020fff01
	v_cmp_gt_u32_e64 s98, 64, v249                              ; d44c0062 0003f2c0
	v_add_nc_u32_e32 v10, s55, v73                              ; 4a149237
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v16, 2, v10                               ; 32201482
	v_cndmask_b32_e64 v254, 0, v148, s48                        ; d50100fe 00c32880
	v_and_b32_e32 v10, 3, v10                                   ; 36141483
	v_mul_lo_u32 v16, v16, s18                                  ; d72c0010 00002510
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v17, v16, v77, 2                             ; d6470011 020a9b10
	v_add_lshl_u32 v16, v16, v75, 2                             ; d6470010 020a9710
	v_add_lshl_u32 v17, v17, v10, 3                             ; d6470011 020e1511
	v_add_lshl_u32 v16, v16, v10, 3                             ; d6470010 020e1510
	s_and_b32 s97, vcc_lo, s97                                  ; 8b61616a
	v_add_nc_u32_e32 v32, s55, v81                              ; 4a40a237
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v42, 2, v32                               ; 32544082
	v_cmp_gt_u32_e64 s101, 64, v248                             ; d44c0065 0003f0c0
	v_and_b32_e32 v32, 3, v32                                   ; 36404083
	v_mul_lo_u32 v42, v42, s18                                  ; d72c002a 0000252a
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v44, v42, v85, 2                             ; d647002c 020aab2a
	v_add_lshl_u32 v42, v42, v83, 2                             ; d647002a 020aa72a
	v_add_lshl_u32 v44, v44, v32, 3                             ; d647002c 020e412c
	v_add_lshl_u32 v42, v42, v32, 3                             ; d647002a 020e412a
	s_and_b32 s98, vcc_lo, s98                                  ; 8b62626a
	v_add_nc_u32_e32 v45, s55, v89                              ; 4a5ab237
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870131
	v_lshrrev_b32_e32 v64, 2, v45                               ; 32805a82
	s_and_b32 s100, vcc_lo, s100                                ; 8b64646a
	v_and_b32_e32 v45, 3, v45                                   ; 365a5a83
	v_mul_lo_u32 v64, v64, s18                                  ; d72c0040 00002540
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v67, v64, v93, 2                             ; d6470043 020abb40
	v_add_lshl_u32 v64, v64, v91, 2                             ; d6470040 020ab740
	v_add_lshl_u32 v67, v67, v45, 3                             ; d6470043 020e5b43
	v_add_lshl_u32 v64, v64, v45, 3                             ; d6470040 020e5b40
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[20:21], v4, s[24:27], 0 offen             ; e0540000 80461404
	buffer_load_b64 v[22:23], v1, s[24:27], 0 offen             ; e0540000 80461601
	buffer_load_b64 v[48:49], v17, s[24:27], 0 offen            ; e0540000 80463011
	buffer_load_b64 v[50:51], v16, s[24:27], 0 offen            ; e0540000 80463210
	buffer_load_b64 v[144:145], v44, s[24:27], 0 offen          ; e0540000 8046902c
	buffer_load_b64 v[146:147], v42, s[24:27], 0 offen          ; e0540000 8046922a
	buffer_load_b64 v[180:181], v67, s[24:27], 0 offen          ; e0540000 8046b443
	buffer_load_b64 v[182:183], v64, s[24:27], 0 offen          ; e0540000 8046b640
	s_and_b32 s101, vcc_lo, s101                                ; 8b65656a
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[56:63], v[112:119], v[192:199] ; cc4040c0 1f02e138
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[56:63], v[120:127], v[128:135] ; cc404080 1e02f138
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v56, v18, v34                                 ; 36704512
	v_and_b32_e32 v57, v19, v149                                ; 36732b13
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v58, v38, v224                                ; 3675c126
	v_and_b32_e32 v59, v39, v241                                ; 3677e327
	v_lshl_or_b32 v243, v243, 16, v254                          ; d65600f3 07f921f3
	v_cndmask_b32_e64 v69, 0, v148, s51                         ; d5010045 00cf2880
	v_cndmask_b32_e64 v71, 0, v148, s50                         ; d5010047 00cb2880
	v_cndmask_b32_e64 v72, 0, v148, s56                         ; d5010048 00e32880
	v_cndmask_b32_e64 v74, 0, v148, s53                         ; d501004a 00d72880
	v_cndmask_b32_e64 v76, 0, v148, s58                         ; d501004c 00eb2880
	v_cndmask_b32_e64 v82, 0, v148, s57                         ; d5010052 00e72880
	v_wmma_f32_16x16x16_f16 v[200:207], v[104:111], v[112:119], v[200:207] ; cc4040c8 1f22e168
	v_wmma_f32_16x16x16_f16 v[24:31], v[104:111], v[120:127], v[24:31] ; cc404018 1c62f168
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[192:199], v[136:143], v[160:167], v[192:199] ; cc4040c0 1f034188
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v16, v40, v243                                ; 3621e728
	v_lshl_or_b32 v69, v69, 16, v71                             ; d6560045 051d2145
	v_lshl_or_b32 v72, v72, 16, v74                             ; d6560048 05292148
	v_lshl_or_b32 v76, v76, 16, v82                             ; d656004c 0549214c
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[136:143], v[168:175], v[128:135] ; cc404080 1e035188
	v_wmma_f32_16x16x16_f16 v[200:207], v[152:159], v[160:167], v[200:207] ; cc4040c8 1f234198
	v_wmma_f32_16x16x16_f16 v[24:31], v[152:159], v[168:175], v[24:31] ; cc404018 1c635198
	v_and_b32_e32 v17, v41, v69                                 ; 36228b29
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v18, v46, v72                                 ; 3624912e
	v_and_b32_e32 v19, v47, v76                                 ; 3626992f
	ds_store_b128 v2, v[56:59]                                  ; db7c0000 00003802
	ds_store_b128 v35, v[16:19]                                 ; db7c0000 00001023
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v65, v[52:55] offset:5120                     ; db7c1400 00003441
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v33, v[96:99] offset:5120                     ; db7c1400 00006021
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v80, v[176:179] offset:5120                   ; db7c1400 0000b050
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v88, v[212:215] offset:5120                   ; db7c1400 0000d458
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[56:57], v235                                  ; d9d80000 380000eb
	ds_load_b64 v[58:59], v235 offset:8                         ; d9d80008 3a0000eb
	ds_load_b64 v[60:61], v235 offset:16                        ; d9d80010 3c0000eb
	ds_load_b64 v[62:63], v235 offset:24                        ; d9d80018 3e0000eb
	ds_load_b64 v[104:105], v235 offset:1280                    ; d9d80500 680000eb
	ds_load_b64 v[106:107], v235 offset:1288                    ; d9d80508 6a0000eb
	ds_load_b64 v[108:109], v235 offset:1296                    ; d9d80510 6c0000eb
	ds_load_b64 v[110:111], v235 offset:1304                    ; d9d80518 6e0000eb
	ds_load_u16_d16 v112, v237 offset:5120                      ; da981400 700000ed
	ds_load_u16_d16_hi v112, v237 offset:5264                   ; da9c1490 700000ed
	ds_load_u16_d16 v113, v237 offset:5408                      ; da981520 710000ed
	ds_load_u16_d16_hi v113, v237 offset:5552                   ; da9c15b0 710000ed
	ds_load_u16_d16 v114, v237 offset:5696                      ; da981640 720000ed
	ds_load_u16_d16_hi v114, v237 offset:5840                   ; da9c16d0 720000ed
	ds_load_u16_d16 v115, v237 offset:5984                      ; da981760 730000ed
	ds_load_u16_d16_hi v115, v237 offset:6128                   ; da9c17f0 730000ed
	ds_load_u16_d16 v116, v237 offset:6272                      ; da981880 740000ed
	ds_load_u16_d16_hi v116, v237 offset:6416                   ; da9c1910 740000ed
	ds_load_u16_d16 v117, v237 offset:6560                      ; da9819a0 750000ed
	ds_load_u16_d16_hi v117, v237 offset:6704                   ; da9c1a30 750000ed
	ds_load_u16_d16 v118, v237 offset:6848                      ; da981ac0 760000ed
	ds_load_u16_d16_hi v118, v237 offset:6992                   ; da9c1b50 760000ed
	ds_load_u16_d16 v119, v237 offset:7136                      ; da981be0 770000ed
	ds_load_u16_d16_hi v119, v237 offset:7280                   ; da9c1c70 770000ed
	ds_load_u16_d16 v120, v236 offset:5120                      ; da981400 780000ec
	ds_load_u16_d16_hi v120, v236 offset:5264                   ; da9c1490 780000ec
	ds_load_u16_d16 v121, v236 offset:5408                      ; da981520 790000ec
	ds_load_u16_d16_hi v121, v236 offset:5552                   ; da9c15b0 790000ec
	ds_load_u16_d16 v122, v236 offset:5696                      ; da981640 7a0000ec
	ds_load_u16_d16_hi v122, v236 offset:5840                   ; da9c16d0 7a0000ec
	ds_load_u16_d16 v123, v236 offset:5984                      ; da981760 7b0000ec
	ds_load_u16_d16_hi v123, v236 offset:6128                   ; da9c17f0 7b0000ec
	ds_load_u16_d16 v124, v236 offset:6272                      ; da981880 7c0000ec
	ds_load_u16_d16_hi v124, v236 offset:6416                   ; da9c1910 7c0000ec
	ds_load_u16_d16 v125, v236 offset:6560                      ; da9819a0 7d0000ec
	ds_load_u16_d16_hi v125, v236 offset:6704                   ; da9c1a30 7d0000ec
	ds_load_u16_d16 v126, v236 offset:6848                      ; da981ac0 7e0000ec
	ds_load_u16_d16_hi v126, v236 offset:6992                   ; da9c1b50 7e0000ec
	ds_load_u16_d16 v127, v236 offset:7136                      ; da981be0 7f0000ec
	ds_load_u16_d16_hi v127, v236 offset:7280                   ; da9c1c70 7f0000ec
	ds_load_b64 v[136:137], v235 offset:32                      ; d9d80020 880000eb
	ds_load_b64 v[138:139], v235 offset:40                      ; d9d80028 8a0000eb
	ds_load_b64 v[140:141], v235 offset:48                      ; d9d80030 8c0000eb
	ds_load_b64 v[142:143], v235 offset:56                      ; d9d80038 8e0000eb
	ds_load_b64 v[152:153], v235 offset:1312                    ; d9d80520 980000eb
	ds_load_b64 v[154:155], v235 offset:1320                    ; d9d80528 9a0000eb
	ds_load_b64 v[156:157], v235 offset:1328                    ; d9d80530 9c0000eb
	ds_load_b64 v[158:159], v235 offset:1336                    ; d9d80538 9e0000eb
	ds_load_u16_d16 v160, v237 offset:7424                      ; da981d00 a00000ed
	ds_load_u16_d16_hi v160, v237 offset:7568                   ; da9c1d90 a00000ed
	ds_load_u16_d16 v161, v237 offset:7712                      ; da981e20 a10000ed
	ds_load_u16_d16_hi v161, v237 offset:7856                   ; da9c1eb0 a10000ed
	ds_load_u16_d16 v162, v237 offset:8000                      ; da981f40 a20000ed
	ds_load_u16_d16_hi v162, v237 offset:8144                   ; da9c1fd0 a20000ed
	ds_load_u16_d16 v163, v237 offset:8288                      ; da982060 a30000ed
	ds_load_u16_d16_hi v163, v237 offset:8432                   ; da9c20f0 a30000ed
	ds_load_u16_d16 v164, v237 offset:8576                      ; da982180 a40000ed
	ds_load_u16_d16_hi v164, v237 offset:8720                   ; da9c2210 a40000ed
	ds_load_u16_d16 v165, v237 offset:8864                      ; da9822a0 a50000ed
	ds_load_u16_d16_hi v165, v237 offset:9008                   ; da9c2330 a50000ed
	ds_load_u16_d16 v166, v237 offset:9152                      ; da9823c0 a60000ed
	ds_load_u16_d16_hi v166, v237 offset:9296                   ; da9c2450 a60000ed
	ds_load_u16_d16 v167, v237 offset:9440                      ; da9824e0 a70000ed
	ds_load_u16_d16_hi v167, v237 offset:9584                   ; da9c2570 a70000ed
	ds_load_u16_d16 v168, v236 offset:7424                      ; da981d00 a80000ec
	ds_load_u16_d16_hi v168, v236 offset:7568                   ; da9c1d90 a80000ec
	ds_load_u16_d16 v169, v236 offset:7712                      ; da981e20 a90000ec
	ds_load_u16_d16_hi v169, v236 offset:7856                   ; da9c1eb0 a90000ec
	ds_load_u16_d16 v170, v236 offset:8000                      ; da981f40 aa0000ec
	ds_load_u16_d16_hi v170, v236 offset:8144                   ; da9c1fd0 aa0000ec
	ds_load_u16_d16 v171, v236 offset:8288                      ; da982060 ab0000ec
	ds_load_u16_d16_hi v171, v236 offset:8432                   ; da9c20f0 ab0000ec
	ds_load_u16_d16 v172, v236 offset:8576                      ; da982180 ac0000ec
	v_cndmask_b32_e64 v84, 0, v148, s61                         ; d5010054 00f72880
	v_add_nc_u32_e32 v90, 56, v11                               ; 4ab416b8
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_and_b32_e32 v92, -16, v90                                 ; 36b8b4d0
	v_lshrrev_b32_e32 v96, 5, v90                               ; 32c0b485
	v_sub_nc_u32_e32 v92, v90, v92                              ; 4cb8b95a
	v_lshrrev_b32_e32 v90, 4, v90                               ; 32b4b484
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshlrev_b32_e32 v98, 2, v92                               ; 30c4b882
	v_mad_i32_i24 v97, v96, -2, v90                             ; d60a0061 05698560
	v_add_nc_u32_e32 v96, v5, v96                               ; 4ac0c105
	v_add_nc_u32_e32 v99, 1, v98                                ; 4ac6c481
	v_add_nc_u32_e32 v102, 2, v98                               ; 4accc482
	v_cmp_gt_u32_e64 s103, 64, v98                              ; d44c0067 0002c4c0
	v_add_nc_u32_e32 v97, v3, v97                               ; 4ac2c303
	v_cmp_gt_u32_e64 s102, s9, v96                              ; d44c0066 0002c009
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c2
	v_cmp_gt_u32_e32 vcc_lo, s8, v97                            ; 7c98c208
	s_and_b32 s102, s102, vcc_lo                                ; 8b666a66
	v_cmp_gt_u32_e32 vcc_lo, 4, v90                             ; 7c98b484
	s_and_b32 vcc_lo, s102, vcc_lo                              ; 8b6a6a66
	v_dual_cndmask_b32 v151, 0, v92 :: v_dual_add_nc_u32 v98, 3, v98 ; ca60b880 9762c483
	v_dual_cndmask_b32 v150, 0, v96 :: v_dual_cndmask_b32 v149, 0, v97 ; ca52c080 9694c280
	image_load v[16:17], v[149:151], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081095
	ds_load_u16_d16_hi v172, v236 offset:8720                   ; da9c2210 ac0000ec
	ds_load_u16_d16 v213, v236 offset:8864                      ; da9822a0 d50000ec
	ds_load_u16_d16_hi v213, v236 offset:9008                   ; da9c2330 d50000ec
	ds_load_u16_d16 v174, v236 offset:9152                      ; da9823c0 ae0000ec
	v_cndmask_b32_e64 v173, 0, v148, s60                        ; d50100ad 00f32880
	v_cmp_gt_u32_e64 s104, 64, v99                              ; d44c0068 0002c6c0
	v_cmp_gt_u32_e64 s105, 64, v102                             ; d44c0069 0002ccc0
	v_add_nc_u32_e32 v11, 57, v11                               ; 4a1616b9
	s_and_b32 s103, vcc_lo, s103                                ; 8b67676a
	v_cmp_gt_u32_e64 vcc_hi, 64, v98                            ; d44c006b 0002c4c0
	v_cndmask_b32_e64 v175, 0, v148, s63                        ; d50100af 00ff2880
	v_lshl_or_b32 v84, v84, 16, v173                            ; d6560054 06b52154
	s_and_b32 s104, vcc_lo, s104                                ; 8b68686a
	s_and_b32 s105, vcc_lo, s105                                ; 8b69696a
	v_lshrrev_b32_e32 v177, 5, v11                              ; 33621685
	v_and_b32_e32 v176, -16, v11                                ; 376016d0
	s_and_b32 vcc_hi, vcc_lo, vcc_hi                            ; 8b6b6b6a
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_add_nc_u32_e32 v5, v5, v177                               ; 4a0b6305
	v_sub_nc_u32_e32 v176, v11, v176                            ; 4d61610b
	v_lshrrev_b32_e32 v11, 4, v11                               ; 32161684
	v_cmp_gt_u32_e64 s0, s9, v5                                 ; d44c0000 00020a09
	v_lshlrev_b32_e32 v179, 2, v176                             ; 31676082
	v_mad_i32_i24 v178, v177, -2, v11                           ; d60a00b2 042d85b1
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_1) ; bf8700d2
	v_add_nc_u32_e32 v208, 1, v179                              ; 4ba16681
	v_add_nc_u32_e32 v209, 2, v179                              ; 4ba36682
	v_cmp_gt_u32_e64 s1, 64, v179                               ; d44c0001 000366c0
	v_add_nc_u32_e32 v179, 3, v179                              ; 4b676683
	v_add_nc_u32_e32 v3, v3, v178                               ; 4a076503
	v_cmp_gt_u32_e32 vcc_lo, s8, v3                             ; 7c980608
	s_and_b32 s0, s0, vcc_lo                                    ; 8b006a00
	v_cmp_gt_u32_e32 vcc_lo, 4, v11                             ; 7c981684
	s_and_b32 vcc_lo, s0, vcc_lo                                ; 8b6a6a00
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e32 v210, 0, v3, vcc_lo                       ; 03a40680
	v_dual_cndmask_b32 v211, 0, v5 :: v_dual_cndmask_b32 v212, 0, v176 ; ca520a80 d3d56080
	image_load v[4:5], v[210:212], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000804d2
	ds_load_u16_d16_hi v174, v236 offset:9296                   ; da9c2450 ae0000ec
	ds_load_u16_d16 v247, v236 offset:9440                      ; da9824e0 f70000ec
	v_cndmask_b32_e64 v214, 0, v148, s62                        ; d50100d6 00fb2880
	v_cmp_gt_u32_e64 s4, 64, v208                               ; d44c0004 0003a0c0
	v_cmp_gt_u32_e64 s5, 64, v209                               ; d44c0005 0003a2c0
	v_cmp_gt_u32_e64 s6, 64, v179                               ; d44c0006 000366c0
	v_cndmask_b32_e64 v215, 0, v148, s66                        ; d50100d7 010b2880
	v_cndmask_b32_e64 v224, 0, v148, s65                        ; d50100e0 01072880
	s_and_b32 s1, vcc_lo, s1                                    ; 8b01016a
	v_add_nc_u32_e32 v225, 56, v43                              ; 4bc256b8
	v_lshl_or_b32 v175, v175, 16, v214                          ; d65600af 075921af
	s_and_b32 s4, vcc_lo, s4                                    ; 8b04046a
	s_and_b32 s5, vcc_lo, s5                                    ; 8b05056a
	s_and_b32 s6, vcc_lo, s6                                    ; 8b06066a
	v_lshrrev_b32_e32 v227, 5, v225                             ; 33c7c285
	v_and_b32_e32 v226, -16, v225                               ; 37c5c2d0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_sub_nc_u32_e32 v226, v225, v226                           ; 4dc5c5e1
	v_lshrrev_b32_e32 v225, 4, v225                             ; 33c3c284
	v_lshlrev_b32_e32 v229, 2, v226                             ; 31cbc482
	v_mad_i32_i24 v228, v227, -2, v225                          ; d60a00e4 078585e3
	v_add_nc_u32_e32 v227, v37, v227                            ; 4bc7c725
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870153
	v_add_nc_u32_e32 v231, 2, v229                              ; 4bcfca82
	v_add_nc_u32_e32 v230, 1, v229                              ; 4bcdca81
	v_cmp_gt_u32_e64 s14, 64, v229                              ; d44c000e 0003cac0
	v_add_nc_u32_e32 v228, v36, v228                            ; 4bc9c924
	v_cmp_gt_u32_e64 s12, s9, v227                              ; d44c000c 0003c609
	v_cmp_gt_u32_e32 vcc_lo, s8, v228                           ; 7c99c808
	s_and_b32 s12, s12, vcc_lo                                  ; 8b0c6a0c
	v_cmp_gt_u32_e32 vcc_lo, 4, v225                            ; 7c99c284
	s_and_b32 vcc_lo, s12, vcc_lo                               ; 8b6a6a0c
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v238, 0, v228 :: v_dual_add_nc_u32 v229, 3, v229 ; ca61c880 eee5ca83
	v_dual_cndmask_b32 v239, 0, v227 :: v_dual_cndmask_b32 v240, 0, v226 ; ca53c680 eff1c480
	image_load v[10:11], v[238:240], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080aee
	ds_load_u16_d16_hi v247, v236 offset:9584                   ; da9c2570 f70000ec
	v_add_nc_u32_e32 v43, 57, v43                               ; 4a5656b9
	v_cmp_gt_u32_e64 s19, 64, v231                              ; d44c0013 0003cec0
	v_cmp_gt_u32_e64 s15, 64, v230                              ; d44c000f 0003ccc0
	s_and_b32 s14, vcc_lo, s14                                  ; 8b0e0e6a
	v_cmp_gt_u32_e64 s20, 64, v229                              ; d44c0014 0003cac0
	v_lshl_or_b32 v215, v215, 16, v224                          ; d65600d7 078121d7
	v_cndmask_b32_e64 v241, 0, v148, s68                        ; d50100f1 01132880
	v_cndmask_b32_e64 v242, 0, v148, s67                        ; d50100f2 010f2880
	v_lshrrev_b32_e32 v245, 5, v43                              ; 33ea5685
	v_cndmask_b32_e64 v243, 0, v148, s71                        ; d50100f3 011f2880
	v_and_b32_e32 v244, -16, v43                                ; 37e856d0
	s_and_b32 s15, vcc_lo, s15                                  ; 8b0f0f6a
	s_and_b32 s19, vcc_lo, s19                                  ; 8b13136a
	s_and_b32 s20, vcc_lo, s20                                  ; 8b14146a
	v_lshl_or_b32 v241, v241, 16, v242                          ; d65600f1 07c921f1
	v_add_nc_u32_e32 v37, v37, v245                             ; 4a4beb25
	v_sub_nc_u32_e32 v244, v43, v244                            ; 4de9e92b
	v_lshrrev_b32_e32 v43, 4, v43                               ; 32565684
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870133
	v_cmp_gt_u32_e64 s9, s9, v37                                ; d44c0009 00024a09
	v_lshlrev_b32_e32 v248, 2, v244                             ; 31f1e882
	v_mad_i32_i24 v246, v245, -2, v43                           ; d60a00f6 04ad85f5
	v_cmp_gt_u32_e64 s21, 64, v248                              ; d44c0015 0003f0c0
	v_add_nc_u32_e32 v249, 1, v248                              ; 4bf3f081
	v_add_nc_u32_e32 v250, 2, v248                              ; 4bf5f082
	v_add_nc_u32_e32 v248, 3, v248                              ; 4bf1f083
	v_add_nc_u32_e32 v36, v36, v246                             ; 4a49ed24
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c1
	v_cmp_gt_u32_e32 vcc_lo, s8, v36                            ; 7c984808
	s_and_b32 s9, s9, vcc_lo                                    ; 8b096a09
	v_cmp_gt_u32_e32 vcc_lo, 4, v43                             ; 7c985684
	s_and_b32 vcc_lo, s9, vcc_lo                                ; 8b6a6a09
	v_cndmask_b32_e32 v251, 0, v36, vcc_lo                      ; 03f64880
	v_dual_cndmask_b32 v252, 0, v37 :: v_dual_cndmask_b32 v253, 0, v244 ; ca524a80 fcfde880
	image_load v[18:19], v[251:253], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000812fb
	s_movk_i32 s29, 0xe0                                        ; b01d00e0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	v_add_nc_u32_e32 v66, s29, v66                              ; 4a84841d
	v_lshrrev_b32_e32 v255, 2, v66                              ; 33fe8482
	v_cmp_gt_u32_e64 s22, 64, v249                              ; d44c0016 0003f2c0
	v_and_b32_e32 v66, 3, v66                                   ; 36848483
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_mul_lo_u32 v255, v255, s18                                ; d72c00ff 000025ff
	v_add_lshl_u32 v70, v255, v70, 2                            ; d6470046 020a8dff
	v_add_lshl_u32 v255, v255, v68, 2                           ; d64700ff 020a89ff
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v70, v70, v66, 3                             ; d6470046 020e8546
	v_add_lshl_u32 v255, v255, v66, 3                           ; d64700ff 020e85ff
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[36:37], v70, s[24:27], 0 offen            ; e0540000 80462446
	buffer_load_b64 v[38:39], v255, s[24:27], 0 offen           ; e0540000 804626ff
	v_add_nc_u32_e32 v73, s29, v73                              ; 4a92921d
	v_cmp_gt_u32_e64 s23, 64, v250                              ; d44c0017 0003f4c0
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_lshrrev_b32_e32 v255, 2, v73                              ; 33fe9282
	v_and_b32_e32 v73, 3, v73                                   ; 36929283
	v_mul_lo_u32 v255, v255, s18                                ; d72c00ff 000025ff
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v77, v255, v77, 2                            ; d647004d 020a9bff
	v_add_lshl_u32 v255, v255, v75, 2                           ; d64700ff 020a97ff
	v_add_lshl_u32 v77, v77, v73, 3                             ; d647004d 020e934d
	v_add_lshl_u32 v255, v255, v73, 3                           ; d64700ff 020e93ff
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[40:41], v77, s[24:27], 0 offen            ; e0540000 8046284d
	buffer_load_b64 v[42:43], v255, s[24:27], 0 offen           ; e0540000 80462aff
	v_cmp_gt_u32_e64 s28, 64, v248                              ; d44c001c 0003f0c0
	v_add_nc_u32_e32 v81, s29, v81                              ; 4aa2a21d
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_lshrrev_b32_e32 v255, 2, v81                              ; 33fea282
	v_and_b32_e32 v81, 3, v81                                   ; 36a2a283
	v_mul_lo_u32 v255, v255, s18                                ; d72c00ff 000025ff
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v85, v255, v85, 2                            ; d6470055 020aabff
	v_add_lshl_u32 v255, v255, v83, 2                           ; d64700ff 020aa7ff
	v_add_lshl_u32 v85, v85, v81, 3                             ; d6470055 020ea355
	v_add_lshl_u32 v255, v255, v81, 3                           ; d64700ff 020ea3ff
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[44:45], v85, s[24:27], 0 offen            ; e0540000 80462c55
	buffer_load_b64 v[46:47], v255, s[24:27], 0 offen           ; e0540000 80462eff
	v_add_nc_u32_e32 v89, s29, v89                              ; 4ab2b21d
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_lshrrev_b32_e32 v255, 2, v89                              ; 33feb282
	v_and_b32_e32 v89, 3, v89                                   ; 36b2b283
	v_mul_lo_u32 v255, v255, s18                                ; d72c00ff 000025ff
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v93, v255, v93, 2                            ; d647005d 020abbff
	v_add_lshl_u32 v255, v255, v91, 2                           ; d64700ff 020ab7ff
	v_add_lshl_u32 v93, v93, v89, 3                             ; d647005d 020eb35d
	v_add_lshl_u32 v255, v255, v89, 3                           ; d64700ff 020eb3ff
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[52:53], v93, s[24:27], 0 offen            ; e0540000 8046345d
	buffer_load_b64 v[54:55], v255, s[24:27], 0 offen           ; e0540000 804636ff
	v_cndmask_b32_e64 v254, 0, v148, s70                        ; d50100fe 011b2880
	s_and_b32 s21, vcc_lo, s21                                  ; 8b15156a
	s_and_b32 s22, vcc_lo, s22                                  ; 8b16166a
	s_and_b32 s23, vcc_lo, s23                                  ; 8b17176a
	s_and_b32 s28, vcc_lo, s28                                  ; 8b1c1c6a
	v_mov_b32_e32 v66, v175                                     ; 7e8403af
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[56:63], v[112:119], v[192:199] ; cc4040c0 1f02e138
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[56:63], v[120:127], v[128:135] ; cc404080 1e02f138
	s_waitcnt vmcnt(35) lgkmcnt(4)                              ; bf898c47
	v_dual_mov_b32 v173, v213 :: v_dual_and_b32 v56, v78, v84   ; ca2401d5 ad38a94e
	s_waitcnt vmcnt(34) lgkmcnt(0)                              ; bf898807
	v_dual_mov_b32 v175, v247 :: v_dual_and_b32 v58, v86, v215  ; ca2401f7 af3baf56
	v_and_b32_e32 v59, v87, v241                                ; 3677e357
	v_cndmask_b32_e64 v255, 0, v148, s73                        ; d50100ff 01272880
	v_cndmask_b32_e64 v1, 0, v148, s72                          ; d5010001 01232880
	v_cndmask_b32_e64 v3, 0, v148, s76                          ; d5010003 01332880
	v_cndmask_b32_e64 v32, 0, v148, s75                         ; d5010020 012f2880
	v_cndmask_b32_e64 v34, 0, v148, s78                         ; d5010022 013b2880
	v_cndmask_b32_e64 v64, 0, v148, s77                         ; d5010040 01372880
	v_lshl_or_b32 v243, v243, 16, v254                          ; d65600f3 07f921f3
	v_and_b32_e32 v57, v79, v66                                 ; 3672854f
	v_wmma_f32_16x16x16_f16 v[200:207], v[104:111], v[112:119], v[200:207] ; cc4040c8 1f22e168
	v_wmma_f32_16x16x16_f16 v[24:31], v[104:111], v[120:127], v[24:31] ; cc404018 1c62f168
	v_wmma_f32_16x16x16_f16 v[192:199], v[136:143], v[160:167], v[192:199] ; cc4040c0 1f034188
	v_lshl_or_b32 v255, v255, 16, v1                            ; d65600ff 040521ff
	v_lshl_or_b32 v3, v3, 16, v32                               ; d6560003 04812103
	v_lshl_or_b32 v34, v34, 16, v64                             ; d6560022 05012122
	v_wmma_f32_16x16x16_f16 v[128:135], v[136:143], v[168:175], v[128:135] ; cc404080 1e035188
	v_wmma_f32_16x16x16_f16 v[200:207], v[152:159], v[160:167], v[200:207] ; cc4040c8 1f234198
	v_wmma_f32_16x16x16_f16 v[24:31], v[152:159], v[168:175], v[24:31] ; cc404018 1c635198
	ds_store_b128 v2, v[56:59] offset:2560                      ; db7c0a00 00003802
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v56, v94, v243                                ; 3671e75e
	v_and_b32_e32 v57, v95, v255                                ; 3673ff5f
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v58, v100, v3                                 ; 36740764
	v_and_b32_e32 v59, v101, v34                                ; 36764565
	ds_store_b128 v35, v[56:59] offset:2560                     ; db7c0a00 00003823
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v65, v[184:187] offset:9728                   ; db7c2600 0000b841
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v33, v[188:191] offset:9728                   ; db7c2600 0000bc21
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v80, v[216:219] offset:9728                   ; db7c2600 0000d850
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v88, v[220:223] offset:9728                   ; db7c2600 0000dc58
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[56:57], v235 offset:2560                      ; d9d80a00 380000eb
	ds_load_b64 v[58:59], v235 offset:2568                      ; d9d80a08 3a0000eb
	ds_load_b64 v[60:61], v235 offset:2576                      ; d9d80a10 3c0000eb
	ds_load_b64 v[62:63], v235 offset:2584                      ; d9d80a18 3e0000eb
	ds_load_b64 v[72:73], v235 offset:3840                      ; d9d80f00 480000eb
	ds_load_b64 v[74:75], v235 offset:3848                      ; d9d80f08 4a0000eb
	ds_load_b64 v[76:77], v235 offset:3856                      ; d9d80f10 4c0000eb
	ds_load_b64 v[78:79], v235 offset:3864                      ; d9d80f18 4e0000eb
	ds_load_u16_d16 v96, v237 offset:9728                       ; da982600 600000ed
	ds_load_u16_d16_hi v96, v237 offset:9872                    ; da9c2690 600000ed
	ds_load_u16_d16 v97, v237 offset:10016                      ; da982720 610000ed
	ds_load_u16_d16_hi v97, v237 offset:10160                   ; da9c27b0 610000ed
	ds_load_u16_d16 v98, v237 offset:10304                      ; da982840 620000ed
	ds_load_u16_d16_hi v98, v237 offset:10448                   ; da9c28d0 620000ed
	ds_load_u16_d16 v99, v237 offset:10592                      ; da982960 630000ed
	ds_load_u16_d16_hi v99, v237 offset:10736                   ; da9c29f0 630000ed
	ds_load_u16_d16 v100, v237 offset:10880                     ; da982a80 640000ed
	ds_load_u16_d16_hi v100, v237 offset:11024                  ; da9c2b10 640000ed
	ds_load_u16_d16 v101, v237 offset:11168                     ; da982ba0 650000ed
	ds_load_u16_d16_hi v101, v237 offset:11312                  ; da9c2c30 650000ed
	ds_load_u16_d16 v102, v237 offset:11456                     ; da982cc0 660000ed
	ds_load_u16_d16_hi v102, v237 offset:11600                  ; da9c2d50 660000ed
	ds_load_u16_d16 v103, v237 offset:11744                     ; da982de0 670000ed
	ds_load_u16_d16_hi v103, v237 offset:11888                  ; da9c2e70 670000ed
	ds_load_u16_d16 v104, v236 offset:9728                      ; da982600 680000ec
	ds_load_u16_d16_hi v104, v236 offset:9872                   ; da9c2690 680000ec
	ds_load_u16_d16 v105, v236 offset:10016                     ; da982720 690000ec
	ds_load_u16_d16_hi v105, v236 offset:10160                  ; da9c27b0 690000ec
	ds_load_u16_d16 v106, v236 offset:10304                     ; da982840 6a0000ec
	ds_load_u16_d16_hi v106, v236 offset:10448                  ; da9c28d0 6a0000ec
	ds_load_u16_d16 v107, v236 offset:10592                     ; da982960 6b0000ec
	ds_load_u16_d16_hi v107, v236 offset:10736                  ; da9c29f0 6b0000ec
	ds_load_u16_d16 v108, v236 offset:10880                     ; da982a80 6c0000ec
	ds_load_u16_d16_hi v108, v236 offset:11024                  ; da9c2b10 6c0000ec
	ds_load_u16_d16 v109, v236 offset:11168                     ; da982ba0 6d0000ec
	ds_load_u16_d16_hi v109, v236 offset:11312                  ; da9c2c30 6d0000ec
	ds_load_u16_d16 v110, v236 offset:11456                     ; da982cc0 6e0000ec
	ds_load_u16_d16_hi v110, v236 offset:11600                  ; da9c2d50 6e0000ec
	ds_load_u16_d16 v111, v236 offset:11744                     ; da982de0 6f0000ec
	ds_load_u16_d16_hi v111, v236 offset:11888                  ; da9c2e70 6f0000ec
	ds_load_b64 v[112:113], v235 offset:2592                    ; d9d80a20 700000eb
	ds_load_b64 v[114:115], v235 offset:2600                    ; d9d80a28 720000eb
	ds_load_b64 v[116:117], v235 offset:2608                    ; d9d80a30 740000eb
	ds_load_b64 v[118:119], v235 offset:2616                    ; d9d80a38 760000eb
	ds_load_b64 v[120:121], v235 offset:3872                    ; d9d80f20 780000eb
	ds_load_b64 v[122:123], v235 offset:3880                    ; d9d80f28 7a0000eb
	ds_load_b64 v[124:125], v235 offset:3888                    ; d9d80f30 7c0000eb
	ds_load_b64 v[126:127], v235 offset:3896                    ; d9d80f38 7e0000eb
	ds_load_u16_d16 v136, v237 offset:12032                     ; da982f00 880000ed
	ds_load_u16_d16_hi v136, v237 offset:12176                  ; da9c2f90 880000ed
	ds_load_u16_d16 v137, v237 offset:12320                     ; da983020 890000ed
	ds_load_u16_d16_hi v137, v237 offset:12464                  ; da9c30b0 890000ed
	ds_load_u16_d16 v138, v237 offset:12608                     ; da983140 8a0000ed
	ds_load_u16_d16_hi v138, v237 offset:12752                  ; da9c31d0 8a0000ed
	ds_load_u16_d16 v139, v237 offset:12896                     ; da983260 8b0000ed
	ds_load_u16_d16_hi v139, v237 offset:13040                  ; da9c32f0 8b0000ed
	ds_load_u16_d16 v140, v237 offset:13184                     ; da983380 8c0000ed
	ds_load_u16_d16_hi v140, v237 offset:13328                  ; da9c3410 8c0000ed
	ds_load_u16_d16 v141, v237 offset:13472                     ; da9834a0 8d0000ed
	ds_load_u16_d16_hi v141, v237 offset:13616                  ; da9c3530 8d0000ed
	ds_load_u16_d16 v142, v237 offset:13760                     ; da9835c0 8e0000ed
	ds_load_u16_d16_hi v142, v237 offset:13904                  ; da9c3650 8e0000ed
	ds_load_u16_d16 v143, v237 offset:14048                     ; da9836e0 8f0000ed
	ds_load_u16_d16_hi v143, v237 offset:14192                  ; da9c3770 8f0000ed
	ds_load_u16_d16 v152, v236 offset:12032                     ; da982f00 980000ec
	ds_load_u16_d16_hi v152, v236 offset:12176                  ; da9c2f90 980000ec
	ds_load_u16_d16 v153, v236 offset:12320                     ; da983020 990000ec
	ds_load_u16_d16_hi v153, v236 offset:12464                  ; da9c30b0 990000ec
	ds_load_u16_d16 v154, v236 offset:12608                     ; da983140 9a0000ec
	ds_load_u16_d16_hi v154, v236 offset:12752                  ; da9c31d0 9a0000ec
	ds_load_u16_d16 v155, v236 offset:12896                     ; da983260 9b0000ec
	ds_load_u16_d16_hi v155, v236 offset:13040                  ; da9c32f0 9b0000ec
	ds_load_u16_d16 v156, v236 offset:13184                     ; da983380 9c0000ec
	ds_load_u16_d16_hi v156, v236 offset:13328                  ; da9c3410 9c0000ec
	ds_load_u16_d16 v157, v236 offset:13472                     ; da9834a0 9d0000ec
	ds_load_u16_d16_hi v157, v236 offset:13616                  ; da9c3530 9d0000ec
	ds_load_u16_d16 v158, v236 offset:13760                     ; da9835c0 9e0000ec
	ds_load_u16_d16_hi v158, v236 offset:13904                  ; da9c3650 9e0000ec
	ds_load_u16_d16 v159, v236 offset:14048                     ; da9836e0 9f0000ec
	ds_load_u16_d16_hi v159, v236 offset:14192                  ; da9c3770 9f0000ec
	v_cndmask_b32_e64 v67, 0, v148, s82                         ; d5010043 014b2880
	v_cndmask_b32_e64 v68, 0, v148, s81                         ; d5010044 01472880
	v_cndmask_b32_e64 v69, 0, v148, s84                         ; d5010045 01532880
	v_cndmask_b32_e64 v70, 0, v148, s83                         ; d5010046 014f2880
	v_cndmask_b32_e64 v71, 0, v148, s87                         ; d5010047 015f2880
	v_cndmask_b32_e64 v81, 0, v148, s86                         ; d5010051 015b2880
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[56:63], v[96:103], v[192:199] ; cc4040c0 1f02c138
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[56:63], v[104:111], v[128:135] ; cc404080 1e02d138
	v_cndmask_b32_e64 v82, 0, v148, s89                         ; d5010052 01672880
	v_cndmask_b32_e64 v83, 0, v148, s88                         ; d5010053 01632880
	v_cndmask_b32_e64 v84, 0, v148, s92                         ; d5010054 01732880
	v_cndmask_b32_e64 v85, 0, v148, s91                         ; d5010055 016f2880
	v_cndmask_b32_e64 v86, 0, v148, s94                         ; d5010056 017b2880
	v_lshl_or_b32 v67, v67, 16, v68                             ; d6560043 05112143
	v_lshl_or_b32 v69, v69, 16, v70                             ; d6560045 05192145
	v_lshl_or_b32 v71, v71, 16, v81                             ; d6560047 05452147
	v_cndmask_b32_e64 v87, 0, v148, s93                         ; d5010057 01772880
	v_cndmask_b32_e64 v89, 0, v148, s98                         ; d5010059 018b2880
	v_cndmask_b32_e64 v90, 0, v148, s97                         ; d501005a 01872880
	v_cndmask_b32_e64 v91, 0, v148, s101                        ; d501005b 01972880
	v_cndmask_b32_e64 v92, 0, v148, s100                        ; d501005c 01932880
	v_lshl_or_b32 v82, v82, 16, v83                             ; d6560052 054d2152
	v_wmma_f32_16x16x16_f16 v[200:207], v[72:79], v[96:103], v[200:207] ; cc4040c8 1f22c148
	v_wmma_f32_16x16x16_f16 v[24:31], v[72:79], v[104:111], v[24:31] ; cc404018 1c62d148
	v_lshl_or_b32 v84, v84, 16, v85                             ; d6560054 05552154
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[192:199], v[112:119], v[136:143], v[192:199] ; cc4040c0 1f031170
	s_waitcnt vmcnt(23)                                         ; bf895ff7
	v_and_b32_e32 v56, v6, v67                                  ; 36708706
	v_and_b32_e32 v57, v7, v69                                  ; 36728b07
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	v_and_b32_e32 v58, v8, v71                                  ; 36748f08
	v_lshl_or_b32 v86, v86, 16, v87                             ; d6560056 055d2156
	v_lshl_or_b32 v89, v89, 16, v90                             ; d6560059 05692159
	v_lshl_or_b32 v91, v91, 16, v92                             ; d656005b 0571215b
	v_and_b32_e32 v59, v9, v82                                  ; 3676a509
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[112:119], v[152:159], v[128:135] ; cc404080 1e033170
	v_wmma_f32_16x16x16_f16 v[200:207], v[120:127], v[136:143], v[200:207] ; cc4040c8 1f231178
	v_wmma_f32_16x16x16_f16 v[24:31], v[120:127], v[152:159], v[24:31] ; cc404018 1c633178
	ds_store_b128 v2, v[56:59]                                  ; db7c0000 00003802
	s_waitcnt vmcnt(21)                                         ; bf8957f7
	v_and_b32_e32 v56, v12, v84                                 ; 3670a90c
	v_and_b32_e32 v57, v13, v86                                 ; 3672ad0d
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	v_and_b32_e32 v58, v14, v89                                 ; 3674b30e
	v_and_b32_e32 v59, v15, v91                                 ; 3676b70f
	ds_store_b128 v35, v[56:59]                                 ; db7c0000 00003823
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v65, v[20:23] offset:5120                     ; db7c1400 00001441
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v33, v[48:51] offset:5120                     ; db7c1400 00003021
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v80, v[144:147] offset:5120                   ; db7c1400 00009050
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v88, v[180:183] offset:5120                   ; db7c1400 0000b458
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[56:57], v235                                  ; d9d80000 380000eb
	ds_load_b64 v[58:59], v235 offset:8                         ; d9d80008 3a0000eb
	ds_load_b64 v[60:61], v235 offset:16                        ; d9d80010 3c0000eb
	ds_load_b64 v[62:63], v235 offset:24                        ; d9d80018 3e0000eb
	ds_load_b64 v[72:73], v235 offset:1280                      ; d9d80500 480000eb
	ds_load_b64 v[74:75], v235 offset:1288                      ; d9d80508 4a0000eb
	ds_load_b64 v[76:77], v235 offset:1296                      ; d9d80510 4c0000eb
	ds_load_b64 v[78:79], v235 offset:1304                      ; d9d80518 4e0000eb
	ds_load_u16_d16 v96, v237 offset:5120                       ; da981400 600000ed
	ds_load_u16_d16_hi v96, v237 offset:5264                    ; da9c1490 600000ed
	ds_load_u16_d16 v97, v237 offset:5408                       ; da981520 610000ed
	ds_load_u16_d16_hi v97, v237 offset:5552                    ; da9c15b0 610000ed
	ds_load_u16_d16 v98, v237 offset:5696                       ; da981640 620000ed
	ds_load_u16_d16_hi v98, v237 offset:5840                    ; da9c16d0 620000ed
	ds_load_u16_d16 v99, v237 offset:5984                       ; da981760 630000ed
	ds_load_u16_d16_hi v99, v237 offset:6128                    ; da9c17f0 630000ed
	ds_load_u16_d16 v100, v237 offset:6272                      ; da981880 640000ed
	ds_load_u16_d16_hi v100, v237 offset:6416                   ; da9c1910 640000ed
	ds_load_u16_d16 v101, v237 offset:6560                      ; da9819a0 650000ed
	ds_load_u16_d16_hi v101, v237 offset:6704                   ; da9c1a30 650000ed
	ds_load_u16_d16 v102, v237 offset:6848                      ; da981ac0 660000ed
	ds_load_u16_d16_hi v102, v237 offset:6992                   ; da9c1b50 660000ed
	ds_load_u16_d16 v103, v237 offset:7136                      ; da981be0 670000ed
	ds_load_u16_d16_hi v103, v237 offset:7280                   ; da9c1c70 670000ed
	ds_load_u16_d16 v104, v236 offset:5120                      ; da981400 680000ec
	ds_load_u16_d16_hi v104, v236 offset:5264                   ; da9c1490 680000ec
	ds_load_u16_d16 v105, v236 offset:5408                      ; da981520 690000ec
	ds_load_u16_d16_hi v105, v236 offset:5552                   ; da9c15b0 690000ec
	ds_load_u16_d16 v106, v236 offset:5696                      ; da981640 6a0000ec
	ds_load_u16_d16_hi v106, v236 offset:5840                   ; da9c16d0 6a0000ec
	ds_load_u16_d16 v107, v236 offset:5984                      ; da981760 6b0000ec
	ds_load_u16_d16_hi v107, v236 offset:6128                   ; da9c17f0 6b0000ec
	ds_load_u16_d16 v108, v236 offset:6272                      ; da981880 6c0000ec
	ds_load_u16_d16_hi v108, v236 offset:6416                   ; da9c1910 6c0000ec
	ds_load_u16_d16 v109, v236 offset:6560                      ; da9819a0 6d0000ec
	ds_load_u16_d16_hi v109, v236 offset:6704                   ; da9c1a30 6d0000ec
	ds_load_u16_d16 v110, v236 offset:6848                      ; da981ac0 6e0000ec
	ds_load_u16_d16_hi v110, v236 offset:6992                   ; da9c1b50 6e0000ec
	ds_load_u16_d16 v111, v236 offset:7136                      ; da981be0 6f0000ec
	ds_load_u16_d16_hi v111, v236 offset:7280                   ; da9c1c70 6f0000ec
	ds_load_b64 v[112:113], v235 offset:32                      ; d9d80020 700000eb
	ds_load_b64 v[114:115], v235 offset:40                      ; d9d80028 720000eb
	ds_load_b64 v[116:117], v235 offset:48                      ; d9d80030 740000eb
	ds_load_b64 v[118:119], v235 offset:56                      ; d9d80038 760000eb
	ds_load_b64 v[120:121], v235 offset:1312                    ; d9d80520 780000eb
	ds_load_b64 v[122:123], v235 offset:1320                    ; d9d80528 7a0000eb
	ds_load_b64 v[124:125], v235 offset:1328                    ; d9d80530 7c0000eb
	ds_load_b64 v[126:127], v235 offset:1336                    ; d9d80538 7e0000eb
	ds_load_u16_d16 v136, v237 offset:7424                      ; da981d00 880000ed
	ds_load_u16_d16_hi v136, v237 offset:7568                   ; da9c1d90 880000ed
	ds_load_u16_d16 v137, v237 offset:7712                      ; da981e20 890000ed
	ds_load_u16_d16_hi v137, v237 offset:7856                   ; da9c1eb0 890000ed
	ds_load_u16_d16 v138, v237 offset:8000                      ; da981f40 8a0000ed
	ds_load_u16_d16_hi v138, v237 offset:8144                   ; da9c1fd0 8a0000ed
	ds_load_u16_d16 v139, v237 offset:8288                      ; da982060 8b0000ed
	ds_load_u16_d16_hi v139, v237 offset:8432                   ; da9c20f0 8b0000ed
	ds_load_u16_d16 v140, v237 offset:8576                      ; da982180 8c0000ed
	ds_load_u16_d16_hi v140, v237 offset:8720                   ; da9c2210 8c0000ed
	ds_load_u16_d16 v141, v237 offset:8864                      ; da9822a0 8d0000ed
	ds_load_u16_d16_hi v141, v237 offset:9008                   ; da9c2330 8d0000ed
	ds_load_u16_d16 v142, v237 offset:9152                      ; da9823c0 8e0000ed
	ds_load_u16_d16_hi v142, v237 offset:9296                   ; da9c2450 8e0000ed
	ds_load_u16_d16 v143, v237 offset:9440                      ; da9824e0 8f0000ed
	ds_load_u16_d16_hi v143, v237 offset:9584                   ; da9c2570 8f0000ed
	ds_load_u16_d16 v152, v236 offset:7424                      ; da981d00 980000ec
	ds_load_u16_d16_hi v152, v236 offset:7568                   ; da9c1d90 980000ec
	ds_load_u16_d16 v153, v236 offset:7712                      ; da981e20 990000ec
	ds_load_u16_d16_hi v153, v236 offset:7856                   ; da9c1eb0 990000ec
	ds_load_u16_d16 v154, v236 offset:8000                      ; da981f40 9a0000ec
	ds_load_u16_d16_hi v154, v236 offset:8144                   ; da9c1fd0 9a0000ec
	ds_load_u16_d16 v155, v236 offset:8288                      ; da982060 9b0000ec
	ds_load_u16_d16_hi v155, v236 offset:8432                   ; da9c20f0 9b0000ec
	ds_load_u16_d16 v156, v236 offset:8576                      ; da982180 9c0000ec
	ds_load_u16_d16_hi v156, v236 offset:8720                   ; da9c2210 9c0000ec
	ds_load_u16_d16 v157, v236 offset:8864                      ; da9822a0 9d0000ec
	ds_load_u16_d16_hi v157, v236 offset:9008                   ; da9c2330 9d0000ec
	ds_load_u16_d16 v158, v236 offset:9152                      ; da9823c0 9e0000ec
	ds_load_u16_d16_hi v158, v236 offset:9296                   ; da9c2450 9e0000ec
	ds_load_u16_d16 v159, v236 offset:9440                      ; da9824e0 9f0000ec
	ds_load_u16_d16_hi v159, v236 offset:9584                   ; da9c2570 9f0000ec
	v_cndmask_b32_e64 v93, 0, v148, s104                        ; d501005d 01a32880
	v_cndmask_b32_e64 v94, 0, v148, s103                        ; d501005e 019f2880
	v_cndmask_b32_e64 v95, 0, v148, vcc_hi                      ; d501005f 01af2880
	v_cndmask_b32_e64 v144, 0, v148, s105                       ; d5010090 01a72880
	v_cndmask_b32_e64 v145, 0, v148, s4                         ; d5010091 00132880
	v_cndmask_b32_e64 v146, 0, v148, s1                         ; d5010092 00072880
	v_cndmask_b32_e64 v147, 0, v148, s6                         ; d5010093 001b2880
	v_cndmask_b32_e64 v149, 0, v148, s5                         ; d5010095 00172880
	v_cndmask_b32_e64 v150, 0, v148, s15                        ; d5010096 003f2880
	v_cndmask_b32_e64 v151, 0, v148, s14                        ; d5010097 003b2880
	v_cndmask_b32_e64 v160, 0, v148, s20                        ; d50100a0 00532880
	v_cndmask_b32_e64 v161, 0, v148, s19                        ; d50100a1 004f2880
	v_lshl_or_b32 v93, v93, 16, v94                             ; d656005d 0579215d
	v_cndmask_b32_e64 v162, 0, v148, s22                        ; d50100a2 005b2880
	v_cndmask_b32_e64 v163, 0, v148, s21                        ; d50100a3 00572880
	v_lshl_or_b32 v95, v95, 16, v144                            ; d656005f 0641215f
	v_cndmask_b32_e64 v164, 0, v148, s28                        ; d50100a4 00732880
	v_cndmask_b32_e64 v148, 0, v148, s23                        ; d5010094 005f2880
	v_lshl_or_b32 v145, v145, 16, v146                          ; d6560091 06492191
	v_lshl_or_b32 v147, v147, 16, v149                          ; d6560093 06552193
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[56:63], v[96:103], v[192:199] ; cc4040c0 1f02c138
	v_wmma_f32_16x16x16_f16 v[200:207], v[72:79], v[96:103], v[200:207] ; cc4040c8 1f22c148
	v_lshl_or_b32 v150, v150, 16, v151                          ; d6560096 065d2196
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[56:63], v[104:111], v[128:135] ; cc404080 1e02d138
	v_wmma_f32_16x16x16_f16 v[24:31], v[72:79], v[104:111], v[24:31] ; cc404018 1c62d148
	v_lshl_or_b32 v160, v160, 16, v161                          ; d65600a0 068521a0
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v12, v16, v93                                 ; 3618bb10
	v_lshl_or_b32 v162, v162, 16, v163                          ; d65600a2 068d21a2
	v_and_b32_e32 v13, v17, v95                                 ; 361abf11
	v_lshl_or_b32 v164, v164, 16, v148                          ; d65600a4 065121a4
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v14, v4, v145                                 ; 361d2304
	v_and_b32_e32 v15, v5, v147                                 ; 361f2705
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[192:199], v[112:119], v[136:143], v[192:199] ; cc4040c0 1f031170
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v4, v10, v150                                 ; 36092d0a
	v_wmma_f32_16x16x16_f16 v[200:207], v[120:127], v[136:143], v[200:207] ; cc4040c8 1f231178
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[112:119], v[152:159], v[128:135] ; cc404080 1e033170
	v_and_b32_e32 v5, v11, v160                                 ; 360b410b
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v6, v18, v162                                 ; 360d4512
	v_and_b32_e32 v7, v19, v164                                 ; 360f4913
	v_wmma_f32_16x16x16_f16 v[24:31], v[120:127], v[152:159], v[24:31] ; cc404018 1c633178
	ds_store_b128 v2, v[12:15] offset:2560                      ; db7c0a00 00000c02
	ds_store_b128 v35, v[4:7] offset:2560                       ; db7c0a00 00000423
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v65, v[36:39] offset:9728                     ; db7c2600 00002441
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v33, v[40:43] offset:9728                     ; db7c2600 00002821
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v80, v[44:47] offset:9728                     ; db7c2600 00002c50
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v88, v[52:55] offset:9728                     ; db7c2600 00003458
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v235 offset:2560                        ; d9d80a00 080000eb
	ds_load_b64 v[10:11], v235 offset:2568                      ; d9d80a08 0a0000eb
	ds_load_b64 v[12:13], v235 offset:2576                      ; d9d80a10 0c0000eb
	ds_load_b64 v[14:15], v235 offset:2584                      ; d9d80a18 0e0000eb
	ds_load_b64 v[16:17], v235 offset:3840                      ; d9d80f00 100000eb
	ds_load_b64 v[18:19], v235 offset:3848                      ; d9d80f08 120000eb
	ds_load_b64 v[20:21], v235 offset:3856                      ; d9d80f10 140000eb
	ds_load_b64 v[22:23], v235 offset:3864                      ; d9d80f18 160000eb
	ds_load_u16_d16 v32, v237 offset:9728                       ; da982600 200000ed
	ds_load_u16_d16_hi v32, v237 offset:9872                    ; da9c2690 200000ed
	ds_load_u16_d16 v33, v237 offset:10016                      ; da982720 210000ed
	ds_load_u16_d16_hi v33, v237 offset:10160                   ; da9c27b0 210000ed
	ds_load_u16_d16 v34, v237 offset:10304                      ; da982840 220000ed
	ds_load_u16_d16_hi v34, v237 offset:10448                   ; da9c28d0 220000ed
	ds_load_u16_d16 v35, v237 offset:10592                      ; da982960 230000ed
	ds_load_u16_d16_hi v35, v237 offset:10736                   ; da9c29f0 230000ed
	ds_load_u16_d16 v36, v237 offset:10880                      ; da982a80 240000ed
	ds_load_u16_d16_hi v36, v237 offset:11024                   ; da9c2b10 240000ed
	ds_load_u16_d16 v37, v237 offset:11168                      ; da982ba0 250000ed
	ds_load_u16_d16_hi v37, v237 offset:11312                   ; da9c2c30 250000ed
	ds_load_u16_d16 v38, v237 offset:11456                      ; da982cc0 260000ed
	ds_load_u16_d16_hi v38, v237 offset:11600                   ; da9c2d50 260000ed
	ds_load_u16_d16 v39, v237 offset:11744                      ; da982de0 270000ed
	ds_load_u16_d16_hi v39, v237 offset:11888                   ; da9c2e70 270000ed
	ds_load_u16_d16 v40, v236 offset:9728                       ; da982600 280000ec
	ds_load_u16_d16_hi v40, v236 offset:9872                    ; da9c2690 280000ec
	ds_load_u16_d16 v41, v236 offset:10016                      ; da982720 290000ec
	ds_load_u16_d16_hi v41, v236 offset:10160                   ; da9c27b0 290000ec
	ds_load_u16_d16 v42, v236 offset:10304                      ; da982840 2a0000ec
	ds_load_u16_d16_hi v42, v236 offset:10448                   ; da9c28d0 2a0000ec
	ds_load_u16_d16 v43, v236 offset:10592                      ; da982960 2b0000ec
	ds_load_u16_d16_hi v43, v236 offset:10736                   ; da9c29f0 2b0000ec
	ds_load_u16_d16 v44, v236 offset:10880                      ; da982a80 2c0000ec
	ds_load_u16_d16_hi v44, v236 offset:11024                   ; da9c2b10 2c0000ec
	ds_load_u16_d16 v45, v236 offset:11168                      ; da982ba0 2d0000ec
	ds_load_u16_d16_hi v45, v236 offset:11312                   ; da9c2c30 2d0000ec
	ds_load_u16_d16 v46, v236 offset:11456                      ; da982cc0 2e0000ec
	ds_load_u16_d16_hi v46, v236 offset:11600                   ; da9c2d50 2e0000ec
	ds_load_u16_d16 v47, v236 offset:11744                      ; da982de0 2f0000ec
	ds_load_u16_d16_hi v47, v236 offset:11888                   ; da9c2e70 2f0000ec
	ds_load_b64 v[48:49], v235 offset:2592                      ; d9d80a20 300000eb
	ds_load_b64 v[50:51], v235 offset:2600                      ; d9d80a28 320000eb
	ds_load_b64 v[52:53], v235 offset:2608                      ; d9d80a30 340000eb
	ds_load_b64 v[54:55], v235 offset:2616                      ; d9d80a38 360000eb
	ds_load_b64 v[56:57], v235 offset:3872                      ; d9d80f20 380000eb
	ds_load_b64 v[58:59], v235 offset:3880                      ; d9d80f28 3a0000eb
	ds_load_b64 v[60:61], v235 offset:3888                      ; d9d80f30 3c0000eb
	ds_load_b64 v[62:63], v235 offset:3896                      ; d9d80f38 3e0000eb
	ds_load_u16_d16 v64, v237 offset:12032                      ; da982f00 400000ed
	ds_load_u16_d16_hi v64, v237 offset:12176                   ; da9c2f90 400000ed
	ds_load_u16_d16 v65, v237 offset:12320                      ; da983020 410000ed
	ds_load_u16_d16_hi v65, v237 offset:12464                   ; da9c30b0 410000ed
	ds_load_u16_d16 v66, v237 offset:12608                      ; da983140 420000ed
	ds_load_u16_d16_hi v66, v237 offset:12752                   ; da9c31d0 420000ed
	ds_load_u16_d16 v67, v237 offset:12896                      ; da983260 430000ed
	ds_load_u16_d16_hi v67, v237 offset:13040                   ; da9c32f0 430000ed
	ds_load_u16_d16 v68, v237 offset:13184                      ; da983380 440000ed
	ds_load_u16_d16_hi v68, v237 offset:13328                   ; da9c3410 440000ed
	ds_load_u16_d16 v69, v237 offset:13472                      ; da9834a0 450000ed
	ds_load_u16_d16_hi v69, v237 offset:13616                   ; da9c3530 450000ed
	ds_load_u16_d16 v70, v237 offset:13760                      ; da9835c0 460000ed
	ds_load_u16_d16_hi v70, v237 offset:13904                   ; da9c3650 460000ed
	ds_load_u16_d16 v71, v237 offset:14048                      ; da9836e0 470000ed
	ds_load_u16_d16_hi v71, v237 offset:14192                   ; da9c3770 470000ed
	ds_load_u16_d16 v72, v236 offset:12032                      ; da982f00 480000ec
	ds_load_u16_d16_hi v72, v236 offset:12176                   ; da9c2f90 480000ec
	ds_load_u16_d16 v73, v236 offset:12320                      ; da983020 490000ec
	ds_load_u16_d16_hi v73, v236 offset:12464                   ; da9c30b0 490000ec
	ds_load_u16_d16 v74, v236 offset:12608                      ; da983140 4a0000ec
	ds_load_u16_d16_hi v74, v236 offset:12752                   ; da9c31d0 4a0000ec
	ds_load_u16_d16 v75, v236 offset:12896                      ; da983260 4b0000ec
	ds_load_u16_d16_hi v75, v236 offset:13040                   ; da9c32f0 4b0000ec
	ds_load_u16_d16 v76, v236 offset:13184                      ; da983380 4c0000ec
	ds_load_u16_d16_hi v76, v236 offset:13328                   ; da9c3410 4c0000ec
	ds_load_u16_d16 v77, v236 offset:13472                      ; da9834a0 4d0000ec
	ds_load_u16_d16_hi v77, v236 offset:13616                   ; da9c3530 4d0000ec
	ds_load_u16_d16 v78, v236 offset:13760                      ; da9835c0 4e0000ec
	ds_load_u16_d16_hi v78, v236 offset:13904                   ; da9c3650 4e0000ec
	ds_load_u16_d16 v79, v236 offset:14048                      ; da9836e0 4f0000ec
	ds_load_u16_d16_hi v79, v236 offset:14192                   ; da9c3770 4f0000ec
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[192:199], v[8:15], v[32:39], v[192:199] ; cc4040c0 1f024108
	v_wmma_f32_16x16x16_f16 v[200:207], v[16:23], v[32:39], v[200:207] ; cc4040c8 1f224110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v233, -16, v233                               ; 37d3d2d0
	v_lshlrev_b32_e32 v234, 2, v234                             ; 31d5d482
	s_lshl_b32 s96, s96, 10                                     ; 84608a60
	v_wmma_f32_16x16x16_f16 v[128:135], v[8:15], v[40:47], v[128:135] ; cc404080 1e025108
	v_wmma_f32_16x16x16_f16 v[24:31], v[16:23], v[40:47], v[24:31] ; cc404018 1c625110
	s_add_u32 s30, s96, s13                                     ; 801e0d60
	v_lshlrev_b32_e32 v166, 4, v233                             ; 314dd284
	v_wmma_f32_16x16x16_f16 v[192:199], v[48:55], v[64:71], v[192:199] ; cc4040c0 1f028130
	s_lshr_b32 s30, s30, 2                                      ; 851e821e
	s_add_u32 s31, s96, s99                                     ; 801f6360
	v_wmma_f32_16x16x16_f16 v[200:207], v[56:63], v[64:71], v[200:207] ; cc4040c8 1f228138
	v_lshl_add_u32 v167, s30, 4, v166                           ; d64600a7 0699081e
	v_add_lshl_u32 v165, s30, v233, 4                           ; d64700a5 0213d21e
	s_lshr_b32 s31, s31, 2                                      ; 851f821f
	s_addk_i32 s96, 0x400                                       ; b7e00400
	v_lshl_add_u32 v169, s31, 4, v166                           ; d64600a9 0699081f
	v_add_lshl_u32 v168, s31, v233, 4                           ; d64700a8 0213d21f
	s_add_u32 s13, s96, s13                                     ; 800d0d60
	v_add_nc_u32_e32 v167, v167, v234                           ; 4b4fd5a7
	v_add_nc_u32_e32 v165, v165, v234                           ; 4b4bd5a5
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_add_nc_u32_e32 v169, v169, v234                           ; 4b53d5a9
	v_add_nc_u32_e32 v168, v168, v234                           ; 4b51d5a8
	v_add_lshl_u32 v170, s13, v233, 4                           ; d64700aa 0213d20d
	s_add_u32 s96, s96, s99                                     ; 80606360
	v_wmma_f32_16x16x16_f16 v[128:135], v[48:55], v[72:79], v[128:135] ; cc404080 1e029130
	v_wmma_f32_16x16x16_f16 v[24:31], v[56:63], v[72:79], v[24:31] ; cc404018 1c629138
	v_lshl_add_u32 v171, s13, 4, v166                           ; d64600ab 0699080d
	s_lshr_b32 s96, s96, 2                                      ; 85608260
	v_add_nc_u32_e32 v170, v170, v234                           ; 4b55d5aa
	v_add_lshl_u32 v233, s96, v233, 4                           ; d64700e9 0213d260
	v_lshl_add_u32 v166, s96, 4, v166                           ; d64600a6 06990860
	v_add_nc_u32_e32 v171, v171, v234                           ; 4b57d5ab
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_add_nc_u32_e32 v233, v233, v234                           ; 4bd3d5e9
	v_add_nc_u32_e32 v166, v166, v234                           ; 4b4dd5a6
	ds_store_2addr_stride64_b32 v165, v192, v193 offset1:2      ; d83c0200 00c1c0a5
	ds_store_2addr_stride64_b32 v167, v194, v195 offset0:4 offset1:6 ; d83c0604 00c3c2a7
	ds_store_2addr_stride64_b32 v167, v196, v197 offset0:8 offset1:10 ; d83c0a08 00c5c4a7
	ds_store_2addr_stride64_b32 v167, v198, v199 offset0:12 offset1:14 ; d83c0e0c 00c7c6a7
	ds_store_2addr_stride64_b32 v168, v128, v129 offset1:2      ; d83c0200 008180a8
	ds_store_2addr_stride64_b32 v169, v130, v131 offset0:4 offset1:6 ; d83c0604 008382a9
	ds_store_2addr_stride64_b32 v169, v132, v133 offset0:8 offset1:10 ; d83c0a08 008584a9
	ds_store_2addr_stride64_b32 v169, v134, v135 offset0:12 offset1:14 ; d83c0e0c 008786a9
	ds_store_2addr_stride64_b32 v170, v200, v201 offset1:2      ; d83c0200 00c9c8aa
	ds_store_2addr_stride64_b32 v171, v202, v203 offset0:4 offset1:6 ; d83c0604 00cbcaab
	ds_store_2addr_stride64_b32 v171, v204, v205 offset0:8 offset1:10 ; d83c0a08 00cdccab
	ds_store_2addr_stride64_b32 v171, v206, v207 offset0:12 offset1:14 ; d83c0e0c 00cfceab
	ds_store_2addr_stride64_b32 v233, v24, v25 offset1:2        ; d83c0200 001918e9
	ds_store_2addr_stride64_b32 v166, v26, v27 offset0:4 offset1:6 ; d83c0604 001b1aa6
	ds_store_2addr_stride64_b32 v166, v28, v29 offset0:8 offset1:10 ; d83c0a08 001d1ca6
	ds_store_2addr_stride64_b32 v166, v30, v31 offset0:12 offset1:14 ; d83c0e0c 001f1ea6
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
