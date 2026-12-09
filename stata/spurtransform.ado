*! Spatial transformation with staged output variables
program spurtransform, rclass sortpreserve
    version 16.0
    syntax varlist(numeric) [if] [in], PREFIX(name) [TRANSformation(string) RADIUS(string) ///
        CLUSTVAR(varname) LATlong REPLACE SEParately BACKend(string) NThreads(integer -1)]
    local transformation = lower(trim(`"`transformation'"'))
    if "`transformation'" == "" local transformation lbmgls
    if !inlist("`transformation'", "lbmgls", "nn", "iso", "cluster") {
        di as error "Choose lbmgls, nn, iso, or cluster"
        exit 198
    }
    local radius = trim(`"`radius'"')
    if ("`transformation'" == "iso") != ("`radius'" != "") {
        di as error "Supply radius() only for ISO"
        exit 198
    }
    if ("`transformation'" == "cluster") != ("`clustvar'" != "") {
        di as error "Supply clustvar() only for the cluster transform"
        exit 198
    }
    local outputs
    foreach v of local varlist {
        local outputs `outputs' `prefix'`v'
    }
    _spatial_spur validate, outputs("`outputs'") `replace'
    _spatial_spur load, backend(`"`backend'"') nthreads(`nthreads')
    local provider "`r(provider)'"
    local specification "`r(specification)'"
    local profile_id "`r(profile)'"
    local rng_id "`r(rng_id)'"

    local source
    foreach v of local varlist {
        tempvar result
        quietly gen double `result' = .
        local source `source' `result'
    }
    local coords
    local groups
    local d 0
    local ll = "`latlong'" != ""
    local cluster = "`clustvar'" != ""
    tempname rank isolated_count
    if `cluster' {
        tempvar group
        quietly egen long `group' = group(`clustvar')
        local groups `group'
    }
    if "`radius'" == "" local radius -1

    local joint = "`separately'" == ""
    local variables : word count `varlist'
    local passes 1
    local inputs `varlist'
    local results `source'
    if `joint' {
        marksample touse
    }
    else {
        marksample selected, novarlist
        local passes `variables'
        local variables 1
    }
    forvalues i = 1/`passes' {
        if !`joint' {
            local inputs : word `i' of `varlist'
            local results : word `i' of `source'
            tempvar touse
            quietly gen byte `touse' = `selected' & !missing(`inputs')
        }
        if `cluster' {
            quietly replace `touse' = 0 if missing(`groups')
            quietly count if `touse'
            local n_kept = r(N)
            if `n_kept' == 0 {
                di as error "Too few observations in the selected sample"
                exit 2001
            }
        }
        else {
            capture unab coord_vars : s_*
            if !_rc {
                foreach cv of local coord_vars {
                    quietly replace `touse' = 0 if missing(`cv')
                }
            }
            _spatial_spur coords, sample(`touse') `latlong'
            local coords `r(coords)'
            local d = r(d)
            local n_kept = r(n)
        }
        _spatial_spur invoke, vars("`coords' `groups' `inputs' `results'") sample(`touse') ///
            command(`"spur_transform `d' `transformation' `ll' "`radius'" `cluster' `variables' "`nthreads'" `rank' `isolated_count'"')
    }
    local native_dist_units "`r(dist_units)'"
    _spatial_spur commit, outputs("`outputs'") source("`source'") `replace'
    if !missing(scalar(`rank')) return scalar whitening_rank = scalar(`rank')
    return scalar isolated_count = scalar(`isolated_count')
    if `joint' {
        return scalar n_obs = `n_kept'
        return scalar n_excluded = _N - `n_kept'
    }
    return local outputs "`outputs'"
    return local transformation "`transformation'"
    return local distance_units = cond(`"`native_dist_units'"' != "", `"`native_dist_units'"', cond(`ll', "meters", "input_units"))
    return local backend "rust"
    return local specification "`specification'"
    return local profile_id "`profile_id'"
    return local rng_id "`rng_id'"
    return local provider "`provider'"
end
