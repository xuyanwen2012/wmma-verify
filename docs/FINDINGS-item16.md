# Item 16: conv2d and attention kernels that ExecuTorch does not know

No GPU. `tv linear --kernel` could check a linear kernel that somebody else wrote and answer in JSON. `tv conv2d` and `tv attn --kernel` now do the same
for fp16 convolutions and for attention. How to ask, and what `unknown` can mean: [JSON.md](JSON.md).

## Results

| Kernels | Layers | Answer |
|---|---|---|
| `conv2d_pw_tiled` of main 66ce9d4fb1, 4 variants | 5, `tv/conv2d/kernel/shapes_pw.txt` | ACCEPT with `--fp16-sums` |
| `conv2d_2x2x4`, weight in a texture or a buffer | 5, `shapes_direct.txt` | ACCEPT with `--fp16-sums` |
| `conv2d_2x2x8_border`, `_2x2x4_border`, `_2x1x4_border`, `_2x2x8_border_buffer` | 5, `shapes_direct.txt` | ACCEPT with `--fp16-sums`, on the assumption `zero-border` |
| `conv2d_2x2x8_border_buffer_offset` | 5, `shapes_direct.txt` | the same for 2; REJECT for the 3 with a stride or a kernel that is not square, for which the host does not take it |
| `conv2d_1x1x4`, the same as `conv2d_2x2x4` | 5, `shapes_direct.txt` | 4 ACCEPT with `--fp16-sums`; UNKNOWN for the dilated layer |
| own conv2d kernels with cooperative matrices, `tv/conv2d/kernel/conv2d.comp` | 5 each | 2 right ones ACCEPT; 2 with fp16 sums ACCEPT with `--fp16-sums` and else UNKNOWN; 4 with a fault REJECT |
| the same with `textureLod`, `direct-border*` | 5 each | the right one ACCEPT; the wrong slice REJECT; coordinates at the corner of a texel UNKNOWN |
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

## Ways to write a linear kernel

`tv linear` also takes barriers of a subgroup, integer bits read as a float, a matrix times a scalar and the hint `nontemporal`: see [JSON.md](JSON.md).

- **Races behind a subgroup barrier.** The accesses of one subgroup before the barrier come before those after it. Reads by two different subgroups are
  kept, so a later write of one of them still races with the read of the other. `q4-read-both` tests this: without
  that rule the tool accepts it with `--sgmap consecutive`.
- **Integer bits as a float.** The value is computed for each of the 16 or 256 values of the integer and has to lie on a line, exactly.
- Seven kernels, `tv/linear/kernel/q4.comp`: 2 right ones ACCEPT, 5 with a fault REJECT.

## Kernels that leave the padding to the sampler

ExecuTorch's `border` kernels read the input with `textureLod` at `(p + 0.5) * rcp`, with `rcp = 1.0 / vec3(textureSize(t_in, 0))`, and add up the
coordinate of the slice in a loop. Two things about them are not in the shader or not exact.

- **The sampler.** `tv conv2d` assumes what the host checks in `samples_zero_outside_tensor` before it takes such a kernel: the image is as large as the
  tensor, the filter is the nearest texel, and reads outside give zeros. The JSON then says `assumes: ["zero-border"]`.
- **Rounding.** Vulkan allows an error of 2.5 ULP for a division and lets a device rearrange sums. The tool keeps the exact value and a bound on the
  error: 2.5 ULP for every step, times 2. It names the texel only if the value with this error stays a quarter of a texel away from both edges.
  Otherwise the answer is UNKNOWN. Such a value is good for a coordinate only; used in any other way it gives UNKNOWN too.
- `RelaxedPrecision` on a read of an image is taken to be about the texel, not about the coordinate. ExecuTorch declares its images `mediump`, so
  every one of these kernels depends on that.

## The dilated layer of `conv2d_1x1x4`

The shader divides -1 by 2 to find the first tap inside the input. SPIR-V does not say in which direction OpSDiv rounds, so the answer is UNKNOWN. By
hand: the shader corrects the quotient with the sign of the remainder, `n - q * d`, and that gives the same number for both directions. This is no error in
the shader.

## Not covered

- Samplers that filter, and grouped or transposed convolutions.
- Convolutions in several dispatches (Winograd, im2col).
- Rounding and overflow of fp16 sums.
- Attention with cooperative matrices other than 16 x 16, fp16 x fp16 + fp32.
