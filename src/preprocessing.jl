# This module implements centering and whitening.
#
# Functions:
#
#
#
#
#
# Inputs are real-valued Vectors or Matrixes, containing finite data.
# For more information, see src/statistics.jl
#
#
# Literature used:
#   [1] Independent component analysis: an introduction
#           by James V. Stone
#
#   [2] Independent Component Analysis: Algorithms and Applications
#            by Aapo Hyvärinen and Erkki Oja
# 
#
# This module is a backbone for Independent Component Analysis (ICA).
# 
# "ICA is a method for automatically identifying the underlying factors 
# in a given data set." [1]
#
# Assumption:
#   ("physically realistic") different physical processes generate unrelated signals.
#
#   Signas are uncorrelated AND 'statistically independent'
#   
#
# "ICA identifies individiual signal components of the micture that are unrelated,
# given that the only unrelated signal components withing the signal mixture are
# the voices of different people."
#
# "Worth stressing here that ICA does not incorporate any knowledge"
#
# "Critical caveat is that most BSS methods require at least as many mixutres 
# (e.g. microphones, electrodes) as there are source signals."
#
# "Most commonly used data reduction method (PCA and FA) identidy underlying
# that are UNCORRELATED with each other. Desirable, because (INTUITIVELY) the 
# underlying variables that account for a set of measured variables should correspond
# to physically different prcoesses, which, in turn, should have outputs that are 
# uncorrelated with each other."
#
# "However, specifying that underlying variables should be uncorrelated imposes quite 
# weak constraints on the form these variables take. "
#
# "INDEPENDENT compontents of ICA do not permit post-ICA rotations because
# such factors are statistically independent, and are therefore uniquely defined."
#
# "ICA seeks a set of statistically independent signals amongst a set of ‘signal mixtures’,
# on the assumption that such statistically independent signals are derived from different 
# physical processes (Box 2).
#
# CORE IDEA: "The objective of finding such a set of statistically independent signals is 
# achieved by maximizing a measure of the ‘joint entropy’ of the extracted signals."
#
#
# Statistics vs Signal"
# "Instead of asking what amplitude does the signal have at a particular time,
# we ask how frequently does a particular amplitude occur?"
# 

using .Statistics
using LinearAlgebra

"""
    centering(input)
        x̄(input)

Center the data by subtracting its mean vector (see `Statistics.mean(input)`).

Source: [2, chap. 5.1]
"""
centering(input::Union{Vector{<:Real}, Matrix{<:Real}}) = # Universal implementation
    input .- mean(input) 

x̄(input) = centering(input) # Mathematical notation

"""
    whitening(data; k, tol)

Whiten the observed variables by transforming the observed vector x linearly 
so that we obtain a new vector x̃ whose components are uncorrelated and their
variances equal unit. It mus follow: 𝔼{x̃x̃ᵀ} = I.

Whitening is always possible.

Source: [2, chap. 5.2]
"""
function whitening(
    data::Matrix{<:Real}; 
    k::Int=size(data, 1), 
    tol::Union{Real, Nothing}=nothing
)
    d, N = size(data) # features x samples
    
    _require_samples(data, 1)
    
    1 <= k <= d ||
        throw(ArgumentError("Invalid number of components."))

    X̄ = centering(data)
    C = cov(X̄)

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
    Z = V * X̄

    return Z, V
end

