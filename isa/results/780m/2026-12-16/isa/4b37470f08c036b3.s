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
	s_cbranch_scc0 BB16                                         ; bfa105c7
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
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870151
	v_min_u32_e32 v3, s1, v3                                    ; 26060601
	v_lshrrev_b32_e32 v1, 5, v1                                 ; 32020285
	s_waitcnt_depctr 0xfff                                      ; bf880fff
	v_mul_f32_e32 v4, 0x4f7ffffe, v4                            ; 100808ff 4f7ffffe
	v_lshlrev_b32_e32 v11, 1, v1                                ; 30160281
	v_cvt_u32_f32_e32 v4, v4                                    ; 7e080f04
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_readfirstlane_b32 s7, v4                                  ; 7e0e0504
	s_mul_i32 s12, s16, s7                                      ; 960c0710
	s_mov_b32 s15, 0xcccccccd                                   ; be8f00ff cccccccd
	s_sub_i32 s12, 0, s12                                       ; 818c0c80
	v_mul_hi_u32 v12, v11, s15                                  ; d72d000c 00001f0b
	s_mul_hi_u32 s12, s7, s12                                   ; 968c0c07
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_add_u32 s7, s7, s12                                       ; 80070c07
	v_mul_hi_u32 v5, v3, s7                                     ; d72d0005 00000f03
	v_lshrrev_b32_e32 v12, 3, v12                               ; 32181883
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c1
	v_mul_lo_u32 v13, 10, v12                                   ; d72c000d 0002188a
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	v_sub_nc_u32_e32 v13, v11, v13                              ; 4c1a1b0b
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870112
	v_lshlrev_b32_e32 v15, 2, v13                               ; 301e1a82
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_add_nc_u32_e32 v16, 1, v15                                ; 4a201e81
	v_cmp_gt_u32_e64 s19, 40, v15                               ; d44c0013 00021ea8
	v_add_nc_u32_e32 v17, 2, v15                                ; 4a221e82
	v_add_nc_u32_e32 v15, 3, v15                                ; 4a1e1e83
	v_cndmask_b32_e32 v5, v5, v9, vcc_lo                        ; 020a1305
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	v_cmp_eq_i32_e32 vcc_lo, 0, v12                             ; 7c841880
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_cmp_gt_u32_e64 s20, 40, v16                               ; d44c0014 000220a8
	v_cmp_gt_u32_e64 s21, 40, v17                               ; d44c0015 000222a8
	v_cmp_gt_u32_e64 s22, 40, v15                               ; d44c0016 00021ea8
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_add_nc_u32_e32 v14, v5, v12                               ; 4a1c1905
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e64 s23, s8, v3                                ; d44c0017 00020608
	v_cmp_gt_u32_e64 s28, s9, v14                               ; d44c001c 00021c09
	s_and_b32 s28, s28, s23                                     ; 8b1c171c
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 vcc_lo, s28, vcc_lo                               ; 8b6a6a1c
	v_dual_cndmask_b32 v20, 0, v13 :: v_dual_add_nc_u32 v21, 1, v11 ; ca601a80 14141681
	s_and_b32 s19, vcc_lo, s19                                  ; 8b13136a
	s_and_b32 s20, vcc_lo, s20                                  ; 8b14146a
	s_and_b32 s21, vcc_lo, s21                                  ; 8b15156a
	s_and_b32 s22, vcc_lo, s22                                  ; 8b16166a
	v_mul_hi_u32 v22, v21, s15                                  ; d72d0016 00001f15
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v22, 3, v22                               ; 322c2c83
	v_add_nc_u32_e32 v24, v5, v22                               ; 4a302d05
	v_mul_lo_u32 v23, 10, v22                                   ; d72c0017 00022c8a
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_sub_nc_u32_e32 v21, v21, v23                              ; 4c2a2f15
	v_lshlrev_b32_e32 v25, 2, v21                               ; 30322a82
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_dual_cndmask_b32 v18, 0, v3 :: v_dual_add_nc_u32 v27, 2, v25 ; ca600680 121a3282
	v_cmp_gt_u32_e64 s30, 40, v25                               ; d44c001e 000232a8
	v_dual_cndmask_b32 v19, 0, v14 :: v_dual_add_nc_u32 v26, 1, v25 ; ca601c80 131a3281
	v_cmp_gt_u32_e32 vcc_lo, s9, v24                            ; 7c983009
	s_and_b32 s29, vcc_lo, s23                                  ; 8b1d176a
	v_cmp_eq_i32_e32 vcc_lo, 0, v22                             ; 7c842c80
	s_and_b32 vcc_lo, s29, vcc_lo                               ; 8b6a6a1d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v28, 0, v3 :: v_dual_add_nc_u32 v25, 3, v25 ; ca600680 1c183283
	v_dual_cndmask_b32 v30, 0, v21 :: v_dual_cndmask_b32 v29, 0, v24 ; ca522a80 1e1c3080
	s_clause 0x1                                                ; bf850001
	image_load v[6:7], v[18:20], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080612
	image_load v[8:9], v[28:30], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008081c
	v_add_nc_u32_e32 v31, 64, v0                                ; 4a3e00c0
	v_cmp_gt_u32_e64 s40, 40, v27                               ; d44c0028 000236a8
	v_cmp_gt_u32_e64 s31, 40, v26                               ; d44c001f 000234a8
	s_and_b32 s30, vcc_lo, s30                                  ; 8b1e1e6a
	v_cmp_gt_u32_e64 s41, 40, v25                               ; d44c0029 000232a8
	v_min_u32_e32 v32, 0x7f, v31                                ; 26403eff 0000007f
	s_and_b32 s31, vcc_lo, s31                                  ; 8b1f1f6a
	s_and_b32 s40, vcc_lo, s40                                  ; 8b28286a
	s_and_b32 s41, vcc_lo, s41                                  ; 8b29296a
	v_and_b32_e32 v33, 31, v32                                  ; 3642409f
	v_lshrrev_b32_e32 v32, 5, v32                               ; 32404085
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v34, s11, v33                              ; 4a44420b
	v_min_u32_e32 v34, s1, v34                                  ; 26444401
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v35, v34, s7                                   ; d72d0023 00000f22
	v_mul_lo_u32 v36, v35, s16                                  ; d72c0024 00002123
	v_add_nc_u32_e32 v39, 1, v35                                ; 4a4e4681
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_sub_nc_u32_e32 v34, v34, v36                              ; 4c444922
	v_subrev_nc_u32_e32 v37, s16, v34                           ; 4e4a4410
	v_cmp_le_u32_e32 vcc_lo, s16, v34                           ; 7c964410
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_dual_cndmask_b32 v34, v34, v37 :: v_dual_lshlrev_b32 v41, 1, v32 ; ca624b22 22284081
	v_cndmask_b32_e32 v35, v35, v39, vcc_lo                     ; 02464f23
	v_mul_hi_u32 v42, v41, s15                                  ; d72d002a 00001f29
	v_cmp_le_u32_e64 s42, s16, v34                              ; d44b002a 00024410
	v_add_nc_u32_e32 v51, 1, v41                                ; 4a665281
	v_subrev_nc_u32_e32 v38, s16, v34                           ; 4e4c4410
	v_add_nc_u32_e32 v40, 1, v35                                ; 4a504681
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c3
	v_mul_hi_u32 v52, v51, s15                                  ; d72d0034 00001f33
	v_lshrrev_b32_e32 v42, 3, v42                               ; 32545483
	v_cndmask_b32_e64 v34, v34, v38, s42                        ; d5010022 00aa4d22
	v_cndmask_b32_e64 v35, v35, v40, s42                        ; d5010023 00aa5123
	v_mul_lo_u32 v43, 10, v42                                   ; d72c002b 0002548a
	v_mul_lo_u32 v34, v34, s4                                   ; d72c0022 00000922
	v_mul_lo_u32 v35, v35, s0                                   ; d72c0023 00000123
	v_lshrrev_b32_e32 v52, 3, v52                               ; 32686883
	v_sub_nc_u32_e32 v43, v41, v43                              ; 4c565729
	v_subrev_nc_u32_e32 v34, s6, v34                            ; 4e444406
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_4) ; bf870253
	v_mul_lo_u32 v53, 10, v52                                   ; d72c0035 0002688a
	v_lshlrev_b32_e32 v45, 2, v43                               ; 305a5682
	v_subrev_nc_u32_e32 v35, s5, v35                            ; 4e464605
	v_cmp_gt_u32_e32 vcc_lo, s8, v34                            ; 7c984408
	v_cmp_eq_i32_e64 s44, 0, v42                                ; d442002c 00025480
	v_add_nc_u32_e32 v46, 1, v45                                ; 4a5c5a81
	v_cmp_gt_u32_e64 s45, 40, v45                               ; d44c002d 00025aa8
	v_add_nc_u32_e32 v47, 2, v45                                ; 4a5e5a82
	v_add_nc_u32_e32 v45, 3, v45                                ; 4a5a5a83
	v_add_nc_u32_e32 v44, v35, v42                              ; 4a585523
	v_add_nc_u32_e32 v54, v35, v52                              ; 4a6c6923
	v_sub_nc_u32_e32 v51, v51, v53                              ; 4c666b33
	v_cmp_gt_u32_e64 s46, 40, v46                               ; d44c002e 00025ca8
	v_cmp_gt_u32_e64 s47, 40, v47                               ; d44c002f 00025ea8
	v_cmp_gt_u32_e64 s48, 40, v45                               ; d44c0030 00025aa8
	v_cmp_gt_u32_e64 s43, s9, v44                               ; d44c002b 00025809
	v_cmp_gt_u32_e64 s49, s9, v54                               ; d44c0031 00026c09
	v_cmp_eq_i32_e64 s50, 0, v52                                ; d4420032 00026880
	v_lshlrev_b32_e32 v55, 2, v51                               ; 306e6682
	s_and_b32 s43, s43, vcc_lo                                  ; 8b2b6a2b
	v_add_nc_u32_e32 v57, 2, v55                                ; 4a726e82
	v_cmp_gt_u32_e64 s51, 40, v55                               ; d44c0033 00026ea8
	s_and_b32 s43, s43, s44                                     ; 8b2b2c2b
	v_add_nc_u32_e32 v56, 1, v55                                ; 4a706e81
	v_add_nc_u32_e32 v55, 3, v55                                ; 4a6e6e83
	v_cndmask_b32_e64 v49, 0, v44, s43                          ; d5010031 00ae5880
	v_cndmask_b32_e64 v48, 0, v34, s43                          ; d5010030 00ae4480
	s_and_b32 s45, s43, s45                                     ; 8b2d2d2b
	s_and_b32 s46, s43, s46                                     ; 8b2e2e2b
	s_and_b32 s47, s43, s47                                     ; 8b2f2f2b
	s_and_b32 s48, s43, s48                                     ; 8b30302b
	s_and_b32 s49, s49, vcc_lo                                  ; 8b316a31
	v_cndmask_b32_e64 v50, 0, v43, s43                          ; d5010032 00ae5680
	s_and_b32 s49, s49, s50                                     ; 8b313231
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v58, 0, v34, s49                          ; d501003a 00c64480
	v_cndmask_b32_e64 v59, 0, v54, s49                          ; d501003b 00c66c80
	v_cndmask_b32_e64 v60, 0, v51, s49                          ; d501003c 00c66680
	s_clause 0x1                                                ; bf850001
	image_load v[12:13], v[48:50], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080c30
	image_load v[14:15], v[58:60], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080e3a
	v_cmp_gt_u32_e64 s53, 40, v57                               ; d44c0035 000272a8
	v_cmp_gt_u32_e64 s52, 40, v56                               ; d44c0034 000270a8
	v_cmp_gt_u32_e64 s54, 40, v55                               ; d44c0036 00026ea8
	s_movk_i32 s55, 0xff                                        ; b03700ff
	s_and_b32 s51, s49, s51                                     ; 8b333331
	v_add_nc_u32_e32 v76, 0x80, v0                              ; 4a9800ff 00000080
	v_min_u32_e32 v31, s55, v31                                 ; 263e3e37
	v_min_u32_e32 v61, s55, v0                                  ; 267a0037
	s_and_b32 s52, s49, s52                                     ; 8b343431
	s_and_b32 s53, s49, s53                                     ; 8b353531
	s_and_b32 s54, s49, s54                                     ; 8b363631
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_and_b32_e32 v70, 3, v31                                   ; 368c3e83
	v_lshrrev_b32_e32 v69, 5, v31                               ; 328a3e85
	v_bfe_u32 v31, v31, 2, 3                                    ; d610001f 020d051f
	v_min_u32_e32 v76, s55, v76                                 ; 26989837
	v_lshrrev_b32_e32 v62, 5, v61                               ; 327c7a85
	v_and_b32_e32 v63, 3, v61                                   ; 367e7a83
	v_bfe_u32 v61, v61, 2, 3                                    ; d610003d 020d053d
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	v_and_b32_e32 v78, 3, v76                                   ; 369c9883
	v_lshrrev_b32_e32 v77, 5, v76                               ; 329a9885
	v_bfe_u32 v76, v76, 2, 3                                    ; d610004c 020d054c
	v_lshl_add_u32 v71, v31, 1, s10                             ; d6460047 0029031f
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_lshl_add_u32 v62, v62, 2, v63                             ; d646003e 04fd053e
	v_lshl_add_u32 v64, v61, 1, s10                             ; d6460040 0029033d
	s_add_u32 s56, s18, -1                                      ; 8038c112
	v_lshl_add_u32 v79, v76, 1, s10                             ; d646004f 0029034c
	v_lshl_add_u32 v69, v69, 2, v70                             ; d6460045 05190545
	v_min_u32_e32 v73, s56, v71                                 ; 26928e38
	v_add_nc_u32_e32 v71, 1, v71                                ; 4a8e8e81
	v_add_nc_u32_e32 v84, 0xc0, v0                              ; 4aa800ff 000000c0
	v_lshrrev_b32_e32 v65, 2, v62                               ; 32827c82
	v_and_b32_e32 v67, 3, v62                                   ; 36867c83
	v_min_u32_e32 v66, s56, v64                                 ; 26848038
	v_add_nc_u32_e32 v64, 1, v64                                ; 4a808081
	v_min_u32_e32 v81, s56, v79                                 ; 26a29e38
	v_add_nc_u32_e32 v79, 1, v79                                ; 4a9e9e81
	v_and_b32_e32 v74, 3, v69                                   ; 36948a83
	v_lshrrev_b32_e32 v72, 2, v69                               ; 32908a82
	v_min_u32_e32 v71, s56, v71                                 ; 268e8e38
	v_min_u32_e32 v84, s55, v84                                 ; 26a8a837
	v_mul_lo_u32 v65, v65, s18                                  ; d72c0041 00002541
	v_min_u32_e32 v64, s56, v64                                 ; 26808038
	v_mul_lo_u32 v72, v72, s18                                  ; d72c0048 00002548
	v_lshrrev_b32_e32 v85, 5, v84                               ; 32aaa885
	v_lshl_add_u32 v77, v77, 2, v78                             ; d646004d 0539054d
	v_and_b32_e32 v86, 3, v84                                   ; 36aca883
	v_bfe_u32 v84, v84, 2, 3                                    ; d6100054 020d0554
	v_add_lshl_u32 v68, v65, v66, 2                             ; d6470044 020a8541
	v_add_lshl_u32 v65, v65, v64, 2                             ; d6470041 020a8141
	v_and_b32_e32 v82, 3, v77                                   ; 36a49a83
	v_lshrrev_b32_e32 v80, 2, v77                               ; 32a09a82
	v_min_u32_e32 v79, s56, v79                                 ; 269e9e38
	v_lshl_add_u32 v85, v85, 2, v86                             ; d6460055 05590555
	v_add_lshl_u32 v75, v72, v73, 2                             ; d647004b 020a9348
	v_add_lshl_u32 v72, v72, v71, 2                             ; d6470048 020a8f48
	v_lshl_add_u32 v87, v84, 1, s10                             ; d6460057 00290354
	v_add_lshl_u32 v68, v68, v67, 3                             ; d6470044 020e8744
	v_add_lshl_u32 v65, v65, v67, 3                             ; d6470041 020e8741
	v_mul_lo_u32 v80, v80, s18                                  ; d72c0050 00002550
	v_lshrrev_b32_e32 v88, 2, v85                               ; 32b0aa82
	v_and_b32_e32 v90, 3, v85                                   ; 36b4aa83
	v_add_lshl_u32 v75, v75, v74, 3                             ; d647004b 020e954b
	v_add_lshl_u32 v72, v72, v74, 3                             ; d6470048 020e9548
	v_min_u32_e32 v89, s56, v87                                 ; 26b2ae38
	v_add_nc_u32_e32 v87, 1, v87                                ; 4aaeae81
	v_mul_lo_u32 v88, v88, s18                                  ; d72c0058 00002558
	v_add_lshl_u32 v83, v80, v81, 2                             ; d6470053 020aa350
	v_add_lshl_u32 v80, v80, v79, 2                             ; d6470050 020a9f50
	v_min_u32_e32 v87, s56, v87                                 ; 26aeae38
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_2) ; bf870143
	v_add_lshl_u32 v83, v83, v82, 3                             ; d6470053 020ea553
	v_add_lshl_u32 v80, v80, v82, 3                             ; d6470050 020ea550
	v_add_lshl_u32 v91, v88, v89, 2                             ; d647005b 020ab358
	v_add_lshl_u32 v88, v88, v87, 2                             ; d6470058 020aaf58
	v_add_lshl_u32 v91, v91, v90, 3                             ; d647005b 020eb55b
	v_add_lshl_u32 v88, v88, v90, 3                             ; d6470058 020eb558
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[16:17], v68, s[24:27], 0 offen            ; e0540000 80461044
	buffer_load_b64 v[18:19], v65, s[24:27], 0 offen            ; e0540000 80461241
	buffer_load_b64 v[20:21], v75, s[24:27], 0 offen            ; e0540000 8046144b
	buffer_load_b64 v[22:23], v72, s[24:27], 0 offen            ; e0540000 80461648
	buffer_load_b64 v[24:25], v83, s[24:27], 0 offen            ; e0540000 80461853
	buffer_load_b64 v[26:27], v80, s[24:27], 0 offen            ; e0540000 80461a50
	buffer_load_b64 v[36:37], v91, s[24:27], 0 offen            ; e0540000 8046245b
	buffer_load_b64 v[38:39], v88, s[24:27], 0 offen            ; e0540000 80462658
	v_add_nc_u32_e32 v92, 8, v11                                ; 4ab81688
	v_add_nc_u32_e32 v11, 9, v11                                ; 4a161689
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c2
	v_mul_hi_u32 v93, v92, s15                                  ; d72d005d 00001f5c
	v_mul_hi_u32 v102, v11, s15                                 ; d72d0066 00001f0b
	v_lshrrev_b32_e32 v93, 3, v93                               ; 32baba83
	v_add_nc_u32_e32 v110, 8, v41                               ; 4adc5288
	v_lshrrev_b32_e32 v102, 3, v102                             ; 32cccc83
	v_add_nc_u32_e32 v95, v5, v93                               ; 4abebb05
	v_mul_lo_u32 v94, 10, v93                                   ; d72c005e 0002ba8a
	v_cmp_eq_i32_e64 s58, 0, v93                                ; d442003a 0002ba80
	v_add_nc_u32_e32 v5, v5, v102                               ; 4a0acd05
	v_mul_lo_u32 v103, 10, v102                                 ; d72c0067 0002cc8a
	v_cmp_gt_u32_e64 s57, s9, v95                               ; d44c0039 0002be09
	v_mul_hi_u32 v111, v110, s15                                ; d72d006f 00001f6e
	v_sub_nc_u32_e32 v92, v92, v94                              ; 4cb8bd5c
	s_and_b32 s57, s57, s23                                     ; 8b391739
	v_sub_nc_u32_e32 v11, v11, v103                             ; 4c16cf0b
	s_and_b32 s57, s57, s58                                     ; 8b393a39
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_lshlrev_b32_e32 v96, 2, v92                               ; 30c0b882
	v_lshrrev_b32_e32 v111, 3, v111                             ; 32dede83
	v_lshlrev_b32_e32 v104, 2, v11                              ; 30d01682
	v_cndmask_b32_e64 v99, 0, v3, s57                           ; d5010063 00e60680
	v_cndmask_b32_e64 v100, 0, v95, s57                         ; d5010064 00e6be80
	v_cndmask_b32_e64 v101, 0, v92, s57                         ; d5010065 00e6b880
	v_add_nc_u32_e32 v98, 2, v96                                ; 4ac4c082
	v_cmp_gt_u32_e64 s59, 40, v96                               ; d44c003b 0002c0a8
	v_add_nc_u32_e32 v97, 1, v96                                ; 4ac2c081
	v_add_nc_u32_e32 v96, 3, v96                                ; 4ac0c083
	v_mul_lo_u32 v112, 10, v111                                 ; d72c0070 0002de8a
	v_add_nc_u32_e32 v113, v35, v111                            ; 4ae2df23
	v_add_nc_u32_e32 v106, 2, v104                              ; 4ad4d082
	v_add_nc_u32_e32 v105, 1, v104                              ; 4ad2d081
	v_cmp_gt_u32_e64 s65, 40, v104                              ; d44c0041 0002d0a8
	v_add_nc_u32_e32 v104, 3, v104                              ; 4ad0d083
	v_cmp_gt_u32_e64 s61, 40, v98                               ; d44c003d 0002c4a8
	s_and_b32 s59, s57, s59                                     ; 8b3b3b39
	v_cmp_gt_u32_e64 s60, 40, v97                               ; d44c003c 0002c2a8
	v_add_nc_u32_e32 v41, 9, v41                                ; 4a525289
	v_cmp_gt_u32_e64 s62, 40, v96                               ; d44c003e 0002c0a8
	v_cmp_gt_u32_e64 s63, s9, v5                                ; d44c003f 00020a09
	v_cmp_eq_i32_e64 s64, 0, v102                               ; d4420040 0002cc80
	v_sub_nc_u32_e32 v110, v110, v112                           ; 4cdce16e
	v_cmp_gt_u32_e64 s66, 40, v105                              ; d44c0042 0002d2a8
	v_cmp_gt_u32_e64 s67, 40, v106                              ; d44c0043 0002d4a8
	s_and_b32 s60, s57, s60                                     ; 8b3c3c39
	s_and_b32 s61, s57, s61                                     ; 8b3d3d39
	v_mul_hi_u32 v120, v41, s15                                 ; d72d0078 00001f29
	s_and_b32 s62, s57, s62                                     ; 8b3e3e39
	s_and_b32 s63, s63, s23                                     ; 8b3f173f
	v_cmp_gt_u32_e64 s68, 40, v104                              ; d44c0044 0002d0a8
	v_lshlrev_b32_e32 v114, 2, v110                             ; 30e4dc82
	s_and_b32 s63, s63, s64                                     ; 8b3f403f
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v107, 0, v3, s63                          ; d501006b 00fe0680
	v_cndmask_b32_e64 v109, 0, v11, s63                         ; d501006d 00fe1680
	s_and_b32 s65, s63, s65                                     ; 8b41413f
	s_and_b32 s66, s63, s66                                     ; 8b42423f
	v_cndmask_b32_e64 v108, 0, v5, s63                          ; d501006c 00fe0a80
	s_and_b32 s67, s63, s67                                     ; 8b43433f
	v_lshrrev_b32_e32 v120, 3, v120                             ; 32f0f083
	s_and_b32 s68, s63, s68                                     ; 8b44443f
	v_add_nc_u32_e32 v115, 1, v114                              ; 4ae6e481
	v_add_nc_u32_e32 v116, 2, v114                              ; 4ae8e482
	v_cmp_gt_u32_e64 s71, 40, v114                              ; d44c0047 0002e4a8
	v_add_nc_u32_e32 v114, 3, v114                              ; 4ae4e483
	v_cmp_gt_u32_e64 s69, s9, v113                              ; d44c0045 0002e209
	v_cmp_eq_i32_e64 s70, 0, v111                               ; d4420046 0002de80
	v_add_nc_u32_e32 v35, v35, v120                             ; 4a46f123
	v_mul_lo_u32 v121, 10, v120                                 ; d72c0079 0002f08a
	v_cmp_gt_u32_e64 s72, 40, v115                              ; d44c0048 0002e6a8
	v_cmp_gt_u32_e64 s73, 40, v116                              ; d44c0049 0002e8a8
	v_cmp_gt_u32_e64 s74, 40, v114                              ; d44c004a 0002e4a8
	s_and_b32 s69, s69, vcc_lo                                  ; 8b456a45
	v_cmp_gt_u32_e64 s9, s9, v35                                ; d44c0009 00024609
	s_and_b32 s69, s69, s70                                     ; 8b454645
	v_sub_nc_u32_e32 v41, v41, v121                             ; 4c52f329
	s_and_b32 s71, s69, s71                                     ; 8b474745
	v_cndmask_b32_e64 v117, 0, v34, s69                         ; d5010075 01164480
	v_cndmask_b32_e64 v118, 0, v113, s69                        ; d5010076 0116e280
	v_cndmask_b32_e64 v119, 0, v110, s69                        ; d5010077 0116dc80
	s_and_b32 s72, s69, s72                                     ; 8b484845
	s_and_b32 s73, s69, s73                                     ; 8b494945
	s_and_b32 s74, s69, s74                                     ; 8b4a4a45
	s_and_b32 s9, s9, vcc_lo                                    ; 8b096a09
	v_cmp_eq_i32_e32 vcc_lo, 0, v120                            ; 7c84f080
	v_lshlrev_b32_e32 v122, 2, v41                              ; 30f45282
	s_and_b32 vcc_lo, s9, vcc_lo                                ; 8b6a6a09
	v_add_nc_u32_e32 v123, 1, v122                              ; 4af6f481
	v_add_nc_u32_e32 v124, 2, v122                              ; 4af8f482
	v_cndmask_b32_e32 v125, 0, v34, vcc_lo                      ; 02fa4480
	v_dual_cndmask_b32 v127, 0, v41 :: v_dual_cndmask_b32 v126, 0, v35 ; ca525280 7f7e4680
	s_clause 0x3                                                ; bf850003
	image_load v[4:5], v[99:101], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080463
	image_load v[10:11], v[107:109], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080a6b
	image_load v[28:29], v[117:119], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081c75
	image_load v[34:35], v[125:127], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008227d
	v_cmp_gt_u32_e64 s75, 40, v122                              ; d44c004b 0002f4a8
	v_add_nc_u32_e32 v122, 3, v122                              ; 4af4f483
	v_mad_u32_u24 v61, 9, v62, v61                              ; d60b003d 04f67c89
	v_add_nc_u32_e32 v62, 32, v62                               ; 4a7c7ca0
	v_mad_u32_u24 v31, 9, v69, v31                              ; d60b001f 047e8a89
	v_add_nc_u32_e32 v69, 32, v69                               ; 4a8a8aa0
	v_cmp_gt_u32_e64 s76, 40, v123                              ; d44c004c 0002f6a8
	v_cmp_gt_u32_e64 s77, 40, v124                              ; d44c004d 0002f8a8
	v_mad_u32_u24 v76, 9, v77, v76                              ; d60b004c 05329a89
	v_add_nc_u32_e32 v77, 32, v77                               ; 4a9a9aa0
	s_and_b32 s75, vcc_lo, s75                                  ; 8b4b4b6a
	v_mad_u32_u24 v84, 9, v85, v84                              ; d60b0054 0552aa89
	v_cmp_gt_u32_e64 s78, 40, v122                              ; d44c004e 0002f4a8
	v_add_nc_u32_e32 v85, 32, v85                               ; 4aaaaaa0
	v_lshrrev_b32_e32 v128, 2, v62                              ; 33007c82
	v_and_b32_e32 v62, 3, v62                                   ; 367c7c83
	v_lshrrev_b32_e32 v129, 2, v69                              ; 33028a82
	v_and_b32_e32 v69, 3, v69                                   ; 368a8a83
	s_and_b32 s76, vcc_lo, s76                                  ; 8b4c4c6a
	s_and_b32 s77, vcc_lo, s77                                  ; 8b4d4d6a
	v_lshrrev_b32_e32 v130, 2, v77                              ; 33049a82
	v_and_b32_e32 v77, 3, v77                                   ; 369a9a83
	s_and_b32 s78, vcc_lo, s78                                  ; 8b4e4e6a
	v_lshrrev_b32_e32 v131, 2, v85                              ; 3306aa82
	v_and_b32_e32 v85, 3, v85                                   ; 36aaaa83
	v_mul_lo_u32 v128, v128, s18                                ; d72c0080 00002580
	v_mul_lo_u32 v129, v129, s18                                ; d72c0081 00002581
	v_mul_lo_u32 v130, v130, s18                                ; d72c0082 00002582
	v_mul_lo_u32 v131, v131, s18                                ; d72c0083 00002583
	v_add_lshl_u32 v66, v128, v66, 2                            ; d6470042 020a8580
	v_add_lshl_u32 v128, v128, v64, 2                           ; d6470080 020a8180
	v_add_lshl_u32 v73, v129, v73, 2                            ; d6470049 020a9381
	v_add_lshl_u32 v129, v129, v71, 2                           ; d6470081 020a8f81
	v_add_lshl_u32 v81, v130, v81, 2                            ; d6470051 020aa382
	v_add_lshl_u32 v130, v130, v79, 2                           ; d6470082 020a9f82
	v_add_lshl_u32 v66, v66, v62, 3                             ; d6470042 020e7d42
	v_add_lshl_u32 v128, v128, v62, 3                           ; d6470080 020e7d80
	v_add_lshl_u32 v73, v73, v69, 3                             ; d6470049 020e8b49
	v_add_lshl_u32 v89, v131, v89, 2                            ; d6470059 020ab383
	v_add_lshl_u32 v131, v131, v87, 2                           ; d6470083 020aaf83
	v_add_lshl_u32 v129, v129, v69, 3                           ; d6470081 020e8b81
	v_add_lshl_u32 v81, v81, v77, 3                             ; d6470051 020e9b51
	v_add_lshl_u32 v130, v130, v77, 3                           ; d6470082 020e9b82
	v_add_lshl_u32 v89, v89, v85, 3                             ; d6470059 020eab59
	v_add_lshl_u32 v131, v131, v85, 3                           ; d6470083 020eab83
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[40:41], v66, s[24:27], 0 offen            ; e0540000 80462842
	buffer_load_b64 v[42:43], v128, s[24:27], 0 offen           ; e0540000 80462a80
	buffer_load_b64 v[44:45], v73, s[24:27], 0 offen            ; e0540000 80462c49
	buffer_load_b64 v[46:47], v129, s[24:27], 0 offen           ; e0540000 80462e81
	buffer_load_b64 v[48:49], v81, s[24:27], 0 offen            ; e0540000 80463051
	buffer_load_b64 v[50:51], v130, s[24:27], 0 offen           ; e0540000 80463282
	buffer_load_b64 v[52:53], v89, s[24:27], 0 offen            ; e0540000 80463459
	buffer_load_b64 v[54:55], v131, s[24:27], 0 offen           ; e0540000 80463683
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v33, 5, v33, v32                              ; d60b0021 04824285
	v_lshlrev_b32_e32 v61, 4, v61                               ; 307a7a84
	v_dual_mov_b32 v132, 0xffff :: v_dual_lshlrev_b32 v31, 4, v31 ; ca2200ff 841e3e84 0000ffff
	v_lshlrev_b32_e32 v76, 4, v76                               ; 30989884
	v_lshlrev_b32_e32 v84, 4, v84                               ; 30a8a884
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v33, 4, v33                               ; 30424284
	v_cndmask_b32_e64 v136, 0, v132, s21                        ; d5010088 00570880
	v_cndmask_b32_e64 v139, 0, v132, s41                        ; d501008b 00a70880
	v_cndmask_b32_e64 v137, 0, v132, s31                        ; d5010089 007f0880
	v_cndmask_b32_e64 v135, 0, v132, s22                        ; d5010087 005b0880
	v_cndmask_b32_e64 v134, 0, v132, s19                        ; d5010086 004f0880
	v_cndmask_b32_e64 v133, 0, v132, s20                        ; d5010085 00530880
	v_cndmask_b32_e64 v138, 0, v132, s30                        ; d501008a 007b0880
	v_cndmask_b32_e64 v140, 0, v132, s40                        ; d501008c 00a30880
	v_cndmask_b32_e64 v141, 0, v132, s46                        ; d501008d 00bb0880
	v_cndmask_b32_e64 v142, 0, v132, s45                        ; d501008e 00b70880
	v_cndmask_b32_e64 v143, 0, v132, s48                        ; d501008f 00c30880
	v_cndmask_b32_e64 v144, 0, v132, s47                        ; d5010090 00bf0880
	v_cndmask_b32_e64 v145, 0, v132, s52                        ; d5010091 00d30880
	v_cndmask_b32_e64 v146, 0, v132, s51                        ; d5010092 00cf0880
	v_lshl_or_b32 v135, v135, 16, v136                          ; d6560087 06212187
	v_cndmask_b32_e64 v147, 0, v132, s54                        ; d5010093 00db0880
	v_cndmask_b32_e64 v148, 0, v132, s53                        ; d5010094 00d70880
	v_lshl_or_b32 v133, v133, 16, v134                          ; d6560085 06192185
	v_lshl_or_b32 v137, v137, 16, v138                          ; d6560089 06292189
	v_lshl_or_b32 v139, v139, 16, v140                          ; d656008b 0631218b
	v_cndmask_b32_e64 v149, 0, v132, s60                        ; d5010095 00f30880
	v_cndmask_b32_e64 v150, 0, v132, s59                        ; d5010096 00ef0880
	v_lshl_or_b32 v141, v141, 16, v142                          ; d656008d 0639218d
	v_cndmask_b32_e64 v151, 0, v132, s62                        ; d5010097 00fb0880
	v_cndmask_b32_e64 v152, 0, v132, s61                        ; d5010098 00f70880
	v_lshl_or_b32 v143, v143, 16, v144                          ; d656008f 0641218f
	v_lshl_or_b32 v145, v145, 16, v146                          ; d6560091 06492191
	s_waitcnt vmcnt(23)                                         ; bf895ff7
	v_and_b32_e32 v57, v7, v135                                 ; 36730f07
	v_lshl_or_b32 v147, v147, 16, v148                          ; d6560093 06512193
	v_and_b32_e32 v56, v6, v133                                 ; 36710b06
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	v_and_b32_e32 v58, v8, v137                                 ; 36751308
	v_and_b32_e32 v59, v9, v139                                 ; 36771709
	v_lshl_or_b32 v149, v149, 16, v150                          ; d6560095 06592195
	ds_store_b128 v2, v[56:59]                                  ; db7c0000 00003802
	v_cndmask_b32_e64 v153, 0, v132, s66                        ; d5010099 010b0880
	v_cndmask_b32_e64 v154, 0, v132, s65                        ; d501009a 01070880
	v_cndmask_b32_e64 v155, 0, v132, s68                        ; d501009b 01130880
	s_waitcnt vmcnt(21)                                         ; bf8957f7
	v_and_b32_e32 v56, v12, v141                                ; 36711b0c
	v_cndmask_b32_e64 v156, 0, v132, s67                        ; d501009c 010f0880
	v_lshl_or_b32 v151, v151, 16, v152                          ; d6560097 06612197
	v_cndmask_b32_e64 v157, 0, v132, s72                        ; d501009d 01230880
	v_and_b32_e32 v57, v13, v143                                ; 36731f0d
	v_cndmask_b32_e64 v158, 0, v132, s71                        ; d501009e 011f0880
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	v_and_b32_e32 v58, v14, v145                                ; 3675230e
	v_cndmask_b32_e64 v159, 0, v132, s74                        ; d501009f 012b0880
	v_and_b32_e32 v59, v15, v147                                ; 3677270f
	v_cndmask_b32_e64 v160, 0, v132, s73                        ; d50100a0 01270880
	v_cndmask_b32_e64 v161, 0, v132, s76                        ; d50100a1 01330880
	v_cndmask_b32_e64 v162, 0, v132, s75                        ; d50100a2 012f0880
	v_cndmask_b32_e64 v163, 0, v132, s78                        ; d50100a3 013b0880
	v_lshl_or_b32 v153, v153, 16, v154                          ; d6560099 06692199
	v_cndmask_b32_e64 v132, 0, v132, s77                        ; d5010084 01370880
	v_lshl_or_b32 v155, v155, 16, v156                          ; d656009b 0671219b
	v_lshl_or_b32 v157, v157, 16, v158                          ; d656009d 0679219d
	v_lshl_or_b32 v159, v159, 16, v160                          ; d656009f 0681219f
	v_lshl_or_b32 v161, v161, 16, v162                          ; d65600a1 068921a1
	v_lshl_or_b32 v163, v163, 16, v132                          ; d65600a3 061121a3
	ds_store_b128 v33, v[56:59]                                 ; db7c0000 00003821
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v61, v[16:19] offset:5120                     ; db7c1400 0000103d
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v31, v[20:23] offset:5120                     ; db7c1400 0000141f
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v76, v[24:27] offset:5120                     ; db7c1400 0000184c
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v84, v[36:39] offset:5120                     ; db7c1400 00002454
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_mbcnt_lo_u32_b32 v164, -1, 0                              ; d71f00a4 000100c1
	s_bfe_u32 s79, s13, 0x40015                                 ; 934fff0d 00040015
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	s_mul_i32 s80, s79, 0xa00                                   ; 9650ff4f 00000a00
	v_and_b32_e32 v165, 15, v164                                ; 374b488f
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_lshlrev_b32_e32 v167, 1, v165                             ; 314f4a81
	v_mad_u32_u24 v166, 0x50, v165, s80                         ; d60b00a6 01434aff 00000050
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_lshr_b32 s81, s13, 3                                      ; 8551830d
	v_lshl_add_u32 v168, s81, 4, v167                           ; d64600a8 069d0851
	ds_load_b64 v[16:17], v166                                  ; d9d80000 100000a6
	ds_load_b64 v[18:19], v166 offset:8                         ; d9d80008 120000a6
	ds_load_b64 v[20:21], v166 offset:16                        ; d9d80010 140000a6
	ds_load_b64 v[22:23], v166 offset:24                        ; d9d80018 160000a6
	ds_load_b64 v[64:65], v166 offset:1280                      ; d9d80500 400000a6
	ds_load_b64 v[66:67], v166 offset:1288                      ; d9d80508 420000a6
	ds_load_b64 v[68:69], v166 offset:1296                      ; d9d80510 440000a6
	ds_load_b64 v[70:71], v166 offset:1304                      ; d9d80518 460000a6
	ds_load_u16_d16 v88, v168 offset:5120                       ; da981400 580000a8
	ds_load_u16_d16_hi v88, v168 offset:5264                    ; da9c1490 580000a8
	ds_load_u16_d16 v89, v168 offset:5408                       ; da981520 590000a8
	ds_load_u16_d16_hi v89, v168 offset:5552                    ; da9c15b0 590000a8
	ds_load_u16_d16 v90, v168 offset:5696                       ; da981640 5a0000a8
	ds_load_u16_d16_hi v90, v168 offset:5840                    ; da9c16d0 5a0000a8
	ds_load_u16_d16 v91, v168 offset:5984                       ; da981760 5b0000a8
	ds_load_u16_d16_hi v91, v168 offset:6128                    ; da9c17f0 5b0000a8
	ds_load_u16_d16 v92, v168 offset:6272                       ; da981880 5c0000a8
	ds_load_u16_d16_hi v92, v168 offset:6416                    ; da9c1910 5c0000a8
	ds_load_u16_d16 v93, v168 offset:6560                       ; da9819a0 5d0000a8
	ds_load_u16_d16_hi v93, v168 offset:6704                    ; da9c1a30 5d0000a8
	ds_load_u16_d16 v94, v168 offset:6848                       ; da981ac0 5e0000a8
	ds_load_u16_d16_hi v94, v168 offset:6992                    ; da9c1b50 5e0000a8
	ds_load_u16_d16 v95, v168 offset:7136                       ; da981be0 5f0000a8
	ds_load_u16_d16_hi v95, v168 offset:7280                    ; da9c1c70 5f0000a8
	s_add_u32 s82, s13, 16                                      ; 8052900d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_lshr_b32 s83, s82, 3                                      ; 85538352
	v_lshl_add_u32 v167, s83, 4, v167                           ; d64600a7 069d0853
	ds_load_u16_d16 v96, v167 offset:5120                       ; da981400 600000a7
	ds_load_u16_d16_hi v96, v167 offset:5264                    ; da9c1490 600000a7
	ds_load_u16_d16 v97, v167 offset:5408                       ; da981520 610000a7
	ds_load_u16_d16_hi v97, v167 offset:5552                    ; da9c15b0 610000a7
	ds_load_u16_d16 v98, v167 offset:5696                       ; da981640 620000a7
	ds_load_u16_d16_hi v98, v167 offset:5840                    ; da9c16d0 620000a7
	ds_load_u16_d16 v99, v167 offset:5984                       ; da981760 630000a7
	ds_load_u16_d16_hi v99, v167 offset:6128                    ; da9c17f0 630000a7
	ds_load_u16_d16 v100, v167 offset:6272                      ; da981880 640000a7
	ds_load_u16_d16_hi v100, v167 offset:6416                   ; da9c1910 640000a7
	ds_load_u16_d16 v101, v167 offset:6560                      ; da9819a0 650000a7
	ds_load_u16_d16_hi v101, v167 offset:6704                   ; da9c1a30 650000a7
	ds_load_u16_d16 v102, v167 offset:6848                      ; da981ac0 660000a7
	ds_load_u16_d16_hi v102, v167 offset:6992                   ; da9c1b50 660000a7
	ds_load_u16_d16 v103, v167 offset:7136                      ; da981be0 670000a7
	ds_load_u16_d16_hi v103, v167 offset:7280                   ; da9c1c70 670000a7
	ds_load_b64 v[104:105], v166 offset:32                      ; d9d80020 680000a6
	ds_load_b64 v[106:107], v166 offset:40                      ; d9d80028 6a0000a6
	ds_load_b64 v[108:109], v166 offset:48                      ; d9d80030 6c0000a6
	ds_load_b64 v[110:111], v166 offset:56                      ; d9d80038 6e0000a6
	ds_load_b64 v[112:113], v166 offset:1312                    ; d9d80520 700000a6
	ds_load_b64 v[114:115], v166 offset:1320                    ; d9d80528 720000a6
	ds_load_b64 v[116:117], v166 offset:1328                    ; d9d80530 740000a6
	ds_load_b64 v[118:119], v166 offset:1336                    ; d9d80538 760000a6
	ds_load_u16_d16 v120, v168 offset:7424                      ; da981d00 780000a8
	ds_load_u16_d16_hi v120, v168 offset:7568                   ; da9c1d90 780000a8
	ds_load_u16_d16 v121, v168 offset:7712                      ; da981e20 790000a8
	ds_load_u16_d16_hi v121, v168 offset:7856                   ; da9c1eb0 790000a8
	ds_load_u16_d16 v122, v168 offset:8000                      ; da981f40 7a0000a8
	ds_load_u16_d16_hi v122, v168 offset:8144                   ; da9c1fd0 7a0000a8
	ds_load_u16_d16 v123, v168 offset:8288                      ; da982060 7b0000a8
	ds_load_u16_d16_hi v123, v168 offset:8432                   ; da9c20f0 7b0000a8
	ds_load_u16_d16 v124, v168 offset:8576                      ; da982180 7c0000a8
	ds_load_u16_d16_hi v124, v168 offset:8720                   ; da9c2210 7c0000a8
	ds_load_u16_d16 v125, v168 offset:8864                      ; da9822a0 7d0000a8
	ds_load_u16_d16_hi v125, v168 offset:9008                   ; da9c2330 7d0000a8
	ds_load_u16_d16 v126, v168 offset:9152                      ; da9823c0 7e0000a8
	ds_load_u16_d16_hi v126, v168 offset:9296                   ; da9c2450 7e0000a8
	ds_load_u16_d16 v127, v168 offset:9440                      ; da9824e0 7f0000a8
	ds_load_u16_d16_hi v127, v168 offset:9584                   ; da9c2570 7f0000a8
	ds_load_u16_d16 v128, v167 offset:7424                      ; da981d00 800000a7
	ds_load_u16_d16_hi v128, v167 offset:7568                   ; da9c1d90 800000a7
	ds_load_u16_d16 v129, v167 offset:7712                      ; da981e20 810000a7
	ds_load_u16_d16_hi v129, v167 offset:7856                   ; da9c1eb0 810000a7
	ds_load_u16_d16 v130, v167 offset:8000                      ; da981f40 820000a7
	ds_load_u16_d16_hi v130, v167 offset:8144                   ; da9c1fd0 820000a7
	ds_load_u16_d16 v131, v167 offset:8288                      ; da982060 830000a7
	ds_load_u16_d16_hi v131, v167 offset:8432                   ; da9c20f0 830000a7
	ds_load_u16_d16 v132, v167 offset:8576                      ; da982180 840000a7
	ds_load_u16_d16_hi v132, v167 offset:8720                   ; da9c2210 840000a7
	ds_load_u16_d16 v133, v167 offset:8864                      ; da9822a0 850000a7
	ds_load_u16_d16_hi v133, v167 offset:9008                   ; da9c2330 850000a7
	ds_load_u16_d16 v134, v167 offset:9152                      ; da9823c0 860000a7
	ds_load_u16_d16_hi v134, v167 offset:9296                   ; da9c2450 860000a7
	ds_load_u16_d16 v135, v167 offset:9440                      ; da9824e0 870000a7
	ds_load_u16_d16_hi v135, v167 offset:9584                   ; da9c2570 870000a7
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[136:143], v[16:23], v[88:95], 0   ; cc404088 1a02b110
	v_wmma_f32_16x16x16_f16 v[176:183], v[64:71], v[88:95], 0   ; cc4040b0 1a02b140
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v13, v5, v151                                 ; 361b2f05
	v_and_b32_e32 v12, v4, v149                                 ; 36192b04
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v14, v10, v153                                ; 361d330a
	v_and_b32_e32 v15, v11, v155                                ; 361f370b
	ds_store_b128 v2, v[12:15] offset:2560                      ; db7c0a00 00000c02
	s_waitcnt lgkmcnt(41)                                       ; bf89fe97
	v_wmma_f32_16x16x16_f16 v[8:15], v[16:23], v[96:103], 0     ; cc404008 1a02c110
	v_wmma_f32_16x16x16_f16 v[16:23], v[64:71], v[96:103], 0    ; cc404010 1a02c140
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v4, v28, v157                                 ; 36093b1c
	v_and_b32_e32 v5, v29, v159                                 ; 360b3f1d
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v7, v35, v163                                 ; 360f4723
	v_and_b32_e32 v6, v34, v161                                 ; 360d4322
	v_and_b32_e32 v164, -16, v164                               ; 374948d0
	v_lshlrev_b32_e32 v165, 2, v165                             ; 314b4a82
	s_lshl_b32 s79, s79, 10                                     ; 844f8a4f
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1) ; bf8704b9
	s_add_u32 s84, s79, s13                                     ; 80540d4f
	v_lshlrev_b32_e32 v170, 4, v164                             ; 31554884
	s_lshr_b32 s84, s84, 2                                      ; 85548254
	v_add_lshl_u32 v169, s84, v164, 4                           ; d64700a9 02134854
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870112
	v_lshl_add_u32 v171, s84, 4, v170                           ; d64600ab 06a90854
	v_add_nc_u32_e32 v169, v169, v165                           ; 4b534ba9
	ds_store_b128 v33, v[4:7] offset:2560                       ; db7c0a00 00000421
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v61, v[40:43] offset:9728                     ; db7c2600 0000283d
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v31, v[44:47] offset:9728                     ; db7c2600 00002c1f
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v76, v[48:51] offset:9728                     ; db7c2600 0000304c
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v84, v[52:55] offset:9728                     ; db7c2600 00003454
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[24:25], v166 offset:2560                      ; d9d80a00 180000a6
	ds_load_b64 v[26:27], v166 offset:2568                      ; d9d80a08 1a0000a6
	ds_load_b64 v[28:29], v166 offset:2576                      ; d9d80a10 1c0000a6
	ds_load_b64 v[30:31], v166 offset:2584                      ; d9d80a18 1e0000a6
	ds_load_b64 v[32:33], v166 offset:3840                      ; d9d80f00 200000a6
	ds_load_b64 v[34:35], v166 offset:3848                      ; d9d80f08 220000a6
	ds_load_b64 v[36:37], v166 offset:3856                      ; d9d80f10 240000a6
	ds_load_b64 v[38:39], v166 offset:3864                      ; d9d80f18 260000a6
	ds_load_u16_d16 v40, v168 offset:9728                       ; da982600 280000a8
	ds_load_u16_d16_hi v40, v168 offset:9872                    ; da9c2690 280000a8
	ds_load_u16_d16 v41, v168 offset:10016                      ; da982720 290000a8
	ds_load_u16_d16_hi v41, v168 offset:10160                   ; da9c27b0 290000a8
	ds_load_u16_d16 v42, v168 offset:10304                      ; da982840 2a0000a8
	ds_load_u16_d16_hi v42, v168 offset:10448                   ; da9c28d0 2a0000a8
	ds_load_u16_d16 v43, v168 offset:10592                      ; da982960 2b0000a8
	ds_load_u16_d16_hi v43, v168 offset:10736                   ; da9c29f0 2b0000a8
	ds_load_u16_d16 v44, v168 offset:10880                      ; da982a80 2c0000a8
	ds_load_u16_d16_hi v44, v168 offset:11024                   ; da9c2b10 2c0000a8
	ds_load_u16_d16 v45, v168 offset:11168                      ; da982ba0 2d0000a8
	ds_load_u16_d16_hi v45, v168 offset:11312                   ; da9c2c30 2d0000a8
	ds_load_u16_d16 v46, v168 offset:11456                      ; da982cc0 2e0000a8
	ds_load_u16_d16_hi v46, v168 offset:11600                   ; da9c2d50 2e0000a8
	ds_load_u16_d16 v47, v168 offset:11744                      ; da982de0 2f0000a8
	ds_load_u16_d16_hi v47, v168 offset:11888                   ; da9c2e70 2f0000a8
	ds_load_u16_d16 v48, v167 offset:9728                       ; da982600 300000a7
	ds_load_u16_d16_hi v48, v167 offset:9872                    ; da9c2690 300000a7
	ds_load_u16_d16 v49, v167 offset:10016                      ; da982720 310000a7
	ds_load_u16_d16_hi v49, v167 offset:10160                   ; da9c27b0 310000a7
	ds_load_u16_d16 v50, v167 offset:10304                      ; da982840 320000a7
	ds_load_u16_d16_hi v50, v167 offset:10448                   ; da9c28d0 320000a7
	ds_load_u16_d16 v51, v167 offset:10592                      ; da982960 330000a7
	ds_load_u16_d16_hi v51, v167 offset:10736                   ; da9c29f0 330000a7
	ds_load_u16_d16 v52, v167 offset:10880                      ; da982a80 340000a7
	ds_load_u16_d16_hi v52, v167 offset:11024                   ; da9c2b10 340000a7
	ds_load_u16_d16 v53, v167 offset:11168                      ; da982ba0 350000a7
	ds_load_u16_d16_hi v53, v167 offset:11312                   ; da9c2c30 350000a7
	ds_load_u16_d16 v54, v167 offset:11456                      ; da982cc0 360000a7
	ds_load_u16_d16_hi v54, v167 offset:11600                   ; da9c2d50 360000a7
	ds_load_u16_d16 v55, v167 offset:11744                      ; da982de0 370000a7
	ds_load_u16_d16_hi v55, v167 offset:11888                   ; da9c2e70 370000a7
	ds_load_b64 v[56:57], v166 offset:2592                      ; d9d80a20 380000a6
	ds_load_b64 v[58:59], v166 offset:2600                      ; d9d80a28 3a0000a6
	ds_load_b64 v[60:61], v166 offset:2608                      ; d9d80a30 3c0000a6
	ds_load_b64 v[62:63], v166 offset:2616                      ; d9d80a38 3e0000a6
	ds_load_b64 v[64:65], v166 offset:3872                      ; d9d80f20 400000a6
	ds_load_b64 v[66:67], v166 offset:3880                      ; d9d80f28 420000a6
	ds_load_b64 v[68:69], v166 offset:3888                      ; d9d80f30 440000a6
	ds_load_b64 v[70:71], v166 offset:3896                      ; d9d80f38 460000a6
	ds_load_u16_d16 v72, v168 offset:12032                      ; da982f00 480000a8
	ds_load_u16_d16_hi v72, v168 offset:12176                   ; da9c2f90 480000a8
	ds_load_u16_d16 v73, v168 offset:12320                      ; da983020 490000a8
	ds_load_u16_d16_hi v73, v168 offset:12464                   ; da9c30b0 490000a8
	ds_load_u16_d16 v74, v168 offset:12608                      ; da983140 4a0000a8
	ds_load_u16_d16_hi v74, v168 offset:12752                   ; da9c31d0 4a0000a8
	ds_load_u16_d16 v75, v168 offset:12896                      ; da983260 4b0000a8
	ds_load_u16_d16_hi v75, v168 offset:13040                   ; da9c32f0 4b0000a8
	ds_load_u16_d16 v76, v168 offset:13184                      ; da983380 4c0000a8
	ds_load_u16_d16_hi v76, v168 offset:13328                   ; da9c3410 4c0000a8
	ds_load_u16_d16 v77, v168 offset:13472                      ; da9834a0 4d0000a8
	ds_load_u16_d16_hi v77, v168 offset:13616                   ; da9c3530 4d0000a8
	ds_load_u16_d16 v78, v168 offset:13760                      ; da9835c0 4e0000a8
	ds_load_u16_d16_hi v78, v168 offset:13904                   ; da9c3650 4e0000a8
	ds_load_u16_d16 v79, v168 offset:14048                      ; da9836e0 4f0000a8
	ds_load_u16_d16_hi v79, v168 offset:14192                   ; da9c3770 4f0000a8
	ds_load_u16_d16 v80, v167 offset:12032                      ; da982f00 500000a7
	ds_load_u16_d16_hi v80, v167 offset:12176                   ; da9c2f90 500000a7
	ds_load_u16_d16 v81, v167 offset:12320                      ; da983020 510000a7
	ds_load_u16_d16_hi v81, v167 offset:12464                   ; da9c30b0 510000a7
	ds_load_u16_d16 v82, v167 offset:12608                      ; da983140 520000a7
	ds_load_u16_d16_hi v82, v167 offset:12752                   ; da9c31d0 520000a7
	ds_load_u16_d16 v83, v167 offset:12896                      ; da983260 530000a7
	ds_load_u16_d16_hi v83, v167 offset:13040                   ; da9c32f0 530000a7
	ds_load_u16_d16 v84, v167 offset:13184                      ; da983380 540000a7
	ds_load_u16_d16_hi v84, v167 offset:13328                   ; da9c3410 540000a7
	ds_load_u16_d16 v85, v167 offset:13472                      ; da9834a0 550000a7
	ds_load_u16_d16_hi v85, v167 offset:13616                   ; da9c3530 550000a7
	ds_load_u16_d16 v86, v167 offset:13760                      ; da9835c0 560000a7
	ds_load_u16_d16_hi v86, v167 offset:13904                   ; da9c3650 560000a7
	ds_load_u16_d16 v87, v167 offset:14048                      ; da9836e0 570000a7
	ds_load_u16_d16_hi v87, v167 offset:14192                   ; da9c3770 570000a7
	v_wmma_f32_16x16x16_f16 v[136:143], v[104:111], v[120:127], v[136:143] ; cc404088 1e22f168
	v_wmma_f32_16x16x16_f16 v[176:183], v[112:119], v[120:127], v[176:183] ; cc4040b0 1ec2f170
	v_wmma_f32_16x16x16_f16 v[8:15], v[104:111], v[128:135], v[8:15] ; cc404008 1c230168
	v_wmma_f32_16x16x16_f16 v[16:23], v[112:119], v[128:135], v[16:23] ; cc404010 1c430170
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[136:143], v[24:31], v[40:47], v[136:143] ; cc404088 1e225118
	v_wmma_f32_16x16x16_f16 v[176:183], v[32:39], v[40:47], v[176:183] ; cc4040b0 1ec25120
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_add_nc_u32_e32 v171, v171, v165                           ; 4b574bab
	s_add_u32 s85, s79, s82                                     ; 8055524f
	v_wmma_f32_16x16x16_f16 v[16:23], v[32:39], v[48:55], v[16:23] ; cc404010 1c426120
	v_wmma_f32_16x16x16_f16 v[8:15], v[24:31], v[48:55], v[8:15] ; cc404008 1c226118
	s_lshr_b32 s85, s85, 2                                      ; 85558255
	s_addk_i32 s79, 0x400                                       ; b7cf0400
	v_wmma_f32_16x16x16_f16 v[136:143], v[56:63], v[72:79], v[136:143] ; cc404088 1e229138
	v_add_lshl_u32 v172, s85, v164, 4                           ; d64700ac 02134855
	v_lshl_add_u32 v173, s85, 4, v170                           ; d64600ad 06a90855
	s_add_u32 s13, s79, s13                                     ; 800d0d4f
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	s_add_u32 s79, s79, s82                                     ; 804f524f
	v_add_nc_u32_e32 v172, v172, v165                           ; 4b594bac
	v_add_nc_u32_e32 v173, v173, v165                           ; 4b5b4bad
	v_wmma_f32_16x16x16_f16 v[176:183], v[64:71], v[72:79], v[176:183] ; cc4040b0 1ec29140
	v_lshl_add_u32 v175, s13, 4, v170                           ; d64600af 06a9080d
	v_wmma_f32_16x16x16_f16 v[8:15], v[56:63], v[80:87], v[8:15] ; cc404008 1c22a138
	v_add_lshl_u32 v174, s13, v164, 4                           ; d64700ae 0213480d
	s_lshr_b32 s79, s79, 2                                      ; 854f824f
	v_wmma_f32_16x16x16_f16 v[16:23], v[64:71], v[80:87], v[16:23] ; cc404010 1c42a140
	v_add_nc_u32_e32 v175, v175, v165                           ; 4b5f4baf
	v_lshl_add_u32 v170, s79, 4, v170                           ; d64600aa 06a9084f
	v_add_lshl_u32 v164, s79, v164, 4                           ; d64700a4 0213484f
	v_add_nc_u32_e32 v174, v174, v165                           ; 4b5d4bae
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_add_nc_u32_e32 v170, v170, v165                           ; 4b554baa
	v_add_nc_u32_e32 v164, v164, v165                           ; 4b494ba4
	ds_store_2addr_stride64_b32 v169, v136, v137 offset1:2      ; d83c0200 008988a9
	ds_store_2addr_stride64_b32 v171, v138, v139 offset0:4 offset1:6 ; d83c0604 008b8aab
	ds_store_2addr_stride64_b32 v171, v140, v141 offset0:8 offset1:10 ; d83c0a08 008d8cab
	ds_store_2addr_stride64_b32 v171, v142, v143 offset0:12 offset1:14 ; d83c0e0c 008f8eab
	ds_store_2addr_stride64_b32 v172, v8, v9 offset1:2          ; d83c0200 000908ac
	ds_store_2addr_stride64_b32 v173, v10, v11 offset0:4 offset1:6 ; d83c0604 000b0aad
	ds_store_2addr_stride64_b32 v173, v12, v13 offset0:8 offset1:10 ; d83c0a08 000d0cad
	ds_store_2addr_stride64_b32 v173, v14, v15 offset0:12 offset1:14 ; d83c0e0c 000f0ead
	ds_store_2addr_stride64_b32 v174, v176, v177 offset1:2      ; d83c0200 00b1b0ae
	ds_store_2addr_stride64_b32 v175, v178, v179 offset0:4 offset1:6 ; d83c0604 00b3b2af
	ds_store_2addr_stride64_b32 v175, v180, v181 offset0:8 offset1:10 ; d83c0a08 00b5b4af
	ds_store_2addr_stride64_b32 v175, v182, v183 offset0:12 offset1:14 ; d83c0e0c 00b7b6af
	ds_store_2addr_stride64_b32 v164, v16, v17 offset1:2        ; d83c0200 001110a4
	ds_store_2addr_stride64_b32 v170, v18, v19 offset0:4 offset1:6 ; d83c0604 001312aa
	ds_store_2addr_stride64_b32 v170, v20, v21 offset0:8 offset1:10 ; d83c0a08 001514aa
	ds_store_2addr_stride64_b32 v170, v22, v23 offset0:12 offset1:14 ; d83c0e0c 001716aa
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
