{smcl}
{* *! version 0.8.0  11dec2026}{...}
{viewerjumpto "Syntax" "spurtest##syntax"}{...}
{viewerjumpto "Description" "spurtest##description"}{...}
{viewerjumpto "Options" "spurtest##options"}{...}
{viewerjumpto "Examples" "spurtest##examples"}{...}
{viewerjumpto "Stored results" "spurtest##results"}{...}
{viewerjumpto "References" "spurtest##references"}{...}
{title:Title}

{p2colset 5 18 20 2}{...}
{p2col :{bf:spurtest} {hline 2}}Individual Spatial Unit Root (SPUR) diagnostic tests{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:spurtest} {it:test} {varlist} {ifin} [{cmd:,} {it:options}]

{pstd}
where {it:test} is one of {cmd:i0}, {cmd:i1}, {cmd:i0resid}, or {cmd:i1resid}.
Levels diagnostics ({cmd:i0}, {cmd:i1}) take a single numeric variable; residual diagnostics ({cmd:i0resid}, {cmd:i1resid}) take {it:depvar} followed by one or more regressors.

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{synopt :{opt q(#)}}number of low-frequency spatial directions ({cmd:2 <= q < n}); default is {cmd:15}{p_end}
{synopt :{opt nr:ep(#)}}number of Monte Carlo calibration draws; default is {cmd:100000}{p_end}
{synopt :{opt nrep_tune(#)}}number of Monte Carlo draws for alternative tuning; default is {cmd:100000} (or {opt nrep()} when only {opt drawfile()} is given){p_end}
{synopt :{opt seed(#)}}random seed in {cmd:[0, 4294967295]}; default is {cmd:42}{p_end}
{synopt :{opt lat:long}}interpret {cmd:s_1}, {cmd:s_2} as latitude and longitude in degrees{p_end}
{synopt :{opt cl:uster(varname)}}spatial site identifier with constant coordinates within each cluster (calibrates over site pairs under a pure site-level spatial disturbance, no observation-level nugget){p_end}
{synopt :{opt back:end(string)}}native backend ({cmd:rust} or {cmd:auto}){p_end}
{synopt :{opt nt:hreads(#)}}thread count override for the Rust backend{p_end}
{synopt :{opt drawfile(filename)}}precomputed little-endian float64 inference draws of dimension {cmd:q x nrep} (or legacy {cmd:2*q x nrep}){p_end}
{synopt :{opt tunefile(filename)}}precomputed little-endian float64 tuning draws of dimension {cmd:q x nrep_tune}{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}

{pstd}
{cmd:spurtest} computes one of the four point-optimal spatial persistence tests from {help spurtest##mw2024:Müller and Watson (2024)} using spatial coordinates in {cmd:s_1}, {cmd:s_2}, ...:
{cmd:i0} tests the stationary {it:I}(0) null on a single series; {cmd:i1} tests the spatial unit-root {it:I}(1) null; {cmd:i0resid} and {cmd:i1resid} test the regression residual projection onto the exact Lévy–Brownian motion / stationary nuisance design.


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. spurtest i0 y, q(15) latlong}{p_end}
{phang2}{cmd:. spurtest i1 y, q(15) latlong}{p_end}
{phang2}{cmd:. spurtest i0resid y x1 x2, q(15)}{p_end}
{phang2}{cmd:. spurtest i1resid y x1 x2, q(15)}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:spurtest} stores the following in {cmd:r()}:

{synoptset 24 tabbed}{...}
{p2col 5 24 28 2: Scalars}{p_end}
{synopt:{cmd:r(p)}}simulated p-value{p_end}
{synopt:{cmd:r(teststat)}}SPUR likelihood-ratio test statistic{p_end}
{synopt:{cmd:r(ha_param)}}selected normalized alternative scale parameter{p_end}
{synopt:{cmd:r(tied)}}1 if boundary eigenspaces were tied, 0 otherwise{p_end}
{synopt:{cmd:r(all_directions)}}1 if all positive directions were retained, 0 otherwise{p_end}
{synopt:{cmd:r(best_tuning_power)}, {cmd:r(reference_tuning_power)}}estimated tuning power at the selected alternative ({cmd:r(reference_tuning_power)} compatibility alias){p_end}
{synopt:{cmd:r(advisory_flags)}}core advisory bitmask{p_end}
{synopt:{cmd:r(exceedance_count)}, {cmd:r(reject_01)}, {cmd:r(reject_05)}, {cmd:r(reject_10)}}exact exceedance count and rational level rejection flags{p_end}
{synopt:{cmd:r(worst_mesh_index)}}row of {cmd:r(mesh)} with the maximum exceedance count, when available{p_end}
{synopt:{cmd:r(n_obs)}, {cmd:r(n_sites)}}number of observations and sites{p_end}
{synopt:{cmd:r(q)}, {cmd:r(nrep)}, {cmd:r(tuning_draws)}}test order and simulation draw counts{p_end}
{synopt:{cmd:r(seed)}}seed used when {opt drawfile()} is not specified{p_end}

{p2col 5 24 28 2: Macros}{p_end}
{synopt:{cmd:r(test)}}test name ({cmd:i0}, {cmd:i1}, {cmd:i0resid}, or {cmd:i1resid}){p_end}
{synopt:{cmd:r(normalization)}}{cmd:sample diameter}{p_end}
{synopt:{cmd:r(statistic_normalization)}}{cmd:unit_trace}{p_end}
{synopt:{cmd:r(coordinate_units)}}{cmd:meters} or {cmd:coordinate units}{p_end}
{synopt:{cmd:r(spatial_cluster)}}spatial site identifier variable name when {opt cluster()} is specified{p_end}
{synopt:{cmd:r(calibration_status)}, {cmd:r(tuning_status)}}calibration and tuning status labels{p_end}
{synopt:{cmd:r(backend)}, {cmd:r(specification)}, {cmd:r(profile_id)}, {cmd:r(rng_id)}, {cmd:r(provider)}}Rust runtime and 0.8.0 metadata{p_end}

{p2col 5 24 28 2: Matrices}{p_end}
{synopt:{cmd:r(cv)}}3x1 matrix of critical values at the 1%, 5%, and 10% levels{p_end}
{synopt:{cmd:r(mesh)}}I(0) calibration rows. Columns are {cmd:c_norm}, {cmd:c_phys}, {cmd:achieved_avc}, {cmd:exceedance_count}, {cmd:p}, {cmd:exact_limit}, {cmd:cv01}, {cmd:cv05}, and {cmd:cv10}. Stata missing values represent infinite rates or cutoffs and unavailable counts.{p_end}
{synopt:{cmd:r(tuning_evaluations)}}two-column matrix ({cmd:strength power}) of evaluated tuning candidates{p_end}
{p2colreset}{...}


{marker references}{...}
{title:References}

{marker mw2024}{...}
{phang}Müller, Ulrich K. and Mark W. Watson (2024). "Spatial Unit Roots and Spurious Regression." {it:Econometrica}, 92(5), 1661–1695.
{p_end}
