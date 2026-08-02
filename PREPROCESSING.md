# Preprocessing: smoothing and normalization

Before `binned_spikes` (raw spike counts, `n_units x n_bins`) is fed into UMAP, it goes through two steps: Gaussian smoothing along the time axis, then per-unit soft normalization.

## 1. Gaussian smoothing

Each unit's binned spike count is convolved along time with a normalized Gaussian kernel, to reduce bin-to-bin sampling noise:

$$\hat{x}_i(t) = \sum_{\tau} x_i(t - \tau) \, g(\tau)$$

where the kernel is:

$$g(\tau) = \frac{1}{Z} \exp\left(-\frac{\tau^2}{2\sigma^2}\right), \qquad Z = \sum_{\tau} \exp\left(-\frac{\tau^2}{2\sigma^2}\right)$$

- $x_i(t)$ is the raw spike count for unit $i$ in bin $t$.
- $\sigma$ is the smoothing bandwidth in bins (`sigma_bins = 2`, i.e. 200 ms at a 100 ms bin size).
- $Z$ normalizes the kernel so it sums to 1 (a pure weighted average, not a rescaling).

## 2. Soft normalization

Each smoothed unit is then divided by its own activity range plus a small constant, so units with very different firing rates contribute comparably to distance calculations in UMAP:

$$\tilde{x}_i(t) = \frac{\hat{x}_i(t)}{\left(\max_t \hat{x}_i(t) - \min_t \hat{x}_i(t)\right) + c}$$

- $c$ is a small constant (`soft_norm_constant = 5`) added to the range, so that near-silent units (with a range close to 0) aren't divided by a near-zero number — which would blow up their noise into artificially large values.

This is the "soft normalization" used in Churchland et al. 2012 (*Nature*, "Neural population dynamics during reaching"), as an alternative to strict z-scoring (`(x - mean) / std`), which doesn't have the same protection for low-firing units.
