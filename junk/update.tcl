
	proc publishVars { } {
		variable PSERV

	    set n     20
	    set first 0
	    set Names [array names ::PMAC_VARS]

	    while { $first < [llength $Names] } {
		    set names [lrange $Names $first [expr $first + $n-1]]

		set vars {}
		set pmac {}
		foreach { name } $names {
		    variable $name
		    set place [lindex $::PMAC_VARS($name) 0]

		    lappend vars $name
		    lappend pmac $place
		}
		foreach $vars [pmac:command $::PMAC $pmac] {}

		foreach { name } $names {
		    set place [lindex $::PMAC_VARS($name) 0]

		    msg_publish $PSERV $name ::[namespace current]::$name \
				    "::pmac::setValue $place"
		}

		incr first $n
	    }

		# And the AtoD list of power variables
		msg_publish $PSERV AtoDMap   ::AtoDMap
		msg_publish $PSERV AtoDList  ::AtoDList
		msg_publish $PSERV AtoDScale ::AtoDScale
	}

	proc updateVars { after } {

	#    puts "Update [expr [clock milliseconds] / 1000.0]"

	    if { [catch {
		if { $::exit } { exit 1 }

		::pmac::toggleSet 0

		set n     300
		set first 0
		while { $first < [llength $::PMAC_LIST] } {
		    set scan [string range $::PMAC_SCAN $first [expr $first + $n-1]]
		    set list       [lrange $::PMAC_LIST $first [expr $first + $n-1]]

		    pmac:mapmem $::PMAC [expr (0x3500+$first)*4] [expr $n*4] $scan $list

		    incr first $n

		    if { $::exit } { exit }
		}
	    } reply] } { puts $reply }

	    ::pmac::toggleSet 1

	    after $after [namespace current]::updateVars $after
	}
