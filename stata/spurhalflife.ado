*! Spatial half-life confidence set and point-null test
program spurhalflife, rclass sortpreserve
    version 16.0
    syntax varname(numeric) [if] [in], [Q(integer 15) NRep(integer 100000) SEED(real 42) ///
        LEVEL(real 95) H0(string) LATlong NORMdist CLuster(varname) BACKend(string) ///
        NThreads(integer -1) DRAWfile(string)]
    if `level' <= 0 | `level' >= 100 | `q' < 2 | `q' > 100 | `nrep' < 1 {
        di as error "Half-life requires 2 <= q <= 100, positive nrep(), and 0 < level < 100"
        exit 198
    }
    if !inrange(`seed',0,4294967295) | `seed' != floor(`seed') {
        di as error "seed() must be an integer in [0, 2^32 - 1]"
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
    if `q' >= `n_sites' {
        di as error "q() must be smaller than the number of spatial sites"
        exit 198
    }
    local use_file = cond(`"`drawfile'"' == "", "_", `"`drawfile'"')
    local seed_arg = trim(string(`seed', "%15.0f"))
    local ll = "`latlong'" != ""
    local normal = "`normdist'" != ""

    if `"`h0'"' != "" {
        tempname pt_out
        matrix `pt_out' = J(1,9,.)
        _spatial_spur invoke, vars("`coords' `groups' `varlist'") sample(`touse') ///
            command(`"spur_halflife_point `d' `ll' `q' `nrep' `seed_arg' `normal' "`h0'" `level' "`nthreads'" "`use_file'" `pt_out' `has_cluster'"')
        local native_hl_bypass "`r(hl_bypass)'"
        local units = cond(`"`r(dist_units)'"' != "", `"`r(dist_units)'"', cond(`ll', "meters", "input_units"))
        local h0_show = cond(`normal', `pt_out'[1,1], `pt_out'[1,2])
        local disp_u = cond(`normal', "sample diameters", "`units'")
        di as text "Spatial half-life point test (h0 = " %9.4g `h0_show' " `disp_u'): p = " ///
            as result %7.4f `pt_out'[1,5] as text ", accepted = " as result `pt_out'[1,6]
        local col 0
        foreach key in h0_norm h0_phys t0 exceedance_count p accepted max_dist quadrature_panels advisory_flags {
            local ++col
            return scalar `key' = `pt_out'[1,`col']
        }
        return scalar n_obs = `n'
        return scalar n_sites = `n_sites'
        return scalar level = `level'
        return scalar normdist = `normal'
        return scalar q = `q'
        return scalar nrep = `nrep'
        if `"`drawfile'"' == "" return scalar seed = `seed'
        if "`cluster'" != "" return local spatial_cluster "`cluster'"
        return local bypass_reason "`native_hl_bypass'"
        return local distance_units "`units'"
        _return restore `metadata'
        return add
        exit
    }

    tempname lower upper diameter info components count ep_info tracemat bracketmat
    tempfile tracefile bracketfile
    matrix `info' = J(1,3,.)
    matrix `components' = J(65,4,.)
    matrix `ep_info' = J(1,9,.)
    _spatial_spur invoke, vars("`coords' `groups' `varlist'") sample(`touse') ///
        command(`"spur_halflife `d' `ll' `q' `nrep' `seed_arg' `level' "`nthreads'" "`use_file'" `lower' `upper' `diameter' `info' `components' `count' `ep_info' `normal' "`tracefile'" "`bracketfile'" `has_cluster'"')
    local native_hl_status "`r(hl_status)'"
    local units = cond(`"`r(dist_units)'"' != "", `"`r(dist_units)'"', cond(`ll', "meters", "input_units"))
    local count_value = scalar(`count')
    local display_units = cond(`normal', "sample diameters", "`units'")
    di as text "`level'% spatial half-life detected numerical confidence set (`display_units'; status=`native_hl_status')"
    if `count_value' > 0 {
        forvalues i = 1/`count_value' {
            local lbr = cond(`components'[`i',3] == 1, "[", "(")
            local rbr = cond(`components'[`i',4] == 1, "]", ")")
            local right = cond(missing(`components'[`i',2]), "Inf", trim(string(`components'[`i',2], "%12.6g")))
            di as result "`lbr'" %12.6g `components'[`i',1] ", `right'`rbr'"
        }
        tempname closed
        matrix `closed' = `components'[1..`count_value',3..4]
        matrix colnames `closed' = lower_closed upper_closed
        matrix `components' = `components'[1..`count_value',1..2]
        matrix colnames `components' = lower upper
        return matrix component_closed = `closed'
        return matrix components = `components'
    }
    else di as result "Empty confidence set"
    _spatial_spur loadmat, matrix(`tracemat') file("`tracefile'") ///
        colnames("t h_norm h_phys exceedance_count b_draws p accepted stage")
    capture confirm matrix `tracemat'
    if !_rc return matrix trace = `tracemat'
    _spatial_spur loadmat, matrix(`bracketmat') file("`bracketfile'") ///
        colnames("init_t_lo init_t_hi fin_t_lo fin_t_hi h_lo_norm h_hi_norm h_lo_phys h_hi_phys left_accepted bisection_steps")
    capture confirm matrix `bracketmat'
    if !_rc return matrix brackets = `bracketmat'
    local alldir = `info'[1,2]
    local adv = `info'[1,3]
    _spatial_spur advisory, q(`q') nrep(`nrep') level(`level') alldir(`alldir') flags(`adv')
    return scalar ci_l = scalar(`lower')
    return scalar ci_u = scalar(`upper')
    return scalar max_dist = scalar(`diameter')
    return scalar n_components = `count_value'
    return scalar empty = `count_value' == 0
    return scalar unbounded = `count_value' > 0 & missing(scalar(`upper'))
    return scalar tied = `info'[1,1]
    return scalar all_directions = `info'[1,2]
    return scalar advisory_flags = `adv'
    local col 0
    foreach key in exact_zero_evaluated exact_zero_accepted lower_bound_is_zero exact_inf_evaluated exact_inf_accepted upper_bound_is_inf quadrature_panels quadrature_nodes {
        local ++col
        return scalar `key' = `ep_info'[1,`col']
    }
    return scalar n_obs = `n'
    return scalar n_sites = `n_sites'
    return scalar q = `q'
    return scalar nrep = `nrep'
    return scalar level = `level'
    return scalar normdist = `normal'
    if `"`drawfile'"' == "" return scalar seed = `seed'
    if "`cluster'" != "" return local spatial_cluster "`cluster'"
    return local status "`native_hl_status'"
    return local distance_units "`units'"
    return local normalization "sample diameter"
    _return restore `metadata'
    return add
end
