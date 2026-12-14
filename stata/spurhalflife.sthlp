{smcl}
{* *! version 0.8.0  11dec2026}{...}
{viewerjumpto "Syntax" "spurhalflife##syntax"}{...}
{viewerjumpto "Description" "spurhalflife##description"}{...}
{viewerjumpto "Options" "spurhalflife##options"}{...}
{viewerjumpto "Examples" "spurhalflife##examples"}{...}
{viewerjumpto "Stored results" "spurhalflife##results"}{...}
{viewerjumpto "References" "spurhalflife##references"}{...}
{title:Title}

{p2colset 5 22 24 2}{...}
{p2col :{bf:spurhalflife} {hline 2}}Spatial half-life confidence set by SPUR test inversion{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 18 2}
{cmd:spurhalflife} {varname} {ifin} [{cmd:,} {it:options}]

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{synopt :{opt q(#)}}number of low-frequency spatial directions ({cmd:2 <= q <= 100}); default is {cmd:15}{p_end}
{synopt :{opt nr:ep(#)}}number of Monte Carlo draws; default is {cmd:100000}{p_end}
{synopt :{opt seed(#)}}random seed in {cmd:[0, 4294967295]}; default is {cmd:42}{p_end}
{synopt :{opt level(#)}}confidence level in {cmd:(0, 100)}; default is {cmd:95}{p_end}
{synopt :{opt h0(string)}}point-null half-life value in {cmd:[0, inf]} (in coordinate units/meters, or diameters with {opt normdist}){p_end}
{synopt :{opt lat:long}}interpret {cmd:s_1}, {cmd:s_2} as latitude and longitude in degrees{p_end}
{synopt :{opt norm:dist}}report endpoints (or interpret {opt h0()}) divided by sample diameter{p_end}
{synopt :{opt cl:uster(varname)}}spatial site identifier with constant coordinates within each cluster{p_end}
{synopt :{opt back:end(string)}}native backend ({cmd:rust} or {cmd:auto}){p_end}
{synopt :{opt nt:hreads(#)}}thread count override for the Rust backend{p_end}
{synopt :{opt drawfile(filename)}}precomputed little-endian float64 draws of dimension {cmd:q x nrep}{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}

{pstd}
{cmd:spurhalflife} computes the continuous-domain SPUR confidence set for the exponential spatial decay half-life (including boundary limits at 0 and infinity and reporting all accepted connected components in {cmd:r(components)}) using coordinates in {cmd:s_1}, {cmd:s_2}, ....
By default, endpoints are expressed in coordinate units (or meters with {opt latlong}); specify {opt normdist} to express them as multiples of the sample diameter {cmd:r(max_dist)}.


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. spurhalflife y}{p_end}
{phang2}{cmd:. spurhalflife y, q(15) level(95) latlong normdist}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:spurhalflife} stores the following in {cmd:r()}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:r(ci_l)}, {cmd:r(ci_u)}}outer convex-hull lower and upper endpoints ({cmd:.} for infinity){p_end}
{synopt:{cmd:r(max_dist)}}maximum pairwise sample distance (diameter){p_end}
{synopt:{cmd:r(n_components)}}number of connected intervals in the confidence set{p_end}
{synopt:{cmd:r(empty)}, {cmd:r(unbounded)}}indicators for an empty or right-unbounded confidence set{p_end}
{synopt:{cmd:r(tied)}, {cmd:r(all_directions)}, {cmd:r(advisory_flags)}}eigenspace tie, direction retention, and advisory bitmask indicators{p_end}
{synopt:{cmd:r(h0_norm)}, {cmd:r(h0_phys)}, {cmd:r(t0)}, {cmd:r(exceedance_count)}, {cmd:r(p)}, {cmd:r(accepted)}}point-null outputs when {opt h0()} is specified (along with {cmd:r(max_dist)}, {cmd:r(quadrature_panels)}, and {cmd:r(advisory_flags)}){p_end}
{synopt:{cmd:r(exact_zero_evaluated)}, {cmd:r(exact_zero_accepted)}, {cmd:r(lower_bound_is_zero)}}exact zero endpoint evaluation/acceptance and boundary indicators{p_end}
{synopt:{cmd:r(exact_inf_evaluated)}, {cmd:r(exact_inf_accepted)}, {cmd:r(upper_bound_is_inf)}}exact infinity endpoint evaluation/acceptance and boundary indicators{p_end}
{synopt:{cmd:r(quadrature_panels)}, {cmd:r(quadrature_nodes)}}Gauss-Legendre quadrature configuration{p_end}
{synopt:{cmd:r(n_obs)}, {cmd:r(n_sites)}}observation and site counts{p_end}
{synopt:{cmd:r(q)}, {cmd:r(nrep)}, {cmd:r(level)}, {cmd:r(normdist)}}specification parameters{p_end}
{synopt:{cmd:r(seed)}}seed used when {opt drawfile()} is not given{p_end}

{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:r(status)}, {cmd:r(bypass_reason)}}half-life search status or point-null bypass label{p_end}
{synopt:{cmd:r(distance_units)}}{cmd:meters} or {cmd:input_units}{p_end}
{synopt:{cmd:r(normalization)}}{cmd:sample diameter} (confidence-set mode){p_end}
{synopt:{cmd:r(spatial_cluster)}}spatial site identifier variable name when {opt cluster()} is specified{p_end}
{synopt:{cmd:r(backend)}, {cmd:r(specification)}, {cmd:r(profile_id)}, {cmd:r(rng_id)}, {cmd:r(provider)}}Rust runtime and 0.8.0 metadata{p_end}

{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:r(components)}}{it:n_components} x 2 matrix of component bounds ({cmd:lower upper}) when non-empty{p_end}
{synopt:{cmd:r(component_closed)}}{it:n_components} x 2 matrix ({cmd:lower_closed upper_closed}) when non-empty{p_end}
{synopt:{cmd:r(trace)}}evaluated half-life grid and refinement trace ({cmd:t h_norm h_phys exceedance_count b_draws p accepted stage}){p_end}
{synopt:{cmd:r(brackets)}}bisection brackets ({cmd:init_t_lo init_t_hi fin_t_lo fin_t_hi h_lo_norm h_hi_norm h_lo_phys h_hi_phys left_accepted bisection_steps}), when present{p_end}
{p2colreset}{...}


{marker references}{...}
{title:References}

{marker mw2024}{...}
{phang}Müller, Ulrich K. and Mark W. Watson (2024). "Spatial Unit Roots and Spurious Regression." {it:Econometrica}, 92(5), 1661–1695.
{p_end}
