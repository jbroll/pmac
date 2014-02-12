
namespace eval pmac {
    variable Programs {}
    variable AllowSet 1

    namespace eval ::preprocess {}

    namespace export {[a-z]*}

    proc programs   { args } { lappend ::preprocess::Programs {*}$args }
    proc axisvar    { code } { append ::PMACAxisVariables   $code }
    proc globvar    { code } { append ::PMACGlobalVariables $code }
    proc preconfig  { code } { append ::PreConfigBody       $code }
    proc postconfig { code } { append ::PostConfigBody      $code }

    proc axes { setup def } {
	set ::setup [string tolower $setup]
	set ::preprocess::$setup $def
    }

    proc abort { cs } {
	pmac:command $::PMAC "&[preprocess::${cs}CSNumber]A"
	
	catch { rename [set ::${cs}Handler] {} }
	set ::${cs}Handler {}
    }

    proc update { setup List Scan after } {
	if { [catch {
	    if { $::exit } { exit 1 }


	    set n     300
	    set first 0
	    while { $first < [llength $List] } {
		set scan [string range $Scan $first [expr $first + $n-1]]
		set list       [lrange $List $first [expr $first + $n-1]]

		set ::pmac::AllowSet 0
		pmac:mapmem $::PMAC [expr (0x3500+$first)*4] [expr min($n, [llength $list])*4] $scan $list
		set ::pmac::AllowSet 1

		incr first $n

		if { $::exit } { exit }
	    }
	} reply] } { puts $reply }

	set ::pmac::AllowSet 1


	after $after [list ::pmac::update setup $List $Scan $after]
    }

    proc setvalue { name addr bits var { indx {} } { op w } } {

	if { !$::pmac::AllowSet } {

	    # AllowSet is 0 so this is called from updateVar
	    #
	    if { $bits ne {} } {	# If there are bit definitions set them.
		upvar $var value
		if { [set ${name}Prev] != $value } {
		    foreach {  variable bit } $bits {
			set ::$variable [expr ($value >> $bit) & 1]
		    }

		    set ${name}Prev $value
		}
	    }
	    return
	}

	upvar $var value
	switch $op {
	    w {
		pmac:command $::PMAC "$addr=$value"
	    }
	    r { 
		if { ![info exists ::PMAC_DRAM($addr)] } {
			set $name [pmac:command $::PMAC "$addr" { \r "" \006 "" } ]
		    if { $value eq "" } {
		    }
		}
	    }
	}
    }

    proc home { setup cs axis } {
	set number  [preprocess::${cs}${axis}CNumber]

	set ::${setup}::${cs}Timeout    120
	set ::${setup}::${cs}Done         0
	set ::${setup}::${cs}${axis}Homed 0

	pmac:flush   $::PMAC
	

	try {
	    pmac:error [pmac:command $::PMAC "&${number}B[preprocess::Home${cs}${axis}]R"]
	} on error message {
	    if { [set ::${setup}::${cs}Running] } {
		pmac:error [pmac:command $::PMAC "&${number}A"]
	    }
	    set ::${cs}Handler {}
	    set ::${setup}::${cs}Done 1
	    error "$cs : $message"
	}
    }

    proc move { setup cs program args } {
	if { [set ::${cs}Handler] eq {} } { error "no done handler for $cs" }

	try { set number  [preprocess::${cs}CSNumber] } on error message { error "unknow cs? $cs" }
	try { set program [preprocess::$program]      } on error message { error "unknow program? $program" }

	foreach { axis to } $args {
	    try { set cord [preprocess::${axis}Coord] 
	    } on error reply {
		error "unknown axis? $axis"
	    }

	    if { $cord ne $cs } {
		error "axis not in cs : $cs : $axis"
	    }

	    set mmm [expr $to - [set ::${setup}::${axis}Actual]]
	    set sum [expr $mmm * $mmm]

	    set ::${setup}::${axis}Desired $to
	}

	set Movelen [expr sqrt($sum)]

	set Timeout [expr $Movelen / ([set ::${setup}::${axis}FeedRate]*.5) + 20]

	set ::${setup}::${cs}Timeout  $Timeout

	pmac:flush   $::PMAC
	
	set ::${setup}::${cs}Done	0

	try {
	    pmac:error [pmac:command $::PMAC "&${number}B${program}R"]
	} on error message {
	    pmac:error [pmac:command $::PMAC "&${number}A"]
	    set ::${setup}::${cs}Done 1
	    set ::${cs}Handler {}
	    error "$cs : $message"
	}
    }

    proc cs-online  { setup args } {
	set ::Error OK

	foreach cs $args {
	    if { [set ::${setup}::${cs}Busy] } { error "$cs busy" }

	    if { [set ::${cs}Handler] ne {} } {
		error "$cs already has handler: [set ::${cs}Handler]"
	    }
	}

	set delay 0
	foreach cs $args {
	    set ::${setup}::${cs}Error	   0
	    set ::${setup}::${cs}Check	   0
	    set ::${setup}::${cs}Busy	   1

	    set ::${cs}Handler [info coroutine]
	    set ::[set ::${cs}Handler] {}

	    set pmatched 0
	    foreach { axis motor } [preprocess::${cs}Motors] {
		if { ![set ::${setup}::${cs}${axis}AmpEnbl] } {
		    if { !$pmatched } {				# PMatch if not already executed.
			pmac:error [pmac:command $::PMAC "&[preprocess::${cs}CSNumber]PMATCH"]
		    }
		    puts "set ::${setup}::${cs}${axis}AmpEnbl 1 : delay [set ::${setup}::${cs}${axis}AmpDelay]"
		    set ::${setup}::${cs}${axis}AmpEnbl 1
		    set delay [expr max($delay, [set ::${setup}::${cs}${axis}AmpDelay])]
		}
	    }
	}

	puts "after [expr { int($delay*1000) }]"
	after [expr { int($delay*1000) }]

	foreach cs $args {
	    pmac:error [pmac:command $::PMAC "&[preprocess::${cs}CSNumber]A"]
	}
    }

    proc cs-offline  { setup args } {
	foreach cs $args {
	    set ::${setup}::${cs}Check	0
	    set ::${setup}::${cs}Busy	0

	    set ::${cs}Handler {}

	    if { [set ::${setup}::${cs}Running] } {
		pmac:error [pmac:command $::PMAC "&[preprocess::${cs}CSNumber]A"]
	    }
	    foreach { axis motor } [preprocess::${cs}Motors] {
		pmac:error [pmac:command $::PMAC "&[preprocess::${cs}CSNumber]#${motor}K"]
		set ::${setup}::${cs}${axis}AmpEnbl 0
		puts "cs-offline : set ::${setup}::${cs}${axis}Brake [set ::${setup}::${cs}${axis}BrakeHeldState]"
		set ::${setup}::${cs}${axis}Brake [set ::${setup}::${cs}${axis}BrakeHeldState]
	    }
	}
    }

    proc cs-try { setup cslist code { online no } } {
	if { $online eq "no" } { cs-online $setup {*}$cslist }
	try {
	    uplevel $code
	} on error message {
	    puts "Error in :$code: $message"
	    puts $::errorInfo
	    error $message
	} finally {
	    cs-offline $setup {*}$cslist
	}
    }

    proc cs-while-not-done { setup args } {
	while { 1 } {
	    set done 1
	    foreach cs $args {
		if { ![set ::${setup}::${cs}Done] } { set done 0; break }
	    }

	    if { $done } { break }

	    yield
	}
	cs-error? $setup $args
    }

    proc cs-error? { setup cslist } {
	set errors {}

	foreach cs $cslist { 
	    if { [set error [set ::${setup}::${cs}Error]] } {
		lappend errors "$cs : $::ErrorMap($error)"
	    }
	}

	if { $errors ne {} } {
	    error "$errors"
	}
    }

    proc cs-handle-done { setup cName args } {
	if { [set ::${setup}::${cName}LastDone] eq [set ::${setup}::${cName}Done] } { return }

	set  ::${setup}::${cName}LastDone [set ::${setup}::${cName}Done]

	# Not in a co-routine
	# Handler is defined
	# Handler has not just been que'd up.
	#
	if { [info coroutine] eq {} && [info commands [set ::${cName}Handler]] ne {} && [set ::[set ::${cName}Handler]] eq {} } {
	    set ::[set ::${cName}Handler] [after idle "set ::[set ::${cName}Handler] {}; [set ::${cName}Handler]"]
	}
    }

}
