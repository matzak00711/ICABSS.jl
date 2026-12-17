# This module implements centering and whitening.
#
# Functions:
#   centering:      `centering(data)`
#   whitening:      `whitening(data)`
#
# Inputs
#   signal:     `Vector` ∈ ℝᴺ       # one channel
#   data:       `Matrix` ∈ ℝᵈˣᴺ     # d channels, N samples#
#
# Literature used:
#
#   [1] Independent Component Analysis: Algorithms and Applications
#            by Aapo Hyvärinen and Erkki Oja

using LinearAlgebra
"""
    centering(input)
        x̄(input)

Center the data by subtracting its mean vector (see `mean(input)`).

Source: [1, §5.1]

# Examples
```jldoctest
julia> using ICABSS: centering;

julia> centering([1.0, 2.0, 3.0])
3-element Vector{Float64}:
 -1.0
  0.0
  1.0

julia> centering([1.0 2.0 3.0; -1.0 2.0 5.0])
2×3 Matrix{Float64}:
 -1.0  0.0  1.0
 -3.0  0.0  3.0
```
"""
centering(input::Union{Vector{<:Real}, Matrix{<:Real}}) = # Universal implementation
    input .- mean(input) 

const x̄ = centering # Mathematical notation

"""
    whitening(data; corrected, k, tol)

Center and whiten the observed variables.

For a `d × N` matrix `data`, return the whitened data X̂ of shape `k × N`
and the whitening matrix `V` of shape `k × d`

```math
\\mathbf{Z} = \\mathbf{V}\\left(\\mathbf{X} - \\bar{\\mathbf{X}}\\right).
```

By default, the whitened data satisfies (approximately)
```math
\\frac{1}{N}\\mathbf{Z}\\mathbf{Z}^{\\top} = \\mathbf{I}_k.
```

# Keyword arguments:
- `corrected` selects the covariance normalization, see [`covariance`](@ref).
- `k` sets the number of components to return. The default is the number of
  input channels `d`.
- `tol` sets the absolute eigenvalue threshold used for numerical rank 
  validation. By default, it is computed as 
  `d * eps(eltype(λ)) * maximum(λ)`.

Worth noting: Whitening requires sufficient numerical rank for the requested 
number of components `k`.

Unlike in [`var`](@ref), `corrected` is set to default value `false`. This
is to ensure the property N⁻¹ZZᵀ = Iₖ.

Source: [1, §5.2]

# Examples
```jldoctest
julia> using ICABSS: whitening, covariance;

julia> X = [1.0 2.0 3.0 4.0; 1.0 0.0 1.0 0.0];

julia> Z, V = whitening(X);

julia> size(Z)
(2, 4)

julia> size(V)
(2, 2)

julia> covariance(Z; corrected=false) ≈ [1.0 0.0; 0.0 1.0]
true
```
"""
function whitening(
    data::Matrix{<:Real}; 
    corrected::Bool=false,
    k::Int=size(data, 1),
    tol::Union{Real, Nothing}=nothing
)
    d, N = size(data) # features x samples
    
    _require_samples(data, 2)
    
    # Sufficient numerical rank
    1 <= k <= min(d, N - 1) ||
        throw(ArgumentError("Invalid number of components."))

    C = covariance(data; corrected)
    X̂ = centering(data)

    F = eigen(Symmetric(C))
    λ = F.values[end-k+1:end]

    # Default numerical tolerance
    tol = something(tol, d * eps(eltype(λ)) * maximum(λ))

    isfinite(tol) && tol >= 0 ||
        throw(ArgumentError("Tolerance must be finite and non-negative."))

    # Numerical rank validation
    any(λ .<= tol) &&
        throw(ArgumentError("Insufficient numerical rank for whitening."))

    E = F.vectors[:, end-k+1:end]
    D = Diagonal(1 ./ sqrt.(λ))

    V = D * E'
    Z = V * X̂

    return Z, V
end

