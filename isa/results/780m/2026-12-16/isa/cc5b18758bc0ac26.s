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
	s_cbranch_scc0 BB16                                         ; bfa109a8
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
	s_mov_b32 s15, 0x51eb851f                                   ; be8f00ff 51eb851f
	s_sub_i32 s12, 0, s12                                       ; 818c0c80
	v_mul_hi_u32 v12, v11, s15                                  ; d72d000c 00001f0b
	s_mul_hi_u32 s12, s7, s12                                   ; 968c0c07
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_add_u32 s7, s7, s12                                       ; 80070c07
	v_mul_hi_u32 v5, v3, s7                                     ; d72d0005 00000f03
	v_lshrrev_b32_e32 v12, 3, v12                               ; 32181883
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870151
	v_mul_lo_u32 v13, 25, v12                                   ; d72c000d 00021899
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	v_add_nc_u32_e32 v21, 1, v11                                ; 4a2a1681
	v_sub_nc_u32_e32 v13, v11, v13                              ; 4c1a1b0b
	v_mul_hi_u32 v22, v21, s15                                  ; d72d0016 00001f15
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	v_lshlrev_b32_e32 v15, 2, v13                               ; 301e1a82
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_add_nc_u32_e32 v16, 1, v15                                ; 4a201e81
	v_add_nc_u32_e32 v17, 2, v15                                ; 4a221e82
	v_lshrrev_b32_e32 v22, 3, v22                               ; 322c2c83
	s_movk_i32 s19, 0x64                                        ; b0130064
	v_cndmask_b32_e32 v5, v5, v9, vcc_lo                        ; 020a1305
	v_cmp_gt_u32_e64 s20, s19, v15                              ; d44c0014 00021e13
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	v_cmp_eq_i32_e32 vcc_lo, 0, v12                             ; 7c841880
	v_mul_lo_u32 v23, 25, v22                                   ; d72c0017 00022c99
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_cmp_gt_u32_e64 s21, s19, v16                              ; d44c0015 00022013
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_cmp_gt_u32_e64 s22, s19, v17                              ; d44c0016 00022213
	v_sub_nc_u32_e32 v21, v21, v23                              ; 4c2a2f15
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_lshlrev_b32_e32 v25, 2, v21                               ; 30322a82
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870113
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	v_add_nc_u32_e32 v24, v5, v22                               ; 4a302d05
	v_add_nc_u32_e32 v14, v5, v12                               ; 4a1c1905
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3) ; bf8701a3
	v_cmp_gt_u32_e64 s28, s8, v3                                ; d44c001c 00020608
	v_cmp_gt_u32_e64 s31, s19, v25                              ; d44c001f 00023213
	v_cmp_gt_u32_e64 s29, s9, v14                               ; d44c001d 00021c09
	s_and_b32 s29, s29, s28                                     ; 8b1d1c1d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 vcc_lo, s29, vcc_lo                               ; 8b6a6a1d
	v_dual_cndmask_b32 v20, 0, v13 :: v_dual_add_nc_u32 v15, 3, v15 ; ca601a80 140e1e83
	v_dual_cndmask_b32 v18, 0, v3 :: v_dual_add_nc_u32 v27, 2, v25 ; ca600680 121a3282
	s_and_b32 s20, vcc_lo, s20                                  ; 8b14146a
	s_and_b32 s21, vcc_lo, s21                                  ; 8b15156a
	s_and_b32 s22, vcc_lo, s22                                  ; 8b16166a
	v_dual_cndmask_b32 v19, 0, v14 :: v_dual_add_nc_u32 v26, 1, v25 ; ca601c80 131a3281
	v_cmp_gt_u32_e64 s23, s19, v15                              ; d44c0017 00021e13
	v_cmp_gt_u32_e64 s41, s19, v27                              ; d44c0029 00023613
	s_and_b32 s23, vcc_lo, s23                                  ; 8b17176a
	v_cmp_gt_u32_e32 vcc_lo, s9, v24                            ; 7c983009
	s_and_b32 s30, vcc_lo, s28                                  ; 8b1e1c6a
	v_cmp_eq_i32_e32 vcc_lo, 0, v22                             ; 7c842c80
	s_and_b32 vcc_lo, s30, vcc_lo                               ; 8b6a6a1e
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v30, 0, v21 :: v_dual_cndmask_b32 v29, 0, v24 ; ca522a80 1e1c3080
	v_dual_cndmask_b32 v28, 0, v3 :: v_dual_add_nc_u32 v25, 3, v25 ; ca600680 1c183283
	s_clause 0x1                                                ; bf850001
	image_load v[6:7], v[18:20], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080612
	image_load v[8:9], v[28:30], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008081c
	v_add_nc_u32_e32 v31, 64, v0                                ; 4a3e00c0
	v_cmp_gt_u32_e64 s40, s19, v26                              ; d44c0028 00023413
	s_and_b32 s31, vcc_lo, s31                                  ; 8b1f1f6a
	v_cmp_gt_u32_e64 s42, s19, v25                              ; d44c002a 00023213
	v_min_u32_e32 v32, 0x7f, v31                                ; 26403eff 0000007f
	s_and_b32 s40, vcc_lo, s40                                  ; 8b28286a
	s_and_b32 s41, vcc_lo, s41                                  ; 8b29296a
	s_and_b32 s42, vcc_lo, s42                                  ; 8b2a2a6a
	v_and_b32_e32 v33, 31, v32                                  ; 3642409f
	v_lshrrev_b32_e32 v32, 5, v32                               ; 32404085
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v34, s11, v33                              ; 4a44420b
	v_min_u32_e32 v34, s1, v34                                  ; 26444401
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v35, v34, s7                                   ; d72d0023 00000f22
	v_add_nc_u32_e32 v39, 1, v35                                ; 4a4e4681
	v_mul_lo_u32 v36, v35, s16                                  ; d72c0024 00002123
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_sub_nc_u32_e32 v34, v34, v36                              ; 4c444922
	v_cmp_le_u32_e32 vcc_lo, s16, v34                           ; 7c964410
	v_subrev_nc_u32_e32 v37, s16, v34                           ; 4e4a4410
	v_cndmask_b32_e32 v35, v35, v39, vcc_lo                     ; 02464f23
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_dual_cndmask_b32 v34, v34, v37 :: v_dual_lshlrev_b32 v41, 1, v32 ; ca624b22 22284081
	v_add_nc_u32_e32 v40, 1, v35                                ; 4a504681
	v_cmp_le_u32_e64 s43, s16, v34                              ; d44b002b 00024410
	v_add_nc_u32_e32 v51, 1, v41                                ; 4a665281
	v_mul_hi_u32 v42, v41, s15                                  ; d72d002a 00001f29
	v_subrev_nc_u32_e32 v38, s16, v34                           ; 4e4c4410
	v_cndmask_b32_e64 v35, v35, v40, s43                        ; d5010023 00ae5123
	v_mul_hi_u32 v52, v51, s15                                  ; d72d0034 00001f33
	v_cndmask_b32_e64 v34, v34, v38, s43                        ; d5010022 00ae4d22
	v_mul_lo_u32 v35, v35, s0                                   ; d72c0023 00000123
	v_lshrrev_b32_e32 v42, 3, v42                               ; 32545483
	v_mul_lo_u32 v34, v34, s4                                   ; d72c0022 00000922
	v_lshrrev_b32_e32 v52, 3, v52                               ; 32686883
	v_mul_lo_u32 v43, 25, v42                                   ; d72c002b 00025499
	v_subrev_nc_u32_e32 v35, s5, v35                            ; 4e464605
	v_mul_lo_u32 v53, 25, v52                                   ; d72c0035 00026899
	v_subrev_nc_u32_e32 v34, s6, v34                            ; 4e444406
	v_add_nc_u32_e32 v54, v35, v52                              ; 4a6c6923
	v_add_nc_u32_e32 v44, v35, v42                              ; 4a585523
	v_cmp_eq_i32_e64 s45, 0, v42                                ; d442002d 00025480
	v_sub_nc_u32_e32 v43, v41, v43                              ; 4c565729
	v_cmp_gt_u32_e32 vcc_lo, s8, v34                            ; 7c984408
	v_sub_nc_u32_e32 v51, v51, v53                              ; 4c666b33
	v_cmp_gt_u32_e64 s44, s9, v44                               ; d44c002c 00025809
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3) ; bf870194
	v_lshlrev_b32_e32 v45, 2, v43                               ; 305a5682
	v_lshlrev_b32_e32 v55, 2, v51                               ; 306e6682
	s_and_b32 s44, s44, vcc_lo                                  ; 8b2c6a2c
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_nc_u32_e32 v46, 1, v45                                ; 4a5c5a81
	v_add_nc_u32_e32 v47, 2, v45                                ; 4a5e5a82
	v_cmp_gt_u32_e64 s46, s19, v45                              ; d44c002e 00025a13
	v_add_nc_u32_e32 v45, 3, v45                                ; 4a5a5a83
	s_and_b32 s44, s44, s45                                     ; 8b2c2d2c
	v_cmp_gt_u32_e64 s52, s19, v55                              ; d44c0034 00026e13
	v_cmp_gt_u32_e64 s50, s9, v54                               ; d44c0032 00026c09
	v_add_nc_u32_e32 v57, 2, v55                                ; 4a726e82
	v_add_nc_u32_e32 v56, 1, v55                                ; 4a706e81
	v_add_nc_u32_e32 v55, 3, v55                                ; 4a6e6e83
	v_cmp_eq_i32_e64 s51, 0, v52                                ; d4420033 00026880
	v_cmp_gt_u32_e64 s47, s19, v46                              ; d44c002f 00025c13
	v_cndmask_b32_e64 v48, 0, v34, s44                          ; d5010030 00b24480
	v_cndmask_b32_e64 v49, 0, v44, s44                          ; d5010031 00b25880
	v_cmp_gt_u32_e64 s48, s19, v47                              ; d44c0030 00025e13
	v_cndmask_b32_e64 v50, 0, v43, s44                          ; d5010032 00b25680
	s_and_b32 s46, s44, s46                                     ; 8b2e2e2c
	v_cmp_gt_u32_e64 s49, s19, v45                              ; d44c0031 00025a13
	v_cmp_gt_u32_e64 s54, s19, v57                              ; d44c0036 00027213
	v_cmp_gt_u32_e64 s53, s19, v56                              ; d44c0035 00027013
	s_and_b32 s47, s44, s47                                     ; 8b2f2f2c
	s_and_b32 s48, s44, s48                                     ; 8b30302c
	s_and_b32 s49, s44, s49                                     ; 8b31312c
	s_and_b32 s50, s50, vcc_lo                                  ; 8b326a32
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_and_b32 s50, s50, s51                                     ; 8b323332
	v_cndmask_b32_e64 v60, 0, v51, s50                          ; d501003c 00ca6680
	v_cndmask_b32_e64 v58, 0, v34, s50                          ; d501003a 00ca4480
	v_cndmask_b32_e64 v59, 0, v54, s50                          ; d501003b 00ca6c80
	s_clause 0x1                                                ; bf850001
	image_load v[12:13], v[48:50], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080c30
	image_load v[14:15], v[58:60], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080e3a
	v_cmp_gt_u32_e64 s55, s19, v55                              ; d44c0037 00026e13
	s_movk_i32 s56, 0xff                                        ; b03800ff
	s_and_b32 s52, s50, s52                                     ; 8b343432
	s_and_b32 s53, s50, s53                                     ; 8b353532
	s_and_b32 s54, s50, s54                                     ; 8b363632
	v_add_nc_u32_e32 v76, 0x80, v0                              ; 4a9800ff 00000080
	v_min_u32_e32 v31, s56, v31                                 ; 263e3e38
	v_min_u32_e32 v61, s56, v0                                  ; 267a0038
	s_and_b32 s55, s50, s55                                     ; 8b373732
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_min_u32_e32 v76, s56, v76                                 ; 26989838
	v_and_b32_e32 v70, 3, v31                                   ; 368c3e83
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	v_lshrrev_b32_e32 v69, 5, v31                               ; 328a3e85
	v_bfe_u32 v31, v31, 2, 3                                    ; d610001f 020d051f
	v_lshrrev_b32_e32 v62, 5, v61                               ; 327c7a85
	v_and_b32_e32 v63, 3, v61                                   ; 367e7a83
	v_bfe_u32 v61, v61, 2, 3                                    ; d610003d 020d053d
	v_and_b32_e32 v78, 3, v76                                   ; 369c9883
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_lshrrev_b32_e32 v77, 5, v76                               ; 329a9885
	v_bfe_u32 v76, v76, 2, 3                                    ; d610004c 020d054c
	v_lshl_add_u32 v71, v31, 1, s10                             ; d6460047 0029031f
	v_lshl_add_u32 v62, v62, 2, v63                             ; d646003e 04fd053e
	s_add_u32 s57, s18, -1                                      ; 8039c112
	v_lshl_add_u32 v64, v61, 1, s10                             ; d6460040 0029033d
	v_lshl_add_u32 v69, v69, 2, v70                             ; d6460045 05190545
	v_lshl_add_u32 v79, v76, 1, s10                             ; d646004f 0029034c
	v_min_u32_e32 v73, s57, v71                                 ; 26928e39
	v_add_nc_u32_e32 v84, 0xc0, v0                              ; 4aa800ff 000000c0
	v_add_nc_u32_e32 v71, 1, v71                                ; 4a8e8e81
	v_lshrrev_b32_e32 v65, 2, v62                               ; 32827c82
	v_and_b32_e32 v67, 3, v62                                   ; 36867c83
	v_min_u32_e32 v66, s57, v64                                 ; 26848039
	v_add_nc_u32_e32 v64, 1, v64                                ; 4a808081
	v_and_b32_e32 v74, 3, v69                                   ; 36948a83
	v_lshrrev_b32_e32 v72, 2, v69                               ; 32908a82
	v_min_u32_e32 v81, s57, v79                                 ; 26a29e39
	v_add_nc_u32_e32 v79, 1, v79                                ; 4a9e9e81
	v_min_u32_e32 v84, s56, v84                                 ; 26a8a838
	v_min_u32_e32 v71, s57, v71                                 ; 268e8e39
	v_mul_lo_u32 v65, v65, s18                                  ; d72c0041 00002541
	v_min_u32_e32 v64, s57, v64                                 ; 26808039
	v_mul_lo_u32 v72, v72, s18                                  ; d72c0048 00002548
	v_and_b32_e32 v86, 3, v84                                   ; 36aca883
	v_lshrrev_b32_e32 v85, 5, v84                               ; 32aaa885
	v_bfe_u32 v84, v84, 2, 3                                    ; d6100054 020d0554
	v_lshl_add_u32 v77, v77, 2, v78                             ; d646004d 0539054d
	v_add_lshl_u32 v68, v65, v66, 2                             ; d6470044 020a8541
	v_add_lshl_u32 v65, v65, v64, 2                             ; d6470041 020a8141
	v_lshl_add_u32 v85, v85, 2, v86                             ; d6460055 05590555
	v_lshl_add_u32 v87, v84, 1, s10                             ; d6460057 00290354
	v_min_u32_e32 v79, s57, v79                                 ; 269e9e39
	v_add_lshl_u32 v75, v72, v73, 2                             ; d647004b 020a9348
	v_add_lshl_u32 v72, v72, v71, 2                             ; d6470048 020a8f48
	v_lshrrev_b32_e32 v80, 2, v77                               ; 32a09a82
	v_and_b32_e32 v82, 3, v77                                   ; 36a49a83
	v_add_lshl_u32 v68, v68, v67, 3                             ; d6470044 020e8744
	v_add_lshl_u32 v65, v65, v67, 3                             ; d6470041 020e8741
	v_and_b32_e32 v90, 3, v85                                   ; 36b4aa83
	v_lshrrev_b32_e32 v88, 2, v85                               ; 32b0aa82
	v_min_u32_e32 v89, s57, v87                                 ; 26b2ae39
	v_add_nc_u32_e32 v87, 1, v87                                ; 4aaeae81
	v_add_lshl_u32 v75, v75, v74, 3                             ; d647004b 020e954b
	v_add_lshl_u32 v72, v72, v74, 3                             ; d6470048 020e9548
	v_mul_lo_u32 v80, v80, s18                                  ; d72c0050 00002550
	v_mul_lo_u32 v88, v88, s18                                  ; d72c0058 00002558
	v_min_u32_e32 v87, s57, v87                                 ; 26aeae39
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
	buffer_load_b64 v[16:17], v68, s[24:27], 0 offen            ; e0540000 80461044
	buffer_load_b64 v[18:19], v65, s[24:27], 0 offen            ; e0540000 80461241
	buffer_load_b64 v[20:21], v75, s[24:27], 0 offen            ; e0540000 8046144b
	buffer_load_b64 v[22:23], v72, s[24:27], 0 offen            ; e0540000 80461648
	buffer_load_b64 v[24:25], v83, s[24:27], 0 offen            ; e0540000 80461853
	buffer_load_b64 v[26:27], v80, s[24:27], 0 offen            ; e0540000 80461a50
	buffer_load_b64 v[36:37], v91, s[24:27], 0 offen            ; e0540000 8046245b
	buffer_load_b64 v[38:39], v88, s[24:27], 0 offen            ; e0540000 80462658
	v_add_nc_u32_e32 v92, 8, v11                                ; 4ab81688
	v_add_nc_u32_e32 v102, 9, v11                               ; 4acc1689
	v_add_nc_u32_e32 v112, 8, v41                               ; 4ae05288
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870153
	v_mul_hi_u32 v93, v92, s15                                  ; d72d005d 00001f5c
	v_mul_hi_u32 v103, v102, s15                                ; d72d0067 00001f66
	v_mul_hi_u32 v113, v112, s15                                ; d72d0071 00001f70
	v_lshrrev_b32_e32 v93, 3, v93                               ; 32baba83
	v_lshrrev_b32_e32 v103, 3, v103                             ; 32cece83
	v_cmp_eq_i32_e64 s59, 0, v93                                ; d442003b 0002ba80
	v_mul_lo_u32 v94, 25, v93                                   ; d72c005e 0002ba99
	v_add_nc_u32_e32 v95, v5, v93                               ; 4abebb05
	v_lshrrev_b32_e32 v113, 3, v113                             ; 32e2e283
	v_mul_lo_u32 v104, 25, v103                                 ; d72c0068 0002ce99
	v_add_nc_u32_e32 v105, v5, v103                             ; 4ad2cf05
	v_cmp_gt_u32_e64 s58, s9, v95                               ; d44c003a 0002be09
	v_add_nc_u32_e32 v115, v35, v113                            ; 4ae6e323
	v_sub_nc_u32_e32 v92, v92, v94                              ; 4cb8bd5c
	s_and_b32 s58, s58, s28                                     ; 8b3a1c3a
	v_sub_nc_u32_e32 v102, v102, v104                           ; 4cccd166
	v_lshlrev_b32_e32 v96, 2, v92                               ; 30c0b882
	s_and_b32 s58, s58, s59                                     ; 8b3a3b3a
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v100, 0, v95, s58                         ; d5010064 00eabe80
	v_cndmask_b32_e64 v99, 0, v3, s58                           ; d5010063 00ea0680
	v_cndmask_b32_e64 v101, 0, v92, s58                         ; d5010065 00eab880
	v_lshlrev_b32_e32 v106, 2, v102                             ; 30d4cc82
	v_cmp_gt_u32_e64 s60, s19, v96                              ; d44c003c 0002c013
	v_mul_lo_u32 v114, 25, v113                                 ; d72c0072 0002e299
	v_add_nc_u32_e32 v98, 2, v96                                ; 4ac4c082
	v_add_nc_u32_e32 v97, 1, v96                                ; 4ac2c081
	v_add_nc_u32_e32 v96, 3, v96                                ; 4ac0c083
	v_add_nc_u32_e32 v122, 9, v41                               ; 4af45289
	v_add_nc_u32_e32 v107, 1, v106                              ; 4ad6d481
	v_add_nc_u32_e32 v108, 2, v106                              ; 4ad8d482
	s_and_b32 s60, s58, s60                                     ; 8b3c3c3a
	v_cmp_gt_u32_e64 s64, s9, v105                              ; d44c0040 0002d209
	v_cmp_gt_u32_e64 s62, s19, v98                              ; d44c003e 0002c413
	v_cmp_eq_i32_e64 s65, 0, v103                               ; d4420041 0002ce80
	v_cmp_gt_u32_e64 s61, s19, v97                              ; d44c003d 0002c213
	v_sub_nc_u32_e32 v112, v112, v114                           ; 4ce0e570
	v_cmp_gt_u32_e64 s63, s19, v96                              ; d44c003f 0002c013
	v_cmp_gt_u32_e64 s66, s19, v106                             ; d44c0042 0002d413
	v_add_nc_u32_e32 v106, 3, v106                              ; 4ad4d483
	v_mul_hi_u32 v123, v122, s15                                ; d72d007b 00001f7a
	v_cmp_gt_u32_e64 s67, s19, v107                             ; d44c0043 0002d613
	v_cmp_gt_u32_e64 s68, s19, v108                             ; d44c0044 0002d813
	s_and_b32 s61, s58, s61                                     ; 8b3d3d3a
	s_and_b32 s62, s58, s62                                     ; 8b3e3e3a
	v_lshlrev_b32_e32 v116, 2, v112                             ; 30e8e082
	s_and_b32 s63, s58, s63                                     ; 8b3f3f3a
	s_and_b32 s64, s64, s28                                     ; 8b401c40
	v_cmp_gt_u32_e64 s69, s19, v106                             ; d44c0045 0002d413
	v_lshrrev_b32_e32 v123, 3, v123                             ; 32f6f683
	s_and_b32 s64, s64, s65                                     ; 8b404140
	v_add_nc_u32_e32 v117, 1, v116                              ; 4aeae881
	v_cmp_gt_u32_e64 s72, s19, v116                             ; d44c0048 0002e813
	v_add_nc_u32_e32 v118, 2, v116                              ; 4aece882
	v_add_nc_u32_e32 v116, 3, v116                              ; 4ae8e883
	v_cndmask_b32_e64 v109, 0, v3, s64                          ; d501006d 01020680
	v_cndmask_b32_e64 v111, 0, v102, s64                        ; d501006f 0102cc80
	v_cmp_gt_u32_e64 s70, s9, v115                              ; d44c0046 0002e609
	v_cndmask_b32_e64 v110, 0, v105, s64                        ; d501006e 0102d280
	s_and_b32 s66, s64, s66                                     ; 8b424240
	s_and_b32 s67, s64, s67                                     ; 8b434340
	s_and_b32 s68, s64, s68                                     ; 8b444440
	s_and_b32 s69, s64, s69                                     ; 8b454540
	v_add_nc_u32_e32 v125, v35, v123                            ; 4afaf723
	v_cmp_eq_i32_e64 s71, 0, v113                               ; d4420047 0002e280
	v_mul_lo_u32 v124, 25, v123                                 ; d72c007c 0002f699
	v_cmp_gt_u32_e64 s73, s19, v117                             ; d44c0049 0002ea13
	v_cmp_gt_u32_e64 s74, s19, v118                             ; d44c004a 0002ec13
	s_and_b32 s70, s70, vcc_lo                                  ; 8b466a46
	v_cmp_gt_u32_e64 s75, s19, v116                             ; d44c004b 0002e813
	v_cmp_gt_u32_e64 s76, s9, v125                              ; d44c004c 0002fa09
	s_and_b32 s70, s70, s71                                     ; 8b464746
	v_cmp_eq_i32_e64 s77, 0, v123                               ; d442004d 0002f680
	v_sub_nc_u32_e32 v122, v122, v124                           ; 4cf4f97a
	v_cndmask_b32_e64 v121, 0, v112, s70                        ; d5010079 011ae080
	s_and_b32 s72, s70, s72                                     ; 8b484846
	s_and_b32 s73, s70, s73                                     ; 8b494946
	s_and_b32 s74, s70, s74                                     ; 8b4a4a46
	v_cndmask_b32_e64 v119, 0, v34, s70                         ; d5010077 011a4480
	v_cndmask_b32_e64 v120, 0, v115, s70                        ; d5010078 011ae680
	s_and_b32 s75, s70, s75                                     ; 8b4b4b46
	s_and_b32 s76, s76, vcc_lo                                  ; 8b4c6a4c
	v_lshlrev_b32_e32 v126, 2, v122                             ; 30fcf482
	s_and_b32 s76, s76, s77                                     ; 8b4c4d4c
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v131, 0, v122, s76                        ; d5010083 0132f480
	v_cndmask_b32_e64 v130, 0, v125, s76                        ; d5010082 0132fa80
	v_cndmask_b32_e64 v129, 0, v34, s76                         ; d5010081 01324480
	s_clause 0x3                                                ; bf850003
	image_load v[28:29], v[99:101], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00081c63
	image_load v[42:43], v[109:111], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082a6d
	image_load v[44:45], v[119:121], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082c77
	image_load v[46:47], v[129:131], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00082e81
	v_add_nc_u32_e32 v128, 2, v126                              ; 4b00fc82
	v_cmp_gt_u32_e64 s78, s19, v126                             ; d44c004e 0002fc13
	v_add_nc_u32_e32 v127, 1, v126                              ; 4afefc81
	v_add_nc_u32_e32 v126, 3, v126                              ; 4afcfc83
	v_add_nc_u32_e32 v132, 32, v62                              ; 4b087ca0
	v_add_nc_u32_e32 v135, 32, v69                              ; 4b0e8aa0
	v_add_nc_u32_e32 v138, 32, v77                              ; 4b149aa0
	v_add_nc_u32_e32 v141, 32, v85                              ; 4b1aaaa0
	v_cmp_gt_u32_e64 s80, s19, v128                             ; d44c0050 00030013
	s_and_b32 s78, s76, s78                                     ; 8b4e4e4c
	v_cmp_gt_u32_e64 s79, s19, v127                             ; d44c004f 0002fe13
	v_cmp_gt_u32_e64 s81, s19, v126                             ; d44c0051 0002fc13
	v_lshrrev_b32_e32 v133, 2, v132                             ; 330b0882
	v_and_b32_e32 v132, 3, v132                                 ; 37090883
	v_lshrrev_b32_e32 v136, 2, v135                             ; 33110e82
	v_and_b32_e32 v135, 3, v135                                 ; 370f0e83
	v_lshrrev_b32_e32 v139, 2, v138                             ; 33171482
	v_and_b32_e32 v138, 3, v138                                 ; 37151483
	v_lshrrev_b32_e32 v142, 2, v141                             ; 331d1a82
	v_and_b32_e32 v141, 3, v141                                 ; 371b1a83
	s_and_b32 s79, s76, s79                                     ; 8b4f4f4c
	s_and_b32 s80, s76, s80                                     ; 8b50504c
	s_and_b32 s81, s76, s81                                     ; 8b51514c
	v_mul_lo_u32 v133, v133, s18                                ; d72c0085 00002585
	v_mul_lo_u32 v136, v136, s18                                ; d72c0088 00002588
	v_mul_lo_u32 v139, v139, s18                                ; d72c008b 0000258b
	v_mul_lo_u32 v142, v142, s18                                ; d72c008e 0000258e
	v_add_lshl_u32 v134, v133, v66, 2                           ; d6470086 020a8585
	v_add_lshl_u32 v133, v133, v64, 2                           ; d6470085 020a8185
	v_add_lshl_u32 v137, v136, v73, 2                           ; d6470089 020a9388
	v_add_lshl_u32 v136, v136, v71, 2                           ; d6470088 020a8f88
	v_add_lshl_u32 v140, v139, v81, 2                           ; d647008c 020aa38b
	v_add_lshl_u32 v139, v139, v79, 2                           ; d647008b 020a9f8b
	v_add_lshl_u32 v134, v134, v132, 3                          ; d6470086 020f0986
	v_add_lshl_u32 v133, v133, v132, 3                          ; d6470085 020f0985
	v_add_lshl_u32 v137, v137, v135, 3                          ; d6470089 020f0f89
	v_add_lshl_u32 v143, v142, v89, 2                           ; d647008f 020ab38e
	v_add_lshl_u32 v142, v142, v87, 2                           ; d647008e 020aaf8e
	v_add_lshl_u32 v136, v136, v135, 3                          ; d6470088 020f0f88
	v_add_lshl_u32 v140, v140, v138, 3                          ; d647008c 020f158c
	v_add_lshl_u32 v139, v139, v138, 3                          ; d647008b 020f158b
	v_add_lshl_u32 v143, v143, v141, 3                          ; d647008f 020f1b8f
	v_add_lshl_u32 v142, v142, v141, 3                          ; d647008e 020f1b8e
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[48:49], v134, s[24:27], 0 offen           ; e0540000 80463086
	buffer_load_b64 v[50:51], v133, s[24:27], 0 offen           ; e0540000 80463285
	buffer_load_b64 v[52:53], v137, s[24:27], 0 offen           ; e0540000 80463489
	buffer_load_b64 v[54:55], v136, s[24:27], 0 offen           ; e0540000 80463688
	buffer_load_b64 v[56:57], v140, s[24:27], 0 offen           ; e0540000 8046388c
	buffer_load_b64 v[58:59], v139, s[24:27], 0 offen           ; e0540000 80463a8b
	buffer_load_b64 v[92:93], v143, s[24:27], 0 offen           ; e0540000 80465c8f
	buffer_load_b64 v[94:95], v142, s[24:27], 0 offen           ; e0540000 80465e8e
	v_add_nc_u32_e32 v148, 16, v11                              ; 4b281690
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v149, v148, s15                                ; d72d0095 00001f94
	v_lshrrev_b32_e32 v149, 3, v149                             ; 332b2a83
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b1
	v_mul_lo_u32 v150, 25, v149                                 ; d72c0096 00032a99
	v_cmp_eq_i32_e64 s83, 0, v149                               ; d4420053 00032a80
	v_add_nc_u32_e32 v151, v5, v149                             ; 4b2f2b05
	v_cmp_gt_u32_e64 s82, s9, v151                              ; d44c0052 00032e09
	v_sub_nc_u32_e32 v148, v148, v150                           ; 4d292d94
	s_and_b32 s82, s82, s28                                     ; 8b521c52
	v_lshlrev_b32_e32 v152, 2, v148                             ; 31312882
	s_and_b32 s82, s82, s83                                     ; 8b525352
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870119
	v_cndmask_b32_e64 v155, 0, v3, s82                          ; d501009b 014a0680
	v_cmp_gt_u32_e64 s84, s19, v152                             ; d44c0054 00033013
	v_add_nc_u32_e32 v154, 2, v152                              ; 4b353082
	v_dual_mov_b32 v144, 0xffff :: v_dual_add_nc_u32 v153, 1, v152 ; ca2000ff 90993081 0000ffff
	v_cndmask_b32_e64 v156, 0, v151, s82                        ; d501009c 014b2e80
	v_cndmask_b32_e64 v157, 0, v148, s82                        ; d501009d 014b2880
	image_load v[74:75], v[155:157], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00084a9b
	v_add_nc_u32_e32 v152, 3, v152                              ; 4b313083
	v_add_nc_u32_e32 v163, 17, v11                              ; 4b461691
	s_and_b32 s84, s82, s84                                     ; 8b545452
	v_cmp_gt_u32_e64 s86, s19, v154                             ; d44c0056 00033413
	v_cndmask_b32_e64 v145, 0, v144, s21                        ; d5010091 00572080
	v_cndmask_b32_e64 v146, 0, v144, s20                        ; d5010092 00532080
	v_cmp_gt_u32_e64 s85, s19, v153                             ; d44c0055 00033213
	v_cndmask_b32_e64 v147, 0, v144, s23                        ; d5010093 005f2080
	v_cmp_gt_u32_e64 s87, s19, v152                             ; d44c0057 00033013
	v_mul_hi_u32 v164, v163, s15                                ; d72d00a4 00001fa3
	v_cndmask_b32_e64 v158, 0, v144, s22                        ; d501009e 005b2080
	v_lshl_or_b32 v145, v145, 16, v146                          ; d6560091 06492191
	s_and_b32 s85, s82, s85                                     ; 8b555552
	s_and_b32 s86, s82, s86                                     ; 8b565652
	v_cndmask_b32_e64 v159, 0, v144, s40                        ; d501009f 00a32080
	s_and_b32 s87, s82, s87                                     ; 8b575752
	v_cndmask_b32_e64 v160, 0, v144, s31                        ; d50100a0 007f2080
	v_cndmask_b32_e64 v161, 0, v144, s42                        ; d50100a1 00ab2080
	v_cndmask_b32_e64 v162, 0, v144, s41                        ; d50100a2 00a72080
	v_lshl_or_b32 v147, v147, 16, v158                          ; d6560093 06792193
	v_lshrrev_b32_e32 v164, 3, v164                             ; 33494883
	v_lshl_or_b32 v159, v159, 16, v160                          ; d656009f 0681219f
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870132
	v_mul_lo_u32 v165, 25, v164                                 ; d72c00a5 00034899
	v_add_nc_u32_e32 v166, v5, v164                             ; 4b4d4905
	v_cmp_eq_i32_e64 s89, 0, v164                               ; d4420059 00034880
	v_cmp_gt_u32_e64 s88, s9, v166                              ; d44c0058 00034c09
	v_sub_nc_u32_e32 v163, v163, v165                           ; 4d474ba3
	s_and_b32 s88, s88, s28                                     ; 8b581c58
	v_lshlrev_b32_e32 v167, 2, v163                             ; 314f4682
	s_and_b32 s88, s88, s89                                     ; 8b585958
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v172, 0, v163, s88                        ; d50100ac 01634680
	v_cndmask_b32_e64 v171, 0, v166, s88                        ; d50100ab 01634c80
	v_cndmask_b32_e64 v170, 0, v3, s88                          ; d50100aa 01620680
	image_load v[82:83], v[170:172], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000852aa
	v_add_nc_u32_e32 v177, 16, v41                              ; 4b625290
	v_add_nc_u32_e32 v168, 1, v167                              ; 4b514e81
	v_add_nc_u32_e32 v169, 2, v167                              ; 4b534e82
	v_cmp_gt_u32_e64 s90, s19, v167                             ; d44c005a 00034e13
	v_add_nc_u32_e32 v167, 3, v167                              ; 4b4f4e83
	v_mul_hi_u32 v178, v177, s15                                ; d72d00b2 00001fb1
	v_cmp_gt_u32_e64 s91, s19, v168                             ; d44c005b 00035013
	v_cmp_gt_u32_e64 s92, s19, v169                             ; d44c005c 00035213
	s_and_b32 s90, s88, s90                                     ; 8b5a5a58
	v_cmp_gt_u32_e64 s93, s19, v167                             ; d44c005d 00034e13
	v_lshl_or_b32 v161, v161, 16, v162                          ; d65600a1 068921a1
	v_cndmask_b32_e64 v173, 0, v144, s47                        ; d50100ad 00bf2080
	v_cndmask_b32_e64 v174, 0, v144, s46                        ; d50100ae 00bb2080
	v_cndmask_b32_e64 v175, 0, v144, s49                        ; d50100af 00c72080
	s_and_b32 s91, s88, s91                                     ; 8b5b5b58
	v_cndmask_b32_e64 v176, 0, v144, s48                        ; d50100b0 00c32080
	s_and_b32 s92, s88, s92                                     ; 8b5c5c58
	v_lshrrev_b32_e32 v178, 3, v178                             ; 33656483
	s_and_b32 s93, s88, s93                                     ; 8b5d5d58
	v_lshl_or_b32 v173, v173, 16, v174                          ; d65600ad 06b921ad
	v_lshl_or_b32 v175, v175, 16, v176                          ; d65600af 06c121af
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b3
	v_cmp_eq_i32_e64 s95, 0, v178                               ; d442005f 00036480
	v_mul_lo_u32 v179, 25, v178                                 ; d72c00b3 00036499
	v_add_nc_u32_e32 v180, v35, v178                            ; 4b696523
	v_cmp_gt_u32_e64 s94, s9, v180                              ; d44c005e 00036809
	v_sub_nc_u32_e32 v177, v177, v179                           ; 4d6367b1
	s_and_b32 s94, s94, vcc_lo                                  ; 8b5e6a5e
	v_lshlrev_b32_e32 v181, 2, v177                             ; 316b6282
	s_and_b32 s94, s94, s95                                     ; 8b5e5f5e
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v186, 0, v177, s94                        ; d50100ba 017b6280
	v_cndmask_b32_e64 v184, 0, v34, s94                         ; d50100b8 017a4480
	v_cndmask_b32_e64 v185, 0, v180, s94                        ; d50100b9 017b6880
	image_load v[90:91], v[184:186], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00085ab8
	v_add_nc_u32_e32 v191, 17, v41                              ; 4b7e5291
	v_add_nc_u32_e32 v182, 1, v181                              ; 4b6d6a81
	v_add_nc_u32_e32 v183, 2, v181                              ; 4b6f6a82
	v_cmp_gt_u32_e64 s96, s19, v181                             ; d44c0060 00036a13
	v_add_nc_u32_e32 v181, 3, v181                              ; 4b6b6a83
	v_mul_hi_u32 v192, v191, s15                                ; d72d00c0 00001fbf
	v_cmp_gt_u32_e64 s97, s19, v182                             ; d44c0061 00036c13
	v_cmp_gt_u32_e64 s98, s19, v183                             ; d44c0062 00036e13
	s_and_b32 s96, s94, s96                                     ; 8b60605e
	v_cmp_gt_u32_e64 s99, s19, v181                             ; d44c0063 00036a13
	v_cndmask_b32_e64 v187, 0, v144, s53                        ; d50100bb 00d72080
	v_cndmask_b32_e64 v188, 0, v144, s52                        ; d50100bc 00d32080
	v_cndmask_b32_e64 v189, 0, v144, s55                        ; d50100bd 00df2080
	v_cndmask_b32_e64 v190, 0, v144, s54                        ; d50100be 00db2080
	s_and_b32 s97, s94, s97                                     ; 8b61615e
	s_and_b32 s98, s94, s98                                     ; 8b62625e
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_lshrrev_b32_e32 v192, 3, v192                             ; 33818083
	s_and_b32 s99, s94, s99                                     ; 8b63635e
	v_lshl_or_b32 v187, v187, 16, v188                          ; d65600bb 06f121bb
	v_lshl_or_b32 v189, v189, 16, v190                          ; d65600bd 06f921bd
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b3
	v_mul_lo_u32 v193, 25, v192                                 ; d72c00c1 00038099
	v_cmp_eq_i32_e64 s101, 0, v192                              ; d4420065 00038080
	v_add_nc_u32_e32 v194, v35, v192                            ; 4b858123
	v_cmp_gt_u32_e64 s100, s9, v194                             ; d44c0064 00038409
	v_sub_nc_u32_e32 v191, v191, v193                           ; 4d7f83bf
	s_and_b32 s100, s100, vcc_lo                                ; 8b646a64
	v_lshlrev_b32_e32 v195, 2, v191                             ; 31877e82
	s_and_b32 s100, s100, s101                                  ; 8b646564
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v199, 0, v194, s100                       ; d50100c7 01938480
	v_cndmask_b32_e64 v200, 0, v191, s100                       ; d50100c8 01937e80
	v_cndmask_b32_e64 v198, 0, v34, s100                        ; d50100c6 01924480
	image_load v[96:97], v[198:200], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000860c6
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_cmp_gt_u32_e64 s102, s19, v195                            ; d44c0066 00038613
	v_add_nc_u32_e32 v201, 64, v62                              ; 4b927cc0
	v_add_nc_u32_e32 v196, 1, v195                              ; 4b898681
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshrrev_b32_e32 v202, 2, v201                             ; 33959282
	v_and_b32_e32 v201, 3, v201                                 ; 37939283
	v_add_nc_u32_e32 v197, 2, v195                              ; 4b8b8682
	v_mul_lo_u32 v202, v202, s18                                ; d72c00ca 000025ca
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v203, v202, v66, 2                           ; d64700cb 020a85ca
	v_add_lshl_u32 v202, v202, v64, 2                           ; d64700ca 020a81ca
	v_add_lshl_u32 v203, v203, v201, 3                          ; d64700cb 020f93cb
	v_add_lshl_u32 v202, v202, v201, 3                          ; d64700ca 020f93ca
	s_clause 0x1                                                ; bf850001
	buffer_load_b64 v[100:101], v203, s[24:27], 0 offen         ; e0540000 804664cb
	buffer_load_b64 v[102:103], v202, s[24:27], 0 offen         ; e0540000 804666ca
	v_add_nc_u32_e32 v204, 64, v69                              ; 4b988ac0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v205, 2, v204                             ; 339b9882
	v_add_nc_u32_e32 v195, 3, v195                              ; 4b878683
	v_and_b32_e32 v204, 3, v204                                 ; 37999883
	v_mul_lo_u32 v205, v205, s18                                ; d72c00cd 000025cd
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v206, v205, v73, 2                           ; d64700ce 020a93cd
	v_add_lshl_u32 v205, v205, v71, 2                           ; d64700cd 020a8fcd
	v_add_lshl_u32 v206, v206, v204, 3                          ; d64700ce 020f99ce
	v_add_lshl_u32 v205, v205, v204, 3                          ; d64700cd 020f99cd
	s_and_b32 s102, s100, s102                                  ; 8b666664
	v_add_nc_u32_e32 v207, 64, v77                              ; 4b9e9ac0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v208, 2, v207                             ; 33a19e82
	v_cmp_gt_u32_e64 s103, s19, v196                            ; d44c0067 00038813
	v_and_b32_e32 v207, 3, v207                                 ; 379f9e83
	v_mul_lo_u32 v208, v208, s18                                ; d72c00d0 000025d0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v209, v208, v81, 2                           ; d64700d1 020aa3d0
	v_add_lshl_u32 v208, v208, v79, 2                           ; d64700d0 020a9fd0
	v_add_lshl_u32 v209, v209, v207, 3                          ; d64700d1 020f9fd1
	v_add_lshl_u32 v208, v208, v207, 3                          ; d64700d0 020f9fd0
	v_cmp_gt_u32_e64 s104, s19, v197                            ; d44c0068 00038a13
	v_add_nc_u32_e32 v210, 64, v85                              ; 4ba4aac0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_lshrrev_b32_e32 v211, 2, v210                             ; 33a7a482
	v_cmp_gt_u32_e64 s105, s19, v195                            ; d44c0069 00038613
	v_and_b32_e32 v210, 3, v210                                 ; 37a5a483
	v_mul_lo_u32 v211, v211, s18                                ; d72c00d3 000025d3
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870121
	v_add_lshl_u32 v212, v211, v89, 2                           ; d64700d4 020ab3d3
	v_add_lshl_u32 v211, v211, v87, 2                           ; d64700d3 020aafd3
	v_add_lshl_u32 v212, v212, v210, 3                          ; d64700d4 020fa5d4
	v_add_lshl_u32 v211, v211, v210, 3                          ; d64700d3 020fa5d3
	s_clause 0x5                                                ; bf850005
	buffer_load_b64 v[104:105], v206, s[24:27], 0 offen         ; e0540000 804668ce
	buffer_load_b64 v[106:107], v205, s[24:27], 0 offen         ; e0540000 80466acd
	buffer_load_b64 v[108:109], v209, s[24:27], 0 offen         ; e0540000 80466cd1
	buffer_load_b64 v[110:111], v208, s[24:27], 0 offen         ; e0540000 80466ed0
	buffer_load_b64 v[112:113], v212, s[24:27], 0 offen         ; e0540000 804670d4
	buffer_load_b64 v[114:115], v211, s[24:27], 0 offen         ; e0540000 804672d3
	s_and_b32 s103, s100, s103                                  ; 8b676764
	s_and_b32 s104, s100, s104                                  ; 8b686864
	v_mad_u32_u24 v33, 5, v33, v32                              ; d60b0021 04824285
	s_and_b32 s105, s100, s105                                  ; 8b696964
	v_mad_u32_u24 v76, 9, v77, v76                              ; d60b004c 05329a89
	v_mad_u32_u24 v61, 9, v62, v61                              ; d60b003d 04f67c89
	v_mad_u32_u24 v84, 9, v85, v84                              ; d60b0054 0552aa89
	v_mad_u32_u24 v31, 9, v69, v31                              ; d60b001f 047e8a89
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v116, v6, v145                                ; 36e92306
	v_and_b32_e32 v117, v7, v147                                ; 36eb2707
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v118, v8, v159                                ; 36ed3f08
	v_and_b32_e32 v119, v9, v161                                ; 36ef4309
	v_cndmask_b32_e64 v213, 0, v144, s61                        ; d50100d5 00f72080
	v_cndmask_b32_e64 v214, 0, v144, s60                        ; d50100d6 00f32080
	v_cndmask_b32_e64 v215, 0, v144, s63                        ; d50100d7 00ff2080
	v_cndmask_b32_e64 v216, 0, v144, s62                        ; d50100d8 00fb2080
	v_lshlrev_b32_e32 v33, 4, v33                               ; 30424284
	v_lshlrev_b32_e32 v76, 4, v76                               ; 30989884
	v_lshlrev_b32_e32 v61, 4, v61                               ; 307a7a84
	v_lshlrev_b32_e32 v84, 4, v84                               ; 30a8a884
	v_lshlrev_b32_e32 v31, 4, v31                               ; 303e3e84
	v_lshl_or_b32 v213, v213, 16, v214                          ; d65600d5 075921d5
	ds_store_b128 v2, v[116:119]                                ; db7c0000 00007402
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v116, v12, v173                               ; 36e95b0c
	v_and_b32_e32 v117, v13, v175                               ; 36eb5f0d
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v118, v14, v187                               ; 36ed770e
	v_and_b32_e32 v119, v15, v189                               ; 36ef7b0f
	v_cndmask_b32_e64 v217, 0, v144, s67                        ; d50100d9 010f2080
	v_cndmask_b32_e64 v218, 0, v144, s66                        ; d50100da 010b2080
	v_cndmask_b32_e64 v219, 0, v144, s69                        ; d50100db 01172080
	v_cndmask_b32_e64 v220, 0, v144, s68                        ; d50100dc 01132080
	v_cndmask_b32_e64 v221, 0, v144, s73                        ; d50100dd 01272080
	v_cndmask_b32_e64 v222, 0, v144, s72                        ; d50100de 01232080
	v_lshl_or_b32 v215, v215, 16, v216                          ; d65600d7 076121d7
	v_cndmask_b32_e64 v223, 0, v144, s75                        ; d50100df 012f2080
	v_cndmask_b32_e64 v224, 0, v144, s74                        ; d50100e0 012b2080
	v_cndmask_b32_e64 v225, 0, v144, s79                        ; d50100e1 013f2080
	v_cndmask_b32_e64 v226, 0, v144, s78                        ; d50100e2 013b2080
	v_cndmask_b32_e64 v227, 0, v144, s81                        ; d50100e3 01472080
	v_cndmask_b32_e64 v228, 0, v144, s80                        ; d50100e4 01432080
	v_lshl_or_b32 v217, v217, 16, v218                          ; d65600d9 076921d9
	v_lshl_or_b32 v219, v219, 16, v220                          ; d65600db 077121db
	v_lshl_or_b32 v221, v221, 16, v222                          ; d65600dd 077921dd
	v_lshl_or_b32 v223, v223, 16, v224                          ; d65600df 078121df
	v_lshl_or_b32 v225, v225, 16, v226                          ; d65600e1 078921e1
	v_lshl_or_b32 v227, v227, 16, v228                          ; d65600e3 079121e3
	ds_store_b128 v33, v[116:119]                               ; db7c0000 00007421
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v61, v[16:19] offset:5120                     ; db7c1400 0000103d
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v31, v[20:23] offset:5120                     ; db7c1400 0000141f
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v76, v[24:27] offset:5120                     ; db7c1400 0000184c
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v84, v[36:39] offset:5120                     ; db7c1400 00002454
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_mbcnt_lo_u32_b32 v229, -1, 0                              ; d71f00e5 000100c1
	s_bfe_u32 vcc_hi, s13, 0x40015                              ; 936bff0d 00040015
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	s_mul_i32 s0, vcc_hi, 0xa00                                 ; 9600ff6b 00000a00
	v_and_b32_e32 v230, 15, v229                                ; 37cdca8f
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870099
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	v_mad_u32_u24 v231, 0x50, v230, s0                          ; d60b00e7 0003ccff 00000050
	v_lshlrev_b32_e32 v232, 1, v230                             ; 31d1cc81
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s1, s13, 3                                       ; 8501830d
	s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)     ; bf870481
	v_lshl_add_u32 v233, s1, 4, v232                            ; d64600e9 07a10801
	ds_load_b64 v[16:17], v231                                  ; d9d80000 100000e7
	ds_load_b64 v[18:19], v231 offset:8                         ; d9d80008 120000e7
	ds_load_b64 v[20:21], v231 offset:16                        ; d9d80010 140000e7
	ds_load_b64 v[22:23], v231 offset:24                        ; d9d80018 160000e7
	ds_load_b64 v[120:121], v231 offset:1280                    ; d9d80500 780000e7
	ds_load_b64 v[122:123], v231 offset:1288                    ; d9d80508 7a0000e7
	ds_load_b64 v[124:125], v231 offset:1296                    ; d9d80510 7c0000e7
	ds_load_b64 v[126:127], v231 offset:1304                    ; d9d80518 7e0000e7
	ds_load_u16_d16 v128, v233 offset:5120                      ; da981400 800000e9
	ds_load_u16_d16_hi v128, v233 offset:5264                   ; da9c1490 800000e9
	ds_load_u16_d16 v129, v233 offset:5408                      ; da981520 810000e9
	ds_load_u16_d16_hi v129, v233 offset:5552                   ; da9c15b0 810000e9
	ds_load_u16_d16 v130, v233 offset:5696                      ; da981640 820000e9
	ds_load_u16_d16_hi v130, v233 offset:5840                   ; da9c16d0 820000e9
	ds_load_u16_d16 v131, v233 offset:5984                      ; da981760 830000e9
	ds_load_u16_d16_hi v131, v233 offset:6128                   ; da9c17f0 830000e9
	ds_load_u16_d16 v132, v233 offset:6272                      ; da981880 840000e9
	ds_load_u16_d16_hi v132, v233 offset:6416                   ; da9c1910 840000e9
	ds_load_u16_d16 v133, v233 offset:6560                      ; da9819a0 850000e9
	ds_load_u16_d16_hi v133, v233 offset:6704                   ; da9c1a30 850000e9
	ds_load_u16_d16 v134, v233 offset:6848                      ; da981ac0 860000e9
	ds_load_u16_d16_hi v134, v233 offset:6992                   ; da9c1b50 860000e9
	ds_load_u16_d16 v135, v233 offset:7136                      ; da981be0 870000e9
	ds_load_u16_d16_hi v135, v233 offset:7280                   ; da9c1c70 870000e9
	s_add_u32 s4, s13, 16                                       ; 8004900d
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_lshr_b32 s5, s4, 3                                        ; 85058304
	v_lshl_add_u32 v232, s5, 4, v232                            ; d64600e8 07a10805
	ds_load_u16_d16 v136, v232 offset:5120                      ; da981400 880000e8
	ds_load_u16_d16_hi v136, v232 offset:5264                   ; da9c1490 880000e8
	ds_load_u16_d16 v137, v232 offset:5408                      ; da981520 890000e8
	ds_load_u16_d16_hi v137, v232 offset:5552                   ; da9c15b0 890000e8
	ds_load_u16_d16 v138, v232 offset:5696                      ; da981640 8a0000e8
	ds_load_u16_d16_hi v138, v232 offset:5840                   ; da9c16d0 8a0000e8
	ds_load_u16_d16 v139, v232 offset:5984                      ; da981760 8b0000e8
	ds_load_u16_d16_hi v139, v232 offset:6128                   ; da9c17f0 8b0000e8
	ds_load_u16_d16 v140, v232 offset:6272                      ; da981880 8c0000e8
	ds_load_u16_d16_hi v140, v232 offset:6416                   ; da9c1910 8c0000e8
	ds_load_u16_d16 v141, v232 offset:6560                      ; da9819a0 8d0000e8
	ds_load_u16_d16_hi v141, v232 offset:6704                   ; da9c1a30 8d0000e8
	ds_load_u16_d16 v142, v232 offset:6848                      ; da981ac0 8e0000e8
	ds_load_u16_d16_hi v142, v232 offset:6992                   ; da9c1b50 8e0000e8
	ds_load_u16_d16 v143, v232 offset:7136                      ; da981be0 8f0000e8
	ds_load_u16_d16_hi v143, v232 offset:7280                   ; da9c1c70 8f0000e8
	ds_load_b64 v[152:153], v231 offset:32                      ; d9d80020 980000e7
	ds_load_b64 v[154:155], v231 offset:40                      ; d9d80028 9a0000e7
	ds_load_b64 v[156:157], v231 offset:48                      ; d9d80030 9c0000e7
	ds_load_b64 v[158:159], v231 offset:56                      ; d9d80038 9e0000e7
	ds_load_b64 v[160:161], v231 offset:1312                    ; d9d80520 a00000e7
	ds_load_b64 v[162:163], v231 offset:1320                    ; d9d80528 a20000e7
	ds_load_b64 v[164:165], v231 offset:1328                    ; d9d80530 a40000e7
	ds_load_b64 v[166:167], v231 offset:1336                    ; d9d80538 a60000e7
	ds_load_u16_d16 v168, v233 offset:7424                      ; da981d00 a80000e9
	v_add_nc_u32_e32 v234, 24, v11                              ; 4bd41698
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v235, v234, s15                                ; d72d00eb 00001fea
	v_lshrrev_b32_e32 v235, 3, v235                             ; 33d7d683
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1) ; bf8700b1
	v_mul_lo_u32 v236, 25, v235                                 ; d72c00ec 0003d699
	v_cmp_eq_i32_e64 s8, 0, v235                                ; d4420008 0003d680
	v_add_nc_u32_e32 v237, v5, v235                             ; 4bdbd705
	v_cmp_gt_u32_e64 s6, s9, v237                               ; d44c0006 0003da09
	v_sub_nc_u32_e32 v234, v234, v236                           ; 4dd5d9ea
	s_and_b32 s6, s6, s28                                       ; 8b061c06
	v_lshlrev_b32_e32 v238, 2, v234                             ; 31ddd482
	s_and_b32 s6, s6, s8                                        ; 8b060806
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_cndmask_b32_e64 v243, 0, v234, s6                         ; d50100f3 001bd480
	v_cndmask_b32_e64 v241, 0, v3, s6                           ; d50100f1 001a0680
	v_cndmask_b32_e64 v242, 0, v237, s6                         ; d50100f2 001bda80
	image_load v[6:7], v[241:243], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000806f1
	v_cmp_gt_u32_e64 s12, s19, v238                             ; d44c000c 0003dc13
	v_add_nc_u32_e32 v239, 1, v238                              ; 4bdfdc81
	v_add_nc_u32_e32 v240, 2, v238                              ; 4be1dc82
	ds_load_u16_d16_hi v168, v233 offset:7568                   ; da9c1d90 a80000e9
	ds_load_u16_d16 v169, v233 offset:7712                      ; da981e20 a90000e9
	ds_load_u16_d16_hi v169, v233 offset:7856                   ; da9c1eb0 a90000e9
	ds_load_u16_d16 v170, v233 offset:8000                      ; da981f40 aa0000e9
	ds_load_u16_d16_hi v170, v233 offset:8144                   ; da9c1fd0 aa0000e9
	ds_load_u16_d16 v171, v233 offset:8288                      ; da982060 ab0000e9
	ds_load_u16_d16_hi v171, v233 offset:8432                   ; da9c20f0 ab0000e9
	v_add_nc_u32_e32 v238, 3, v238                              ; 4bdddc83
	v_add_nc_u32_e32 v11, 25, v11                               ; 4a161699
	s_and_b32 s12, s6, s12                                      ; 8b0c0c06
	v_cmp_gt_u32_e64 s14, s19, v239                             ; d44c000e 0003de13
	v_cmp_gt_u32_e64 s20, s19, v240                             ; d44c0014 0003e013
	v_cmp_gt_u32_e64 s21, s19, v238                             ; d44c0015 0003dc13
	v_mul_hi_u32 v244, v11, s15                                 ; d72d00f4 00001f0b
	s_and_b32 s14, s6, s14                                      ; 8b0e0e06
	s_and_b32 s20, s6, s20                                      ; 8b141406
	s_and_b32 s21, s6, s21                                      ; 8b151506
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v244, 3, v244                             ; 33e9e883
	v_add_nc_u32_e32 v5, v5, v244                               ; 4a0be905
	v_cmp_eq_i32_e64 s23, 0, v244                               ; d4420017 0003e880
	v_mul_lo_u32 v245, 25, v244                                 ; d72c00f5 0003e899
	v_cmp_gt_u32_e64 s22, s9, v5                                ; d44c0016 00020a09
	s_and_b32 s22, s22, s28                                     ; 8b161c16
	v_sub_nc_u32_e32 v11, v11, v245                             ; 4c17eb0b
	s_and_b32 s22, s22, s23                                     ; 8b161716
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(VALU_DEP_1) ; bf8700d9
	v_cndmask_b32_e64 v250, 0, v5, s22                          ; d50100fa 005a0a80
	v_cndmask_b32_e64 v249, 0, v3, s22                          ; d50100f9 005a0680
	v_cndmask_b32_e64 v251, 0, v11, s22                         ; d50100fb 005a1680
	image_load v[4:5], v[249:251], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 000804f9
	v_lshlrev_b32_e32 v246, 2, v11                              ; 31ec1682
	v_cmp_gt_u32_e64 s28, s19, v246                             ; d44c001c 0003ec13
	v_add_nc_u32_e32 v248, 2, v246                              ; 4bf1ec82
	v_add_nc_u32_e32 v247, 1, v246                              ; 4befec81
	ds_load_u16_d16 v172, v233 offset:8576                      ; da982180 ac0000e9
	ds_load_u16_d16_hi v172, v233 offset:8720                   ; da9c2210 ac0000e9
	ds_load_u16_d16 v173, v233 offset:8864                      ; da9822a0 ad0000e9
	ds_load_u16_d16_hi v173, v233 offset:9008                   ; da9c2330 ad0000e9
	ds_load_u16_d16 v174, v233 offset:9152                      ; da9823c0 ae0000e9
	ds_load_u16_d16_hi v174, v233 offset:9296                   ; da9c2450 ae0000e9
	ds_load_u16_d16 v175, v233 offset:9440                      ; da9824e0 af0000e9
	v_add_nc_u32_e32 v246, 3, v246                              ; 4bedec83
	v_add_nc_u32_e32 v252, 24, v41                              ; 4bf85298
	s_and_b32 s28, s22, s28                                     ; 8b1c1c16
	v_cmp_gt_u32_e64 s30, s19, v248                             ; d44c001e 0003f013
	v_cmp_gt_u32_e64 s29, s19, v247                             ; d44c001d 0003ee13
	v_cmp_gt_u32_e64 s31, s19, v246                             ; d44c001f 0003ec13
	v_mul_hi_u32 v253, v252, s15                                ; d72d00fd 00001ffc
	s_and_b32 s29, s22, s29                                     ; 8b1d1d16
	s_and_b32 s30, s22, s30                                     ; 8b1e1e16
	s_and_b32 s31, s22, s31                                     ; 8b1f1f16
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v253, 3, v253                             ; 33fbfa83
	v_cmp_eq_i32_e64 s41, 0, v253                               ; d4420029 0003fa80
	v_add_nc_u32_e32 v255, v35, v253                            ; 4bfffb23
	v_mul_lo_u32 v254, 25, v253                                 ; d72c00fe 0003fa99
	v_cmp_gt_u32_e64 s40, s9, v255                              ; d44c0028 0003fe09
	s_and_b32 s40, s40, vcc_lo                                  ; 8b286a28
	v_sub_nc_u32_e32 v252, v252, v254                           ; 4df9fdfc
	s_and_b32 s40, s40, s41                                     ; 8b282928
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c9
	v_cndmask_b32_e64 v9, 0, v34, s40                           ; d5010009 00a24480
	v_cndmask_b32_e64 v10, 0, v255, s40                         ; d501000a 00a3fe80
	v_cndmask_b32_e64 v11, 0, v252, s40                         ; d501000b 00a3f880
	v_lshlrev_b32_e32 v1, 2, v252                               ; 3003f882
	v_add_nc_u32_e32 v8, 2, v1                                  ; 4a100282
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_cmp_gt_u32_e64 s44, s19, v8                               ; d44c002c 00021013
	image_load v[8:9], v[9:11], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080809
	v_add_nc_u32_e32 v3, 1, v1                                  ; 4a060281
	ds_load_u16_d16_hi v175, v233 offset:9584                   ; da9c2570 af0000e9
	ds_load_u16_d16 v176, v232 offset:7424                      ; da981d00 b00000e8
	ds_load_u16_d16_hi v176, v232 offset:7568                   ; da9c1d90 b00000e8
	ds_load_u16_d16 v177, v232 offset:7712                      ; da981e20 b10000e8
	ds_load_u16_d16_hi v177, v232 offset:7856                   ; da9c1eb0 b10000e8
	ds_load_u16_d16 v178, v232 offset:8000                      ; da981f40 b20000e8
	ds_load_u16_d16_hi v178, v232 offset:8144                   ; da9c1fd0 b20000e8
	v_cmp_gt_u32_e64 s42, s19, v1                               ; d44c002a 00020213
	v_add_nc_u32_e32 v1, 3, v1                                  ; 4a020283
	v_add_nc_u32_e32 v41, 25, v41                               ; 4a525299
	v_cmp_gt_u32_e64 s43, s19, v3                               ; d44c002b 00020613
	s_and_b32 s42, s40, s42                                     ; 8b2a2a28
	v_cmp_gt_u32_e64 s45, s19, v1                               ; d44c002d 00020213
	v_mul_hi_u32 v12, v41, s15                                  ; d72d000c 00001f29
	s_and_b32 s43, s40, s43                                     ; 8b2b2b28
	s_and_b32 s44, s40, s44                                     ; 8b2c2c28
	s_and_b32 s45, s40, s45                                     ; 8b2d2d28
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_lshrrev_b32_e32 v12, 3, v12                               ; 32181883
	v_mul_lo_u32 v13, 25, v12                                   ; d72c000d 00021899
	v_add_nc_u32_e32 v35, v35, v12                              ; 4a461923
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_cmp_gt_u32_e64 s9, s9, v35                                ; d44c0009 00024609
	v_sub_nc_u32_e32 v41, v41, v13                              ; 4c521b29
	s_and_b32 s9, s9, vcc_lo                                    ; 8b096a09
	v_cmp_eq_i32_e32 vcc_lo, 0, v12                             ; 7c841880
	v_lshlrev_b32_e32 v14, 2, v41                               ; 301c5282
	s_and_b32 vcc_lo, s9, vcc_lo                                ; 8b6a6a09
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v27, 0, v41 :: v_dual_cndmask_b32 v26, 0, v35 ; ca525280 1b1a4680
	v_cndmask_b32_e32 v25, 0, v34, vcc_lo                       ; 02324480
	image_load v[10:11], v[25:27], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080a19
	ds_load_u16_d16 v179, v232 offset:8288                      ; da982060 b30000e8
	s_movk_i32 s49, 0x60                                        ; b0310060
	v_cmp_gt_u32_e64 s46, s19, v14                              ; d44c002e 00021c13
	v_add_nc_u32_e32 v24, 2, v14                                ; 4a301c82
	v_add_nc_u32_e32 v15, 1, v14                                ; 4a1e1c81
	v_add_nc_u32_e32 v62, s49, v62                              ; 4a7c7c31
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_lshrrev_b32_e32 v30, 2, v62                               ; 323c7c82
	v_add_nc_u32_e32 v14, 3, v14                                ; 4a1c1c83
	v_cmp_gt_u32_e64 s48, s19, v24                              ; d44c0030 00023013
	v_cmp_gt_u32_e64 s47, s19, v15                              ; d44c002f 00021e13
	v_and_b32_e32 v62, 3, v62                                   ; 367c7c83
	v_mul_lo_u32 v30, v30, s18                                  ; d72c001e 0000251e
	v_cmp_gt_u32_e64 s19, s19, v14                              ; d44c0013 00021c13
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v66, v30, v66, 2                             ; d6470042 020a851e
	s_and_b32 s46, vcc_lo, s46                                  ; 8b2e2e6a
	v_add_nc_u32_e32 v69, s49, v69                              ; 4a8a8a31
	v_add_lshl_u32 v30, v30, v64, 2                             ; d647001e 020a811e
	s_and_b32 s47, vcc_lo, s47                                  ; 8b2f2f6a
	v_add_lshl_u32 v66, v66, v62, 3                             ; d6470042 020e7d42
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_lshrrev_b32_e32 v32, 2, v69                               ; 32408a82
	v_and_b32_e32 v69, 3, v69                                   ; 368a8a83
	v_add_lshl_u32 v30, v30, v62, 3                             ; d647001e 020e7d1e
	v_mul_lo_u32 v32, v32, s18                                  ; d72c0020 00002520
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_add_lshl_u32 v73, v32, v73, 2                             ; d6470049 020a9320
	s_and_b32 s48, vcc_lo, s48                                  ; 8b30306a
	v_add_nc_u32_e32 v77, s49, v77                              ; 4a9a9a31
	v_add_lshl_u32 v32, v32, v71, 2                             ; d6470020 020a8f20
	s_and_b32 s19, vcc_lo, s19                                  ; 8b13136a
	v_add_lshl_u32 v73, v73, v69, 3                             ; d6470049 020e8b49
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b3
	v_lshrrev_b32_e32 v34, 2, v77                               ; 32449a82
	v_and_b32_e32 v77, 3, v77                                   ; 369a9a83
	v_add_lshl_u32 v32, v32, v69, 3                             ; d6470020 020e8b20
	v_mul_lo_u32 v34, v34, s18                                  ; d72c0022 00002522
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b1
	v_add_lshl_u32 v81, v34, v81, 2                             ; d6470051 020aa322
	v_add_nc_u32_e32 v85, s49, v85                              ; 4aaaaa31
	v_add_lshl_u32 v34, v34, v79, 2                             ; d6470022 020a9f22
	v_add_lshl_u32 v81, v81, v77, 3                             ; d6470051 020e9b51
	v_lshrrev_b32_e32 v35, 2, v85                               ; 3246aa82
	v_and_b32_e32 v85, 3, v85                                   ; 36aaaa83
	v_add_lshl_u32 v34, v34, v77, 3                             ; d6470022 020e9b22
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870093
	v_mul_lo_u32 v35, v35, s18                                  ; d72c0023 00002523
	v_add_lshl_u32 v89, v35, v89, 2                             ; d6470059 020ab323
	v_add_lshl_u32 v35, v35, v87, 2                             ; d6470023 020aaf23
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_lshl_u32 v89, v89, v85, 3                             ; d6470059 020eab59
	v_add_lshl_u32 v35, v35, v85, 3                             ; d6470023 020eab23
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[12:13], v66, s[24:27], 0 offen            ; e0540000 80460c42
	buffer_load_b64 v[14:15], v30, s[24:27], 0 offen            ; e0540000 80460e1e
	buffer_load_b64 v[24:25], v73, s[24:27], 0 offen            ; e0540000 80461849
	buffer_load_b64 v[26:27], v32, s[24:27], 0 offen            ; e0540000 80461a20
	buffer_load_b64 v[36:37], v81, s[24:27], 0 offen            ; e0540000 80462451
	buffer_load_b64 v[38:39], v34, s[24:27], 0 offen            ; e0540000 80462622
	buffer_load_b64 v[64:65], v89, s[24:27], 0 offen            ; e0540000 80464059
	buffer_load_b64 v[66:67], v35, s[24:27], 0 offen            ; e0540000 80464223
	ds_load_u16_d16_hi v179, v232 offset:8432                   ; da9c20f0 b30000e8
	ds_load_u16_d16 v180, v232 offset:8576                      ; da982180 b40000e8
	ds_load_u16_d16_hi v180, v232 offset:8720                   ; da9c2210 b40000e8
	ds_load_u16_d16 v181, v232 offset:8864                      ; da9822a0 b50000e8
	ds_load_u16_d16_hi v181, v232 offset:9008                   ; da9c2330 b50000e8
	ds_load_u16_d16 v182, v232 offset:9152                      ; da9823c0 b60000e8
	ds_load_u16_d16_hi v182, v232 offset:9296                   ; da9c2450 b60000e8
	ds_load_u16_d16 v183, v232 offset:9440                      ; da9824e0 b70000e8
	ds_load_u16_d16_hi v183, v232 offset:9584                   ; da9c2570 b70000e8
	s_waitcnt vmcnt(35)                                         ; bf898ff7
	v_and_b32_e32 v68, v28, v213                                ; 3689ab1c
	v_and_b32_e32 v69, v29, v215                                ; 368baf1d
	s_waitcnt vmcnt(34)                                         ; bf898bf7
	v_and_b32_e32 v70, v42, v217                                ; 368db32a
	v_and_b32_e32 v71, v43, v219                                ; 368fb72b
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[184:191], v[16:23], v[128:135], 0 ; cc4040b8 1a030110
	v_wmma_f32_16x16x16_f16 v[192:199], v[120:127], v[128:135], 0 ; cc4040c0 1a030178
	s_waitcnt vmcnt(33)                                         ; bf8987f7
	v_and_b32_e32 v40, v44, v221                                ; 3651bb2c
	v_and_b32_e32 v41, v45, v223                                ; 3653bf2d
	s_waitcnt vmcnt(32)                                         ; bf8983f7
	v_and_b32_e32 v42, v46, v225                                ; 3655c32e
	v_and_b32_e32 v43, v47, v227                                ; 3657c72f
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[16:23], v[136:143], 0 ; cc404080 1a031110
	v_wmma_f32_16x16x16_f16 v[16:23], v[120:127], v[136:143], 0 ; cc404010 1a031178
	ds_store_b128 v2, v[68:71] offset:2560                      ; db7c0a00 00004402
	ds_store_b128 v33, v[40:43] offset:2560                     ; db7c0a00 00002821
	s_waitcnt vmcnt(30)                                         ; bf897bf7
	ds_store_b128 v61, v[48:51] offset:9728                     ; db7c2600 0000303d
	s_waitcnt vmcnt(28)                                         ; bf8973f7
	ds_store_b128 v31, v[52:55] offset:9728                     ; db7c2600 0000341f
	s_waitcnt vmcnt(26)                                         ; bf896bf7
	ds_store_b128 v76, v[56:59] offset:9728                     ; db7c2600 0000384c
	s_waitcnt vmcnt(24)                                         ; bf8963f7
	ds_store_b128 v84, v[92:95] offset:9728                     ; db7c2600 00005c54
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_wmma_f32_16x16x16_f16 v[184:191], v[152:159], v[168:175], v[184:191] ; cc4040b8 1ee35198
	v_wmma_f32_16x16x16_f16 v[192:199], v[160:167], v[168:175], v[192:199] ; cc4040c0 1f0351a0
	v_cndmask_b32_e64 v56, 0, v144, s85                         ; d5010038 01572080
	ds_load_b64 v[40:41], v231 offset:2560                      ; d9d80a00 280000e7
	ds_load_b64 v[42:43], v231 offset:2568                      ; d9d80a08 2a0000e7
	ds_load_b64 v[44:45], v231 offset:2576                      ; d9d80a10 2c0000e7
	ds_load_b64 v[46:47], v231 offset:2584                      ; d9d80a18 2e0000e7
	ds_load_b64 v[48:49], v231 offset:3840                      ; d9d80f00 300000e7
	ds_load_b64 v[50:51], v231 offset:3848                      ; d9d80f08 320000e7
	ds_load_b64 v[52:53], v231 offset:3856                      ; d9d80f10 340000e7
	ds_load_b64 v[54:55], v231 offset:3864                      ; d9d80f18 360000e7
	ds_load_u16_d16 v120, v233 offset:9728                      ; da982600 780000e9
	ds_load_u16_d16_hi v120, v233 offset:9872                   ; da9c2690 780000e9
	ds_load_u16_d16 v121, v233 offset:10016                     ; da982720 790000e9
	ds_load_u16_d16_hi v121, v233 offset:10160                  ; da9c27b0 790000e9
	ds_load_u16_d16 v122, v233 offset:10304                     ; da982840 7a0000e9
	ds_load_u16_d16_hi v122, v233 offset:10448                  ; da9c28d0 7a0000e9
	ds_load_u16_d16 v123, v233 offset:10592                     ; da982960 7b0000e9
	ds_load_u16_d16_hi v123, v233 offset:10736                  ; da9c29f0 7b0000e9
	ds_load_u16_d16 v124, v233 offset:10880                     ; da982a80 7c0000e9
	ds_load_u16_d16_hi v124, v233 offset:11024                  ; da9c2b10 7c0000e9
	ds_load_u16_d16 v125, v233 offset:11168                     ; da982ba0 7d0000e9
	ds_load_u16_d16_hi v125, v233 offset:11312                  ; da9c2c30 7d0000e9
	ds_load_u16_d16 v126, v233 offset:11456                     ; da982cc0 7e0000e9
	ds_load_u16_d16_hi v126, v233 offset:11600                  ; da9c2d50 7e0000e9
	ds_load_u16_d16 v127, v233 offset:11744                     ; da982de0 7f0000e9
	ds_load_u16_d16_hi v127, v233 offset:11888                  ; da9c2e70 7f0000e9
	ds_load_u16_d16 v136, v232 offset:9728                      ; da982600 880000e8
	ds_load_u16_d16_hi v136, v232 offset:9872                   ; da9c2690 880000e8
	ds_load_u16_d16 v137, v232 offset:10016                     ; da982720 890000e8
	ds_load_u16_d16_hi v137, v232 offset:10160                  ; da9c27b0 890000e8
	ds_load_u16_d16 v138, v232 offset:10304                     ; da982840 8a0000e8
	ds_load_u16_d16_hi v138, v232 offset:10448                  ; da9c28d0 8a0000e8
	ds_load_u16_d16 v139, v232 offset:10592                     ; da982960 8b0000e8
	ds_load_u16_d16_hi v139, v232 offset:10736                  ; da9c29f0 8b0000e8
	ds_load_u16_d16 v140, v232 offset:10880                     ; da982a80 8c0000e8
	ds_load_u16_d16_hi v140, v232 offset:11024                  ; da9c2b10 8c0000e8
	ds_load_u16_d16 v141, v232 offset:11168                     ; da982ba0 8d0000e8
	ds_load_u16_d16_hi v141, v232 offset:11312                  ; da9c2c30 8d0000e8
	ds_load_u16_d16 v142, v232 offset:11456                     ; da982cc0 8e0000e8
	ds_load_u16_d16_hi v142, v232 offset:11600                  ; da9c2d50 8e0000e8
	ds_load_u16_d16 v143, v232 offset:11744                     ; da982de0 8f0000e8
	ds_load_u16_d16_hi v143, v232 offset:11888                  ; da9c2e70 8f0000e8
	ds_load_b64 v[168:169], v231 offset:2592                    ; d9d80a20 a80000e7
	ds_load_b64 v[170:171], v231 offset:2600                    ; d9d80a28 aa0000e7
	ds_load_b64 v[172:173], v231 offset:2608                    ; d9d80a30 ac0000e7
	ds_load_b64 v[174:175], v231 offset:2616                    ; d9d80a38 ae0000e7
	v_cndmask_b32_e64 v57, 0, v144, s84                         ; d5010039 01532080
	v_cndmask_b32_e64 v58, 0, v144, s87                         ; d501003a 015f2080
	v_cndmask_b32_e64 v59, 0, v144, s86                         ; d501003b 015b2080
	v_wmma_f32_16x16x16_f16 v[128:135], v[152:159], v[176:183], v[128:135] ; cc404080 1e036198
	v_wmma_f32_16x16x16_f16 v[16:23], v[160:167], v[176:183], v[16:23] ; cc404010 1c4361a0
	v_lshl_or_b32 v56, v56, 16, v57                             ; d6560038 04e52138
	v_lshl_or_b32 v58, v58, 16, v59                             ; d656003a 04ed213a
	ds_load_b64 v[152:153], v231 offset:3872                    ; d9d80f20 980000e7
	ds_load_b64 v[154:155], v231 offset:3880                    ; d9d80f28 9a0000e7
	ds_load_b64 v[156:157], v231 offset:3888                    ; d9d80f30 9c0000e7
	ds_load_b64 v[158:159], v231 offset:3896                    ; d9d80f38 9e0000e7
	ds_load_u16_d16 v160, v233 offset:12032                     ; da982f00 a00000e9
	ds_load_u16_d16_hi v160, v233 offset:12176                  ; da9c2f90 a00000e9
	ds_load_u16_d16 v161, v233 offset:12320                     ; da983020 a10000e9
	ds_load_u16_d16_hi v161, v233 offset:12464                  ; da9c30b0 a10000e9
	ds_load_u16_d16 v162, v233 offset:12608                     ; da983140 a20000e9
	ds_load_u16_d16_hi v162, v233 offset:12752                  ; da9c31d0 a20000e9
	ds_load_u16_d16 v163, v233 offset:12896                     ; da983260 a30000e9
	ds_load_u16_d16_hi v163, v233 offset:13040                  ; da9c32f0 a30000e9
	ds_load_u16_d16 v164, v233 offset:13184                     ; da983380 a40000e9
	ds_load_u16_d16_hi v164, v233 offset:13328                  ; da9c3410 a40000e9
	ds_load_u16_d16 v165, v233 offset:13472                     ; da9834a0 a50000e9
	ds_load_u16_d16_hi v165, v233 offset:13616                  ; da9c3530 a50000e9
	ds_load_u16_d16 v166, v233 offset:13760                     ; da9835c0 a60000e9
	ds_load_u16_d16_hi v166, v233 offset:13904                  ; da9c3650 a60000e9
	ds_load_u16_d16 v167, v233 offset:14048                     ; da9836e0 a70000e9
	ds_load_u16_d16_hi v167, v233 offset:14192                  ; da9c3770 a70000e9
	ds_load_u16_d16 v176, v232 offset:12032                     ; da982f00 b00000e8
	ds_load_u16_d16_hi v176, v232 offset:12176                  ; da9c2f90 b00000e8
	ds_load_u16_d16 v177, v232 offset:12320                     ; da983020 b10000e8
	ds_load_u16_d16_hi v177, v232 offset:12464                  ; da9c30b0 b10000e8
	ds_load_u16_d16 v178, v232 offset:12608                     ; da983140 b20000e8
	ds_load_u16_d16_hi v178, v232 offset:12752                  ; da9c31d0 b20000e8
	ds_load_u16_d16 v179, v232 offset:12896                     ; da983260 b30000e8
	ds_load_u16_d16_hi v179, v232 offset:13040                  ; da9c32f0 b30000e8
	ds_load_u16_d16 v180, v232 offset:13184                     ; da983380 b40000e8
	ds_load_u16_d16_hi v180, v232 offset:13328                  ; da9c3410 b40000e8
	ds_load_u16_d16 v181, v232 offset:13472                     ; da9834a0 b50000e8
	ds_load_u16_d16_hi v181, v232 offset:13616                  ; da9c3530 b50000e8
	ds_load_u16_d16 v182, v232 offset:13760                     ; da9835c0 b60000e8
	ds_load_u16_d16_hi v182, v232 offset:13904                  ; da9c3650 b60000e8
	ds_load_u16_d16 v183, v232 offset:14048                     ; da9836e0 b70000e8
	ds_load_u16_d16_hi v183, v232 offset:14192                  ; da9c3770 b70000e8
	v_cndmask_b32_e64 v60, 0, v144, s91                         ; d501003c 016f2080
	v_cndmask_b32_e64 v62, 0, v144, s90                         ; d501003e 016b2080
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[184:191], v[40:47], v[120:127], v[184:191] ; cc4040b8 1ee2f128
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[40:47], v[136:143], v[128:135] ; cc404080 1e031128
	s_waitcnt vmcnt(23)                                         ; bf895ff7
	v_and_b32_e32 v40, v74, v56                                 ; 3650714a
	v_and_b32_e32 v41, v75, v58                                 ; 3652754b
	v_cndmask_b32_e64 v63, 0, v144, s93                         ; d501003f 01772080
	v_cndmask_b32_e64 v68, 0, v144, s92                         ; d5010044 01732080
	v_cndmask_b32_e64 v69, 0, v144, s97                         ; d5010045 01872080
	v_cndmask_b32_e64 v70, 0, v144, s96                         ; d5010046 01832080
	v_cndmask_b32_e64 v71, 0, v144, s99                         ; d5010047 018f2080
	v_cndmask_b32_e64 v72, 0, v144, s98                         ; d5010048 018b2080
	v_lshl_or_b32 v60, v60, 16, v62                             ; d656003c 04f9213c
	v_cndmask_b32_e64 v73, 0, v144, s103                        ; d5010049 019f2080
	v_cndmask_b32_e64 v77, 0, v144, s102                        ; d501004d 019b2080
	v_cndmask_b32_e64 v78, 0, v144, s105                        ; d501004e 01a72080
	v_cndmask_b32_e64 v79, 0, v144, s104                        ; d501004f 01a32080
	v_wmma_f32_16x16x16_f16 v[192:199], v[48:55], v[120:127], v[192:199] ; cc4040c0 1f02f130
	v_wmma_f32_16x16x16_f16 v[16:23], v[48:55], v[136:143], v[16:23] ; cc404010 1c431130
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[184:191], v[168:175], v[160:167], v[184:191] ; cc4040b8 1ee341a8
	v_lshl_or_b32 v63, v63, 16, v68                             ; d656003f 0511213f
	v_lshl_or_b32 v69, v69, 16, v70                             ; d6560045 05192145
	v_lshl_or_b32 v71, v71, 16, v72                             ; d6560047 05212147
	s_waitcnt vmcnt(22)                                         ; bf895bf7
	v_and_b32_e32 v42, v82, v60                                 ; 36547952
	v_lshl_or_b32 v73, v73, 16, v77                             ; d6560049 05352149
	v_lshl_or_b32 v78, v78, 16, v79                             ; d656004e 053d214e
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[168:175], v[176:183], v[128:135] ; cc404080 1e0361a8
	v_wmma_f32_16x16x16_f16 v[192:199], v[152:159], v[160:167], v[192:199] ; cc4040c0 1f034198
	v_wmma_f32_16x16x16_f16 v[16:23], v[152:159], v[176:183], v[16:23] ; cc404010 1c436198
	v_and_b32_e32 v43, v83, v63                                 ; 36567f53
	ds_store_b128 v2, v[40:43]                                  ; db7c0000 00002802
	s_waitcnt vmcnt(21)                                         ; bf8957f7
	v_and_b32_e32 v40, v90, v69                                 ; 36508b5a
	v_and_b32_e32 v41, v91, v71                                 ; 36528f5b
	s_waitcnt vmcnt(20)                                         ; bf8953f7
	v_and_b32_e32 v42, v96, v73                                 ; 36549360
	v_and_b32_e32 v43, v97, v78                                 ; 36569d61
	ds_store_b128 v33, v[40:43]                                 ; db7c0000 00002821
	s_waitcnt vmcnt(18)                                         ; bf894bf7
	ds_store_b128 v61, v[100:103] offset:5120                   ; db7c1400 0000643d
	s_waitcnt vmcnt(16)                                         ; bf8943f7
	ds_store_b128 v31, v[104:107] offset:5120                   ; db7c1400 0000681f
	s_waitcnt vmcnt(14)                                         ; bf893bf7
	ds_store_b128 v76, v[108:111] offset:5120                   ; db7c1400 00006c4c
	s_waitcnt vmcnt(12)                                         ; bf8933f7
	ds_store_b128 v84, v[112:115] offset:5120                   ; db7c1400 00007054
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[40:41], v231                                  ; d9d80000 280000e7
	ds_load_b64 v[42:43], v231 offset:8                         ; d9d80008 2a0000e7
	ds_load_b64 v[44:45], v231 offset:16                        ; d9d80010 2c0000e7
	ds_load_b64 v[46:47], v231 offset:24                        ; d9d80018 2e0000e7
	ds_load_b64 v[48:49], v231 offset:1280                      ; d9d80500 300000e7
	ds_load_b64 v[50:51], v231 offset:1288                      ; d9d80508 320000e7
	ds_load_b64 v[52:53], v231 offset:1296                      ; d9d80510 340000e7
	ds_load_b64 v[54:55], v231 offset:1304                      ; d9d80518 360000e7
	ds_load_u16_d16 v88, v233 offset:5120                       ; da981400 580000e9
	ds_load_u16_d16_hi v88, v233 offset:5264                    ; da9c1490 580000e9
	ds_load_u16_d16 v89, v233 offset:5408                       ; da981520 590000e9
	ds_load_u16_d16_hi v89, v233 offset:5552                    ; da9c15b0 590000e9
	ds_load_u16_d16 v90, v233 offset:5696                       ; da981640 5a0000e9
	ds_load_u16_d16_hi v90, v233 offset:5840                    ; da9c16d0 5a0000e9
	ds_load_u16_d16 v91, v233 offset:5984                       ; da981760 5b0000e9
	ds_load_u16_d16_hi v91, v233 offset:6128                    ; da9c17f0 5b0000e9
	ds_load_u16_d16 v92, v233 offset:6272                       ; da981880 5c0000e9
	ds_load_u16_d16_hi v92, v233 offset:6416                    ; da9c1910 5c0000e9
	ds_load_u16_d16 v93, v233 offset:6560                       ; da9819a0 5d0000e9
	ds_load_u16_d16_hi v93, v233 offset:6704                    ; da9c1a30 5d0000e9
	ds_load_u16_d16 v94, v233 offset:6848                       ; da981ac0 5e0000e9
	ds_load_u16_d16_hi v94, v233 offset:6992                    ; da9c1b50 5e0000e9
	ds_load_u16_d16 v95, v233 offset:7136                       ; da981be0 5f0000e9
	ds_load_u16_d16_hi v95, v233 offset:7280                    ; da9c1c70 5f0000e9
	ds_load_u16_d16 v96, v232 offset:5120                       ; da981400 600000e8
	ds_load_u16_d16_hi v96, v232 offset:5264                    ; da9c1490 600000e8
	ds_load_u16_d16 v97, v232 offset:5408                       ; da981520 610000e8
	ds_load_u16_d16_hi v97, v232 offset:5552                    ; da9c15b0 610000e8
	ds_load_u16_d16 v98, v232 offset:5696                       ; da981640 620000e8
	ds_load_u16_d16_hi v98, v232 offset:5840                    ; da9c16d0 620000e8
	ds_load_u16_d16 v99, v232 offset:5984                       ; da981760 630000e8
	ds_load_u16_d16_hi v99, v232 offset:6128                    ; da9c17f0 630000e8
	ds_load_u16_d16 v100, v232 offset:6272                      ; da981880 640000e8
	ds_load_u16_d16_hi v100, v232 offset:6416                   ; da9c1910 640000e8
	ds_load_u16_d16 v101, v232 offset:6560                      ; da9819a0 650000e8
	ds_load_u16_d16_hi v101, v232 offset:6704                   ; da9c1a30 650000e8
	ds_load_u16_d16 v102, v232 offset:6848                      ; da981ac0 660000e8
	ds_load_u16_d16_hi v102, v232 offset:6992                   ; da9c1b50 660000e8
	ds_load_u16_d16 v103, v232 offset:7136                      ; da981be0 670000e8
	ds_load_u16_d16_hi v103, v232 offset:7280                   ; da9c1c70 670000e8
	ds_load_b64 v[104:105], v231 offset:32                      ; d9d80020 680000e7
	ds_load_b64 v[106:107], v231 offset:40                      ; d9d80028 6a0000e7
	ds_load_b64 v[108:109], v231 offset:48                      ; d9d80030 6c0000e7
	ds_load_b64 v[110:111], v231 offset:56                      ; d9d80038 6e0000e7
	ds_load_b64 v[112:113], v231 offset:1312                    ; d9d80520 700000e7
	ds_load_b64 v[114:115], v231 offset:1320                    ; d9d80528 720000e7
	ds_load_b64 v[116:117], v231 offset:1328                    ; d9d80530 740000e7
	ds_load_b64 v[118:119], v231 offset:1336                    ; d9d80538 760000e7
	ds_load_u16_d16 v120, v233 offset:7424                      ; da981d00 780000e9
	ds_load_u16_d16_hi v120, v233 offset:7568                   ; da9c1d90 780000e9
	ds_load_u16_d16 v121, v233 offset:7712                      ; da981e20 790000e9
	ds_load_u16_d16_hi v121, v233 offset:7856                   ; da9c1eb0 790000e9
	ds_load_u16_d16 v122, v233 offset:8000                      ; da981f40 7a0000e9
	ds_load_u16_d16_hi v122, v233 offset:8144                   ; da9c1fd0 7a0000e9
	ds_load_u16_d16 v123, v233 offset:8288                      ; da982060 7b0000e9
	ds_load_u16_d16_hi v123, v233 offset:8432                   ; da9c20f0 7b0000e9
	ds_load_u16_d16 v124, v233 offset:8576                      ; da982180 7c0000e9
	ds_load_u16_d16_hi v124, v233 offset:8720                   ; da9c2210 7c0000e9
	ds_load_u16_d16 v125, v233 offset:8864                      ; da9822a0 7d0000e9
	ds_load_u16_d16_hi v125, v233 offset:9008                   ; da9c2330 7d0000e9
	ds_load_u16_d16 v126, v233 offset:9152                      ; da9823c0 7e0000e9
	ds_load_u16_d16_hi v126, v233 offset:9296                   ; da9c2450 7e0000e9
	ds_load_u16_d16 v127, v233 offset:9440                      ; da9824e0 7f0000e9
	ds_load_u16_d16_hi v127, v233 offset:9584                   ; da9c2570 7f0000e9
	ds_load_u16_d16 v136, v232 offset:7424                      ; da981d00 880000e8
	ds_load_u16_d16_hi v136, v232 offset:7568                   ; da9c1d90 880000e8
	ds_load_u16_d16 v137, v232 offset:7712                      ; da981e20 890000e8
	ds_load_u16_d16_hi v137, v232 offset:7856                   ; da9c1eb0 890000e8
	ds_load_u16_d16 v138, v232 offset:8000                      ; da981f40 8a0000e8
	ds_load_u16_d16_hi v138, v232 offset:8144                   ; da9c1fd0 8a0000e8
	ds_load_u16_d16 v139, v232 offset:8288                      ; da982060 8b0000e8
	ds_load_u16_d16_hi v139, v232 offset:8432                   ; da9c20f0 8b0000e8
	ds_load_u16_d16 v140, v232 offset:8576                      ; da982180 8c0000e8
	ds_load_u16_d16_hi v140, v232 offset:8720                   ; da9c2210 8c0000e8
	ds_load_u16_d16 v141, v232 offset:8864                      ; da9822a0 8d0000e8
	ds_load_u16_d16_hi v141, v232 offset:9008                   ; da9c2330 8d0000e8
	ds_load_u16_d16 v142, v232 offset:9152                      ; da9823c0 8e0000e8
	ds_load_u16_d16_hi v142, v232 offset:9296                   ; da9c2450 8e0000e8
	ds_load_u16_d16 v143, v232 offset:9440                      ; da9824e0 8f0000e8
	ds_load_u16_d16_hi v143, v232 offset:9584                   ; da9c2570 8f0000e8
	v_cndmask_b32_e64 v80, 0, v144, s14                         ; d5010050 003b2080
	v_cndmask_b32_e64 v81, 0, v144, s12                         ; d5010051 00332080
	v_cndmask_b32_e64 v82, 0, v144, s21                         ; d5010052 00572080
	v_cndmask_b32_e64 v83, 0, v144, s20                         ; d5010053 00532080
	v_cndmask_b32_e64 v85, 0, v144, s29                         ; d5010055 00772080
	v_cndmask_b32_e64 v86, 0, v144, s28                         ; d5010056 00732080
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[184:191], v[40:47], v[88:95], v[184:191] ; cc4040b8 1ee2b128
	s_waitcnt lgkmcnt(40)                                       ; bf89fe87
	v_wmma_f32_16x16x16_f16 v[128:135], v[40:47], v[96:103], v[128:135] ; cc404080 1e02c128
	v_cndmask_b32_e64 v87, 0, v144, s31                         ; d5010057 007f2080
	v_cndmask_b32_e64 v145, 0, v144, s30                        ; d5010091 007b2080
	v_cndmask_b32_e64 v146, 0, v144, s43                        ; d5010092 00af2080
	v_cndmask_b32_e64 v147, 0, v144, s42                        ; d5010093 00ab2080
	v_cndmask_b32_e64 v148, 0, v144, s45                        ; d5010094 00b72080
	v_lshl_or_b32 v80, v80, 16, v81                             ; d6560050 05452150
	v_lshl_or_b32 v82, v82, 16, v83                             ; d6560052 054d2152
	v_lshl_or_b32 v85, v85, 16, v86                             ; d6560055 05592155
	v_cndmask_b32_e64 v149, 0, v144, s44                        ; d5010095 00b32080
	v_cndmask_b32_e64 v150, 0, v144, s47                        ; d5010096 00bf2080
	v_cndmask_b32_e64 v151, 0, v144, s46                        ; d5010097 00bb2080
	v_cndmask_b32_e64 v152, 0, v144, s19                        ; d5010098 004f2080
	v_cndmask_b32_e64 v144, 0, v144, s48                        ; d5010090 00c32080
	v_lshl_or_b32 v87, v87, 16, v145                            ; d6560057 06452157
	v_wmma_f32_16x16x16_f16 v[192:199], v[48:55], v[88:95], v[192:199] ; cc4040c0 1f02b130
	v_wmma_f32_16x16x16_f16 v[16:23], v[48:55], v[96:103], v[16:23] ; cc404010 1c42c130
	v_lshl_or_b32 v146, v146, 16, v147                          ; d6560092 064d2192
	s_waitcnt lgkmcnt(16)                                       ; bf89fd07
	v_wmma_f32_16x16x16_f16 v[184:191], v[104:111], v[120:127], v[184:191] ; cc4040b8 1ee2f168
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v40, v6, v80                                  ; 3650a106
	v_and_b32_e32 v41, v7, v82                                  ; 3652a507
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v42, v4, v85                                  ; 3654ab04
	v_lshl_or_b32 v148, v148, 16, v149                          ; d6560094 06552194
	v_lshl_or_b32 v150, v150, 16, v151                          ; d6560096 065d2196
	v_lshl_or_b32 v152, v152, 16, v144                          ; d6560098 06412198
	v_and_b32_e32 v43, v5, v87                                  ; 3656af05
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_wmma_f32_16x16x16_f16 v[128:135], v[104:111], v[136:143], v[128:135] ; cc404080 1e031168
	v_wmma_f32_16x16x16_f16 v[192:199], v[112:119], v[120:127], v[192:199] ; cc4040c0 1f02f170
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v4, v8, v146                                  ; 36092508
	v_wmma_f32_16x16x16_f16 v[16:23], v[112:119], v[136:143], v[16:23] ; cc404010 1c431170
	v_and_b32_e32 v5, v9, v148                                  ; 360b2909
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v6, v10, v150                                 ; 360d2d0a
	v_and_b32_e32 v7, v11, v152                                 ; 360f310b
	ds_store_b128 v2, v[40:43] offset:2560                      ; db7c0a00 00002802
	ds_store_b128 v33, v[4:7] offset:2560                       ; db7c0a00 00000421
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v61, v[12:15] offset:9728                     ; db7c2600 00000c3d
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v31, v[24:27] offset:9728                     ; db7c2600 0000181f
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v76, v[36:39] offset:9728                     ; db7c2600 0000244c
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v84, v[64:67] offset:9728                     ; db7c2600 00004054
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v231 offset:2560                        ; d9d80a00 080000e7
	ds_load_b64 v[10:11], v231 offset:2568                      ; d9d80a08 0a0000e7
	ds_load_b64 v[12:13], v231 offset:2576                      ; d9d80a10 0c0000e7
	ds_load_b64 v[14:15], v231 offset:2584                      ; d9d80a18 0e0000e7
	ds_load_b64 v[24:25], v231 offset:3840                      ; d9d80f00 180000e7
	ds_load_b64 v[26:27], v231 offset:3848                      ; d9d80f08 1a0000e7
	ds_load_b64 v[28:29], v231 offset:3856                      ; d9d80f10 1c0000e7
	ds_load_b64 v[30:31], v231 offset:3864                      ; d9d80f18 1e0000e7
	ds_load_u16_d16 v32, v233 offset:9728                       ; da982600 200000e9
	ds_load_u16_d16_hi v32, v233 offset:9872                    ; da9c2690 200000e9
	ds_load_u16_d16 v33, v233 offset:10016                      ; da982720 210000e9
	ds_load_u16_d16_hi v33, v233 offset:10160                   ; da9c27b0 210000e9
	ds_load_u16_d16 v34, v233 offset:10304                      ; da982840 220000e9
	ds_load_u16_d16_hi v34, v233 offset:10448                   ; da9c28d0 220000e9
	ds_load_u16_d16 v35, v233 offset:10592                      ; da982960 230000e9
	ds_load_u16_d16_hi v35, v233 offset:10736                   ; da9c29f0 230000e9
	ds_load_u16_d16 v36, v233 offset:10880                      ; da982a80 240000e9
	ds_load_u16_d16_hi v36, v233 offset:11024                   ; da9c2b10 240000e9
	ds_load_u16_d16 v37, v233 offset:11168                      ; da982ba0 250000e9
	ds_load_u16_d16_hi v37, v233 offset:11312                   ; da9c2c30 250000e9
	ds_load_u16_d16 v38, v233 offset:11456                      ; da982cc0 260000e9
	ds_load_u16_d16_hi v38, v233 offset:11600                   ; da9c2d50 260000e9
	ds_load_u16_d16 v39, v233 offset:11744                      ; da982de0 270000e9
	ds_load_u16_d16_hi v39, v233 offset:11888                   ; da9c2e70 270000e9
	ds_load_u16_d16 v40, v232 offset:9728                       ; da982600 280000e8
	ds_load_u16_d16_hi v40, v232 offset:9872                    ; da9c2690 280000e8
	ds_load_u16_d16 v41, v232 offset:10016                      ; da982720 290000e8
	ds_load_u16_d16_hi v41, v232 offset:10160                   ; da9c27b0 290000e8
	ds_load_u16_d16 v42, v232 offset:10304                      ; da982840 2a0000e8
	ds_load_u16_d16_hi v42, v232 offset:10448                   ; da9c28d0 2a0000e8
	ds_load_u16_d16 v43, v232 offset:10592                      ; da982960 2b0000e8
	ds_load_u16_d16_hi v43, v232 offset:10736                   ; da9c29f0 2b0000e8
	ds_load_u16_d16 v44, v232 offset:10880                      ; da982a80 2c0000e8
	ds_load_u16_d16_hi v44, v232 offset:11024                   ; da9c2b10 2c0000e8
	ds_load_u16_d16 v45, v232 offset:11168                      ; da982ba0 2d0000e8
	ds_load_u16_d16_hi v45, v232 offset:11312                   ; da9c2c30 2d0000e8
	ds_load_u16_d16 v46, v232 offset:11456                      ; da982cc0 2e0000e8
	ds_load_u16_d16_hi v46, v232 offset:11600                   ; da9c2d50 2e0000e8
	ds_load_u16_d16 v47, v232 offset:11744                      ; da982de0 2f0000e8
	ds_load_u16_d16_hi v47, v232 offset:11888                   ; da9c2e70 2f0000e8
	ds_load_b64 v[48:49], v231 offset:2592                      ; d9d80a20 300000e7
	ds_load_b64 v[50:51], v231 offset:2600                      ; d9d80a28 320000e7
	ds_load_b64 v[52:53], v231 offset:2608                      ; d9d80a30 340000e7
	ds_load_b64 v[54:55], v231 offset:2616                      ; d9d80a38 360000e7
	ds_load_b64 v[56:57], v231 offset:3872                      ; d9d80f20 380000e7
	ds_load_b64 v[58:59], v231 offset:3880                      ; d9d80f28 3a0000e7
	ds_load_b64 v[60:61], v231 offset:3888                      ; d9d80f30 3c0000e7
	ds_load_b64 v[62:63], v231 offset:3896                      ; d9d80f38 3e0000e7
	ds_load_u16_d16 v64, v233 offset:12032                      ; da982f00 400000e9
	ds_load_u16_d16_hi v64, v233 offset:12176                   ; da9c2f90 400000e9
	ds_load_u16_d16 v65, v233 offset:12320                      ; da983020 410000e9
	ds_load_u16_d16_hi v65, v233 offset:12464                   ; da9c30b0 410000e9
	ds_load_u16_d16 v66, v233 offset:12608                      ; da983140 420000e9
	ds_load_u16_d16_hi v66, v233 offset:12752                   ; da9c31d0 420000e9
	ds_load_u16_d16 v67, v233 offset:12896                      ; da983260 430000e9
	ds_load_u16_d16_hi v67, v233 offset:13040                   ; da9c32f0 430000e9
	ds_load_u16_d16 v68, v233 offset:13184                      ; da983380 440000e9
	ds_load_u16_d16_hi v68, v233 offset:13328                   ; da9c3410 440000e9
	ds_load_u16_d16 v69, v233 offset:13472                      ; da9834a0 450000e9
	ds_load_u16_d16_hi v69, v233 offset:13616                   ; da9c3530 450000e9
	ds_load_u16_d16 v70, v233 offset:13760                      ; da9835c0 460000e9
	ds_load_u16_d16_hi v70, v233 offset:13904                   ; da9c3650 460000e9
	ds_load_u16_d16 v71, v233 offset:14048                      ; da9836e0 470000e9
	ds_load_u16_d16_hi v71, v233 offset:14192                   ; da9c3770 470000e9
	ds_load_u16_d16 v72, v232 offset:12032                      ; da982f00 480000e8
	ds_load_u16_d16_hi v72, v232 offset:12176                   ; da9c2f90 480000e8
	ds_load_u16_d16 v73, v232 offset:12320                      ; da983020 490000e8
	ds_load_u16_d16_hi v73, v232 offset:12464                   ; da9c30b0 490000e8
	ds_load_u16_d16 v74, v232 offset:12608                      ; da983140 4a0000e8
	ds_load_u16_d16_hi v74, v232 offset:12752                   ; da9c31d0 4a0000e8
	ds_load_u16_d16 v75, v232 offset:12896                      ; da983260 4b0000e8
	ds_load_u16_d16_hi v75, v232 offset:13040                   ; da9c32f0 4b0000e8
	ds_load_u16_d16 v76, v232 offset:13184                      ; da983380 4c0000e8
	ds_load_u16_d16_hi v76, v232 offset:13328                   ; da9c3410 4c0000e8
	ds_load_u16_d16 v77, v232 offset:13472                      ; da9834a0 4d0000e8
	ds_load_u16_d16_hi v77, v232 offset:13616                   ; da9c3530 4d0000e8
	ds_load_u16_d16 v78, v232 offset:13760                      ; da9835c0 4e0000e8
	ds_load_u16_d16_hi v78, v232 offset:13904                   ; da9c3650 4e0000e8
	ds_load_u16_d16 v79, v232 offset:14048                      ; da9836e0 4f0000e8
	ds_load_u16_d16_hi v79, v232 offset:14192                   ; da9c3770 4f0000e8
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[184:191], v[8:15], v[32:39], v[184:191] ; cc4040b8 1ee24108
	v_wmma_f32_16x16x16_f16 v[192:199], v[24:31], v[32:39], v[192:199] ; cc4040c0 1f024118
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_and_b32_e32 v229, -16, v229                               ; 37cbcad0
	v_lshlrev_b32_e32 v230, 2, v230                             ; 31cdcc82
	s_lshl_b32 s50, vcc_hi, 10                                  ; 84328a6b
	v_wmma_f32_16x16x16_f16 v[128:135], v[8:15], v[40:47], v[128:135] ; cc404080 1e025108
	v_wmma_f32_16x16x16_f16 v[16:23], v[24:31], v[40:47], v[16:23] ; cc404010 1c425118
	s_add_u32 s51, s50, s13                                     ; 80330d32
	v_lshlrev_b32_e32 v154, 4, v229                             ; 3135ca84
	v_wmma_f32_16x16x16_f16 v[184:191], v[48:55], v[64:71], v[184:191] ; cc4040b8 1ee28130
	s_lshr_b32 s51, s51, 2                                      ; 85338233
	s_add_u32 s52, s50, s4                                      ; 80340432
	v_wmma_f32_16x16x16_f16 v[192:199], v[56:63], v[64:71], v[192:199] ; cc4040c0 1f028138
	v_lshl_add_u32 v155, s51, 4, v154                           ; d646009b 06690833
	v_add_lshl_u32 v153, s51, v229, 4                           ; d6470099 0213ca33
	s_lshr_b32 s52, s52, 2                                      ; 85348234
	s_addk_i32 s50, 0x400                                       ; b7b20400
	v_add_lshl_u32 v156, s52, v229, 4                           ; d647009c 0213ca34
	v_lshl_add_u32 v157, s52, 4, v154                           ; d646009d 06690834
	s_add_u32 s13, s50, s13                                     ; 800d0d32
	v_add_nc_u32_e32 v155, v155, v230                           ; 4b37cd9b
	v_add_nc_u32_e32 v153, v153, v230                           ; 4b33cd99
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	v_add_nc_u32_e32 v156, v156, v230                           ; 4b39cd9c
	v_add_nc_u32_e32 v157, v157, v230                           ; 4b3bcd9d
	v_add_lshl_u32 v158, s13, v229, 4                           ; d647009e 0213ca0d
	s_add_u32 s50, s50, s4                                      ; 80320432
	v_wmma_f32_16x16x16_f16 v[128:135], v[48:55], v[72:79], v[128:135] ; cc404080 1e029130
	v_lshl_add_u32 v159, s13, 4, v154                           ; d646009f 0669080d
	v_wmma_f32_16x16x16_f16 v[16:23], v[56:63], v[72:79], v[16:23] ; cc404010 1c429138
	s_lshr_b32 s50, s50, 2                                      ; 85328232
	v_add_nc_u32_e32 v158, v158, v230                           ; 4b3dcd9e
	v_add_nc_u32_e32 v159, v159, v230                           ; 4b3fcd9f
	v_lshl_add_u32 v154, s50, 4, v154                           ; d646009a 06690832
	v_add_lshl_u32 v229, s50, v229, 4                           ; d64700e5 0213ca32
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_nc_u32_e32 v154, v154, v230                           ; 4b35cd9a
	v_add_nc_u32_e32 v229, v229, v230                           ; 4bcbcde5
	ds_store_2addr_stride64_b32 v153, v184, v185 offset1:2      ; d83c0200 00b9b899
	ds_store_2addr_stride64_b32 v155, v186, v187 offset0:4 offset1:6 ; d83c0604 00bbba9b
	ds_store_2addr_stride64_b32 v155, v188, v189 offset0:8 offset1:10 ; d83c0a08 00bdbc9b
	ds_store_2addr_stride64_b32 v155, v190, v191 offset0:12 offset1:14 ; d83c0e0c 00bfbe9b
	ds_store_2addr_stride64_b32 v156, v128, v129 offset1:2      ; d83c0200 0081809c
	ds_store_2addr_stride64_b32 v157, v130, v131 offset0:4 offset1:6 ; d83c0604 0083829d
	ds_store_2addr_stride64_b32 v157, v132, v133 offset0:8 offset1:10 ; d83c0a08 0085849d
	ds_store_2addr_stride64_b32 v157, v134, v135 offset0:12 offset1:14 ; d83c0e0c 0087869d
	ds_store_2addr_stride64_b32 v158, v192, v193 offset1:2      ; d83c0200 00c1c09e
	ds_store_2addr_stride64_b32 v159, v194, v195 offset0:4 offset1:6 ; d83c0604 00c3c29f
	ds_store_2addr_stride64_b32 v159, v196, v197 offset0:8 offset1:10 ; d83c0a08 00c5c49f
	ds_store_2addr_stride64_b32 v159, v198, v199 offset0:12 offset1:14 ; d83c0e0c 00c7c69f
	ds_store_2addr_stride64_b32 v229, v16, v17 offset1:2        ; d83c0200 001110e5
	ds_store_2addr_stride64_b32 v154, v18, v19 offset0:4 offset1:6 ; d83c0604 0013129a
	ds_store_2addr_stride64_b32 v154, v20, v21 offset0:8 offset1:10 ; d83c0a08 0015149a
	ds_store_2addr_stride64_b32 v154, v22, v23 offset0:12 offset1:14 ; d83c0e0c 0017169a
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
