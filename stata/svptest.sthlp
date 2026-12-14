{smcl}
{* *! version 0.9.0  14dec2026}{...}
{viewerjumpto "Syntax" "svptest##syntax"}{...}
{viewerjumpto "Description" "svptest##description"}{...}
{viewerjumpto "Options" "svptest##options"}{...}
{viewerjumpto "Examples" "svptest##examples"}{...}
{viewerjumpto "Stored results" "svptest##results"}{...}
{viewerjumpto "Authors" "svptest##authors"}{...}
{viewerjumpto "References" "svptest##references"}{...}
{title:Title}

{p2colset 5 17 19 2}{...}
{p2col :{bf:svptest} {hline 2}}Spatial coefficient variability test (Müller and Watson 2025){p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:svptest} [{cmd:,} {it:options}]

{synoptset 26 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Inference and Kernel}
{synopt :{opt k(#)}}report results for only the first {it:#} fitted coefficients{p_end}
{synopt :{opt avc(#)}}worst-case average pairwise correlation in {cmd:(0, 1)}; default is {cmd:0.01}{p_end}
{synopt :{opt q(#)}}fixed number of Lévy--Brownian motion eigenvectors ({cmd:>= 2}); automatic if omitted{p_end}
{synopt :{opt al:pha(#)}}nominal significance level in {cmd:(0, 1)} for {opt q} selection and {cmd:r(cv_alpha)}; default is {cmd:0.05}{p_end}
{synopt :{opt lat:long}}treat {cmd:s_1} as latitude and {cmd:s_2} as longitude (degrees) using great-circle distances (meters){p_end}
{synopt :{opt cl:uster(varname)}}group observations into spatial sites indexed by {it:varname}{p_end}

{syntab:Geometry and Approximation}
{synopt :{opt method(string)}}spatial basis method: {cmd:auto} (default), {cmd:exact}, or {cmd:nystrom} ({cmd:approx}){p_end}
{synopt :{opt exact}}alias for {cmd:method(exact)}{p_end}
{synopt :{opt approx}}alias for {cmd:method(nystrom)}{p_end}
{synopt :{opt seed(#)}}integer seed in {cmd:[0, 2^32)} for Nyström landmark selection; default is {cmd:1}{p_end}
{synopt :{opt land:marks(#)}}number of Nyström landmarks ({cmd:>= 3}); default is {cmd:1000}{p_end}
{synopt :{opt sam:ples(#)}}number of Nyström landmark subsets ({cmd:>= 1}); default is {cmd:20}{p_end}
{synopt :{opt tol:erance(#)}}critical-value solver tolerance ({cmd:> 0}); default is {cmd:1e-5}{p_end}

{syntab:Runtime}
{synopt :{opt back:end(string)}}native backend ({cmd:rust} or {cmd:auto}){p_end}
{synopt :{opt nt:hreads(#)}}thread count override for the Rust backend; {cmd:-1} uses the default runtime policy{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}

{pstd}
{cmd:svptest} implements the spatial coefficient stability test of {help svptest##mw2025:Müller and Watson (2025)} as a postestimation command. It tests whether regression slope coefficients vary persistently across space by projecting observation scores onto low-frequency Lévy--Brownian motion eigenvectors and calibrating critical values and p-values analytically via Imhof (1961) over the spatial correlation decay mesh.

{pstd}
{cmd:svptest} supports unweighted {cmd:regress}, one-way {cmd:areg}, ordinary {cmd:ivregress 2sls}, and unweighted {help spatial_fit} models. It reads coordinates from {cmd:s_1}, {cmd:s_2}, ..., and leaves the caller's {cmd:e()} estimation results completely unchanged.


{marker options}{...}
{title:Options}

{phang}
{opt avc(#)}, {opt q(#)}, and {opt alpha(#)} control the exponential decay calibration mesh, LBM subspace dimension, and nominal test size (omitting {opt q} selects the power-maximizing complete LBM block in {cmd:[2, 50]} at level {opt alpha}).

{phang}
{opt latlong} and {opt cluster(varname)} specify geographic distances (in meters from {cmd:s_1} latitude and {cmd:s_2} longitude) and site clustering (inheriting {cmd:e(clustvar)} when {opt cluster()} is omitted).

{phang}
{opt method()}, {opt exact}, {opt approx}, {opt seed(#)}, {opt landmarks(#)}, and {opt samples(#)} control the exact vs. pooled Nyström LBM basis (auto-switching at 4,500 spatial sites).

{phang}
{opt k(#)}, {opt tolerance(#)}, {opt backend()}, and {opt nthreads(#)} limit reported coefficients, set critical-value solver precision, and configure the native Rust engine.


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. regress y x1 x2}{p_end}
{phang2}{cmd:. svptest, latlong}{p_end}
{phang2}{cmd:. svptest, latlong q(10) avc(0.01)}{p_end}
{phang2}{cmd:. ivregress 2sls y (x1 = z1)}{p_end}
{phang2}{cmd:. svptest, latlong}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:svptest} stores the following in {cmd:r()} without modifying {cmd:e()}:

{synoptset 24 tabbed}{...}
{p2col 5 24 28 2: Scalars}{p_end}
{synopt:{cmd:r(q)}}selected number of LBM eigenvectors{p_end}
{synopt:{cmd:r(q_auto)}}1 if {opt q} was chosen automatically, 0 otherwise{p_end}
{synopt:{cmd:r(avc)}}worst-case average pairwise correlation{p_end}
{synopt:{cmd:r(alpha)}}significance level used for selection and {cmd:r(cv_alpha)}{p_end}
{synopt:{cmd:r(cv_10)}, {cmd:r(cv_05)}, {cmd:r(cv_01)}}critical values at the 10%, 5%, and 1% levels{p_end}
{synopt:{cmd:r(cv_alpha)}}critical value at level {cmd:r(alpha)}{p_end}
{synopt:{cmd:r(diameter)}}sample diameter in distance units{p_end}
{synopt:{cmd:r(n_obs)}, {cmd:r(n_sites)}}number of observations and distinct spatial sites{p_end}
{synopt:{cmd:r(advisory_flags)}}core advisory bitmask{p_end}
{synopt:{cmd:r(cv_tolerance)}}critical-value solver tolerance{p_end}
{synopt:{cmd:r(nthreads_requested)}}requested Rust thread count ({cmd:-1} for default runtime policy){p_end}
{synopt:{cmd:r(large_n_seed)}, {cmd:r(landmarks)}, {cmd:r(landmark_samples)}}Nyström settings (stored when {cmd:method(nystrom)} is used){p_end}

{p2col 5 24 28 2: Macros}{p_end}
{synopt:{cmd:r(estimator)}}{cmd:ols} or {cmd:2sls}{p_end}
{synopt:{cmd:r(method)}}{cmd:exact} or {cmd:nystrom}{p_end}
{synopt:{cmd:r(backend)}, {cmd:r(provider)}}{cmd:rust} and active linear algebra provider{p_end}
{synopt:{cmd:r(specification)}, {cmd:r(profile_id)}}native methods specification and profile identifier{p_end}
{synopt:{cmd:r(distance_units)}, {cmd:r(rate_units)}}canonical distance and decay-rate units{p_end}
{synopt:{cmd:r(spatial_cluster)}, {cmd:r(coordinate_units)}}cluster variable name (if clustered) and coordinate units{p_end}

{p2col 5 24 28 2: Matrices}{p_end}
{synopt:{cmd:r(stats)}}table with columns {cmd:statistic pvalue cv10 cv05 cv01 reject_05 worst_mesh_index}{p_end}
{synopt:{cmd:r(eigenvalues)}}{cmd:q x 1} vector of retained LBM eigenvalues{p_end}
{synopt:{cmd:r(q_search)}}candidate {cmd:q} values and optimal 50% power scales{p_end}
{p2colreset}{...}


{marker authors}{...}
{title:Authors}

{pstd}
Paul David Boll, Daniel Goettlich, Sascha O. Becker, Ulrich K. Müller, Mark W. Watson, and Hans-Joachim Voth.


{marker references}{...}
{title:References}

{marker mw2025}{...}
{phang}Müller, Ulrich K. and Mark W. Watson (2025). "Testing Coefficient Variability in Spatial Regression." Working Paper, Princeton University.
{p_end}
