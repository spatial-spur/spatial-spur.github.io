*! Spatial correlation-robust inference
program scpc, eclass sortpreserve
    version 16.0
    syntax , [CVS K(integer -1) AVC(real .03) LATlong UNCond WBEnchmark(string) EXACT APPROX METHOD(string) ///
        SEED(real 1) LANDmarks(integer 1000) SAMples(integer 20) TOLerance(real .001) ///
        CLuster(varname) BACKend(string) NThreads(integer -1) WEIGHTS CAPabilities]
    if "`capabilities'" != "" {
        _spatial_spur load, backend(`"`backend'"') nthreads(`nthreads')
        di as text "specification: " as result "`r(specification)'" ///
            as text "  profile: " as result "`r(profile)'" ///
            as text "  backend: " as result "`r(backend)'" ///
            as text "  provider: " as result "`r(provider)'"
        exit
    }

    local estimator "`e(cmd)'"
    if !inlist("`estimator'", "regress", "areg", "ivregress") {
        di as error "SCPC supports regress, unweighted one-way areg, and unweighted ivregress 2sls"
        exit 198
    }
    if `"`e(prefix)'"' != "" {
        di as error "SCPC does not support prefix commands such as `e(prefix)':"
        exit 198
    }
    local wtype "`e(wtype)'"
    local has_weights = 0
    if "`wtype'" != "" {
        if "`estimator'" != "regress" | !inlist("`wtype'", "aweight", "pweight") {
            di as error "SCPC supports weighted fits only for regress with aweight or pweight"
            exit 198
        }
        local has_weights = 1
    }
    local wbench = lower(trim(`"`wbenchmark'"'))
    if `has_weights' & "`uncond'" == "" {
        if "`wbench'" == "" local wbench "both"
        if !inlist("`wbench'", "both", "raw", "precision") {
            di as error "wbenchmark() must be both, raw, or precision"
            exit 198
        }
    }
    else {
        if `"`wbenchmark'"' != "" {
            di as error "wbenchmark() is only supported for conditional WLS SCPC"
            exit 198
        }
        local wbench "both"
    }
    if `"`e(offset)'"' != "" | `"`e(offset1)'"' != "" {
        di as error "SCPC does not support regression offsets"
        exit 198
    }
    if "`estimator'" == "ivregress" {
        if "`e(absvar)'" != "" {
            di as error "SCPC does not support ivregress with absorb()"
            exit 198
        }
        if "`e(estimator)'" != "2sls" {
            di as error "SCPC supports ordinary ivregress 2sls"
            exit 198
        }
    }
    if "`estimator'" == "areg" {
        local fe "`e(absvar)'"
        local count : word count `fe'
        if `count' != 1 {
            di as error "SCPC supports areg with one plain categorical absorb() variable"
            exit 198
        }
        capture confirm variable `fe', exact
        if _rc {
            di as error "SCPC supports areg with one plain categorical absorb() variable"
            exit 198
        }
        if "`uncond'" == "" {
            di as error "SCPC after areg requires unconditional inference"
            exit 198
        }
    }
    local method = lower(trim(`"`method'"'))
    if ("`exact'" != "" & "`approx'" != "") | ///
        ("`method'" != "" & ("`exact'" != "" | "`approx'" != "")) {
        di as error "Specify the geometry method once"
        exit 198
    }
    if "`exact'" != "" local method exact
    if "`approx'" != "" local method nystrom
    if "`method'" == "approx" local method nystrom
    if "`method'" == "" local method auto
    if !inlist("`method'", "auto", "exact", "nystrom") | `k' == 0 | `k' < -1 {
        di as error "Use method(auto), method(exact), or method(nystrom) and a positive k()"
        exit 198
    }
    if !(`avc' > 0 & `avc' < 1) {
        di as error "avc() must be strictly between 0 and 1"
        exit 198
    }
    if !(`tolerance' > 0 & `tolerance' < .) | `landmarks' < 2 | `samples' < 1 {
        di as error "Require tolerance() > 0, landmarks() >= 2, and samples() >= 1"
        exit 198
    }
    if !inrange(`seed',0,4294967295) | `seed' != floor(`seed') {
        di as error "seed() must be an integer in [0, 2^32)"
        exit 198
    }

    _spatial_spur load, backend(`"`backend'"') nthreads(`nthreads')
    foreach key in provider specification rng_id {
        local `key' "`r(`key')'"
    }
    local profile_id "`r(profile)'"
    tempvar esample residual
    quietly gen byte `esample' = e(sample)
    _spatial_spur coords, sample(`esample') `latlong' minobs(2)
    local coords `r(coords)'
    local d = r(d)
    local n_sites = r(n)
    if "`cluster'" == "" {
        local cluster `e(clustvar)'
        if `: word count `cluster'' > 1 {
            di as error "Supply one actual spatial site identifier using cluster()"
            exit 198
        }
    }
    local groups
    if "`cluster'" != "" {
        tempvar group_id
        quietly count if `esample' & missing(`cluster')
        if r(N) {
            di as error "Cluster labels must be present for all fitted observations"
            exit 198
        }
        quietly egen long `group_id' = group(`cluster') if `esample'
        quietly summarize `group_id', meanonly
        local n_sites = r(max)
        local groups `group_id'
    }
    if "`method'" == "auto" local method = cond(`n_sites' >= 4500, "nystrom", "exact")
    local wvar_arg
    if `has_weights' {
        local wexpr = strtrim(substr(`"`e(wexp)'"', 2, .))
        capture confirm name `wexpr'
        if _rc | wordcount(`"`wexpr'"') != 1 {
            di as error "scpc requires a single numeric weight variable; generate a stable weight variable before fitting regress"
            exit 198
        }
        capture confirm numeric variable `wexpr', exact
        if _rc {
            di as error "scpc requires a single numeric weight variable; generate a stable weight variable before fitting regress"
            exit 198
        }
        tempvar wvar
        tempname wmean
        quietly gen double `wvar' = `wexpr' if `esample'
        quietly count if `esample' & (missing(`wvar') | `wvar' <= 0)
        if r(N) {
            di as error "SCPC regression weights must be finite and strictly positive"
            exit 198
        }
        quietly summarize `wvar' if `esample', meanonly
        scalar `wmean' = r(mean)
        local wvar_arg `wvar'
    }
    quietly predict double `residual' if `esample', residuals
    tempvar squared_residual
    if `has_weights' {
        quietly gen double `squared_residual' = (`wvar' / scalar(`wmean')) * `residual'^2 if `esample'
    }
    else {
        quietly gen double `squared_residual' = `residual'^2 if `esample'
    }
    quietly summarize `squared_residual', meanonly
    if r(N) != e(N) | reldif(r(sum), e(rss)) > 1e-9 {
        di as error "The current observations no longer reproduce the fitted regression residuals"
        exit 198
    }


    tempname estimates omitted subset
    matrix `estimates' = e(b)
    quietly _ms_omit_info `estimates'
    matrix `omitted' = r(omit)
    local columns : colnames `estimates'
    local indices
    local actual_names
    local regressors
    local has_cons = 0
    local j = 0
    local endog_count = 0
    local endog `"`e(instd)'"'
    local endog : subinstr local endog "bn." ".", all
    local exog_terms
    foreach term of local columns {
        local ++j
        if `omitted'[1,`j'] != 0 continue
        if `has_cons' {
            di as error "_cons must be the last fitted column"
            exit 198
        }
        if "`term'" == "_cons" {
            if "`estimator'" == "areg" continue
            local has_cons = 1
        }
        else {
            local normalized : subinstr local term "bn." ".", all
            local is_endog : list normalized in endog
            if `is_endog' {
                if "`exog_terms'" != "" {
                    di as error "Fitted endogenous and exogenous columns cannot be aligned"
                    exit 198
                }
                local ++endog_count
            }
            else local exog_terms `exog_terms' `normalized'
            quietly fvrevar `term' if `esample'
            local materialized `r(varlist)'
            if `: word count `materialized'' != 1 {
                di as error "Cannot identify fitted regressor `term'"
                exit 198
            }
            local regressors `regressors' `materialized'
        }
        local indices `indices' `j'
        local actual_names `actual_names' `term'
    }
    local p : word count `indices'
    if `p' == 0 {
        di as error "SCPC requires at least one estimable coefficient"
        exit 198
    }
    local report = cond(`k' == -1, `p', min(`k', `p'))
    mata: st_matrix("`subset'", st_matrix("`estimates'")[1, strtoreal(tokens("`indices'"))])

    local excluded
    if "`estimator'" == "ivregress" {
        if `endog_count' == 0 {
            di as error "Cannot identify fitted endogenous regressors"
            exit 198
        }
        local instruments `"`e(insts)'"'
        foreach term of local instruments {
            quietly _ms_parse_parts `term'
            if r(omit) continue
            local normalized : subinstr local term "bn." ".", all
            local is_exog : list normalized in exog_terms
            if `is_exog' continue
            quietly fvrevar `term' if `esample'
            local materialized `r(varlist)'
            if `: word count `materialized'' != 1 {
                di as error "Cannot identify excluded instrument `term'"
                exit 198
            }
            local excluded `excluded' `materialized'
        }
    }
    if "`estimator'" == "areg" {
        local within
        foreach var of local regressors {
            tempvar mean centered
            quietly egen double `mean' = mean(`var') if `esample', by(`fe')
            quietly gen double `centered' = `var' - `mean' if `esample'
            local within `within' `centered'
        }
        local regressors `within'
    }

    local nz : word count `excluded'
    local ll = "`latlong'" != ""
    local un = "`uncond'" != ""
    local cv = "`cvs'" != ""
    local cl = "`groups'" != ""
    local seed_arg = trim(string(`seed',"%15.0f"))
    local avc_arg = trim(string(`avc',"%21.16g"))
    local tolerance_arg = trim(string(`tolerance',"%21.16g"))
    quietly fvrevar `e(depvar)' if `esample'
    local depvar_mat `r(varlist)'
    quietly summarize `depvar_mat' if `esample', meanonly
    local y_scale = cond(missing(r(min)) | missing(r(max)), 0, max(abs(r(min)), abs(r(max))))
    local y_scale_arg = trim(string(`y_scale', "%21.16g"))
    tempname table cuts crit meta w site_rows cal_bracket
    matrix `table' = J(`report',6,.)
    matrix `crit' = J(`report',1,.)
    matrix `meta' = J(1,19,.)
    local cuts_arg _
    if `cv' {
        matrix `cuts' = J(`report',4,.)
        local cuts_arg `cuts'
    }
    tempfile weights_data
    local weights_path _
    if "`weights'" != "" local weights_path `"`weights_data'"'
    _spatial_spur invoke, vars("`coords' `residual' `groups' `wvar_arg' `regressors' `excluded'") sample(`esample') ///
        command(`"fitted_scpc `d' `p' `report' `has_cons' `endog_count' `nz' `cl' `ll' `avc_arg' `un' `cv' "`nthreads'" `method' `seed_arg' `landmarks' `samples' `tolerance_arg' `subset' `table' `cuts_arg' `crit' `meta' "`weights_path'" `y_scale_arg' `has_weights' `wbench'"')
    local native_cal_status "`r(cal_status)'"
    local native_cal_criterion "`r(cal_criterion)'"
    local native_dist_units "`r(dist_units)'"
    local native_rate_units "`r(rate_units)'"

    local labels
    forvalues j = 1/`report' {
        local name : word `j' of `actual_names'
        local labels `labels' `name'
    }
    matrix rownames `table' = `labels'
    matrix colnames `table' = coef se t p ci_lower ci_upper
    matrix rownames `crit' = `labels'
    matrix colnames `crit' = critical_95
    if `cv' {
        matrix rownames `cuts' = `labels'
        matrix colnames `cuts' = cv32 cv10 cv05 cv01
    }
    foreach matrix in scpccvs W site_rows {
        mata: st_matrix("e(`matrix')", J(0, 0, .))
    }
    foreach scalar in seed landmarks landmark_samples {
        mata: st_numscalar("e(`scalar')", J(0, 0, .))
    }

    if "`weights'" != "" {
        local w_n = `meta'[1,7]
        local w_q = `meta'[1,4] + 1
        if `w_n' > c(max_matsize) | `w_q' > c(max_matsize) {
            di as error "weights matrix dimensions (`w_n' x `w_q') exceed max_matsize (`c(max_matsize)')"
            exit 198
        }
        local occupied 1
        while `occupied' {
            tempname m_fd m_fmt m_rows m_ids m_rep m_i
            mata: st_local("occupied", strofreal(findexternal("`m_fd'") != NULL | ///
                findexternal("`m_fmt'") != NULL | findexternal("`m_rows'") != NULL | ///
                findexternal("`m_ids'") != NULL | findexternal("`m_rep'") != NULL | findexternal("`m_i'") != NULL))
        }
        capture noisily {
            mata: `m_fd' = -1
            mata: `m_rows' = selectindex(st_data(., "`esample'"))
            if "`groups'" == "" {
                mata: `m_rep' = `m_rows''
            }
            else {
                mata: `m_ids' = st_data(`m_rows', "`groups'")
                mata: `m_rep' = J(1, `w_n', .)
                mata: for (`m_i' = 1; `m_i' <= rows(`m_rows'); `m_i'++) { if (missing(`m_rep'[`m_ids'[`m_i']])) `m_rep'[`m_ids'[`m_i']] = `m_rows'[`m_i']; }
            }
            mata: `m_fd' = fopen(st_local("weights_path"), "r"); `m_fmt' = bufio(); bufbyteorder(`m_fmt', 2); st_matrix("`w'", rowshape(fbufget(`m_fmt', `m_fd', "%8z", 1, `w_n' * `w_q'), `w_n')); fclose(`m_fd'); `m_fd' = -1
            mata: st_matrix("`site_rows'", `m_rep')
        }
        local rc = _rc
        if `rc' capture mata: fclose(`m_fd')
        mata: rmexternal("`m_fd'"); rmexternal("`m_fmt'"); rmexternal("`m_rows'"); ///
            rmexternal("`m_ids'"); rmexternal("`m_rep'"); rmexternal("`m_i'")
        if `rc' exit `rc'
        ereturn matrix W = `w'
        ereturn matrix site_rows = `site_rows'
    }
    local inference = cond(`un', "unconditional", cond(`endog_count', "conditional_2sls", cond(`has_weights', "conditional_wls", "conditional_ols")))
    local title_wb = cond("`inference'" == "conditional_wls", ", weight_benchmark=`wbench'", "")
    matlist `table', title("SCPC `inference'`title_wb', `method'")
    local summary_n_obs = `meta'[1,6]
    local summary_n_sites = `meta'[1,7]
    local summary_q = `meta'[1,4]
    di as text "n_obs = " as result `summary_n_obs' ///
        as text "  n_sites = " as result `summary_n_sites' ///
        as text "  q = " as result `summary_q' ///
        as text "  avc = " as result %6.4g `avc'
    if "`method'" == "nystrom" {
        local used_landmarks = min(`landmarks', `n_sites')
        di as text "Nystrom: seed = " as result `seed' ///
            as text "  landmarks = " as result `used_landmarks' ///
            as text "  samples = " as result `samples'
    }
    if `meta'[1,5] == 1 {
        di as text "Note: Leading spatial eigenvalues exhibited a numerical tie."
    }
    if mod(floor(`meta'[1,13] / 1024), 2) {
        noi di as error "The fitted SCPC design is close to the numerical rank cutoff. Check for nearly redundant regressors or instruments."
    }
    if "`inference'" == "conditional_2sls" {
        di as text "Note: Conditional 2SLS SCPC inference assumes strong first-stage identification; under weak instruments use Anderson-Rubin inference on reduced-form projections."
    }
    matlist `crit', title("SCPC 95% critical values")
    if `cv' {
        matlist `cuts', title("SCPC critical values")
        ereturn matrix scpccvs = `cuts'
    }
    ereturn matrix scpcstats = `table'
    ereturn matrix critical_95 = `crit'
    foreach field in c0:1 cmax:2 c_end:2 cv:3 q:4 tied:5 n_obs:6 ///
        n_sites:7 distance_scale:8 diameter:9 colocation_fraction:10 d_min_norm:11 ///
        advisory_flags:13 calibration_residual:14 {
        gettoken key col : field, parse(":")
        ereturn scalar `key' = `meta'[1,`=substr("`col'", 2, .)']
    }
    matrix `cal_bracket' = (`meta'[1,15], `meta'[1,16])
    ereturn matrix calibration_bracket_norm = `cal_bracket'
    ereturn scalar retained_tie_count = `meta'[1,17]
    ereturn scalar calibration_achieved_avc = `meta'[1,18]
    ereturn scalar calibration_iterations = `meta'[1,19]
    ereturn scalar avc = `avc'
    ereturn scalar cv_tolerance = `tolerance'
    ereturn scalar nthreads_requested = `nthreads'
    if "`method'" == "nystrom" {
        ereturn scalar seed = `seed'
        ereturn scalar landmarks = min(`landmarks', `n_sites')
        ereturn scalar landmark_samples = `samples'
    }
    local units = cond(`ll', "meters", "coordinate units")
    ereturn local inference "`inference'"
    if "`inference'" == "conditional_wls" {
        ereturn local weight_benchmark "`wbench'"
    }
    else {
        ereturn local weight_benchmark ""
    }
    ereturn local method "`method'"
    ereturn local backend "rust"
    foreach key in specification profile_id rng_id provider {
        ereturn local `key' "``key''"
    }
    ereturn local calibration_status "`native_cal_status'"
    ereturn local calibration_criterion "`native_cal_criterion'"
    ereturn local distance_units "`native_dist_units'"
    ereturn local rate_units "`native_rate_units'"
    ereturn local spatial_cluster "`cluster'"
    ereturn local coordinate_units "`units'"
end
