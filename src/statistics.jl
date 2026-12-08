using LinearAlgebra
using Integrals
using Statistics: mean, var
# https://ee.stanford.edu/~gray/sp.pdf

# The assumption is, we use the rows as data samples
# and the columns as features.
# In this way, we can simply reuse our Array functions for matrices!

"""
    Mean

    Calculates the mean of the data entries.

    For Matrices, the first must be the sample.
"""
μ(signal::Vector{T}) where {T<:Real} = mean(signal)

μ(signal::Matrix{T}) where {T<:Real} = 
    vec(mean(signal; dims=2))

"""
    Variance

    Calculates the variance of the given argument
"""
s(signal::Vector{T}) where {T<:Real} = var(signal; corrected=false)
s(signal::Matrix{T}) where {T<:Real} = 
    vec(var(signal; dims=2, corrected=false))


"""
Peak

Shows the total dynamic swing.
"""
peak(data::Vector{T}) where {T<:Real} = maximum(data) - minimum(data)
peak(data::Matrix{T}) where {T<:Real} = 
    vec(maximum(data; dims=2) .- minimum(data; dims=2))


"""
Root Mean Square

The effective magnitude of the signal.
"""
RMS(data::Array) = √(len(data) \ sum(data.^2))


"""
Energy
"""
energy(data::Array) = E(data::Array) = sum(data.^2)


"""
Average Power
"""
P_avg(data::Array) = P̄(data::Array) = len(data) * E(data)


SNR(data::Array, noise::Array) = 10 * log10( P̄(data) / P̄(noise) )


"""
Expectation 𝔼

From source: (4.4)

"""
function expectation(
    data::Array{T}, 
    ρ::Array{T}
) where T<:Real :: Array{T}
    len(data) != len(ρ) || throw(DimensionMismatch("data and ρ must have the same dimensions."))
    return sum(data .* ρ)
end

# This should be reviewed! (4.6)
function expectation(data::Array{T}, ρ::Array{Function}) where T<:Real :: Array{T}
    return 0
end
# What if no distribution is given?
function expectation(
    data::Array{T},
    ρ::Nothing; 
    distribution::String
) where T<:Real :: Array{T}
    return nothing
end

𝔼 = expectation

# Errors -> Absolute and Relative