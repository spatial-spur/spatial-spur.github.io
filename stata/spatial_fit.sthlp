{smcl}
{* *! version 0.9.0  14dec2026}{...}
{title:Title}

{p 4 4 2}
{bf:spatial_fit} {hline 2} Supply a fitted linear regression to Spatial SPUR

{title:Syntax}

{p 8 16 2}
{cmd:spatial_fit} {ifin}{cmd:,}
{opt coef:ficients(matrix)} {opt res:iduals(varname)}
[{opt we:ights(varname)} {opt end:ogenous(varlist)} {opt instr:uments(varlist)}]

{title:Description}

{pstd}
{cmd:spatial_fit} replaces the active estimation results with the inputs needed by
{help scpc}, {help svptest}, and {help svpscale}. It does not refit a regression or
post a covariance matrix. Use {help estimates_store:estimates store} first if you
want to restore the original results.

{pstd}
Supply exactly the estimation sample. Save raw structural residuals in double
precision. The coefficient row vector must come from one equation and name each
fitted regressor in order.
Materialize transformations and indicators as numeric variables and omit aliased
terms. Put {cmd:_cons} last if the model includes an intercept. Use explicit
indicators for fixed effects. Keep these variables, the residuals, and locations
unchanged until inference finishes.

{pstd}
For plain WLS, {opt weights()} names a strictly positive analytic weight variable.
Only {help scpc} supports WLS. For ordinary unweighted 2SLS, list the endogenous
regressors first in the vector and in the same order in {opt endogenous()}.
List each excluded instrument once in {opt instruments()}. The remaining
regressors and intercept are included automatically. Use strong instruments.

{title:Example}

{pstd}The same inputs can come from another command fitting ordinary least squares.

{phang2}{cmd:. regress y x}{p_end}
{phang2}{cmd:. matrix b = e(b)}{p_end}
{phang2}{cmd:. predict double u if e(sample), residuals}{p_end}
{phang2}{cmd:. spatial_fit if e(sample), coefficients(b) residuals(u)}{p_end}
{phang2}{cmd:. scpc}{p_end}
{phang2}{cmd:. svptest}{p_end}

{pstd}
Use {cmd:s_1}, {cmd:s_2}, ... for coordinates. See {help scpc} for geographic
coordinates, spatial sites, and conditional 2SLS assumptions.
