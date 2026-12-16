# Signal mixing

### `mix_signals(A, S)`

Mixes source signals to simulate what each microphone records.

- `A` is the mixing matrix with shape `(microphones, sources)`. Each row
  sets the weight of each source for one microphone.
- `S` contains the source signals with shape `(sources, samples)`. Each
  column contains the samples from all sources at the same time.

The function returns `X = A * S` with shape `(microphones, samples)`.
Each row of `X` is one mixed recording.

### Example

```julia
using ICABSS

S = [1 2 3; 4 5 6]
A = [1.0 0.5; 0.5 1.0]
X = mix_signals(A, S)
```

The first microphone records the first source plus half of the second.
The second microphone records the second source plus half of the first.
