<div class="hero" markdown="1">
<div class="eyebrow">Spatial SPUR · 0.9.0</div>

# Spatial inference in Python, R and Stata

Fit a regression with the tools you already use. Add coordinates to
compute spatial correlation-robust confidence intervals, test for
spatial unit roots and measure how relationships vary across space.

[Install Spatial SPUR](spatial-spur.md){ .md-button .md-button--primary }
[Explore the simulation](#spatial-unit-roots){ .md-button }
</div>

## Quick start

Run the same regression on 693 US commuting zones in your preferred language.
Compare the usual OLS standard error with the spatial correlation-robust
standard error from `scpc`.

<div class="landing-grid">
  <a class="surface-card" href="spatial-spur/#python">
    <span class="surface-card__label">Python</span>
    <h3>spatial-spur</h3>
    <p>Start with Statsmodels or use the PyFixest and linearmodels extras.</p>
  </a>
  <a class="surface-card" href="spatial-spur/#r">
    <span class="surface-card__label">R</span>
    <h3>spatialSpur</h3>
    <p>Pass an lm, fixest or ivreg fit directly to scpc.</p>
  </a>
  <a class="surface-card" href="spatial-spur/#stata">
    <span class="surface-card__label">Stata</span>
    <h3>spatial_spur</h3>
    <p>Run scpc after estimation or supply a fitted model with spatial_fit.</p>
  </a>
</div>

**New in 0.9.0** · Use [more regression packages](spatial-spur.md#supported-regressions)
or [supply a custom fit](spatial-spur.md#another-regression-package)
without re-estimating the model.
[Release notes and downloads](https://github.com/spatial-spur/spatial-rust/releases/tag/v0.9.0)

## Spatial unit roots

When nearby observations are similar, two unrelated variables can appear
to move together across a map. Müller and Watson (2024) show how persistent
spatial patterns can lead to spurious regression results even after a
conventional spatial adjustment to the standard errors.

In this simulation, two independent processes generate `x` and `y` at fixed
locations. Move the slider to change the strength of spatial dependence.
Darker points indicate larger values. The lower plots show the estimated
slope and its p-value. The true slope is zero.

- **Red** shows OLS with Conley standard errors.
- **Blue** shows the spatially differenced regression with SCPC inference.

<div class="simulation-card" data-simulation-root>
  <div class="simulation-card__header">
    <span class="surface-card__label">Interactive demo</span>
  </div>
  <div class="simulation-card__viewport">
    <img
      class="simulation-card__image"
      data-simulation-image
      src="assets/simulation/frame_000.webp"
      alt="Simulation frame 0"
    >
  </div>
  <input
    class="simulation-card__slider"
    data-simulation-slider
    type="range"
    min="0"
    max="99"
    step="1"
    value="0"
    aria-label="Simulation frame"
  >
  <div class="simulation-card__scale">
    <span>low</span>
    <span>high</span>
  </div>
  <div class="simulation-card__axis-label">spatial dependence</div>
</div>


## The SPUR and SCPC packages { #the-spur-scpc-ecosystem }

The unified package brings the methods together in all three languages.
The SPUR workflow tests for spatial persistence in variables and residuals,
estimates half-life confidence sets and transforms the data. Use `scpc`
for inference on a fitted model, `svptest` to test coefficient stability and
`svpscale` to estimate the magnitude of spatial variation.

If you use the original packages, you can still find their documentation here.

| Language | Spatial unit roots | Spatial correlation-robust inference |
| --- | --- | --- |
| Python | [spur-python](spur-python/index.md) | [scpc-python](scpc-python/index.md) |
| R | [spuR](spuR/index.md) | [scpcR](scpcR/index.md) |
| Stata | [spur-stata](spur-stata/index.md) | [Spatial SPUR for Stata](spatial-spur.md#stata) |

See [spur-skills](spur-skills/index.md) for instructions on using these tools
with a coding assistant.

## References

- Becker, Sascha O., P. David Boll, and Hans-Joachim Voth (2026). “Testing and Correcting for Spatial Unit Roots in Regression Analysis.” *The Stata Journal* 26(2): 177–202. [https://doi.org/10.1177/1536867X261449932](https://journals.sagepub.com/doi/10.1177/1536867X261449932).
- Müller, Ulrich K., and Mark W. Watson (2024). “Spatial Unit Roots and Spurious Regression.” *Econometrica* 92(5): 1661–1695. doi:10.3982/ECTA21654.
- Müller, Ulrich K., and Mark W. Watson (2022). “Spatial Correlation Robust Inference.” *Econometrica* 90(6): 2901–2935. doi:10.3982/ECTA19465.
- Müller, Ulrich K., and Mark W. Watson (2023). “Spatial Correlation Robust Inference in Linear Regression and Panel Models.” *Journal of Business & Economic Statistics* 41(4): 1050–1064. doi:10.1080/07350015.2022.2127737.
