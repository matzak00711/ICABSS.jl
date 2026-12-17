# This module implements functions for basic signal statistics.
#
# Functions:
#   Mean:                       `mean(input)`
#   Moment:                     `moment(input)`
#   Central moment:             `central_moment(input)`
#   Variance:                   `var(input; corrected)`
#   Standard Deviation:         `std(input; corrected)`
#   Peak Amplitude:             `peak_amplitude(input)`
#   Peak to Peak:               `peak_to_peak(input)`
#   Energy:                     `energy(input)`
#   Average Power:              `avg_power(input)`
#   Root Mean Square:           `rms(input)`
#   Signal-to-noise ratio:      `snr(input, noise)`
#   Signal-to-noise ratio (dB): `snr_db(input, noise)`
#   Covariance                  `covariance(data)`
#   Logged Covariance           `lagged_cov(input)`
#   Correlation                 `correlation(data; corrected)`
#   Autocov                     ``
#   Autocorr                    ``
#   Crosscorrelation            ``
#   Kurtosis                    `kurtosis(input)`
#   Skewness                    `skewness(input)`
#   Negative entropy            ``
#   Entropy                     ``
#   Mutual information          ``
#
# Inputs are real-valued Vectors or Matrices, containing finite data.
# A vector represents one channel with N samples.
# A Matrix has shape (channels, samples); each column is one time sample.
#
# Inputs are either:
# 
#   signal:     `Vector` ∈ ℝᴺ       # one channel
#   data:       `Matrix` ∈ ℝᵈˣᴺ     # d channels, N samples
#
# Examples"
# signal = [10.0, 12.0, 2.0, 3.0]
# data = [10.0 -12.0  2.0 3.0;
#          1.0   2.0 -2.0 1.0;
#         -1.0   4.0  2.0 0.0]
#
# At the end of each function definition mathematical aliases are provided where useful.
#
# A major part of the formulas were taken from:
#   [1]     `An Introduction to Statistical Signal Processing`
#                   by Robert M. Gray and Lee D. Davisson
#                       Information System Laboratry
#                   Department of Electrical Engineering
#                           Stanford University
#                                   and
#       Department of Electrical Engineering and Computer Science
#                       University of Maryland
#
#   [2]                 `Statistical Inference`
#               by George Casella and Roger L. Berger
#                       2nd ed. (Duxbury, 2002)

using LinearAlgebra

"""
    _require_samples(input) 

Check that `input` contains at least `n` samples. Returns nothing if 
it passes, otherwise it throws an `ArgumentError`.

For a vector, check whether there are at least `n` samples.
For a matrix, check whether it has a least one channel and at least
`n` samples per channel.
"""
function _require_samples(signal::Vector{<:Real}, n::Integer)
    length(signal) >= n ||
        throw(ArgumentError("Signal must contain at least $n one sample."))
    return nothing
end

function _require_samples(data::Matrix{<:Real}, n::Integer)
    size(data, 1) > 0 ||
        throw(ArgumentError("Data must contain at least one channel."))
    size(data, 2) >= n ||
        throw(ArgumentError("Data must contain at least $n samples per channel."))
    return nothing
end

# AI Generated (Claude Opus 5.5, medium) — Start
# A zero noise power would silently make the SNR Inf (or NaN if the signal power is zero too).
check_nonzero_power(p::Real) =
    iszero(p) && throw(DomainError(p, "Noise power is zero; SNR is undefined."))
check_nonzero_power(p::AbstractArray) =
    any(iszero, p) && throw(DomainError(p, "Noise power is zero in at least one channel; SNR is undefined."))
# AI Generated (Claude Opus 5.5, medium) — End

"""
    mean(input)
        𝔼(input)
        μ(input)

Compute the arithmetic mean. 

```math
\\mu = \\frac{1}{N}\\sum_{n=1}^{N}x_{n}.
```

For a vector, return a scalar.
For a matrix shaped `channels` x `samples`, return one mean per channel
    as a `channels × 1` matrix.

Source:
- `mean`:   [1, §4.1, p.183]
- `expectation`:   [1, §4.1-4.2, pp. 183-186]

# Examples
```jldoctest
julia> using ICABSS: mean;

julia> mean([0.0, 1.0, 2.0])
1.0

julia> mean([0.0  1.0  2.0; -1.0  -2.0 -3.0])
2×1 Matrix{Float64}:
  1.0
 -2.0
```
"""
function mean(signal::Vector{<:Real}) # Vector implementation
    _require_samples(signal, 1)
    sum(float, signal) / length(signal) # ℝ
end # ℝ

function mean(data::Matrix{<:Real}) # Matrix implementation
    _require_samples(data, 1)
    sum(float, data; dims=2) ./ size(data, 2) # ℝᵈˣ¹
end # ℝᵈˣ¹

const μ = mean # Mathematical Notation
const 𝔼 = mean # Expectancy

"""
    moment(input)

Compute the empirical k-th moment.
```math
\\hat{m}_k = \\frac{1}{N}\\sum_{n=1}^{N}\\left(x_n\\right)^k.
```

The theoretical moment is defined by 
```math
m = \\mathbb{E}\\left[\\mathbf{X}^k\\right]
```

For a vector, return a scalar.
For a `channels × samples` matrix, reutrn one moment per channel
as a `channels × 1` matrix.

Source:
- `k-th moment`: [1, §4.3, p.189]

# Examples
```jldoctest
julia> using ICABSS: moment, mean;

julia> moment([0.0, 1.0, 2.0], 1) ≈ mean([0.0, 1.0, 2.0])
true

julia> moment([0.0, 1.0, 2.0], 3)
3.0

julia> moment([0.0  1.0  2.0; -1.0  -2.0 -3.0], 3)
2×1 Matrix{Float64}:
   3.0
 -12.0
```
"""
function moment(
    input::Union{Vector{<:Real}, Matrix{<:Real}},
    k::Integer
)
    _require_samples(input, 1)
    k >= 0 ||
        throw(ArgumentError("Moment order must be nonnegative."))    
    mean(input .^ k)
end # Vector: ℝ and Matrix: ℝᵈˣ¹

"""
    central_moment(input)
        μₖ(input, k)

Compute the empirical k-th central moment.

```math
\\hat{\\mu}_k(x, u) = \\frac{1}{N}\\sum_{n=1}^{N}\\left(x_n-\\bar{x}\\right)^k.
```

The theoretical central moment is defined by
```math
\\hat{\\mu}_k(x, u) = \\mathbb{E}\\left[ \\left(x - \\mu\\right)^k \\right]
```

For a vector, return a scalar.
For a matrix shaped `channels` x `samples`, return one mean per channel
    as a `channels × 1` matrix.

Source:
- `k-th central moment`:    [2, §2.3, def. 2.3.1]

See also: [`mean`](@ref), [`moment`](@ref)

# Examples
```jldoctest
julia> using ICABSS: central_moment, mean;

julia> central_moment([0.0, 1.0, 2.0], 3)
0.0

julia> central_moment([0.0, 0.0, 3.0], 3) ≈ 2.0
true

julia> central_moment([0.0  0.0  3.0; -1.0  -1.0  -4.0], 3)
2×1 Matrix{Float64}:
  2.0
 -2.0
```
"""
function central_moment(
    input::Union{Vector{<:Real}, Matrix{<:Real}}, 
    k::Integer
) # Universal implementation
    # `_requires_samples()` outsourced in `moment()`
    k >= 0 ||
        throw(ArgumentError("Moment order must be nonnegative."))

    x̄ = mean(input)
    moment(input .- x̄, k)
end # Vector: ℝ and Matrix: ℝᵈˣ¹

const μₖ = central_moment # Mathematical notation

"""
    var(input; corrected)
        s²(input; corrected)

Compute the arithmetic variance.

```math
s^{2}(x) = \\left\\{ 
    \\begin{matrix}
        \\frac{1}{N-1}\\sum_{n=1}^{N}\\left(x_{n}-\\bar{x}\\right)^{2} & \\mathrm{corrected = true}, 
        \\frac{1}{N}\\sum_{n=1}^{N}\\left(x_{n}-\\bar{x}\\right)^{2} & \\mathrm{corrected = false}
    \\end{matrix} 
    \\right.
        \\quad\\text{where}\\quad
        \\bar{x} =\\frac{1}{N}\\sum_{n=1}^{N}x_{n}.
```

For a vector, return a scalar.
For a matrix shaped `channels` x `samples`, return one variance per channel
    as a `channels × 1` matrix.

`corrected=true` applies Bessel's correction. For an independent random sample, dividing
by 𝙽-1 makes the sample variance an unbiased estimator of the population variance. For
correlated time-series samples, this guarantee generally does not hold.

`corrected=false` uses `𝙽` in the denominator. Use it to describe the variance of the
complete finite record.

Source:
- `variance`: [1, §4.6.2, p. 201].
- `Bessel's correction`: [2, §5.2, Theorem 5.2.6, pp. 213-214]

See also: [`mean`](@ref)

# Examples
```jldoctest
julia> using ICABSS: var;

julia> var([1.0, 2.0, 3.0])
1.0

julia> var([2.0, 3.0, 4.0]; corrected=false) ≈ 2/3
true

julia> var([1.0 2.0 3.0; 2.0  4.0  6.0])
2×1 Matrix{Float64}:
 1.0
 4.0

julia> var([1.0 2.0 3.0; 2.0  4.0  6.0]; corrected=false) ≈ [2/3; 8/3;;]
true
```
"""
function var(signal::Vector{<:Real}; corrected::Bool=true) # Vector implementation
    _require_samples(signal, corrected ? 2 : 1)
    
    N = length(signal)
    denominator = corrected ? N - 1 : N
    sum((signal .- mean(signal)).^2) / denominator
end # ℝ

function var(data::Matrix{<:Real}; corrected::Bool=true) # Matrix implementation
    _require_samples(data, corrected ? 2 : 1)
    
    N = size(data, 2)
    denominator = corrected ? N - 1 : N
    sum((data .- mean(data)).^2; dims=2) ./ denominator
end # ℝᵈˣ¹

const s² = var # Mathematical notation

"""
    std(input; corrected)
        s(input; corrected)

Compute the standard deviation.

```math
s(x) = \\sqrt{\\operatorname{var}(x;\\mathrm{corrected})}.
```

The implementation applies the square root elementwise of `var(input; corrected)`.

Source:
- `standard deviation`: [1, §4.6.2, p. 201]

See also: [`var`](@ref)

# Examples
```jldoctest
julia> using ICABSS: std;

julia> std([1.0, 2.0, 3.0])
1.0

julia> std([2.0, 3.0, 4.0]; corrected=false) ≈ sqrt(2/3)
true

julia> std([1.0 2.0 3.0; 2.0  4.0  6.0])
2×1 Matrix{Float64}:
 1.0
 2.0

julia> std([1.0 2.0 3.0; 2.0  4.0  6.0]; corrected=false) ≈ sqrt.([2/3; 8/3;;])
true
```
"""
std(input::Union{Vector{<:Real}, Matrix{<:Real}}; corrected::Bool=true) = 
    sqrt.(var(input; corrected)) 

const s = std # Mathematical notation

"""
    peak_amplitude(input)

Shows the biggest peak of the input.

# Examples
```jldoctest
julia> using ICABSS: peak_amplitude;

julia> peak_amplitude([-10.0, 10.0, 10.01])
10.01

julia> peak_amplitude([-10.0  10.0  10.01; 1.0  2.0  50.0])
2×1 Matrix{Float64}:
 10.01
 50.0
```
"""
function peak_amplitude(signal::Vector{<:Real}) # Vector implementation
    _require_samples(signal, 1)
    maximum(abs, float.(signal))
end # ℝ

function peak_amplitude(data::Matrix{<:Real})  # Matrix implementation
    _require_samples(data, 1)
    maximum(abs, float.(data); dims=2)
end # ℝᵈˣ¹

"""
    peak_to_peak(input)

Shows the total dynamic swing - the distance between the lowest and highest value.

# Examples
```jldoctest
julia> using ICABSS: peak_to_peak;

julia> peak_to_peak([-10.0, 10.0, 10.0])
20.0

julia> peak_to_peak([-10.0  10.0  10.0; 1.0  2.0  50.0])
2×1 Matrix{Float64}:
 20.0
 49.0
```
"""
peak_to_peak(signal::Vector{<:Real}) = # Vector implementation
    maximum(float.(signal)) - minimum(float.(signal)) # ℝ; float avoids integer overflow

peak_to_peak(data::Matrix{<:Real}) = # Matrix implementation
    maximum(float.(data); dims=2) .- minimum(float.(data); dims=2) # ℝᵈˣ¹

"""
    energy(input)
        E(input)

Compute the energy of finite discrete-time data.

For a vector, return a scalar.
For a `channels × samples` matrix, return one energy per 
    channel as a `channels × 1` matrix.

```math
E(x) = \\int_{-\\infty}^{\\infty} |x(t)|^{2} \\,dt
```
For finite discrete-time data:
```math
E_{x} = \\sum_{n=1}^{N}\\left|x\\left[n\\right]\\right|^{2}.
```
For samples representing a continuous-time signal with sampling interval `Δt`,
the continuous-time energy can be approximated by:
```math
E_x \\approx \\Delta t \\sum_{n=1}^{N}\\left|x\\left[n]\\right]\\right|^2.
```

Source:
- `Energy`: [1, §5.7, eq. (5.46), p. 302]

# Examples
```jldoctest
julia> using ICABSS: energy;

julia> energy([0.0, 1.0, 2.0])
5.0

julia> energy([0.0  1.0  2.0; -1.0  -2.0 -3.0])
2×1 Matrix{Float64}:
  5.0
 14.0
```
"""
function energy(signal::Vector{<:Real}) # Vector implementation
    _require_samples(signal, 1)
    sum(abs2, float.(signal)) 
end # ℝ

function energy(data::Matrix{<:Real}) # Matrix implementation
    _require_samples(data, 1)
    sum(abs2, float.(data); dims=2)
end # ℝᵈˣ¹

const E = energy # Mathematical notation

"""
    avg_power(input)
        P̂(input)

Compute the average power of finite discrete-time data.

```math
P_x = 
    \\lim_{M \\to \\infty} 
        \\frac{1}{2M+1} \\sum_{n=-M}^{M}\\left| x\\left[n \\right]\\right|^{2}
```

For a vector of 𝙽 samples:
```math
\\hat{P}(x) = \\frac{E(x)}{N} = \\frac{1}{N}\\sum_{n=1}^{N}\\left|x\\left[n\\right]\\right|^{2}
```
For a `channels × samples` matrix, return one average power per channel.

Source:
- `average power`:  [1, §5.7, eq. (5.47), p. 302]

# Examples
```jldoctest
julia> using ICABSS: avg_power;

julia> avg_power([0.0, 1.0, 2.0, 0.0, 0.0])
1.0

julia> avg_power([0.0  1.0  2.0  3.0; 1.0  1.0  1.0  1.0])
2×1 Matrix{Float64}:
 3.5
 1.0
```
"""
function avg_power(signal::Vector{<:Real}) # Vector implementation
    _require_samples(signal, 1)
    E(signal) / length(signal)
end # ℝ

function avg_power(data::Matrix{<:Real}) # Matrix implementation
    _require_samples(data, 1)
    E(data) ./ size(data, 2) 
end # ℝᵈˣ¹

const P̂ = avg_power # Mathematical notation

"""
    rms(input)

Computes the effective magnitude of the signal - the root mean square.

```math
\\mathrm{RMS}(x) = \\sqrt{\\frac{1}{N}\\sum_{n=1}^{N}\\left|x_n\\right|^2} = \\sqrt{\\hat{P}(x)}
```

# Examples
```jldoctest
julia> using ICABSS: rms;

julia> rms([3.0, -3.0])
3.0

julia> rms([3.0  -3.0; 1.0 -1.0])
2×1 Matrix{Float64}:
 3.0
 1.0
```
"""
function rms(signal::Vector{<:Real}) # Vector implementation
    _require_samples(signal, 1)
    sqrt(avg_power(signal))
end # ℝ

function rms(data::Matrix{<:Real}) # Matrix implementation
    _require_samples(data, 1)
    sqrt.(avg_power(data)) 
end# ℝᵈˣ¹
# Examples
"""
    snr(input, noise)

Returns the signal-to-noise power ratio.

```math
\\mathrm{SNR} = \\frac{\\hat{P}_{\\mathrm{signal}}}{\\hat{P}_{\\mathrm{noise}}}
```

Throws a `DimensionMismatch` if the shapes differ.
Throws `ArgumentError` for empty inputs.
Throws `DomainError` if the noise power is zero.

# Examples

AI Generated (Codex, gpt-6.2-sol)

```jldoctest
julia> using ICABSS: snr;

julia> snr([1.0, 1.0, 2.0], [1.0, 0.0, 1.0]) ≈ 3.0
true

julia> snr([2.0, 2.0, 2.0], [1.0, 1.0, 1.0])
4.0

julia> snr([1.0 1.0 2.0; 2.0 2.0 4.0],
           [1.0 0.0 1.0; 1.0 0.0 1.0]) ≈ [3.0; 12.0;;]
true
```
"""
function snr(signal::Vector{<:Real}, noise::Vector{<:Real}) # Vector implementation
    _require_samples(signal, 1)
    
    length(signal) == length(noise) || 
        throw(DimensionMismatch(
            "Signal and noise must have the same length; got $(length(signal)) and $(length(noise)).")
        )

    all(isfinite, signal) && all(isfinite, noise) ||
        throw(DomainError((signal, noise), "Inputs must be finite."))

    P̂_noise = P̂(noise)
    check_nonzero_power(P̂_noise)

    P̂(signal) / P̂_noise
end # ℝ

function snr(data::Matrix{<:Real}, noise::Matrix{<:Real}) # Matrix implementation
    _require_samples(data, 1)
    
    size(data) == size(noise) ||
        throw(DimensionMismatch(
            "Signal and noise must have the same size; got $(size(data)) and $(size(noise)).")
        )

    all(isfinite, data) && all(isfinite, noise) ||
        throw(DomainError((data, noise), "Inputs must be finite."))

    P̂_noise = P̂(noise)
    check_nonzero_power(P̂_noise)

    P̂(data) ./ P̂_noise
end# ℝᵈˣ¹

"""
    snr_db(input, noise)
    
Returns the signal-to-noise ratio in decibels.

```math
\\mathrm{SNR}_{\\mathrm{dB}} = 
    10\\cdot\\log_{10}\\frac{\\hat{P}_{\\mathrm{signal}}}{\\hat{P}_{\\mathrm{noise}}}
```

# Examples

AI Generated (Codex, gpt-6.2-sol)

```jldoctest
julia> using ICABSS: snr_db;

julia> snr_db([1.0, 1.0, 2.0], [1.0, 0.0, 1.0]) ≈ 4.771212547
true

julia> snr_db([1.0, 1.0, 1.0], [1.0, 1.0, 1.0])
0.0

julia> snr_db([1.0 1.0 2.0; 2.0 2.0 4.0],
              [1.0 0.0 1.0; 1.0 0.0 1.0]) ≈ [4.771212547; 10.791812460;;]
true
```
"""
snr_db(signal, noise) = 10 .* log10.(snr(signal, noise))


"""
    covariance(data; corrected)

Compute the covariance matrix of multichannel data.

```math
\\mathbf{C}(\\mathbf{X}) = \\left\\{
    \\begin{matrix}
        \\frac{1}{N-1}\\tilde{\\mathbf{X}}\\tilde{\\mathbf{X}}^{\\top}
            & \\mathrm{corrected = true}, \\\\
        \\frac{1}{N}\\tilde{\\mathbf{X}}\\tilde{\\mathbf{X}}^{\\top}
            & \\mathrm{corrected = false}.
    \\end{matrix}
    \\right.
```
where ``\\tilde{\\mathbf{X}}`` denotes the centered data. 

For a matrix shaped `channels × samples`, return a `channels × channels` covariance matrix.

The keyword `corrected` follows the same normalization convention as [`var`](@ref).

Source:
- `covariance`: [1, §4.6.3, eq. (4.22), p.202]

See also: [`var`](@ref).

# Examples

```jldoctest
julia> using ICABSS: covariance;

julia> covariance([1.0 3.0; 3.0 1.0])
2×2 Matrix{Float64}:
  2.0  -2.0
 -2.0   2.0

julia> covariance([1.0 3.0; 3.0 1.0]; corrected=false)
2×2 Matrix{Float64}:
  1.0  -1.0
 -1.0   1.0
```
"""
function covariance(data::Matrix{<:Real}; corrected::Bool=true)
    _require_samples(data, corrected ? 2 : 1)
    
    N = size(data, 2)
    
    μ = mean(data)
    X̂ = data .- μ

    denominator = corrected ? N-1 : N
    
    X̂ * X̂' / denominator
end # ℝᵈˣᵈ

const cov = covariance

"""
    lagged_cov(input, lag)

Compute covariance across time.

```math
K = \\frac{1}{N-\\tau}\\sum_{t=1}^{N-\\tau}
    \\left(x_{t+\\tau} -\\bar{x}\\right)\\left(x_{t} -\\bar{x}\\right)^T
```

For a vector, return a scalar.
For a matrix shaped `channels` x `samples`, return a `channles × channel`
lagged covariance matrix.

Source:
- `covariance function`: [1, §4.12, p.228]
- `covariance matrix`: [1, §4.6.3, Eq. (4.22), p.202]

# Examples

AI Generated (Codex, gpt-6.2-sol)

```jldoctest
julia> using ICABSS: lagged_cov;

julia> lagged_cov([1.0, 2.0, 4.0, 5.0], 1) ≈ 1.0
true

julia> X = [1.0 2.0 4.0 5.0; 1.0 -1.0 -1.0 1.0];

julia> lagged_cov(X, 1) ≈ [1.0 -4/3; 4/3 -1/3]
true
```
"""
function lagged_cov(signal::Vector{<:Real}, lag::Integer) # Vector implementation
    _require_samples(signal, 1)
    N = length(signal)

    0 <= lag < N ||
    throw(ArgumentError("Lag must be nonnegative and smaller than $N."))
    
    lag == 0 &&
        return var(signal; corrected=false)
    
    x̂ = signal .- mean(signal)

    sum(x̂[(lag + 1):N] .* x̂[1:(N-lag)]) / (N-lag)
end # ℝ

function lagged_cov(data::Matrix{<:Real}, lag::Integer) # Matrix implementation
    _require_samples(data, 1)
    N = size(data, 2)

    0 <= lag < N ||
        throw(ArgumentError("Lag must be nonnegative and smaller than $N."))
    
    # Return covariance matrix, if lag is 0
    lag == 0 &&
        return covariance(data; corrected=false)

    X̂ = data .- mean(data)

    future = @view X̂[:, (lag + 1): N]
    past = @view X̂[:, 1:(N - lag)]

    future * past' / (N - lag)
end # ℝᵈˣ¹

"""
    correlation(data)
        cor(data)
```math
R_{ij} = \\frac{C_{ij}}{\\sigma_i\\sigma_j}
```

where ``C_{ij}`` denotes the covariance between channels ``i`` and ``j``, 
and ``\\sigma_i`` and ``\\sigma_j`` denote their respective standard deviations.

For a matrix shaped `channels × samples`, return a `channels × channels` correlation matrix.

Undefined for channels with zero variance, σ=0.

Source:
- `correlation coefficient`: [1, §3.7, eq. (55), p.131]

See also: [`covariance`(@ref)], [`std`](@ref).

# Examples

```jldoctest
julia> using ICABSS: correlation;

julia> correlation([1.0 3.0; 3.0 1.0])
2×2 Matrix{Float64}:
  1.0  -1.0
 -1.0   1.0
```
"""
function correlation(data::Matrix{<:Real})
    # `_requires_samples()` already in `covariance(data)`
    C = covariance(data)
    σ = sqrt.(diag(C)) #std(data)

    any(iszero, σ) &&
        throw(ArgumentError("Correlation is undefined for constant signals."))

    C ./ (σ * σ')
end # ℝᵈˣᵈ

const cor = correlation

"""
    autocov()


"""
function autocov()

end

"""

"""
function autocor()

end

"""

"""
function crosscor()


end

"""
    kurtosis(data)
Calculate the skewness, which measures the lack of symmetry in the pdf.

```math
\\alpha_4 = \\frac{ \\mu_4 }{\\mu_2^2}.
```

For a vector, return a scalar.
For a matrix shaped `channels` x `samples`, return one mean per channel
    as a `channels × 1` matrix.

Source:
- `kurtosis`: [2, §2.5, p.79, ex. 2.28]

See also: [`moment`](@ref), [`central_moment`](@ref)

# Examples

```jldoctest
julia> using ICABSS: kurtosis;

julia> kurtosis([0.0, 1.0, 2.0])
1.5

julia> kurtosis([0.0  0.0  3.0; -1.0  -1.0  -4.0])
2×1 Matrix{Float64}:
 1.5
 1.5
```
"""
function kurtosis(input::Union{Vector{<:Real}, Matrix{<:Real}})
    # `_requires_samples()` outsourced in `moment()`
    μ₂ = central_moment(input, 2)
    any(iszero, μ₂) &&
        throw(DomainError(μ₂, "Kurtosis requires nonzero variance."))
    
    μ₄ = central_moment(input, 4)
    
    μ₄ ./ (μ₂).^2
end# Vector: ℝ and Matrix: ℝᵈˣ¹

"""
    skewness(data)

Calculate the skewness, which measures the lack of symmetry in the pdf.

```math
\\alpha_3 = \\frac{ \\mu_3 }{\\sqrt{\\mu_2^3}}.
```

For a vector, return a scalar.
For a matrix shaped `channels` x `samples`, return one mean per channel
    as a `channels × 1` matrix.

Source:
- `skewness`: [2, §2.5, p.79, ex. 2.28]

See also: [`moment`](@ref), [`central_moment`](@ref)

# Examples

```jldoctest
julia> using ICABSS: skewness;

julia> skewness([0.0, 1.0, 2.0])
0.0

julia> skewness([2.0  1.0  0.0; -0.0  -1.0  -2.0])
2×1 Matrix{Float64}:
 0.0
 0.0
```
"""
function skewness(input::Union{Vector{<:Real}, Matrix{<:Real}})
    # `_requires_samples()` outsourced in `moment()`
    μ₂ = central_moment(input, 2)
    any(iszero, μ₂) &&
        throw(DomainError(μ₂, "Skewness requires nonzero variance."))
    μ₃ = central_moment(input, 3)

    
    μ₃ ./ (μ₂).^(3 / 2)
end # Vector: ℝ and Matrix: ℝᵈˣ¹

"""

"""
function negentropy()
    
end

"""

"""
function entropy()
    
end

"""

"""
function mutual_information()
    
end