{smcl}
{* *! version 0.7.0  01dec2026}{...}
{viewerjumpto "Syntax" "svpscale##syntax"}{...}
{viewerjumpto "Description" "svpscale##description"}{...}
{viewerjumpto "Options" "svpscale##options"}{...}
{viewerjumpto "Examples" "svpscale##examples"}{...}
{viewerjumpto "Stored results" "svpscale##results"}{...}
{viewerjumpto "Authors" "svpscale##authors"}{...}
{viewerjumpto "References" "svpscale##references"}{...}
{title:Title}

{p2colset 5 18 20 2}{...}
{p2col :{bf:svpscale} {hline 2}}Nearly median-unbiased spatial coefficient variation scale estimator{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:svpscale} [{cmd:,} {it:options}]

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Scale Estimation}
{synopt :{opt k(#)}}report results for only the first {it:#} fitted coefficients{p_end}
{synopt :{opt avc(#)}}worst-case average pairwise correlation in {cmd:(0, 1)}; default is {cmd:0.01}{p_end}
{synopt :{opt q(#)}}fixed number of LBM eigenvectors ({cmd:>= 2}); automatic {cmd:svptest} selection if omitted{p_end}
{synopt :{opt ref:dist(#)}}reference distance {it:d_0} for {cmd:sigma_delta_beta}; default is {cmd:1000000} (meters) or {cmd:1.0}{p_end}
{synopt :{opt seed(#)}}32-bit ChaCha20 simulation seed in {cmd:[0, 2^32)}; default is {cmd:42}{p_end}
{synopt :{opt nr:ep(#)}}Monte Carlo importance-sampling draws for multiplier fitting; default is {cmd:100000}{p_end}
{synopt :{opt max:iter(#)}}maximum dual optimization iterations; default is {cmd:200}{p_end}
{synopt :{opt mult:ipliers(name)}}1x100 or 100x1 Stata matrix of pre-solved Lagrange multipliers to reuse{p_end}
{synopt :{opt lat:long}}treat {cmd:s_1} as latitude and {cmd:s_2} as longitude (degrees) using great-circle distances (meters){p_end}
{synopt :{opt cl:uster(varname)}}group observations into spatial sites indexed by {it:varname}{p_end}

{syntab:Geometry and Approximation}
{synopt :{opt method(string)}}spatial basis method: {cmd:auto} (default), {cmd:exact}, or {cmd:nystrom} ({cmd:approx}){p_end}
{synopt :{opt exact}}alias for {cmd:method(exact)}{p_end}
{synopt :{opt approx}}alias for {cmd:method(nystrom)}{p_end}
{synopt :{opt largen:seed(#)}}integer seed in {cmd:[0, 2^32)} for Nyström landmark selection; default is {cmd:1}{p_end}
{synopt :{opt land:marks(#)}}number of Nyström landmarks ({cmd:>= 3}); default is {cmd:1000}{p_end}
{synopt :{opt sam:ples(#)}}number of Nyström landmark subsets ({cmd:>= 1}); default is {cmd:20}{p_end}

{syntab:Runtime}
{synopt :{opt back:end(string)}}native backend ({cmd:rust} or {cmd:auto}){p_end}
{synopt :{opt nt:hreads(#)}}thread count override for the Rust backend; {cmd:-1} uses the default runtime policy{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}

{pstd}
{cmd:svpscale} implements the nearly median-unbiased spatial coefficient variation scale estimator of {help svpscale##mw2025:Müller and Watson (2025, Section 4.3)} using the prior-free minimax estimation framework of {help svpscale##mwang2019:Müller and Wang (2019)}. For a postestimation {cmd:regress}, one-way {cmd:areg}, or {cmd:ivregress 2sls} fit, it estimates {cmd:kappa_unit}, {cmd:kappa_phys}, and {cmd:sigma_delta_beta} (the implied standard deviation of coefficient changes over {opt refdist}).

{pstd}
Because the 100 Lagrange multipliers depend only on the spatial geometry and {opt q}/{opt avc}, you can save {cmd:r(multipliers)} and pass it to subsequent {cmd:svpscale} calls via {opt multipliers()} on the same spatial layout without re-running Monte Carlo optimization.


{marker options}{...}
{title:Options}

{phang}
{opt refdist(#)} sets the physical distance {it:d_0} for {cmd:sigma_delta_beta} (default {cmd:1000000} meters with {opt latlong} or {cmd:1.0} otherwise).

{phang}
{opt avc(#)}, {opt q(#)}, {opt seed(#)}, {opt nrep(#)}, {opt maxiter(#)}, and {opt multipliers(name)} control the calibration mesh, LBM dimension (omitting {opt q} runs automatic {cmd:svptest} selection), Monte Carlo importance sampling, dual iteration cap, and multiplier reuse.

{phang}
{opt latlong}, {opt cluster(varname)}, {opt method()}, {opt exact}, {opt approx}, {opt largenseed(#)}, {opt landmarks(#)}, {opt samples(#)}, {opt k(#)}, {opt backend()}, and {opt nthreads(#)} configure coordinates, site clustering (inheriting {cmd:e(clustvar)} when omitted), Nyström approximation, and native execution.


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. regress y x}{p_end}
{phang2}{cmd:. svpscale, latlong q(6) nrep(5000)}{p_end}
{phang2}{cmd:. matrix M = r(multipliers)}{p_end}
{phang2}{cmd:. regress y2 x}{p_end}
{phang2}{cmd:. svpscale, latlong q(6) multipliers(M)}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:svpscale} stores the following in {cmd:r()} without modifying {cmd:e()}:

{synoptset 26 tabbed}{...}
{p2col 5 26 30 2: Scalars}{p_end}
{synopt:{cmd:r(q)}}selected number of LBM eigenvectors{p_end}
{synopt:{cmd:r(q_auto)}}1 if {opt q} was chosen automatically, 0 otherwise{p_end}
{synopt:{cmd:r(avc)}}worst-case average pairwise correlation{p_end}
{synopt:{cmd:r(reference_distance)}}reference distance {it:d_0} used for {cmd:sigma_delta_beta}{p_end}
{synopt:{cmd:r(diameter)}}sample diameter in distance units{p_end}
{synopt:{cmd:r(max_constraint_violation)}}final dual constraint violation (missing when multipliers are reused){p_end}
{synopt:{cmd:r(iterations)}}dual optimization iterations performed{p_end}
{synopt:{cmd:r(converged)}}1 if multipliers converged within tolerance, 0 otherwise{p_end}
{synopt:{cmd:r(n_obs)}, {cmd:r(n_sites)}}number of observations and distinct spatial sites{p_end}
{synopt:{cmd:r(advisory_flags)}}core advisory bitmask{p_end}
{synopt:{cmd:r(seed)}, {cmd:r(nrep)}, {cmd:r(max_iter)}}simulation seed, draw count, and iteration cap (omitted when {opt multipliers()} is supplied){p_end}
{synopt:{cmd:r(nthreads_requested)}}requested Rust thread count ({cmd:-1} for default runtime policy){p_end}
{synopt:{cmd:r(large_n_seed)}, {cmd:r(landmarks)}, {cmd:r(landmark_samples)}}Nyström settings (stored when {cmd:method(nystrom)} is used){p_end}

{p2col 5 26 30 2: Macros}{p_end}
{synopt:{cmd:r(estimator)}}{cmd:ols} or {cmd:2sls}{p_end}
{synopt:{cmd:r(method)}}{cmd:exact} or {cmd:nystrom}{p_end}
{synopt:{cmd:r(backend)}, {cmd:r(provider)}}{cmd:rust} and active linear algebra provider{p_end}
{synopt:{cmd:r(specification)}, {cmd:r(profile_id)}, {cmd:r(rng_id)}}native specification, profile, and RNG identifiers{p_end}
{synopt:{cmd:r(distance_units)}}canonical distance units{p_end}
{synopt:{cmd:r(spatial_cluster)}, {cmd:r(coordinate_units)}}cluster variable name (if clustered) and coordinate units{p_end}

{p2col 5 26 30 2: Matrices}{p_end}
{synopt:{cmd:r(stats)}}table with columns {cmd:kappa_unit kappa_phys sigma_delta_beta psi_hat}{p_end}
{synopt:{cmd:r(multipliers)}}{cmd:1 x 100} vector of fitted Lagrange multipliers{p_end}
{synopt:{cmd:r(c_grid)}, {cmd:r(psi_grid)}}{cmd:1 x 5} and {cmd:1 x 20} parameter grids{p_end}
{p2colreset}{...}


{marker authors}{...}
{title:Authors}

{pstd}
Paul David Boll, Daniel Goettlich, Sascha O. Becker, Ulrich K. Müller, Mark W. Watson, and Hans-Joachim Voth.


{marker references}{...}
{title:References}

{marker mwang2019}{...}
{phang}Müller, Ulrich K. and Yulong Wang (2019). "Nearly Weighted Risk Minimal Unbiased Estimation." {it:Journal of Econometrics} 209(1), 18–34.

{marker mw2025}{...}
{phang}Müller, Ulrich K. and Mark W. Watson (2025). "Testing Coefficient Variability in Spatial Regression." Working Paper, Princeton University.
{p_end}
