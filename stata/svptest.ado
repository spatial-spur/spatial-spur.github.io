*! Spatial coefficient variability test (Müller & Watson 2025)
program svptest, rclass sortpreserve
    version 16.0
    syntax , [K(integer -1) AVC(real .01) Q(integer -1) ALpha(real .05) LATlong ///
        EXACT APPROX METHOD(string) SEED(real 1) LANDmarks(integer 1000) ///
        SAMples(integer 20) TOLerance(real 1e-5) CLuster(varname) ///
        BACKend(string) NThreads(integer -1)]

    if !(`avc' > 0 & `avc' < 1) {
        di as error "avc() must be strictly between 0 and 1"
        exit 198
    }
    if !(`alpha' > 0 & `alpha' < 1) {
        di as error "alpha() must be strictly between 0 and 1"
        exit 198
    }
    if `q' != -1 & `q' < 2 {
        di as error "q() must be an integer >= 2"
        exit 198
    }
    if !(`tolerance' > 0 & `tolerance' < .) | `landmarks' < 3 | `samples' < 1 {
        di as error "Require tolerance() > 0, landmarks() >= 3, and samples() >= 1"
        exit 198
    }
    if !inrange(`seed', 0, 4294967295) | `seed' != floor(`seed') {
        di as error "seed() must be an integer in [0, 2^32)"
        exit 198
    }

    _spatial_spur load, backend(`"`backend'"') nthreads(`nthreads')
    local provider "`r(provider)'"
    local specification "`r(specification)'"
    local profile_id "`r(profile)'"

    local q_arg = cond(`q' == -1, 0, `q')
    local seed_arg = trim(string(`seed', "%15.0f"))
    local avc_arg = trim(string(`avc', "%21.16g"))
    local alpha_arg = trim(string(`alpha', "%21.16g"))
    local tol_arg = trim(string(`tolerance', "%21.16g"))
    local clopt = cond("`cluster'" != "", "cluster(`cluster')", "")

    tempname table meta eigs qsearch
    tempfile eigs_file qsearch_file
    _spatial_spur svp_invoke, cmdname(svptest) subcmd(svp_test) k(`k') `latlong' `exact' `approx' ///
        method(`"`method'"') `clopt' ///
        prefix(`"`avc_arg' `q_arg' `alpha_arg' `tol_arg'"') ///
        suffix(`"`seed_arg' `landmarks' `samples' "`nthreads'""') ///
        outputs(`"`table' `meta' "`eigs_file'" "`qsearch_file'""')

    local report = r(report)
    local endog_count = r(endog_count)
    local actual_names `"`r(actual_names)'"'
    local method `"`r(method)'"'
    local cluster `"`r(cluster)'"'
    local native_dist_units "`r(dist_units)'"
    local native_rate_units "`r(rate_units)'"
    local ll = "`latlong'" != ""

    _spatial_spur loadmat, matrix(`eigs') file("`eigs_file'") colnames("eigenvalue")
    _spatial_spur loadmat, matrix(`qsearch') file("`qsearch_file'") colnames("q kappa_50")

    local labels
    forvalues j = 1/`report' {
        local name : word `j' of `actual_names'
        local labels `labels' `name'
    }
    matrix rownames `table' = `labels'
    matrix colnames `table' = statistic pvalue cv10 cv05 cv01 reject_05 worst_mesh_index

    local est_label = cond(`endog_count' > 0, "2sls", "ols")
    local summary_q = `meta'[1, 1]
    local summary_q_auto = `meta'[1, 2]
    local q_disp = cond(`summary_q_auto' == 1, "`summary_q' (auto)", "`summary_q'")
    local summary_n_obs = `meta'[1, 10]
    local summary_n_sites = `meta'[1, 11]

    matlist `table', title("SVP stability test (`est_label', `method'), q = `q_disp'")
    di as text "n_obs = " as result `summary_n_obs' ///
        as text "  n_sites = " as result `summary_n_sites' ///
        as text "  avc = " as result %6.4g `avc' ///
        as text "  alpha = " as result %6.4g `alpha' ///
        as text "  diameter = " as result %9.4g `meta'[1, 9] " `native_dist_units'"
    if "`method'" == "nystrom" {
        local used_landmarks = min(`landmarks', `summary_n_sites')
        di as text "Nystrom: seed = " as result `seed' ///
            as text "  landmarks = " as result `used_landmarks' ///
            as text "  samples = " as result `samples'
    }

    return matrix stats = `table'
    return matrix eigenvalues = `eigs'
    return matrix q_search = `qsearch'
    return scalar q = `meta'[1, 1]
    return scalar q_auto = `meta'[1, 2]
    return scalar avc = `meta'[1, 3]
    return scalar alpha = `meta'[1, 4]
    return scalar cv_10 = `meta'[1, 5]
    return scalar cv_05 = `meta'[1, 6]
    return scalar cv_01 = `meta'[1, 7]
    return scalar cv_alpha = `meta'[1, 8]
    return scalar diameter = `meta'[1, 9]
    return scalar n_obs = `meta'[1, 10]
    return scalar n_sites = `meta'[1, 11]
    return scalar advisory_flags = `meta'[1, 12]
    return scalar cv_tolerance = `tolerance'
    return scalar nthreads_requested = `nthreads'
    if "`method'" == "nystrom" {
        return scalar large_n_seed = `seed'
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
    return local distance_units "`native_dist_units'"
    return local rate_units "`native_rate_units'"
    return local spatial_cluster "`cluster'"
    return local coordinate_units "`units'"
end
