# This module implements basic signal statistics.
#
# Functions:
#   Mean:                       `mean(input)`
#   Variance:                   `var(input)`
#   Standard Deviation:         `std(input)`
#   Peak Amplitude:             `peak_amplitude(input)`
#   Peak to Peak:               `peak_to_peak(input)`
#   Root Mean Square:           `rms(input)`
#   Energy:                     `energy(input)`
#   Average Power:              `avg_power(input)`
#   Signal-to-noise ratio:      `snr(input, noise)`
#   Signal-to-noise ratio (dB): `snr_db(input, noise)`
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
# At the end of each function definition mathematical aliases are provided where useful.
#
# A major part of the formulas were taken from:
#           `An Introduction to Statistical Signal Processing`
#                   by Robert M. Gray and Lee D. Davisson
#                       Information System Laboratry
#                   Department of Electrical Engineering
#                           Stanford University
#                                   and
#       Department of Electrical Engineering and Computer Science
#                       University of Maryland
# URL: https://ee.stanford.edu/~gray/sp.pdf
"""
    mean(input)
        𝔼(input)
        μ(input)

Compute the arithmetic mean.

```math
\\mu = \\frac{1}{N}\\sum_{n=1}^{N}x_{n}.
```
Eq. (2.42)

For a vector, return a scalar.
For a matrix shaped `channels` x `samples`, return one mean per channel
    as a `channels × 1` matrix.

The sample mean estimates the expected value of the underlying signal.
"""
mean(signal::Vector{<:Real}) = # Vector implementation
    sum(signal) / length(signal) # ℝ

mean(data::Matrix{<:Real}) = # Matrix implementation
    sum(data; dims=2) ./ size(data, 2) # ℝᵈˣ¹

𝔼(data::Union{Vector{<:Real}, Matrix{<:Real}}) = # Expectancy
    mean(data)

μ(input::Union{Vector{<:Real}, Matrix{<:Real}}) = # Mathematical Notation
    mean(input)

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

`corrected=true` applies Bessel's correction - use when describing a sample from a larger process or population. 
    The 𝙽-1 correction compensates for the resulting downward bias under the assumption that samples are uncorrelated.
    For time-series signals, that assumption may not hold.
`corrected=false` computes the variance using 𝙽 - if the list is the complete record we want to describe.
"""
function var(signal::Vector{<:Real}; corrected::Bool=true) # Vector implementation
    N = length(signal)
    # Are there enough entry points?
    N > (corrected ? 1 : 0) ||
        throw(ArgumentError("Not enough samples to compute variance."))
    denominator = corrected ? N - 1 : N
    sum((signal .- mean(signal)).^2) / denominator
end # ℝ

function var(data::Matrix{<:Real}; corrected::Bool=true) # Matrix implementation
    N = size(data, 2)
    # Are there enough entry points?
    N > (corrected ? 1 : 0) ||
        throw(ArgumentError("Not enough samples per channel to compute variance."))
    denominator = corrected ? N - 1 : N
    sum((data .- mean(data)).^2; dims=2) ./ denominator
end # ℝᵈˣ¹

s²(input::Union{Vector{<:Real}, Matrix{<:Real}}; corrected::Bool=true) = # Mathematial notation
    var(input; corrected)

"""
    std(input; corrected)
        s(input; corrected)

Compute the standard deviation.

```math
s(x) = \\sqrt{\\frac{1}{N-1}\\sum_{n=1}^{N}\\left(x-\\bar{x}\\right)^2}, 
    \\quad\\text{where}\\quad
        \\bar{x} =\\frac{1}{N}\\sum_{n=1}^{N} x_{n}.
```

The implementation takes the square root of `var(input)`.
"""
std(input::Union{Vector{<:Real}, Matrix{<:Real}}; corrected::Bool=true) = 
    sqrt.(var(input; corrected)) 

s(input::Union{Vector{<:Real}, Matrix{<:Real}}; corrected::Bool=true) = 
    std(input; corrected)

"""
    peak_amplitude(input)

Shows the biggest peak of the input.
"""
peak_amplitude(signal::Vector{<:Real}) = # Vector implementation
    maximum(abs, signal) # ℝ
peak_amplitude(data::Matrix{<:Real}) =  # Matrix implementation
    maximum(abs, data; dims=2) # ℝᵈˣ¹

"""
    peak_to_peak(input)

Shows the total dynamic swing - the distance between the lowest and highest value.
"""
peak_to_peak(signal::Vector{<:Real}) = # Vector implementation
    maximum(signal) - minimum(signal) # ℝ
peak_to_peak(data::Matrix{<:Real}) = # Matrix implementation
    maximum(data; dims=2) .- minimum(data; dims=2) # ℝᵈˣ¹

"""
    rms(input)

Computes the effective magnitude of the signal - the root mean square.

```math
\\mathrm{RMS} = \\sqrt{\\frac{1}{N}\\sum_{n=1}^{N}\\left|x_n\\right|^2}
```
"""
rms(signal::Vector{<:Real}) = # Vector implementation
    sqrt(sum(abs2, signal) / length(signal)) # ℝ

rms(data::Matrix{<:Real}) = # Matrix implementation
    sqrt.(sum(abs2, data; dims=2) ./ size(data, 2)) # ℝᵈˣ¹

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
"""
energy(data::Vector{<:Real}) = # Vector implementation
    sum(abs2, data) # ℝ

energy(data::Matrix{<:Real}) = # Matrix implementation
    sum(abs2, data; dims=2) # ℝᵈˣ¹

E(input::Union{Vector{<:Real}, Matrix{<:Real}}) = # Mathematical notation
    energy(input) 

"""
    avg_power(input)
        P̂(input)

Compute the average power of finite discrete-time data.

```math
P_x = 
    \\lim_{M \\to \\infty} \\frac{1}{2M+1} \\sum_{n=-M}^{M}\\left| x\\left[n \\right]\\right|^{2}
```

For a vector of 𝙽 samples:
```math
\\hat{P}(x) = \\frac{1}{N}\\sum_{n=1}^{N}\\left|x\\left[n\\right]\\right|^{2}
```
For a `channels × samples` matrix, return one average power per channel.
"""
avg_power(signal::Vector{<:Real}) = # Vector implementation
    E(signal) / length(signal) # ℝ

avg_power(data::Matrix{<:Real}) = # Matrix implementation
    E(data) ./ size(data, 2) # ℝᵈˣ¹

P̂(input::Union{Vector{<:Real}, Matrix{<:Real}}) = # Mathematical notation
    avg_power(input)

"""
    snr(input, noise)

Returns the signal-to-noise power ratio.

```math
\\mathrm{SNR} = \\frac{\\hat{P}_{\\mathrm{signal}}}{\\hat{P}_{\\mathrm{noise}}}
```
"""
function snr(signal::Vector{<:Real}, noise::Vector{<:Real}) # Vector implementation
    length(signal) == length(noise) || 
        throw(DimensionMismatch(
            "Signal and noise must have the same length; got $(length(signal)) and $(length(noise)).")
        )
    P̂(signal) / P̂(noise) # ℝ
end

function snr(data::Matrix{<:Real}, noise::Matrix{<:Real}) # Matrix implementation
    size(data) == size(noise) ||
        throw(DimensionMismatch(
            "Signal and noise must have the same size; got $(size(data)) and $(size(noise)).")
        )
    P̂(data) ./ P̂(noise) # ℝᵈˣ¹
end

"""
    snr_db(input, noise)
    
Returns the signal-to-noise ratio in decibels.

```math
\\mathrm{SNR}_{\\mathrm{dB}} = 
    10\\cdot\\log_{10}\\frac{\\hat{P}_{\\mathrm{signal}}}{\\hat{P}_{\\mathrm{noise}}}
```
"""
snr_db(signal, noise) = 10 .* log10.(snr(signal, noise))