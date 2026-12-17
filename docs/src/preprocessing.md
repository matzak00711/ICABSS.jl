# Preprocessing

This module implements centering and whitening, two preprocessing steps used in Independent Comoponent Analysis (ICA).

Centering removes the mean of each channel. Whitening transforms centered data into uncorrelated components with unit variance.

## Centering 
```@docs
ICABSS.centering
```

## Whitening
```@docs
ICABSS.whitening
```