#!/usr/bin/env python3
"""Generates the shape set of the item-7 comparison: python3 tv/gen_shapes.py > tv/shapes.txt"""
I32 = 2**31 - 1
def out(i, p, d, k, s): return (i + 2*p - d*(k-1) - 1)//s + 1
def tileK(v): return 16 if v == 'vXe2' else 32
def check(v, f):
    inW,inH,cin,wout,hout,cout,kh,kw,sw,sh,pw,ph,dw,dh = f
    ok = (cin>=1 and cout>=1 and wout*hout>=1 and kh>=1 and kw>=1 and min(sw,sh,dw,dh)>=1 and pw<=I32 and ph<=I32
          and (kw-1)*dw<=I32 and (kh-1)*dh<=I32 and (wout-1)*sw+(kw-1)*dw<=I32 and (hout-1)*sh+(kh-1)*dh<=I32
          and wout*hout<=I32 and inW>=1 and inH>=1 and inW<2**31 and inH<2**31)
    T = tileK(v); c4=(cin+3)//4; k4 = kh*kw*c4; P = (k4 + T//4 - 1)//(T//4)*(T//4); n4=(cout+3)//4
    vok = (v=='vAmd' or cin % T == 0) and P <= I32//16//n4
    return ok, vok, (4*k4+T-1)//T
lines = []
def add(name, v, inW,inH,cin,cout,kh,kw,sw,sh,pw,ph,dw,dh, maxY=65535, epi=(0,0,0,0,0), note='', wout=None, hout=None, wgs=''):
    if wout is None: wout = out(inW,pw,dw,kw,sw)
    if hout is None: hout = out(inH,ph,dh,kh,sh)
    f = (inW,inH,cin,wout,hout,cout,kh,kw,sw,sh,pw,ph,dw,dh)
    ok, vok, nk = check(v, f)
    tag = ('' if ok and vok else ' [outside the host checks: Shape.Ok %s, VOk %s]' % (ok, vok))
    lines.append(f"{name:10} {v:5} " + ' '.join(map(str, f)) + f" {maxY} " + ' '.join(map(str, epi)) + (' ' + wgs if wgs else '') + f"  # nk {nk}; {note}{tag}")
for v, p, cb in [('vAmd','a',4), ('vAmdU','u',32), ('vXe2','x',16)]:
    lines.append(f"# --- {v} ---")
    add(p+'basic', v, 4,4,cb,8, 3,3, 1,1, 1,1, 1,1, note='3x3, padding 1 on every side of the 4x4 output (one tile)')
    cs = 5 if v=='vAmd' else 2*cb
    add(p+'strided', v, 30,20,cs,70, 3,2, 3,2, 2,1, 1,2, note='stride (3,2), dilation (1,2), asymmetric padding, M tail (99 = 3*32+3), N4 18 (2 channel tiles, second partial, fetch_w clamp)' + (', C_in 5 (lane tail, C4 2)' if v=='vAmd' else ''))
    c3 = 3 if v=='vAmd' else cb
    add(p+'early', v, 5,6,c3,4, 3,3, 1,1, 4,4, 1,1, maxY=2, note='padding 4 > kernel: taps wholly outside on all sides; maxY 2: grid y 2, z 3 for 5 tiles, tile 5 returns early' + (', C_in 3' if v=='vAmd' else ''))
    add(p+'early32', v, 10,16,c3,4, 1,1, 1,1, 0,0, 1,1, maxY=2, note='M = 160 = 5 * WG_TILE_M; maxY 2: grid y 2, z 3, tile 5 starts exactly at M and returns early (the M <= start boundary of G:448-450)' + (', C_in 3' if v=='vAmd' else ''))
    cd = 36 if v=='vAmd' else (64 if v=='vAmdU' else 48)
    add(p+'deepk', v, 6,5,cd,21, 3,3, 1,1, 1,1, 1,1, note='many K steps, C_out 21 (C_out = 1 mod 4: pack lanes 1-3 of the last texel zero)' + (', last K step partial (k4 80 of 81), C4 9' if v=='vAmd' else ''))
    c1 = 13 if v=='vAmd' else cb
    add(p+'onestep', v, 7,7,c1,3, 1,1, 2,2, 0,0, 1,1, note='1x1, stride 2, no padding, C_out 3; num_k_steps 1: the K loop body never runs' + (', C_in 13' if v=='vAmd' else ''))
    # epilogue specialization constants: (has_act, act_op, has_res, has_scale, res_op)
    for i, e in enumerate([(1,15,1,1,0), (1,20,1,0,1), (1,3,1,1,2), (0,0,0,1,0)]):
        add(p+'epi%d' % (i+1), v, 4,4,cb,8, 3,3, 1,1, 1,1, 1,1, epi=e, note='epilogue spec constants (has_activation, activation_op, has_residual, has_scale, residual_op) = %s' % (e,))
    # int32 limits (spatial): M = 46340^2 - ... <= INT32_MAX, last tap position = INT32_MAX
    cl = 5 if v=='vAmd' else cb
    add(p+'lim1', v, 2**31-1, 2**31-1, cl, 6, 2,2, 46341,46341, 0,0, 88048,88048, wout=46340, hout=46339,
        note='int32 limits: (W_out-1)*stride_w + (K_w-1)*dilation_w = INT32_MAX, input 2^31-1 wide; M = 2147349260; maxY 65535: grid y 65535, z 1025, last z partly early-return')
    add(p+'lim2', v, 2**31-1, 2**31-1, cl, 6, 2,2, 46341,46341, I32,I32, 88048,88048, wout=46340, hout=46339,
        note='as lim1 with padding INT32_MAX: positions down to -INT32_MAX')
    T = 16 if v=='vXe2' else 32
    n4max = I32//16//(T//4)
    add(p+'lim3', v, 9,9,cb if v!='vAmd' else 4, 4*n4max - 1, 1,1, 1,1, 0,0, 1,1,
        note='packed_k4 * N4 * 16 at the F:227 limit: N4 = %d, C_out = %d (last channel tile: fetch_w clamp at N4-1)' % (n4max, 4*n4max-1))
    if v != 'vAmd':
        add(p+'noh3', v, 4,4,5,8, 3,3, 1,1, 1,1, 1,1, note='expect: out-of-bounds; C_in 5 violates H3 (F:219): the TAP_UNIFORM path reads channel texels past C4')
print("""# Shape set of the item-7 comparison (python3 tv/gen_shapes.py > tv/shapes.txt; see
# docs/FINDINGS-item7.md).
# name variant | inW inH C_in W_out H_out C_out K_h K_w stride_w stride_h pad_w pad_h dil_w dil_h
#   (the 14 fields of Wmma.Shape) | maxY (maxComputeWorkGroupCount[1]) | has_activation
#   activation_op has_residual has_scale residual_op | [work groups x,y,z; default: automatic]
# Work groups chosen automatically: (0,0,0), the last pixel tile in the last channel tile, the
# last channel tile of pixel tile 0, a middle one, and one past the last pixel tile when the
# padded grid has one (early return). A note "expect: out-of-bounds" accepts out-of-bounds
# fetch diagnostics for that case (shapes outside the host checks).""")
print('\n'.join(lines))
