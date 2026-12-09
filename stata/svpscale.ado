*! Spatial variation scale estimator (Müller & Watson 2025; Müller & Wang 2019)
program svpscale, rclass sortpreserve
    version 16.0
    syntax , [K(integer -1) AVC(real .01) Q(integer -1) REFdist(real -1) ///
        SEED(real 42) NRep(integer 100000) MAXiter(integer 200) ///
        MULTipliers(name) LATlong EXACT APPROX METHOD(string) ///
        LARGEnseed(real 1) LANDmarks(integer 1000) SAMples(integer 20) ///
        CLuster(varname) BACKend(string) NThreads(integer -1)]

    if !(`avc' > 0 & `avc' < 1) {
        di as error "avc() must be strictly between 0 and 1"
        exit 198
    }
    if `q' != -1 & `q' < 2 {
        di as error "q() must be an integer >= 2"
        exit 198
    }
    if `refdist' != -1 & (!(`refdist' > 0 & `refdist' < .)) {
        di as error "refdist() must be strictly positive"
        exit 198
    }
    if !inrange(`seed', 0, 4294967295) | `seed' != floor(`seed') {
        di as error "seed() must be an integer in [0, 2^32)"
        exit 198
    }
    if `nrep' < 1 | `maxiter' < 1 {
        di as error "nrep() and maxiter() must be positive integers"
        exit 198
    }
    if `landmarks' < 3 | `samples' < 1 {
        di as error "Require landmarks() >= 3 and samples() >= 1"
        exit 198
    }
    if !inrange(`largenseed', 0, 4294967295) | `largenseed' != floor(`largenseed') {
        di as error "largenseed() must be an integer in [0, 2^32)"
        exit 198
    }

    local mult_in _
    if "`multipliers'" != "" {
        confirm matrix `multipliers'
        local mrows = rowsof(`multipliers')
        local mcols = colsof(`multipliers')
        if `mrows' == 1 & `mcols' == 100 {
            local mult_in `multipliers'
        }
        else if `mrows' == 100 & `mcols' == 1 {
            tempname mult_in_row
            matrix `mult_in_row' = `multipliers''
            local mult_in `mult_in_row'
        }
        else {
            di as error "multipliers() must be a 1x100 or 100x1 matrix"
            exit 198
        }
    }

    _spatial_spur load, backend(`"`backend'"') nthreads(`nthreads')
    foreach key in provider specification rng_id {
        local `key' "`r(`key')'"
    }
    local profile_id "`r(profile)'"

    local q_arg = cond(`q' == -1, 0, `q')
    local ref_arg = cond(`refdist' == -1, "_", trim(string(`refdist', "%21.16g")))
    local seed_arg = trim(string(`seed', "%15.0f"))
    local lseed_arg = trim(string(`largenseed', "%15.0f"))
    local avc_arg = trim(string(`avc', "%21.16g"))
    local clopt = cond("`cluster'" != "", "cluster(`cluster')", "")

    tempname table meta max_viol mult_out cgrid_out psigrid_out
    scalar `max_viol' = .
    _spatial_spur svp_invoke, cmdname(svpscale) subcmd(svp_scale) k(`k') `latlong' `exact' `approx' ///
        method(`"`method'"') `clopt' ///
        prefix(`"`avc_arg' `q_arg' "`ref_arg'" `seed_arg' `nrep' `maxiter' `mult_in'"') ///
        suffix(`"`lseed_arg' `landmarks' `samples' "`nthreads'""') ///
        outputs(`"`table' `meta' `max_viol' `mult_out' `cgrid_out' `psigrid_out'"')

    local report = r(report)
    local endog_count = r(endog_count)
    local actual_names `"`r(actual_names)'"'
    local method `"`r(method)'"'
    local cluster `"`r(cluster)'"'
    local native_dist_units "`r(dist_units)'"
    local ll = "`latlong'" != ""
    local max_viol_val = `max_viol'
    local labels
    forvalues j = 1/`report' {
        local name : word `j' of `actual_names'
        local labels `labels' `name'
    }
    matrix rownames `table' = `labels'
    matrix colnames `table' = kappa_unit kappa_phys sigma_delta_beta psi_hat

    local est_label = cond(`endog_count' > 0, "2sls", "ols")
    local summary_q = `meta'[1, 1]
    local summary_q_auto = `meta'[1, 2]
    local q_disp = cond(`summary_q_auto' == 1, "`summary_q' (auto)", "`summary_q'")
    local summary_n_obs = `meta'[1, 8]
    local summary_n_sites = `meta'[1, 9]
    local converged_val = `meta'[1, 7]

    if `converged_val' == 0 {
        di as text "Warning: svpscale Lagrange multipliers did not reach full convergence tolerance (max violation = " ///
            as result %9.4g `max_viol_val' as text ")."
    }
    matlist `table', title("SVP variation scale (`est_label', `method'), q = `q_disp'")
    di as text "n_obs = " as result `summary_n_obs' ///
        as text "  n_sites = " as result `summary_n_sites' ///
        as text "  avc = " as result %6.4g `avc' ///
        as text "  ref_dist = " as result %9.4g `meta'[1, 4] " `native_dist_units'" ///
        as text "  converged = " as result `converged_val' " (iters = " `meta'[1, 6] ")"
    if "`method'" == "nystrom" {
        local used_landmarks = min(`landmarks', `summary_n_sites')
        di as text "Nystrom: seed = " as result `largenseed' ///
            as text "  landmarks = " as result `used_landmarks' ///
            as text "  samples = " as result `samples'
    }

    return matrix stats = `table'
    return matrix multipliers = `mult_out'
    return matrix c_grid = `cgrid_out'
    return matrix psi_grid = `psigrid_out'
    return scalar q = `meta'[1, 1]
    return scalar q_auto = `meta'[1, 2]
    return scalar avc = `meta'[1, 3]
    return scalar reference_distance = `meta'[1, 4]
    return scalar diameter = `meta'[1, 5]
    return scalar max_constraint_violation = `max_viol_val'
    return scalar iterations = `meta'[1, 6]
    return scalar converged = `meta'[1, 7]
    return scalar n_obs = `meta'[1, 8]
    return scalar n_sites = `meta'[1, 9]
    return scalar advisory_flags = `meta'[1, 10]
    if "`multipliers'" == "" {
        return scalar seed = `seed'
        return scalar nrep = `nrep'
        return scalar max_iter = `maxiter'
    }
    return scalar nthreads_requested = `nthreads'
    if "`method'" == "nystrom" {
        return scalar large_n_seed = `largenseed'
        return scalar landmarks = min(`landmarks', `summary_n_sites')
        return scalar landmark_samples = `samples'
    }
    local units = cond(`ll', "meters", "coordinate units")
    return local estimator "`est_label'"
    return local method "`method'"
    return local backend "rust"
    return local specification "`specification'"
    return local profile_id "`profile_id'"
    return local provider "`provider'"
    return local rng_id "`rng_id'"
    return local distance_units "`native_dist_units'"
    return local spatial_cluster "`cluster'"
    return local coordinate_units "`units'"
end
