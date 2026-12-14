*! Spatial unit root diagnostic
program spurtest, rclass sortpreserve
    version 16.0
    gettoken test 0 : 0, parse(" ,")
    syntax varlist(numeric) [if] [in], [Q(integer 15) NRep(integer 100000) NRep_tune(integer -1) ///
        SEED(real 42) LATlong CLuster(varname) BACKend(string) NThreads(integer -1) ///
        DRAWfile(string) TUNEfile(string)]
    if !inlist("`test'", "i0", "i1", "i0resid", "i1resid") {
        di as error "Choose i0, i1, i0resid, or i1resid"
        exit 198
    }
    if !inrange(`seed',0,4294967295) | `seed' != floor(`seed') {
        di as error "seed() must be an integer in [0, 2^32 - 1]"
        exit 198
    }
    if `nrep_tune' != -1 & `nrep_tune' < 19 {
        di as error "nrep_tune() must be -1 or >= 19"
        exit 198
    }
    local residual = inlist("`test'", "i0resid", "i1resid")
    gettoken y x : varlist
    local p : word count `x'
    if !`residual' & `p' {
        di as error "A levels diagnostic takes one response variable"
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
    local groups
    local n_sites = `n'
    local has_cluster = 0
    if "`cluster'" != "" {
        tempvar group_id
        quietly count if `touse' & missing(`cluster')
        if r(N) {
            di as error "Cluster labels must be present for all observations"
            exit 198
        }
        quietly egen long `group_id' = group(`cluster') if `touse'
        quietly summarize `group_id', meanonly
        local n_sites = r(max)
        local groups `group_id'
        local has_cluster = 1
    }
    if `q' < 2 | `q' >= `n_sites' | `nrep' < 1 {
        di as error "q() must be at least two and smaller than the spatial sites; nrep() must be positive"
        exit 198
    }
    local use_file = cond(`"`drawfile'"' == "", "_", `"`drawfile'"')
    local use_tune = cond(`"`tunefile'"' == "", "_", `"`tunefile'"')
    local seed_arg = trim(string(`seed', "%15.0f"))
    local native = "spur_" + subinstr("`test'", "resid", "_resid", .)
    local ll = "`latlong'" != ""
    tempname critical statistic pvalue alternative info meshmat tunemat
    tempfile meshfile tunefile
    matrix `critical' = J(3,1,.)
    matrix `info' = J(1,9,.)
    _spatial_spur invoke, vars("`coords' `groups' `y' `x'") sample(`touse') ///
        command(`"`native' `d' `p' `residual' `ll' `q' `nrep' "`nrep_tune'" `seed_arg' "`nthreads'" "`use_file'" "`use_tune'" `critical' `statistic' `pvalue' `alternative' `info' "`meshfile'" "`tunefile'" `has_cluster'"')
    local native_cal_status "`r(cal_status)'"
    local native_tune_status "`r(tune_status)'"
    di as text "SPUR `test' statistic " as result %8.4f scalar(`statistic') ///
        as text "  p-value " as result %8.5f scalar(`pvalue')
    local alldir = `info'[1,2]
    local power = `info'[1,3]
    local adv = `info'[1,4]
    _spatial_spur advisory, q(`q') nrep(`nrep') alldir(`alldir') power(`power') testname("SPUR `test'") flags(`adv')
    _spatial_spur loadmat, matrix(`meshmat') file("`meshfile'") ///
        colnames("c_norm c_phys achieved_avc exceedance_count p exact_limit cv01 cv05 cv10")
    capture confirm matrix `meshmat'
    if !_rc return matrix mesh = `meshmat'
    _spatial_spur loadmat, matrix(`tunemat') file("`tunefile'") ///
        colnames("strength power")
    capture confirm matrix `tunemat'
    if !_rc return matrix tuning_evaluations = `tunemat'
    if !missing(`info'[1,9]) return scalar worst_mesh_index = `info'[1,9]
    return scalar p = scalar(`pvalue')
    return scalar teststat = scalar(`statistic')
    return scalar ha_param = scalar(`alternative')
    return matrix cv = `critical'
    foreach field in tied:1 all_directions:2 best_tuning_power:3 reference_tuning_power:3 ///
        advisory_flags:4 exceedance_count:5 reject_01:6 reject_05:7 reject_10:8 {
        gettoken key col : field, parse(":")
        return scalar `key' = `info'[1,`=substr("`col'", 2, .)']
    }
    return scalar n_obs = `n'
    return scalar n_sites = `n_sites'
    return scalar q = `q'
    return scalar nrep = `nrep'
    return scalar tuning_draws = cond(`nrep_tune' > 0, `nrep_tune', cond(`"`drawfile'"' != "" & `"`tunefile'"' == "", `nrep', 100000))
    if `"`drawfile'"' == "" return scalar seed = `seed'
    if "`cluster'" != "" return local spatial_cluster "`cluster'"
    return local test "`test'"
    return local normalization "sample diameter"
    return local statistic_normalization "unit_trace"
    return local coordinate_units = cond(`ll', "meters", "coordinate units")
    return local calibration_status "`native_cal_status'"
    return local tuning_status "`native_tune_status'"
    _return restore `metadata'
    return add
end
