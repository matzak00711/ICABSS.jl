"""
    mix_signals(A::AbstractMatrix, S::AbstractMatrix) -> AbstractMatrix

Return the microphone mixtures A * S for sources which are time aligned.
Rows of S are sources and columns are time samples. Each row of A gives the
source weights for one microphone and produces one output row.
For the ICA workflow, use at least as many microphones as sources.

# Examples
```julia
julia> mix_signals([1 2; 2 1], [1 2; 3 4])
2×2 Matrix{Int64}:
 7  10
 5   8
```
"""
function mix_signals(A::AbstractMatrix, S::AbstractMatrix)
    return A * S
end
