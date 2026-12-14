*! Supply an already fitted linear model for SCPC and SVP
program spatial_fit, eclass
    version 16.0
    syntax [if] [in], COEFficients(name) RESiduals(varname numeric) ///
        [WEights(varname numeric) ENDogenous(varlist numeric) INSTRuments(varlist numeric)]
    marksample sample, novarlist
    tempname b rss
    matrix `b' = `coefficients'
    if rowsof(`b') != 1 | (("`endogenous'" == "") != ("`instruments'" == "")) {
        di as error "Supply a coefficient row vector and specify endogenous() and instruments() together"
        exit 198
    }
    local eqs : coleq `b'
    local eqs : list uniq eqs
    if `: word count `eqs'' != 1 {
        di as error "Supply coefficients from a single equation"
        exit 198
    }
    local names : colnames `b'
    local constant _cons
    local x : list names - constant
    local unique : list uniq names
    local excluded : list uniq instruments
    local overlap : list x & instruments
    local first : word count `endogenous'
    local leading : list x & endogenous
    if "`unique'" != "`names'" | "`overlap'" != "" | "`leading'" != "`endogenous'" | ///
        "`excluded'" != "`instruments'" | `first' > `: word count `instruments'' | ///
        (`first' > 0 & "`weights'" != "") {
        di as error "Use distinct columns, enough excluded instruments and unweighted 2SLS"
        exit 198
    }
    local j = 0
    foreach term of local names {
        local ++j
        if "`term'" == "_cons" & `j' == colsof(`b') continue
        local endogenous_term : list term in endogenous
        if "`term'" == "_cons" | (`j' <= `first') != `endogenous_term' {
            di as error "Endogenous regressors must be first and _cons last"
            exit 198
        }
        confirm numeric variable `term', exact
    }

    quietly count if `sample'
    local n = r(N)
    markout `sample' `residuals' `x' `instruments' `weights'
    quietly count if `sample'
    if r(N) != `n' | !r(N) {
        di as error "Specify the exact nonmissing estimation sample with if or in"
        exit 198
    }
    if "`weights'" != "" local wopt weights(`weights')
    _spatial_spur residuals, sample(`sample') post(`residuals') `wopt'
    if r(n) != `n' exit 459
    scalar `rss' = r(rss)
    ereturn post `b', esample(`sample') obs(`n')
    ereturn scalar rss = `rss'
    ereturn local cmd "spatial_fit"
    ereturn local spatial_residuals "`residuals'"
    if "`weights'" != "" {
        ereturn local wtype "aweight"
        ereturn local wexp "=`weights'"
    }
    if `first' {
        ereturn local estimator "2sls"
        ereturn local instd "`endogenous'"
        ereturn local insts "`instruments'"
    }
end
