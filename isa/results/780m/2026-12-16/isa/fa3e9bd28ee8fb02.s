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
	s_cbranch_scc0 BB16                                         ; bfa103e6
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
	s_mov_b32 s15, 0xaaaaaaab                                   ; be8f00ff aaaaaaab
	s_sub_i32 s12, 0, s12                                       ; 818c0c80
	v_mul_hi_u32 v12, v11, s15                                  ; d72d000c 00001f0b
	s_mul_hi_u32 s12, s7, s12                                   ; 968c0c07
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1) ; bf870499
	s_add_u32 s7, s7, s12                                       ; 80070c07
	v_mul_hi_u32 v5, v3, s7                                     ; d72d0005 00000f03
	v_lshrrev_b32_e32 v12, 1, v12                               ; 32181881
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1) ; bf8700c1
	v_lshl_add_u32 v13, v12, 1, v12                             ; d646000d 0431030c
	v_mul_lo_u32 v6, v5, s16                                    ; d72c0006 00002105
	v_add_nc_u32_e32 v9, 1, v5                                  ; 4a120a81
	v_sub_nc_u32_e32 v13, v11, v13                              ; 4c1a1b0b
	v_lshlrev_b32_e32 v15, 2, v13                               ; 301e1a82
	v_sub_nc_u32_e32 v3, v3, v6                                 ; 4c060d03
	s_delay_alu instid0(VALU_DEP_2)                             ; bf870002
	v_add_nc_u32_e32 v16, 1, v15                                ; 4a201e81
	v_cmp_gt_u32_e64 s19, 11, v15                               ; d44c0013 00021e8b
	v_add_nc_u32_e32 v17, 2, v15                                ; 4a221e82
	v_add_nc_u32_e32 v15, 3, v15                                ; 4a1e1e83
	v_add_nc_u32_e32 v11, 1, v11                                ; 4a161681
	v_cmp_le_u32_e32 vcc_lo, s16, v3                            ; 7c960610
	v_subrev_nc_u32_e32 v7, s16, v3                             ; 4e0e0610
	v_cndmask_b32_e32 v5, v5, v9, vcc_lo                        ; 020a1305
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2) ; bf870134
	v_mul_hi_u32 v21, v11, s15                                  ; d72d0015 00001f0b
	v_dual_cndmask_b32 v3, v3, v7 :: v_dual_add_nc_u32 v10, 1, v5 ; ca600f03 030a0a81
	v_cmp_eq_i32_e32 vcc_lo, 0, v12                             ; 7c841880
	v_cmp_le_u32_e64 s14, s16, v3                               ; d44b000e 00020610
	v_subrev_nc_u32_e32 v8, s16, v3                             ; 4e100610
	v_lshrrev_b32_e32 v21, 1, v21                               ; 322a2a81
	v_cmp_gt_u32_e64 s20, 11, v16                               ; d44c0014 0002208b
	v_cmp_gt_u32_e64 s21, 11, v17                               ; d44c0015 0002228b
	v_cndmask_b32_e64 v5, v5, v10, s14                          ; d5010005 003a1505
	v_cndmask_b32_e64 v3, v3, v8, s14                           ; d5010003 003a1103
	v_cmp_gt_u32_e64 s22, 11, v15                               ; d44c0016 00021e8b
	v_lshl_add_u32 v22, v21, 1, v21                             ; d6460016 04550315
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3) ; bf8701c4
	v_mul_lo_u32 v5, v5, s0                                     ; d72c0005 00000105
	v_mul_lo_u32 v3, v3, s4                                     ; d72c0003 00000903
	v_sub_nc_u32_e32 v11, v11, v22                              ; 4c162d0b
	v_subrev_nc_u32_e32 v5, s5, v5                              ; 4e0a0a05
	v_subrev_nc_u32_e32 v3, s6, v3                              ; 4e060606
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_add_nc_u32_e32 v14, v5, v12                               ; 4a1c1905
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	v_cmp_gt_u32_e64 s23, s8, v3                                ; d44c0017 00020608
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1) ; bf8704a2
	v_cmp_gt_u32_e64 s28, s9, v14                               ; d44c001c 00021c09
	s_and_b32 s28, s28, s23                                     ; 8b1c171c
	s_and_b32 vcc_lo, s28, vcc_lo                               ; 8b6a6a1c
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_and_b32 s19, vcc_lo, s19                                  ; 8b13136a
	v_dual_cndmask_b32 v18, 0, v3 :: v_dual_add_nc_u32 v5, v5, v21 ; ca600680 12042b05
	s_and_b32 s20, vcc_lo, s20                                  ; 8b14146a
	s_and_b32 s21, vcc_lo, s21                                  ; 8b15156a
	v_dual_cndmask_b32 v20, 0, v13 :: v_dual_lshlrev_b32 v23, 2, v11 ; ca621a80 14161682
	s_and_b32 s22, vcc_lo, s22                                  ; 8b16166a
	s_delay_alu instid0(VALU_DEP_1)                             ; bf870001
	v_cmp_gt_u32_e64 s29, 11, v23                               ; d44c001d 00022e8b
	v_add_nc_u32_e32 v25, 2, v23                                ; 4a322e82
	v_dual_cndmask_b32 v19, 0, v14 :: v_dual_add_nc_u32 v24, 1, v23 ; ca601c80 13182e81
	v_cmp_gt_u32_e32 vcc_lo, s9, v5                             ; 7c980a09
	s_and_b32 s23, vcc_lo, s23                                  ; 8b17176a
	v_cmp_eq_i32_e32 vcc_lo, 0, v21                             ; 7c842a80
	s_and_b32 vcc_lo, s23, vcc_lo                               ; 8b6a6a17
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	v_dual_cndmask_b32 v27, 0, v5 :: v_dual_cndmask_b32 v28, 0, v11 ; ca520a80 1b1c1680
	v_cndmask_b32_e32 v26, 0, v3, vcc_lo                        ; 02340680
	s_clause 0x1                                                ; bf850001
	image_load v[4:5], v[18:20], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080412
	image_load v[6:7], v[26:28], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008061a
	v_add_nc_u32_e32 v23, 3, v23                                ; 4a2e2e83
	v_add_nc_u32_e32 v29, 64, v0                                ; 4a3a00c0
	v_cmp_gt_u32_e64 s31, 11, v25                               ; d44c001f 0002328b
	v_cmp_gt_u32_e64 s30, 11, v24                               ; d44c001e 0002308b
	s_and_b32 s29, vcc_lo, s29                                  ; 8b1d1d6a
	v_cmp_gt_u32_e64 s40, 11, v23                               ; d44c0028 00022e8b
	v_min_u32_e32 v30, 0x7f, v29                                ; 263c3aff 0000007f
	s_and_b32 s30, vcc_lo, s30                                  ; 8b1e1e6a
	s_and_b32 s31, vcc_lo, s31                                  ; 8b1f1f6a
	s_and_b32 s40, vcc_lo, s40                                  ; 8b28286a
	v_and_b32_e32 v31, 31, v30                                  ; 363e3c9f
	v_lshrrev_b32_e32 v30, 5, v30                               ; 323c3c85
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870092
	v_add_nc_u32_e32 v32, s11, v31                              ; 4a403e0b
	v_min_u32_e32 v32, s1, v32                                  ; 26404001
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_mul_hi_u32 v33, v32, s7                                   ; d72d0021 00000f20
	v_add_nc_u32_e32 v37, 1, v33                                ; 4a4a4281
	v_mul_lo_u32 v34, v33, s16                                  ; d72c0022 00002121
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1) ; bf870091
	v_sub_nc_u32_e32 v32, v32, v34                              ; 4c404520
	v_subrev_nc_u32_e32 v35, s16, v32                           ; 4e464010
	v_cmp_le_u32_e32 vcc_lo, s16, v32                           ; 7c964010
	v_cndmask_b32_e32 v33, v33, v37, vcc_lo                     ; 02424b21
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2) ; bf870113
	v_dual_cndmask_b32 v32, v32, v35 :: v_dual_lshlrev_b32 v39, 1, v30 ; ca624720 20263c81
	v_add_nc_u32_e32 v38, 1, v33                                ; 4a4c4281
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_2) ; bf870152
	v_cmp_le_u32_e64 s41, s16, v32                              ; d44b0029 00024010
	v_subrev_nc_u32_e32 v36, s16, v32                           ; 4e484010
	v_mul_hi_u32 v40, v39, s15                                  ; d72d0028 00001f27
	v_cndmask_b32_e64 v33, v33, v38, s41                        ; d5010021 00a64d21
	v_cndmask_b32_e64 v32, v32, v36, s41                        ; d5010020 00a64920
	v_mul_lo_u32 v33, v33, s0                                   ; d72c0021 00000121
	v_mul_lo_u32 v32, v32, s4                                   ; d72c0020 00000920
	v_lshrrev_b32_e32 v40, 1, v40                               ; 32505081
	v_subrev_nc_u32_e32 v33, s5, v33                            ; 4e424205
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3) ; bf8701b2
	v_lshl_add_u32 v41, v40, 1, v40                             ; d6460029 04a10328
	v_subrev_nc_u32_e32 v32, s6, v32                            ; 4e404006
	v_add_nc_u32_e32 v42, v33, v40                              ; 4a545121
	v_sub_nc_u32_e32 v41, v39, v41                              ; 4c525327
	v_add_nc_u32_e32 v39, 1, v39                                ; 4a4e4e81
	v_cmp_gt_u32_e32 vcc_lo, s8, v32                            ; 7c984008
	v_cmp_eq_i32_e64 s43, 0, v40                                ; d442002b 00025080
	v_cmp_gt_u32_e64 s42, s9, v42                               ; d44c002a 00025409
	v_lshlrev_b32_e32 v43, 2, v41                               ; 30565282
	v_mul_hi_u32 v49, v39, s15                                  ; d72d0031 00001f27
	s_and_b32 s42, s42, vcc_lo                                  ; 8b2a6a2a
	v_add_nc_u32_e32 v44, 1, v43                                ; 4a585681
	v_cmp_gt_u32_e64 s44, 11, v43                               ; d44c002c 0002568b
	v_add_nc_u32_e32 v45, 2, v43                                ; 4a5a5682
	v_add_nc_u32_e32 v43, 3, v43                                ; 4a565683
	s_and_b32 s42, s42, s43                                     ; 8b2a2b2a
	v_cmp_gt_u32_e64 s45, 11, v44                               ; d44c002d 0002588b
	v_lshrrev_b32_e32 v49, 1, v49                               ; 32626281
	v_cndmask_b32_e64 v47, 0, v42, s42                          ; d501002f 00aa5480
	v_cndmask_b32_e64 v46, 0, v32, s42                          ; d501002e 00aa4080
	s_and_b32 s44, s42, s44                                     ; 8b2c2c2a
	v_cndmask_b32_e64 v48, 0, v41, s42                          ; d5010030 00aa5280
	v_cmp_gt_u32_e64 s46, 11, v45                               ; d44c002e 00025a8b
	v_cmp_gt_u32_e64 s47, 11, v43                               ; d44c002f 0002568b
	s_and_b32 s45, s42, s45                                     ; 8b2d2d2a
	v_lshl_add_u32 v50, v49, 1, v49                             ; d6460032 04c50331
	v_add_nc_u32_e32 v33, v33, v49                              ; 4a426321
	s_and_b32 s46, s42, s46                                     ; 8b2e2e2a
	s_and_b32 s47, s42, s47                                     ; 8b2f2f2a
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870122
	v_sub_nc_u32_e32 v39, v39, v50                              ; 4c4e6527
	v_cmp_gt_u32_e64 s9, s9, v33                                ; d44c0009 00024209
	v_lshlrev_b32_e32 v51, 2, v39                               ; 30664e82
	s_and_b32 s9, s9, vcc_lo                                    ; 8b096a09
	v_cmp_eq_i32_e32 vcc_lo, 0, v49                             ; 7c846280
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1) ; bf8704c2
	v_add_nc_u32_e32 v52, 1, v51                                ; 4a686681
	v_add_nc_u32_e32 v53, 2, v51                                ; 4a6a6682
	v_cmp_gt_u32_e64 s48, 11, v51                               ; d44c0030 0002668b
	s_and_b32 vcc_lo, s9, vcc_lo                                ; 8b6a6a09
	v_dual_cndmask_b32 v54, 0, v32 :: v_dual_add_nc_u32 v51, 3, v51 ; ca604080 36326683
	v_dual_cndmask_b32 v55, 0, v33 :: v_dual_cndmask_b32 v56, 0, v39 ; ca524280 37384e80
	s_clause 0x1                                                ; bf850001
	image_load v[8:9], v[46:48], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 0008082e
	image_load v[10:11], v[54:56], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16 ; f0020f88 00080a36
	s_movk_i32 s52, 0xff                                        ; b03400ff
	v_cmp_gt_u32_e64 s49, 11, v52                               ; d44c0031 0002688b
	v_cmp_gt_u32_e64 s50, 11, v53                               ; d44c0032 00026a8b
	s_and_b32 s48, vcc_lo, s48                                  ; 8b30306a
	v_cmp_gt_u32_e64 s51, 11, v51                               ; d44c0033 0002668b
	v_min_u32_e32 v57, s52, v0                                  ; 26720034
	s_and_b32 s49, vcc_lo, s49                                  ; 8b31316a
	s_and_b32 s50, vcc_lo, s50                                  ; 8b32326a
	v_min_u32_e32 v29, s52, v29                                 ; 263a3a34
	s_and_b32 s51, vcc_lo, s51                                  ; 8b33336a
	s_lshl_b32 s10, s10, 6                                      ; 840a860a
	v_and_b32_e32 v59, 3, v57                                   ; 36767283
	v_lshrrev_b32_e32 v58, 5, v57                               ; 32747285
	v_bfe_u32 v57, v57, 2, 3                                    ; d6100039 020d0539
	s_lshr_b32 s10, s10, 2                                      ; 850a820a
	s_add_u32 s18, s18, 3                                       ; 80128312
	v_and_b32_e32 v65, 3, v29                                   ; 36823a83
	v_lshrrev_b32_e32 v64, 5, v29                               ; 32803a85
	v_bfe_u32 v29, v29, 2, 3                                    ; d610001d 020d051d
	v_add_nc_u32_e32 v70, 0x80, v0                              ; 4a8c00ff 00000080
	v_lshl_add_u32 v58, v58, 2, v59                             ; d646003a 04ed053a
	s_ashr_i32 s18, s18, 2                                      ; 86128212
	v_lshl_add_u32 v60, v57, 1, s10                             ; d646003c 00290339
	v_lshl_add_u32 v64, v64, 2, v65                             ; d6460040 05050540
	v_lshl_add_u32 v66, v29, 1, s10                             ; d6460042 0029031d
	s_add_u32 s53, s18, -1                                      ; 8035c112
	v_min_u32_e32 v70, s52, v70                                 ; 268c8c34
	v_and_b32_e32 v63, 3, v58                                   ; 367e7483
	v_lshrrev_b32_e32 v61, 2, v58                               ; 327a7482
	v_min_u32_e32 v62, s53, v60                                 ; 267c7835
	v_add_nc_u32_e32 v60, 1, v60                                ; 4a787881
	v_and_b32_e32 v69, 3, v64                                   ; 368a8083
	v_min_u32_e32 v68, s53, v66                                 ; 26888435
	v_add_nc_u32_e32 v66, 1, v66                                ; 4a848481
	v_add_nc_u32_e32 v77, 0xc0, v0                              ; 4a9a00ff 000000c0
	v_and_b32_e32 v72, 3, v70                                   ; 36908c83
	v_lshrrev_b32_e32 v71, 5, v70                               ; 328e8c85
	v_bfe_u32 v70, v70, 2, 3                                    ; d6100046 020d0546
	v_mul_lo_u32 v61, v61, s18                                  ; d72c003d 0000253d
	v_lshrrev_b32_e32 v67, 2, v64                               ; 32868082
	v_min_u32_e32 v60, s53, v60                                 ; 26787835
	v_min_u32_e32 v77, s52, v77                                 ; 269a9a34
	v_lshl_add_u32 v71, v71, 2, v72                             ; d6460047 05210547
	v_lshl_add_u32 v73, v70, 1, s10                             ; d6460049 00290346
	v_min_u32_e32 v66, s53, v66                                 ; 26848435
	v_mul_lo_u32 v67, v67, s18                                  ; d72c0043 00002543
	v_lshrrev_b32_e32 v78, 5, v77                               ; 329c9a85
	v_add_lshl_u32 v62, v61, v62, 2                             ; d647003e 020a7d3d
	v_and_b32_e32 v79, 3, v77                                   ; 369e9a83
	v_bfe_u32 v77, v77, 2, 3                                    ; d610004d 020d054d
	v_add_lshl_u32 v61, v61, v60, 2                             ; d647003d 020a793d
	v_and_b32_e32 v76, 3, v71                                   ; 36988e83
	v_min_u32_e32 v75, s53, v73                                 ; 26969235
	v_add_nc_u32_e32 v73, 1, v73                                ; 4a929281
	v_lshrrev_b32_e32 v74, 2, v71                               ; 32948e82
	v_add_lshl_u32 v62, v62, v63, 3                             ; d647003e 020e7f3e
	v_add_lshl_u32 v68, v67, v68, 2                             ; d6470044 020a8943
	v_add_lshl_u32 v67, v67, v66, 2                             ; d6470043 020a8543
	v_lshl_add_u32 v78, v78, 2, v79                             ; d646004e 053d054e
	v_lshl_add_u32 v80, v77, 1, s10                             ; d6460050 0029034d
	v_add_lshl_u32 v61, v61, v63, 3                             ; d647003d 020e7f3d
	v_min_u32_e32 v73, s53, v73                                 ; 26929235
	v_mul_lo_u32 v74, v74, s18                                  ; d72c004a 0000254a
	v_add_lshl_u32 v68, v68, v69, 3                             ; d6470044 020e8b44
	v_add_lshl_u32 v67, v67, v69, 3                             ; d6470043 020e8b43
	v_lshrrev_b32_e32 v81, 2, v78                               ; 32a29c82
	v_and_b32_e32 v83, 3, v78                                   ; 36a69c83
	v_min_u32_e32 v82, s53, v80                                 ; 26a4a035
	v_add_nc_u32_e32 v80, 1, v80                                ; 4aa0a081
	v_add_lshl_u32 v75, v74, v75, 2                             ; d647004b 020a974a
	v_add_lshl_u32 v74, v74, v73, 2                             ; d647004a 020a934a
	v_mul_lo_u32 v81, v81, s18                                  ; d72c0051 00002551
	v_min_u32_e32 v80, s53, v80                                 ; 26a0a035
	v_add_lshl_u32 v75, v75, v76, 3                             ; d647004b 020e994b
	v_add_lshl_u32 v74, v74, v76, 3                             ; d647004a 020e994a
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2) ; bf870124
	v_add_lshl_u32 v82, v81, v82, 2                             ; d6470052 020aa551
	v_add_lshl_u32 v81, v81, v80, 2                             ; d6470051 020aa151
	v_add_lshl_u32 v82, v82, v83, 3                             ; d6470052 020ea752
	v_add_lshl_u32 v81, v81, v83, 3                             ; d6470051 020ea751
	s_clause 0x7                                                ; bf850007
	buffer_load_b64 v[12:13], v62, s[24:27], 0 offen            ; e0540000 80460c3e
	buffer_load_b64 v[14:15], v61, s[24:27], 0 offen            ; e0540000 80460e3d
	buffer_load_b64 v[16:17], v68, s[24:27], 0 offen            ; e0540000 80461044
	buffer_load_b64 v[18:19], v67, s[24:27], 0 offen            ; e0540000 80461243
	buffer_load_b64 v[20:21], v75, s[24:27], 0 offen            ; e0540000 8046144b
	buffer_load_b64 v[22:23], v74, s[24:27], 0 offen            ; e0540000 8046164a
	buffer_load_b64 v[24:25], v82, s[24:27], 0 offen            ; e0540000 80461852
	buffer_load_b64 v[26:27], v81, s[24:27], 0 offen            ; e0540000 80461a51
	v_mad_u32_u24 v2, 5, v2, v1                                 ; d60b0002 04060485
	v_mad_u32_u24 v31, 5, v31, v30                              ; d60b001f 047a3e85
	v_mad_u32_u24 v58, 9, v58, v57                              ; d60b003a 04e67489
	v_mad_u32_u24 v71, 9, v71, v70                              ; d60b0047 051a8e89
	v_mbcnt_lo_u32_b32 v100, -1, 0                              ; d71f0064 000100c1
	v_mad_u32_u24 v64, 9, v64, v29                              ; d60b0040 04768089
	v_mad_u32_u24 v78, 9, v78, v77                              ; d60b004e 05369c89
	v_lshlrev_b32_e32 v2, 4, v2                                 ; 30040484
	v_lshlrev_b32_e32 v31, 4, v31                               ; 303e3e84
	v_lshlrev_b32_e32 v58, 4, v58                               ; 30747484
	v_lshlrev_b32_e32 v71, 4, v71                               ; 308e8e84
	v_dual_mov_b32 v84, 0xffff :: v_dual_and_b32 v101, 15, v100 ; ca2400ff 5464c88f 0000ffff
	v_lshlrev_b32_e32 v64, 4, v64                               ; 30808084
	v_lshlrev_b32_e32 v78, 4, v78                               ; 309c9c84
	s_delay_alu instid0(VALU_DEP_3)                             ; bf870003
	v_cndmask_b32_e64 v92, 0, v84, s31                          ; d501005c 007ea880
	v_cndmask_b32_e64 v86, 0, v84, s19                          ; d5010056 004ea880
	v_cndmask_b32_e64 v85, 0, v84, s20                          ; d5010055 0052a880
	v_cndmask_b32_e64 v90, 0, v84, s29                          ; d501005a 0076a880
	v_cndmask_b32_e64 v89, 0, v84, s30                          ; d5010059 007aa880
	v_cndmask_b32_e64 v87, 0, v84, s22                          ; d5010057 005aa880
	v_cndmask_b32_e64 v93, 0, v84, s45                          ; d501005d 00b6a880
	v_cndmask_b32_e64 v88, 0, v84, s21                          ; d5010058 0056a880
	v_cndmask_b32_e64 v94, 0, v84, s44                          ; d501005e 00b2a880
	v_cndmask_b32_e64 v91, 0, v84, s40                          ; d501005b 00a2a880
	v_cndmask_b32_e64 v95, 0, v84, s47                          ; d501005f 00bea880
	v_cndmask_b32_e64 v96, 0, v84, s46                          ; d5010060 00baa880
	v_cndmask_b32_e64 v97, 0, v84, s49                          ; d5010061 00c6a880
	v_cndmask_b32_e64 v98, 0, v84, s48                          ; d5010062 00c2a880
	v_cndmask_b32_e64 v99, 0, v84, s51                          ; d5010063 00cea880
	v_lshl_or_b32 v85, v85, 16, v86                             ; d6560055 05592155
	v_cndmask_b32_e64 v84, 0, v84, s50                          ; d5010054 00caa880
	v_lshl_or_b32 v89, v89, 16, v90                             ; d6560059 05692159
	v_lshlrev_b32_e32 v103, 1, v101                             ; 30ceca81
	v_and_b32_e32 v100, -16, v100                               ; 36c8c8d0
	s_bfe_u32 s54, s13, 0x40015                                 ; 9336ff0d 00040015
	v_lshl_or_b32 v87, v87, 16, v88                             ; d6560057 05612157
	v_lshl_or_b32 v93, v93, 16, v94                             ; d656005d 0579215d
	v_lshl_or_b32 v91, v91, 16, v92                             ; d656005b 0571215b
	v_lshl_or_b32 v95, v95, 16, v96                             ; d656005f 0581215f
	s_bfe_u32 s13, s13, 0x50014                                 ; 930dff0d 00050014
	v_lshl_or_b32 v97, v97, 16, v98                             ; d6560061 05892161
	s_waitcnt vmcnt(11)                                         ; bf892ff7
	v_and_b32_e32 v32, v4, v85                                  ; 3640ab04
	v_lshl_or_b32 v99, v99, 16, v84                             ; d6560063 05512163
	s_mul_i32 s55, s54, 0xa00                                   ; 9637ff36 00000a00
	v_lshlrev_b32_e32 v106, 4, v100                             ; 30d4c884
	v_and_b32_e32 v33, v5, v87                                  ; 3642af05
	s_and_b32 s13, s13, 1                                       ; 8b0d810d
	s_waitcnt vmcnt(10)                                         ; bf892bf7
	v_and_b32_e32 v34, v6, v89                                  ; 3644b306
	v_mad_u32_u24 v102, 0x50, v101, s55                         ; d60b0066 00decaff 00000050
	v_lshlrev_b32_e32 v101, 2, v101                             ; 30caca82
	v_and_b32_e32 v35, v7, v91                                  ; 3646b707
	s_lshl_b32 s13, s13, 5                                      ; 840d850d
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s56, s13, 3                                      ; 8538830d
	s_add_u32 s57, s13, 16                                      ; 8039900d
	v_lshl_add_u32 v104, s56, 4, v103                           ; d6460068 059d0838
	s_lshr_b32 s58, s57, 3                                      ; 853a8339
	s_lshl_b32 s54, s54, 10                                     ; 84368a36
	v_lshl_add_u32 v103, s58, 4, v103                           ; d6460067 059d083a
	s_add_u32 s59, s54, s13                                     ; 803b0d36
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1) ; bf8704d9
	s_lshr_b32 s59, s59, 2                                      ; 853b823b
	s_add_u32 s60, s54, s57                                     ; 803c3936
	v_add_lshl_u32 v105, s59, v100, 4                           ; d6470069 0212c83b
	v_lshl_add_u32 v107, s59, 4, v106                           ; d646006b 05a9083b
	s_lshr_b32 s60, s60, 2                                      ; 853c823c
	v_add_lshl_u32 v108, s60, v100, 4                           ; d647006c 0212c83c
	v_add_nc_u32_e32 v105, v105, v101                           ; 4ad2cb69
	v_add_nc_u32_e32 v107, v107, v101                           ; 4ad6cb6b
	ds_store_b128 v2, v[32:35]                                  ; db7c0000 00002002
	s_addk_i32 s54, 0x400                                       ; b7b60400
	v_lshl_add_u32 v109, s60, 4, v106                           ; d646006d 05a9083c
	v_add_nc_u32_e32 v108, v108, v101                           ; 4ad8cb6c
	s_add_u32 s13, s54, s13                                     ; 800d0d36
	s_delay_alu instid0(SALU_CYCLE_1)                           ; bf870009
	s_lshr_b32 s13, s13, 2                                      ; 850d820d
	s_add_u32 s54, s54, s57                                     ; 80363936
	v_add_nc_u32_e32 v109, v109, v101                           ; 4adacb6d
	v_add_lshl_u32 v110, s13, v100, 4                           ; d647006e 0212c80d
	v_lshl_add_u32 v111, s13, 4, v106                           ; d646006f 05a9080d
	s_lshr_b32 s54, s54, 2                                      ; 85368236
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4) ; bf870249
	v_lshl_add_u32 v106, s54, 4, v106                           ; d646006a 05a90836
	v_add_lshl_u32 v100, s54, v100, 4                           ; d6470064 0212c836
	v_add_nc_u32_e32 v110, v110, v101                           ; 4adccb6e
	v_add_nc_u32_e32 v111, v111, v101                           ; 4adecb6f
	v_add_nc_u32_e32 v106, v106, v101                           ; 4ad4cb6a
	v_add_nc_u32_e32 v100, v100, v101                           ; 4ac8cb64
	s_waitcnt vmcnt(9)                                          ; bf8927f7
	v_and_b32_e32 v4, v8, v93                                   ; 3608bb08
	v_and_b32_e32 v5, v9, v95                                   ; 360abf09
	s_waitcnt vmcnt(8)                                          ; bf8923f7
	v_and_b32_e32 v6, v10, v97                                  ; 360cc30a
	v_and_b32_e32 v7, v11, v99                                  ; 360ec70b
	ds_store_b128 v31, v[4:7]                                   ; db7c0000 0000041f
	s_waitcnt vmcnt(6)                                          ; bf891bf7
	ds_store_b128 v58, v[12:15] offset:5120                     ; db7c1400 00000c3a
	s_waitcnt vmcnt(4)                                          ; bf8913f7
	ds_store_b128 v64, v[16:19] offset:5120                     ; db7c1400 00001040
	s_waitcnt vmcnt(2)                                          ; bf890bf7
	ds_store_b128 v71, v[20:23] offset:5120                     ; db7c1400 00001447
	s_waitcnt vmcnt(0)                                          ; bf8903f7
	ds_store_b128 v78, v[24:27] offset:5120                     ; db7c1400 0000184e
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	ds_load_b64 v[8:9], v102                                    ; d9d80000 08000066
	ds_load_b64 v[10:11], v102 offset:8                         ; d9d80008 0a000066
	ds_load_b64 v[12:13], v102 offset:16                        ; d9d80010 0c000066
	ds_load_b64 v[14:15], v102 offset:24                        ; d9d80018 0e000066
	ds_load_b64 v[16:17], v102 offset:1280                      ; d9d80500 10000066
	ds_load_b64 v[18:19], v102 offset:1288                      ; d9d80508 12000066
	ds_load_b64 v[20:21], v102 offset:1296                      ; d9d80510 14000066
	ds_load_b64 v[22:23], v102 offset:1304                      ; d9d80518 16000066
	ds_load_u16_d16 v24, v104 offset:5120                       ; da981400 18000068
	ds_load_u16_d16_hi v24, v104 offset:5264                    ; da9c1490 18000068
	ds_load_u16_d16 v25, v104 offset:5408                       ; da981520 19000068
	ds_load_u16_d16_hi v25, v104 offset:5552                    ; da9c15b0 19000068
	ds_load_u16_d16 v26, v104 offset:5696                       ; da981640 1a000068
	ds_load_u16_d16_hi v26, v104 offset:5840                    ; da9c16d0 1a000068
	ds_load_u16_d16 v27, v104 offset:5984                       ; da981760 1b000068
	ds_load_u16_d16_hi v27, v104 offset:6128                    ; da9c17f0 1b000068
	ds_load_u16_d16 v28, v104 offset:6272                       ; da981880 1c000068
	ds_load_u16_d16_hi v28, v104 offset:6416                    ; da9c1910 1c000068
	ds_load_u16_d16 v29, v104 offset:6560                       ; da9819a0 1d000068
	ds_load_u16_d16_hi v29, v104 offset:6704                    ; da9c1a30 1d000068
	ds_load_u16_d16 v30, v104 offset:6848                       ; da981ac0 1e000068
	ds_load_u16_d16_hi v30, v104 offset:6992                    ; da9c1b50 1e000068
	ds_load_u16_d16 v31, v104 offset:7136                       ; da981be0 1f000068
	ds_load_u16_d16_hi v31, v104 offset:7280                    ; da9c1c70 1f000068
	ds_load_u16_d16 v32, v103 offset:5120                       ; da981400 20000067
	ds_load_u16_d16_hi v32, v103 offset:5264                    ; da9c1490 20000067
	ds_load_u16_d16 v33, v103 offset:5408                       ; da981520 21000067
	ds_load_u16_d16_hi v33, v103 offset:5552                    ; da9c15b0 21000067
	ds_load_u16_d16 v34, v103 offset:5696                       ; da981640 22000067
	ds_load_u16_d16_hi v34, v103 offset:5840                    ; da9c16d0 22000067
	ds_load_u16_d16 v35, v103 offset:5984                       ; da981760 23000067
	ds_load_u16_d16_hi v35, v103 offset:6128                    ; da9c17f0 23000067
	ds_load_u16_d16 v36, v103 offset:6272                       ; da981880 24000067
	ds_load_u16_d16_hi v36, v103 offset:6416                    ; da9c1910 24000067
	ds_load_u16_d16 v37, v103 offset:6560                       ; da9819a0 25000067
	ds_load_u16_d16_hi v37, v103 offset:6704                    ; da9c1a30 25000067
	ds_load_u16_d16 v38, v103 offset:6848                       ; da981ac0 26000067
	ds_load_u16_d16_hi v38, v103 offset:6992                    ; da9c1b50 26000067
	ds_load_u16_d16 v39, v103 offset:7136                       ; da981be0 27000067
	ds_load_u16_d16_hi v39, v103 offset:7280                    ; da9c1c70 27000067
	ds_load_b64 v[40:41], v102 offset:32                        ; d9d80020 28000066
	ds_load_b64 v[42:43], v102 offset:40                        ; d9d80028 2a000066
	ds_load_b64 v[44:45], v102 offset:48                        ; d9d80030 2c000066
	ds_load_b64 v[46:47], v102 offset:56                        ; d9d80038 2e000066
	ds_load_b64 v[48:49], v102 offset:1312                      ; d9d80520 30000066
	ds_load_b64 v[50:51], v102 offset:1320                      ; d9d80528 32000066
	ds_load_b64 v[52:53], v102 offset:1328                      ; d9d80530 34000066
	ds_load_b64 v[54:55], v102 offset:1336                      ; d9d80538 36000066
	ds_load_u16_d16 v56, v104 offset:7424                       ; da981d00 38000068
	ds_load_u16_d16_hi v56, v104 offset:7568                    ; da9c1d90 38000068
	ds_load_u16_d16 v57, v104 offset:7712                       ; da981e20 39000068
	ds_load_u16_d16_hi v57, v104 offset:7856                    ; da9c1eb0 39000068
	ds_load_u16_d16 v58, v104 offset:8000                       ; da981f40 3a000068
	ds_load_u16_d16_hi v58, v104 offset:8144                    ; da9c1fd0 3a000068
	ds_load_u16_d16 v59, v104 offset:8288                       ; da982060 3b000068
	ds_load_u16_d16_hi v59, v104 offset:8432                    ; da9c20f0 3b000068
	ds_load_u16_d16 v60, v104 offset:8576                       ; da982180 3c000068
	ds_load_u16_d16_hi v60, v104 offset:8720                    ; da9c2210 3c000068
	ds_load_u16_d16 v61, v104 offset:8864                       ; da9822a0 3d000068
	ds_load_u16_d16_hi v61, v104 offset:9008                    ; da9c2330 3d000068
	ds_load_u16_d16 v62, v104 offset:9152                       ; da9823c0 3e000068
	ds_load_u16_d16_hi v62, v104 offset:9296                    ; da9c2450 3e000068
	ds_load_u16_d16 v63, v104 offset:9440                       ; da9824e0 3f000068
	ds_load_u16_d16_hi v63, v104 offset:9584                    ; da9c2570 3f000068
	ds_load_u16_d16 v64, v103 offset:7424                       ; da981d00 40000067
	ds_load_u16_d16_hi v64, v103 offset:7568                    ; da9c1d90 40000067
	ds_load_u16_d16 v65, v103 offset:7712                       ; da981e20 41000067
	ds_load_u16_d16_hi v65, v103 offset:7856                    ; da9c1eb0 41000067
	ds_load_u16_d16 v66, v103 offset:8000                       ; da981f40 42000067
	ds_load_u16_d16_hi v66, v103 offset:8144                    ; da9c1fd0 42000067
	ds_load_u16_d16 v67, v103 offset:8288                       ; da982060 43000067
	ds_load_u16_d16_hi v67, v103 offset:8432                    ; da9c20f0 43000067
	ds_load_u16_d16 v68, v103 offset:8576                       ; da982180 44000067
	ds_load_u16_d16_hi v68, v103 offset:8720                    ; da9c2210 44000067
	ds_load_u16_d16 v69, v103 offset:8864                       ; da9822a0 45000067
	ds_load_u16_d16_hi v69, v103 offset:9008                    ; da9c2330 45000067
	ds_load_u16_d16 v70, v103 offset:9152                       ; da9823c0 46000067
	ds_load_u16_d16_hi v70, v103 offset:9296                    ; da9c2450 46000067
	ds_load_u16_d16 v71, v103 offset:9440                       ; da9824e0 47000067
	ds_load_u16_d16_hi v71, v103 offset:9584                    ; da9c2570 47000067
	s_waitcnt lgkmcnt(56)                                       ; bf89ff87
	v_wmma_f32_16x16x16_f16 v[72:79], v[8:15], v[24:31], 0      ; cc404048 1a023108
	v_wmma_f32_16x16x16_f16 v[80:87], v[16:23], v[24:31], 0     ; cc404050 1a023110
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	v_wmma_f32_16x16x16_f16 v[24:31], v[8:15], v[32:39], 0      ; cc404018 1a024108
	v_wmma_f32_16x16x16_f16 v[8:15], v[16:23], v[32:39], 0      ; cc404008 1a024110
	v_wmma_f32_16x16x16_f16 v[72:79], v[40:47], v[56:63], v[72:79] ; cc404048 1d227128
	v_wmma_f32_16x16x16_f16 v[80:87], v[48:55], v[56:63], v[80:87] ; cc404050 1d427130
	v_wmma_f32_16x16x16_f16 v[24:31], v[40:47], v[64:71], v[24:31] ; cc404018 1c628128
	v_wmma_f32_16x16x16_f16 v[8:15], v[48:55], v[64:71], v[8:15] ; cc404008 1c228130
	ds_store_2addr_stride64_b32 v105, v72, v73 offset1:2        ; d83c0200 00494869
	ds_store_2addr_stride64_b32 v107, v74, v75 offset0:4 offset1:6 ; d83c0604 004b4a6b
	ds_store_2addr_stride64_b32 v107, v76, v77 offset0:8 offset1:10 ; d83c0a08 004d4c6b
	ds_store_2addr_stride64_b32 v107, v78, v79 offset0:12 offset1:14 ; d83c0e0c 004f4e6b
	ds_store_2addr_stride64_b32 v108, v24, v25 offset1:2        ; d83c0200 0019186c
	ds_store_2addr_stride64_b32 v109, v26, v27 offset0:4 offset1:6 ; d83c0604 001b1a6d
	ds_store_2addr_stride64_b32 v109, v28, v29 offset0:8 offset1:10 ; d83c0a08 001d1c6d
	ds_store_2addr_stride64_b32 v109, v30, v31 offset0:12 offset1:14 ; d83c0e0c 001f1e6d
	ds_store_2addr_stride64_b32 v110, v80, v81 offset1:2        ; d83c0200 0051506e
	ds_store_2addr_stride64_b32 v111, v82, v83 offset0:4 offset1:6 ; d83c0604 0053526f
	ds_store_2addr_stride64_b32 v111, v84, v85 offset0:8 offset1:10 ; d83c0a08 0055546f
	ds_store_2addr_stride64_b32 v111, v86, v87 offset0:12 offset1:14 ; d83c0e0c 0057566f
	ds_store_2addr_stride64_b32 v100, v8, v9 offset1:2          ; d83c0200 00090864
	ds_store_2addr_stride64_b32 v106, v10, v11 offset0:4 offset1:6 ; d83c0604 000b0a6a
	ds_store_2addr_stride64_b32 v106, v12, v13 offset0:8 offset1:10 ; d83c0a08 000d0c6a
	ds_store_2addr_stride64_b32 v106, v14, v15 offset0:12 offset1:14 ; d83c0e0c 000f0e6a
	s_waitcnt lgkmcnt(0)                                        ; bf89fc07
	s_barrier                                                   ; bfbd0000
	s_mov_b32 s0, exec_lo                                       ; be80007e
	s_nop 0                                                     ; bf800000
	(then repeated 2 times)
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
