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
#
# This module is a backbone for Independent Component Analysis (ICA).
# 
# "ICA is a method for automatically identifying the underlying factors 
# in a given data set." [1]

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
function centering()

end

function whitening()

end

