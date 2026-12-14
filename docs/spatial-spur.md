# Spatial SPUR 0.9.0

[Python](#python) · [R](#r) · [Stata](#stata) · [Supported regressions](#supported-regressions) · [Downloads](https://github.com/spatial-spur/spatial-rust/releases/tag/v0.9.0)

Run a regression of absolute mobility (`am`) on the Black population share
(`fracblack`) across US commuting zones. The example uses the
[Chetty et al. data](https://doi.org/10.7910/DVN/NALG3E) distributed with
Spatial SPUR. After excluding Alaska, Hawaii and incomplete rows, all three
languages use the same 693 locations.

Spatial correlation-robust inference leaves the slope unchanged. For these
data, the SCPC standard error is nearly four times the usual OLS standard
error. Use these rounded values to check your run.

| Result for `fracblack` | Value |
| --- | ---: |
| Coefficient | −27.2201 |
| Conventional OLS standard error | 1.3775 |
| SCPC standard error | 5.3790 |
| SCPC 95% confidence interval | [−44.8751, −9.5651] |

## Python

Use CPython 3.11 or newer. The wheel includes the native library and installs
Statsmodels as a dependency.

```bash
python -m pip install "spatial-spur==0.9.0" --extra-index-url https://spatial-spur.github.io/wheels/
```

```python
import statsmodels.formula.api as smf
import spatial_spur as sp

print(sp.__version__)
d = sp.load_chetty_data().query("state not in ['AK', 'HI']")
d = d.dropna(subset=["am", "fracblack", "lon", "lat"])
fit = smf.ols("am ~ fracblack", data=d).fit()
print(fit.bse["fracblack"])
result = sp.scpc(fit, d, lon="lon", lat="lat")
print(result.table.loc["fracblack"])
```

For the PyFixest or linearmodels adapters, install the extras you need.
This command installs both. On Intel Macs, PyFixest requires Python 3.11–3.13.

```bash
python -m pip install "spatial-spur[pyfixest,linearmodels]==0.9.0" --extra-index-url https://spatial-spur.github.io/wheels/
```

## R

Use R 4.2 or newer. R-universe provides binaries for macOS and Windows.

```r
install.packages("spatialSpur", repos = c(
  "https://spatial-spur.r-universe.dev", "https://cloud.r-project.org"
))
```

If 0.9.0 is unavailable for your platform, download the
[source archive](https://github.com/spatial-spur/spatial-rust/releases/download/v0.9.0/spatialSpur_0.9.0.tar.gz)
and run `R CMD INSTALL spatialSpur_0.9.0.tar.gz` in a terminal from the
download directory. Compiling from source requires Cargo, Rust 1.93 or
newer and R's build tools.

In a fresh R session, check the version and run the example.

```r
library(spatialSpur)
packageVersion("spatialSpur")
d <- subset(load_chetty_data(), !(state %in% c("AK", "HI")))
d <- d[complete.cases(d[c("am", "fracblack", "lon", "lat")]), ]
fit <- lm(am ~ fracblack, data = d)
summary(fit)$coefficients["fracblack", "Std. Error"]
result <- scpc(fit, d, lon = "lon", lat = "lat")
result$scpcstats["fracblack", ]
```

## Stata

Use Stata 16 or newer. Start a fresh session with an empty dataset.
Check that the native plugin reports specification 0.9.0.

```stata
net install spatial_spur, from("https://spatial-spur.github.io/stata") replace
scpc, capabilities
```

Run the following block together. The `latlong` option expects latitude
in `s_1` and longitude in `s_2`.

```stata
local base "https://raw.githubusercontent.com/spatial-spur/spatial-rust/v0.9.0"
import delimited "`base'/python/spatial_spur/data/chetty.csv", varnames(1) asdouble
drop if inlist(state, "AK", "HI") | missing(am, fracblack, lat, lon)
generate double s_1 = lat
generate double s_2 = lon
regress am fracblack
scpc, latlong
```

The release includes plugins for Apple Silicon, Intel Macs, Linux x86-64
and Windows x64. The Linux and Windows builds have passed compilation and
symbol checks. Runtime testing in Stata has been on macOS.

## Supported regressions

Pass a fitted model to `scpc`, `svptest` or `svpscale`. In Stata, run the command
after estimation. Only `scpc` supports weighted fits.

| Model | Python | R | Stata |
| --- | --- | --- | --- |
| Ordinary least squares | Statsmodels, PyFixest, linearmodels PooledOLS and PanelOLS | `lm`, `fixest::feols` | `regress` |
| Weighted least squares | Statsmodels WLS, PyFixest analytic weights, PooledOLS or PanelOLS without effects | `lm`, `fixest::feols` | `regress` with analytic or probability weights |
| Unweighted 2SLS | PyFixest, linearmodels IV2SLS | `fixest::feols`, `ivreg` from ivreg or AER | `ivregress 2sls` |
| Unweighted absorbed effects | PyFixest, PanelOLS entity or time effects or both | `fixest::feols` | One-way `areg` slopes with `scpc, uncond` |

When supplying coordinates directly, use one pair per fitted row in the same
order after removing missing values and singletons. For repeated observations
at a site, use a site identifier as `cluster` and keep the coordinates constant
within it.
For R fixest models, fit with `demeaned = TRUE, data.save = TRUE`.

## Another regression package

Use `spatial_fit` to supply the coefficients, design and structural residuals
from an existing fit. The examples reuse the OLS results above. They should
reproduce the same SCPC interval.

### Python example

```python
manual = sp.spatial_fit(fit.params, fit.model.exog, fit.resid, data=d)
print(sp.scpc(manual, lon="lon", lat="lat").table.loc["fracblack"])
```

### R example

```r
manual <- spatial_fit(coef(fit), model.matrix(fit), fit$residuals, data = d)
scpc(manual, lon = "lon", lat = "lat")$scpcstats["fracblack", ]
```

### Stata example

Keep the constant last in the coefficient vector. Posting replaces the active
estimates. Save the residuals in double precision.

```stata
matrix b = e(b)
predict double u if e(sample), residuals
spatial_fit if e(sample), coefficients(b) residuals(u)
scpc, latlong
```

- For IV, supply the full instrument matrix in Python or R. In Stata, put
  the endogenous regressors first in the coefficient vector and specify
  them in the same order along with the excluded instruments.
- For absorbed effects, pass group IDs and raw slope columns in Python or R.
  Install `pyhdfe` in Python or `fixest` in R. When fixed effects absorb a large
  outcome level, use `outcome_scale` to supply the maximum absolute outcome
  on the fitted sample.

See the [fitted-model specification](https://github.com/spatial-spur/spatial-rust/tree/v0.9.0/spec/0.9.0)
for the complete requirements.

## Analytic weights

To try the weighted interface, use the positive `c1980_85` column as
illustrative analytic weights. This changes the fit, so the values in
the opening table apply only to the unweighted example. The weighted slope
is −21.1000 and its SCPC standard error is 3.3414. All weights must be
strictly positive. Weighted IV, weighted absorbed effects and frequency
weights are unsupported.

### PyFixest

```python
import pyfixest as pf

weighted = pf.feols("am ~ fracblack", data=d, weights="c1980_85")
print(sp.scpc(weighted, d, lon="lon", lat="lat").table.loc["fracblack"])
```

### R with fixest

Install `fixest` 0.14.0 or newer for this example.

```r
weighted <- fixest::feols(
  am ~ fracblack, d, weights = ~c1980_85, demeaned = TRUE, data.save = TRUE
)
scpc(weighted, d, lon = "lon", lat = "lat")$scpcstats["fracblack", ]
```

### Stata with analytic weights

```stata
regress am fracblack [aw=c1980_85]
scpc, latlong
```
