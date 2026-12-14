*! Spatial SPUR shared Stata adapter
program _spatial_spur, rclass
    version 16.0
    gettoken operation 0 : 0, parse(" ,")

    if "`operation'" == "load" {
        syntax [, BACKend(string) nthreads(integer -1) PROFILEID]
        local backend = lower(trim(`"`backend'"'))
        if !inlist("`backend'", "", "auto", "rust") {
            di as error "backend() must be rust or auto"
            exit 198
        }
        if `nthreads' < 1 & `nthreads' != -1 {
            di as error "nthreads() must be positive"
            exit 198
        }
        capture plugin call _spatial_spur_plugin, ping_unified_v1
        if _rc {
            capture findfile spatial_spur.plugin
            if _rc {
                di as error "Install the matching spatial_spur.plugin for this Stata platform"
                exit 199
            }
            capture program _spatial_spur_plugin, plugin using("`r(fn)'")
            capture plugin call _spatial_spur_plugin, ping_unified_v1
            if _rc {
                di as error "The installed spatial_spur.plugin is incompatible"
                exit 199
            }
        }
        capture plugin call _spatial_spur_plugin, require_spec 0.9.0
        if _rc {
            di as error "The installed spatial_spur.plugin does not match specification 0.9.0"
            exit 199
        }
        quietly plugin call _spatial_spur_plugin, result_metadata
        return local backend "rust"
        if "`profileid'" == "" return local provider "`native_provider'"
        return local specification "`native_methods'"
        local profile_name = cond("`profileid'" == "", "profile", "profile_id")
        return local `profile_name' "`native_profile'"
        return local rng_id "`native_rng'"
        if "`profileid'" != "" return local provider "`native_provider'"
        exit
    }

    if "`operation'" == "invoke" {
        syntax , VARS(string) SAMPLE(varname) COMMAND(string)
        plugin call _spatial_spur_plugin `vars' if `sample', `command'
        foreach key in cal_status cal_criterion tune_status dist_units rate_units hl_status hl_bypass {
            if "`native_`key''" != "" return local `key' "`native_`key''"
        }
        exit
    }

    if "`operation'" == "loadmat" {
        syntax , MATRIX(name) FILE(string) [COLNames(string)]
        // Stata tempnames can coincide with existing Mata variables.
        local occupied 1
        while `occupied' {
            tempname m_fd m_fmt m_hdr
            mata: st_local("occupied", strofreal(findexternal("`m_fd'") != NULL | ///
                findexternal("`m_fmt'") != NULL | findexternal("`m_hdr'") != NULL))
        }
        capture noisily mata: `m_fd' = fopen(st_local("file"), "r"); ///
            `m_fmt' = bufio(); bufbyteorder(`m_fmt', 2); ///
            `m_hdr' = bufget(`m_fmt', fread(`m_fd', 16), 0, "%8z", 2); ///
            if (`m_hdr'[1] > 0 & `m_hdr'[2] > 0) ///
                st_matrix(st_local("matrix"), bufget(`m_fmt', fread(`m_fd', 8 * `m_hdr'[1] * `m_hdr'[2]), ///
                    0, "%8z", `m_hdr'[1], `m_hdr'[2])); ///
            fclose(`m_fd')
        local rc = _rc
        if `rc' capture mata: fclose(`m_fd')
        mata: rmexternal("`m_hdr'"); rmexternal("`m_fmt'"); rmexternal("`m_fd'")
        if `rc' | "`colnames'" == "" exit `rc'
        capture confirm matrix `matrix'
        if !_rc matrix colnames `matrix' = `colnames'
        exit 0
    }

    if "`operation'" == "coords" {
        syntax , SAMPLE(varname) [latlong MINobs(integer 2)]
        quietly count if `sample'
        local n = r(N)
        if `n' < `minobs' {
            di as error "Too few observations in the selected sample"
            exit 2001
        }
        capture unab vars : s_*
        if _rc {
            di as error "Supply coordinates in s_1, s_2, and so on"
            exit 111
        }
        local d : word count `vars'
        local coords
        forvalues j = 1/`d' {
            capture confirm numeric variable s_`j', exact
            if _rc {
                di as error "Spatial coordinates must be consecutively named numeric variables starting with s_1"
                exit 198
            }
            quietly count if `sample' & missing(s_`j')
            if r(N) > 0 {
                di as error "Coordinate s_`j' contains missing fitted observations"
                exit 198
            }
            local coords `coords' s_`j'
        }
        if "`latlong'" != "" {
            if `d' != 2 {
                di as error "latlong requires s_1 latitude and s_2 longitude"
                exit 198
            }
            quietly count if `sample' & !inrange(s_1,-90,90)
            if r(N) > 0 {
                di as error "Latitude s_1 must be between -90 and 90 degrees"
                exit 198
            }
        }
        return scalar n = `n'
        return scalar d = `d'
        return local coords "`coords'"
        exit
    }

    if "`operation'" == "advisory" {
        syntax , Q(integer) NRep(integer) [LEVEL(real -1) ALLdir(integer 0) POWer(real -1) TESTname(string) FLAGS(integer 0)]
        local flag_large = mod(floor(`flags' / 4), 2)
        local flag_alldir = mod(floor(`flags' / 8), 2)
        local flag_lowpow = mod(floor(`flags' / 16), 2)
        local flag_uninf = mod(floor(`flags' / 64), 2)
        local flag_ep = mod(floor(`flags' / 128), 2)
        if `q' >= 40 | `alldir' == 1 | `flag_large' == 1 | `flag_alldir' == 1 {
            local scope = cond(`alldir' == 1 | `flag_alldir' == 1, " uses all positive directions and", "")
            di as text "Note: q=`q'`scope' retains higher spatial frequencies. Results can be sensitive to local noise."
        }
        if `level' < 0 {
            local unatt
            foreach alpha in 1 5 10 {
                if `nrep' + 1 < floor(100 / `alpha') {
                    local unatt `unatt' `alpha'%
                }
            }
            if "`unatt'" != "" {
                local minp = trim(string(1 / (`nrep' + 1), "%8.4g"))
                di as text "Note: With nrep=`nrep', minimum p-value is `minp'. Rejection is unattainable at `unatt'."
            }
            if `flag_lowpow' == 1 & `power' < . {
                local pct = trim(string(100 * `power', "%5.1f"))
                di as text "Note: `testname' did not reach the 50% tuning target (best estimated power `pct'%)."
            }
        }
        else {
            if `q' <= 5 {
                di as text "Note: q=`q' provides few spatial contrasts for estimating the half-life."
            }
            if (`nrep' / (`nrep' + 1)) < (`level' / 100) {
                local minp = trim(string(1 / (`nrep' + 1), "%8.4g"))
                di as text "Note: With nrep=`nrep', minimum p-value is `minp'. The `level'% confidence set covers [0, infinity]."
            }
            if `flag_ep' == 1 {
                di as text "Note: Numeric bracket reaches an extreme boundary where the exact endpoint null was rejected."
            }
        }
        if `flag_uninf' == 1 {
            di as text "Note: Model covariance is numerically indistinguishable under this profile; results reflect conservative full-domain behavior."
        }
        exit
    }

    if "`operation'" == "model" {
        syntax , CMDNAME(string) [UNCond]
        local estimator "`e(cmd)'"
        if "`estimator'" == "spatial_fit" {
            local estimator = cond("`e(instd)'" == "", "regress", "ivregress")
        }
        if !inlist("`estimator'", "regress", "areg", "ivregress") {
            di as error "`cmdname' supports regress, areg, ivregress 2sls, and spatial_fit"
            exit 198
        }
        if `"`e(prefix)'"' != "" | `"`e(offset)'"' != "" | `"`e(offset1)'"' != "" {
            di as error "`cmdname' does not support prefixes or offsets"
            exit 198
        }
        if "`e(wtype)'" != "" & ("`cmdname'" != "scpc" | "`estimator'" != "regress" | ///
                !inlist("`e(wtype)'", "aweight", "pweight")) {
            di as error "Only scpc after plain regression accepts analytic or probability weights"
            exit 198
        }
        if "`estimator'" == "ivregress" & ("`e(absvar)'" != "" | "`e(estimator)'" != "2sls") {
            di as error "`cmdname' requires ordinary 2SLS without absorb()"
            exit 198
        }
        if "`estimator'" == "areg" {
            local fe "`e(absvar)'"
            capture confirm variable `fe', exact
            if _rc | `: word count `fe'' != 1 {
                di as error "`cmdname' supports areg with one plain categorical absorb() variable"
                exit 198
            }
            if "`cmdname'" == "scpc" & "`uncond'" == "" {
                di as error "SCPC after areg requires unconditional inference"
                exit 198
            }
        }
        return local estimator "`estimator'"
        return local fe "`fe'"
        return scalar has_weights = "`e(wtype)'" != ""
        exit
    }

    if "`operation'" == "residuals" {
        syntax , SAMPLE(varname) [POST(varname numeric) GENerate(name) WEights(varname numeric)]
        if "`post'" != "" {
            local generate `post'
        }
        else if "`e(cmd)'" == "spatial_fit" {
            confirm numeric variable `e(spatial_residuals)', exact
            quietly gen double `generate' = `e(spatial_residuals)' if `sample'
            return local y_scale_arg "0"
        }
        else {
            quietly predict double `generate' if `sample', residuals
            quietly fvrevar `e(depvar)' if `sample'
            quietly summarize `r(varlist)' if `sample', meanonly
            local y_scale = cond(missing(r(min)) | missing(r(max)), 0, max(abs(r(min)), abs(r(max))))
            return local y_scale_arg = trim(string(`y_scale', "%21.16g"))
        }
        tempvar sq
        quietly gen double `sq' = `generate'^2 if `sample'
        if "`weights'" != "" {
            quietly summarize `weights' if `sample', meanonly
            if r(min) <= 0 {
                di as error "SCPC regression weights must be finite and strictly positive"
                exit 198
            }
            quietly replace `sq' = `sq' * (`weights' / r(mean)) if `sample'
        }
        quietly summarize `sq', meanonly
        if "`post'" != "" {
            return scalar rss = r(sum)
            return scalar n = r(N)
        }
        else if r(N) != e(N) | abs(r(sum) - e(rss)) > 1e-9 * max(abs(r(sum)), abs(e(rss))) {
            di as error "The current observations no longer reproduce the fitted regression residuals"
            exit 198
        }
        exit
    }

    if "`operation'" == "svp_invoke" {
        syntax , CMDNAME(string) SUBCMD(string) K(integer) ///
            PREFIX(string) SUFFIX(string) OUTPUTS(string) ///
            [LATlong EXACT APPROX METHOD(string) CLuster(varname)]

        _spatial_spur model, cmdname(`cmdname')
        local estimator "`r(estimator)'"
        local fe "`r(fe)'"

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

        tempvar esample residual
        quietly gen byte `esample' = e(sample)
        _spatial_spur coords, sample(`esample') `latlong' minobs(3)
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

        _spatial_spur residuals, sample(`esample') generate(`residual')
        local y_scale_arg "`r(y_scale_arg)'"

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
            di as error "`cmdname' requires at least one estimable coefficient"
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
        local cl = "`groups'" != ""

        tokenize `"`outputs'"'
        local out_table "`1'"
        local out_meta "`2'"
        if "`subcmd'" == "svp_test" {
            matrix `out_table' = J(`report', 7, .)
            matrix `out_meta' = J(1, 12, .)
        }
        else if "`subcmd'" == "svp_scale" {
            local out_mult "`4'"
            local out_cgrid "`5'"
            local out_psigrid "`6'"
            matrix `out_table' = J(`report', 4, .)
            matrix `out_meta' = J(1, 10, .)
            matrix `out_mult' = J(1, 100, .)
            matrix `out_cgrid' = J(1, 5, .)
            matrix `out_psigrid' = J(1, 20, .)
        }

        plugin call _spatial_spur_plugin `coords' `residual' `groups' `regressors' `excluded' if `esample', ///
            `subcmd' `d' `p' `report' `has_cons' `endog_count' `nz' `cl' `ll' `prefix' `method' `suffix' `subset' `y_scale_arg' `outputs'

        return scalar report = `report'
        return scalar endog_count = `endog_count'
        return local actual_names "`actual_names'"
        return local method "`method'"
        return local cluster "`cluster'"
        return local dist_units "`native_dist_units'"
        return local rate_units "`native_rate_units'"
        exit
    }

    if inlist("`operation'", "validate", "commit") {
        syntax , OUTPUTS(string) [SOURCE(string) REPLACE]
        local seen
        foreach name of local outputs {
            if `: list name in seen' {
                di as error "Duplicate output variable name `name'"
                exit 198
            }
            local seen `seen' `name'
            capture confirm name `name'
            if _rc | strlen("`name'") > 32 {
                di as error "Invalid output variable name `name'"
                exit 198
            }
            capture confirm variable `name', exact
            if !_rc & "`replace'" == "" {
                di as error "Output variable `name' already exists"
                exit 110
            }
        }
        if "`operation'" == "commit" {
            preserve
            foreach name of local outputs {
                capture confirm variable `name', exact
                if !_rc quietly drop `name'
            }
            rename (`source') (`outputs')
            restore, not
        }
        exit
    }

    di as error "Unknown spatialSpur adapter operation `operation'"
    exit 198
end
