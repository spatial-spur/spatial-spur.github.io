*! Combined SPUR diagnostics and SCPC
program spur, rclass sortpreserve
    version 16.0
    syntax varlist(numeric min=2) [if] [in], [Q(integer 15) NRep(integer 100000) ///
        NRep_tune(integer -1) SEED(real 42) LATlong AVC(real .03) UNCond CVS REPLACE ///
        BACKend(string) NThreads(integer -1) DRAWfile(string) TUNEfile(string) ///
        METHOD(string) PREFIX(name)]
    if "`prefix'" == "" local prefix h_
    if `q' < 2 | `nrep' < 1 {
        di as error "q() must be at least two and nrep() must be positive"
        exit 198
    }
    if `nrep_tune' != -1 & `nrep_tune' < 19 {
        di as error "nrep_tune() must be -1 or >= 19"
        exit 198
    }
    if !inrange(`seed',0,4294967295) | `seed' != floor(`seed') {
        di as error "seed() must be an integer in [0, 2^32 - 1]"
        exit 198
    }
    if !(`avc' > 0 & `avc' < 1) {
        di as error "avc() must be strictly between 0 and 1"
        exit 198
    }
    local method = lower(trim(`"`method'"'))
    if !inlist("`method'", "", "auto", "exact", "nystrom", "approx") {
        di as error "Use method(auto), method(exact), or method(nystrom)"
        exit 198
    }
    marksample touse
    _spatial_spur load, backend(`"`backend'"') nthreads(`nthreads') profileid
    tempname metadata
    _return hold `metadata'
    _spatial_spur coords, sample(`touse') `latlong'
    local coords `r(coords)'
    local d = r(d)
    local n = r(n)
    local n_excluded = _N - `n'

    gettoken y x : varlist
    local p : word count `x'
    if `q' > `n' - `p' - 1 {
        di as error "q() exceeds the residual degrees of freedom"
        exit 198
    }
    local outputs
    local source
    foreach v of local varlist {
        local outputs `outputs' `prefix'`v'
        tempvar result
        quietly gen double `result' = .
        local source `source' `result'
    }
    _spatial_spur validate, outputs("`outputs'") `replace'
    local use_file = cond(`"`drawfile'"' == "", "_", `"`drawfile'"')
    local use_tune = cond(`"`tunefile'"' == "", "_", `"`tunefile'"')
    local seed_arg = trim(string(`seed', "%15.0f"))
    local ll = "`latlong'" != ""
    tempname diagnostics cuts info prior rank
    matrix `diagnostics' = J(4,3,.)
    matrix `cuts' = J(4,3,.)
    matrix `info' = J(4,8,.)
    _spatial_spur invoke, vars("`coords' `varlist' `source'") sample(`touse') ///
        command(`"spur_pipeline `d' `p' 1 `ll' `q' `nrep' "`nrep_tune'" `seed_arg' "`nthreads'" "`use_file'" "`use_tune'" `diagnostics' `cuts' `info' `rank'"')

    _estimates hold `prior', restore nullok
    local scpc_opts avc(`avc') `latlong' `uncond' `cvs' backend(`"`backend'"') nthreads(`nthreads')
    if "`method'" != "" local scpc_opts `scpc_opts' method(`method')
    quietly regress `varlist' if `touse'
    quietly scpc, `scpc_opts'
    tempname levels adjusted cv_levels cv_adjusted extra_levels extra_adjusted
    matrix `levels' = e(scpcstats)
    matrix `cv_levels' = e(critical_95)
    if "`cvs'" != "" matrix `extra_levels' = e(scpccvs)
    local levels_q = e(q)
    quietly regress `source' if `touse', nocons
    quietly scpc, `scpc_opts'
    matrix `adjusted' = e(scpcstats)
    matrix `cv_adjusted' = e(critical_95)
    if "`cvs'" != "" matrix `extra_adjusted' = e(scpccvs)
    local transformed_q = e(q)
    if rowsof(`adjusted') != `: word count `x'' {
        _estimates unhold `prior'
        di as error "Transformed regressors became collinear after spatial transformation"
        exit 198
    }
    matrix rownames `adjusted' = `x'
    matrix rownames `cv_adjusted' = `x'
    if "`cvs'" != "" matrix rownames `extra_adjusted' = `x'

    matrix rownames `diagnostics' = i0 i1 i0resid i1resid
    matrix colnames `diagnostics' = statistic p ha_param
    matrix rownames `info' = i0 i1 i0resid i1resid
    matrix colnames `info' = tied all_directions best_tuning_power advisory_flags exceedance_count reject_01 reject_05 reject_10
    matrix rownames `cuts' = i0 i1 i0resid i1resid
    matrix colnames `cuts' = cv01 cv05 cv10
    _estimates unhold `prior'
    _spatial_spur commit, outputs("`outputs'") source("`source'") `replace'

    matlist `diagnostics', title("SPUR diagnostics")
    matlist `levels', title("Levels SCPC")
    matlist `adjusted', title("Transformed SCPC")
    local row = 0
    foreach test in i0 i1 i0resid i1resid {
        local ++row
        local alldir = `info'[`row',2]
        local power = `info'[`row',3]
        local adv = `info'[`row',4]
        _spatial_spur advisory, q(`q') nrep(`nrep') alldir(`alldir') power(`power') testname("SPUR `test'") flags(`adv')
        return scalar `test'_p = `diagnostics'[`row',2]
        return scalar `test'_teststat = `diagnostics'[`row',1]
        return scalar `test'_ha_param = `diagnostics'[`row',3]
    }
    di as text "Note: LBM-GLS transformed variables are weighted-centered, so transformed SCPC is fitted without an intercept."
    return matrix diagnostics = `diagnostics'
    return matrix diagnostic_info = `info'
    return matrix diagnostic_cutoffs = `cuts'
    return matrix levels_scpcstats = `levels'
    return matrix transformed_scpcstats = `adjusted'
    return matrix levels_critical_95 = `cv_levels'
    return matrix transformed_critical_95 = `cv_adjusted'
    if "`cvs'" != "" {
        return matrix levels_scpccvs = `extra_levels'
        return matrix transformed_scpccvs = `extra_adjusted'
    }
    return scalar q = `q'
    return scalar nrep = `nrep'
    return scalar tuning_draws = cond(`nrep_tune' > 0, `nrep_tune', cond(`"`drawfile'"' != "" & `"`tunefile'"' == "", `nrep', 100000))
    return scalar n_obs = `n'
    return scalar n_excluded = `n_excluded'
    return scalar n_sites = `n'
    return scalar whitening_rank = scalar(`rank')
    return scalar levels_q = `levels_q'
    return scalar transformed_q = `transformed_q'
    if `"`drawfile'"' == "" return scalar seed = `seed'
    return local outputs "`outputs'"
    _return restore `metadata'
    return add
end
