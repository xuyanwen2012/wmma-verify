# Item 16: conv2d and attention kernels that ExecuTorch does not know

No GPU. `tv linear --kernel` could check a linear kernel that somebody else wrote and answer in JSON. `tv conv2d` and `tv attn --kernel` now do the same
for fp16 convolutions and for attention. How to ask, and what `unknown` can mean: [JSON.md](JSON.md).

## Results

| Kernels | Layers | Answer |
|---|---|---|
| `conv2d_pw_tiled` of main 66ce9d4fb1, 4 variants | 5, `tv/conv2d/kernel/shapes_pw.txt` | ACCEPT with `--fp16-sums` |
| `conv2d_2x2x4`, weight in a texture or a buffer | 5, `shapes_direct.txt` | ACCEPT with `--fp16-sums` |
| `conv2d_1x1x4`, the same | 5, `shapes_direct.txt` | 4 ACCEPT with `--fp16-sums`; UNKNOWN for the dilated layer |
| own conv2d kernels with cooperative matrices, `tv/conv2d/kernel/conv2d.comp` | 5 each | 2 right ones ACCEPT; 2 with fp16 sums ACCEPT with `--fp16-sums` and else UNKNOWN; 4 with a fault REJECT |
| attention kernels of `ref/`, given as foreign kernels | 37 | ACCEPT |
| own attention kernels, `tv/attn/kernel` | see `tv/tests/attn_foreign.rs` | the right one ACCEPT, 3 with a fault REJECT, 1 UNKNOWN |

Not every layer shows every fault. `pw-no-barrier` is a race only where the input channels take more than one step, and `pw-sub-is-add` is wrong only
on the layer with `res=sub`. An ACCEPT on layers that do not reach a part of the kernel says nothing about that part.

## What is new in the executor

- The number of work groups comes from the tile that the caller names, not from the host rules. The host rules still give the constants, the uniforms
  and the packed weight.
- Conversions of whole cooperative matrices between fp16 and fp32. A conversion to fp16 counts as a rounding step, like that of a scalar.
- The work-group size may come from `LocalSizeId`, which glslc writes for Vulkan 1.3.
- For `tv conv2d` shared variables start at multiples of 16 bytes, as `tv linear` assumes. `tv spec` still assumes only the alignment that the
  type needs.

## The dilated layer of `conv2d_1x1x4`

The shader divides -1 by 2 to find the first tap inside the input. SPIR-V does not say in which direction OpSDiv rounds, so the answer is UNKNOWN. By
hand: the shader corrects the quotient with the sign of the remainder, `n - q * d`, and that gives the same number for both directions. This is no error in
the shader.

## Not covered

- The variants of `conv2d_tiled` that read with a filtering sampler (`border`), and grouped or transposed convolutions.
- Convolutions in several dispatches (Winograd, im2col).
- Rounding and overflow of fp16 sums.
- Attention with cooperative matrices other than 16 x 16, fp16 x fp16 + fp32.
