
 proc set-x { pattern { xpattern {} } } {
     rename ::proc ::_proc
     _proc ::proc {name arglist body} [string map [list %pattern $pattern %xpattern [list $xpattern]] {
	 uplevel 1 [list _proc $name $arglist $body]

	if { [string range $name 0 1] ne "::" } {
	    set name [regsub -all {::+} [uplevel 1 { namespace current }]::$name ::]
	}

	foreach pattern %xpattern {
	    if { [string match $pattern $name] } {
		return
	    }
	}
	set trace 0
	foreach pattern %xpattern {
	    if { [string match %pattern $name] } {
		set trace 1
		break
	    }
	}

	if { $trace } { 
	 uplevel 1 [list trace add execution $name enter [list ::proc_enter $name]]
	 uplevel 1 [list trace add execution $name leave [list ::proc_leave $name]]
	}
     }]

     _proc ::proc_enter {name command op} {
	 puts "ENTER $command"
     }
     _proc ::proc_leave {name command code result op} {
	 puts "LEAVE $command : $code"
     }
 }

