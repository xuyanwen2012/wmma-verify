/-
A minimal finite sum over `Int` (exact arithmetic) with the reindexing lemmas E1 needs.
Kept local to stay Mathlib-free; the index arguments do not depend on the ring.
-/

namespace Wmma

/-- `sumTo n f = f 0 + ... + f (n-1)`. -/
def sumTo : Nat → (Nat → Int) → Int
  | 0, _ => 0
  | n + 1, f => sumTo n f + f n

@[simp] theorem sumTo_zero (f : Nat → Int) : sumTo 0 f = 0 := rfl
theorem sumTo_succ (n : Nat) (f : Nat → Int) : sumTo (n + 1) f = sumTo n f + f n := rfl

theorem sumTo_congr (n : Nat) (f g : Nat → Int) (h : ∀ i, i < n → f i = g i) :
    sumTo n f = sumTo n g := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [sumTo_succ, sumTo_succ, ih (fun i hi => h i (by omega)), h n (by omega)]

theorem sumTo_eq_zero (n : Nat) (f : Nat → Int) (h : ∀ i, i < n → f i = 0) : sumTo n f = 0 := by
  induction n with
  | zero => rfl
  | succ n ih => rw [sumTo_succ, ih (fun i hi => h i (by omega)), h n (by omega)]; rfl

theorem sumTo_add (a b : Nat) (f : Nat → Int) :
    sumTo (a + b) f = sumTo a f + sumTo b (fun i => f (a + i)) := by
  induction b with
  | zero => simp
  | succ b ih => rw [← Nat.add_assoc, sumTo_succ, ih, sumTo_succ]; omega

theorem sumTo_add_fun (n : Nat) (f g : Nat → Int) :
    sumTo n (fun i => f i + g i) = sumTo n f + sumTo n g := by
  induction n with
  | zero => rfl
  | succ n ih => rw [sumTo_succ, sumTo_succ, sumTo_succ, ih]; omega

/-- Terms at or past `a` vanish: the sum to `b >= a` equals the sum to `a`. -/
theorem sumTo_tail_zero (a b : Nat) (f : Nat → Int) (hab : a ≤ b)
    (h : ∀ i, a ≤ i → i < b → f i = 0) : sumTo b f = sumTo a f := by
  obtain ⟨d, rfl⟩ : ∃ d, b = a + d := ⟨b - a, by omega⟩
  rw [sumTo_add, sumTo_eq_zero d _ (fun i hi => h (a + i) (by omega) (by omega))]
  omega

/-- Split `i < a * b` as `i = q * b + r` with `q < a`, `r < b`. -/
theorem sumTo_mul (a b : Nat) (f : Nat → Int) :
    sumTo (a * b) f = sumTo a (fun q => sumTo b (fun r => f (q * b + r))) := by
  induction a with
  | zero => simp
  | succ a ih => rw [Nat.succ_mul, sumTo_add, ih, sumTo_succ]

end Wmma
