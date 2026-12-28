# Item 15 findings: fp16 linear kernels, and 8da4w kernels without cooperative matrices

No GPU. `tv linear` could check the 4w and 8da4w kernels that ExecuTorch chooses on the 780M, and others written like them. Now it also
takes fp16 linear layers, and kernels that add up int8 x 4-bit products with integer instructions. How to ask: [JSON.md](JSON.md).

## Results

| Kernels | Layers | Answer |
|---|---|---|
| fp16, chosen by the host rules of main 66ce9d4fb1 (`ref/linear-fp16-66ce9d4fb1`) | 23, `tv/linear/shapes_fp16.txt` | ACCEPT with `--fp16-sums`; without it only the kernels with fp32 sums are |
| `linear_coopmat_half`, given as a foreign kernel | 128 x 192 x 96 | ACCEPT; REJECT (bounds) for M = 65 or K = 48, which the kernel does not claim to support |
| 8da4w and 4w `tiled` of main 66ce9d4fb1 (`ref/linear-tiled-66ce9d4fb1`), given as foreign kernels | 36 x 72 x 128 and x 96, group 32 | ACCEPT; the 4w one with buffer IO adds up in fp16 and needs `--fp16-sums` |
| own small kernels, `tv/linear/kernel` | fp16: 3, 8da4w: 2 | 8 right ones ACCEPT, 5 with a fault REJECT |

## fp16

- Definition: `y[m][n] = sum_k x[m][k] * w[n][k]`, with fp32 sums. The input tensors are fp16.
- The weight goes through ExecuTorch's pack shader, in one of its four layouts. The packed elements are executed like those of the 4-bit
  weights, so an error in the pack shader or in how a kernel reads its layout shows.
- N and K that are not multiples of 4 bring padding. The linear shader runs first with a new variable in the place of each padded weight and
  input. If the result does not depend on them, it is right for zeros too. Otherwise it runs again with the zeros.
- A sum in fp16 where the definition has fp32 is a doubt (UNKNOWN), as in item 14. `--fp16-sums` takes it as right, and the JSON says so in
  `assumes`. Nothing in this repository says how large the error is.

## 8da4w

- An integer word that is a sum, product or dot product of other words keeps the operation and a range. The range is computed over the
  integers from the ranges of the operands. If it is inside int32, the operation neither wraps nor saturates, and the word is read as the
  polynomial when it is compared. If not, the answer is UNKNOWN.
- `OpSDot`, `OpUDot`, `OpSUDot` and their saturating forms take bytes that are a linear function of one element over all its values. `q + 8` and
  `xq + 128` are such bytes; `xq` read without sign is not, and gives UNKNOWN.
- int8 scalars are values only: unpacked, extended, packed, moved. Arithmetic on them, comparisons and memory are UNKNOWN.
- Tests: every dot product against numbers on 32 trials and as a polynomial; the borders of int32; the six ways of `dq8ca.comp`.

## Not covered

- Rounding and overflow of fp16 sums.
- fp16 with a bias, a batch, or M = 1.
- Weight layout `texture2d` with N or K that is no multiple of 4: UNKNOWN, because the pack shader rounds a constant zero.
- For 8da4w N % 8 = 4: ExecuTorch main pads the weight sums there and the shaders in `ref/linear-e21d1ed1c7` do not expect it.
- The host rules of main are transcribed for fp16 only. For the `tiled` kernels the caller gives tile and work-group size.
