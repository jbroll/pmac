
proc ::lookupRemap { setup axis name slot } {
    unset ::${setup}::${axis}(R,[set ::${setup}::${axis}(F,$name)])

    set ::${setup}::${axis}(F,$name) $slot
    set ::${setup}::${axis}(R,$slot) $name
}

proc ::lookupTable { setup axis { Init 0 } { glob * } } {
    array unset ::${setup}::$axis

    set hasbase 0

    foreach table [glob -nocomplain $::env(MMTIETC)/$setup/${axis}_$glob.tab] {
	set base 0

	starbase_read T $table

	set reply {}
	if { [file tail $table] eq "${axis}_ref.tab" || ![catch { starbase_hdrget T Base } reply] } {
	    set base 1
	    set hasbase 1
	}

	puts "Read $table"

	lappend ::${setup}::${axis}(Timestamps) $table [file mtime $table]

	starbase_foreachrow T {
	    if { [starbase_get T $row 1] eq [starbase_get T $row 2] } {
		error "lookupTable: $table : line $row : [starbase_get T $row 1] maps to itself"
	    }

	    set name [starbase_get T $row 1]
	    if { [string index $name 0] eq "." } {
		set nick [string range $name 1 end]
	    } else {
		set nick $name
	    }
	    
	    set ::${setup}::${axis}(F,$nick) [starbase_get T $row 2]
	    set ::${setup}::${axis}(R,[starbase_get T $row 2]) $nick

	    if { $base } {
		lappend ::${setup}::${axis}(Names) [list [starbase_get T $row 1] [starbase_get T $row 2]]
	    }
	    if { [starbase_get T $row 2] ne {} && [string is double [starbase_get T $row 2]] } {
		lappend ::${setup}::${axis}(Positions) [list [starbase_get T $row 1] [starbase_get T $row 2]]
	    }
	}

	unset T
    }

    if { !$hasbase } {
	set ::${setup}::${axis}(Names) {}
	set ::${setup}::${axis}(Positions) {}
    } else {
	set ::${setup}::${axis}(Names)     [lsort -index 1 -real [set ::${setup}::${axis}(Names)]]
	set ::${setup}::${axis}(Positions) [lsort -index 1 -real [set ::${setup}::${axis}(Positions)]]
    }

    set ::${setup}::${axis}NameLast 10000000
    catch { updatename ${setup} {} ${axis} 0.1 } reply;
}

proc ::lookup { setup axis name { direction F } { n 100 } { check 1 } } {
    if {  !$n                          } { return $name }
    if {  [string is double $name]     } { return $name }
    if { ![string compare   $name "-"] } { return [set ::${setup}::${axis}Commanded] }

    if { ![info exists ::${setup}::${axis}(Timestamps)] } {
	error "no symbolic positions for $axis"
    }
    if { $check } {
	foreach { table time } [set ::${setup}::${axis}(Timestamps)] {
	    if { [file mtime $table] > $time } {
		lookupTable $setup $axis
		::pmac::updatenames $setup {} $axis
		break
	    }
	}
    }

    incr n -1

    set pos $name

    if { [string index $name 0] eq "." } {
	set pos [string range $name 1 end]
    }

    if { [catch { set pos [lookup $setup $axis [set ::${setup}::${axis}($direction,[string trim $pos])] $direction $n] }] } {
	if { $direction eq F } {
	    error "$axis has no position named $name"
	}
    }
#    if { [string index $pos 0] eq "." } {
#	set pos [string range $pos 1 end]
#    }

    return $pos
}

proc ::lookup-check { setup axis name } {
    try {
	lookup $setup $axis $name
    } on error mesage {
	return 0
    }

    return 1
}

proc ::lookup-pos { setup axis pos { tol .1 } { type Positions } } {
    try {
	set plist [set ::${setup}::${axis}($type)]
    } on error message {
	return $pos
    }

    set this [lsearch -index 1 -sorted -real -bisect $plist $pos]

    if { $this == -1 } { set this [expr [llength $plist] - 1] }

    if { abs([lindex $plist $this 1] - $pos) < $tol } {
	set pos [lindex $plist $this 0]
    } else {
	set this [expr ($this+1) % [llength $plist]]

	if { abs([lindex $plist $this 1] - $pos) < $tol } {
	    set pos [lindex $plist $this 0]
	}
    }

    if { [string is double $pos] } {
	return ""
    } else {
	return $pos
    }
}

proc ::lookup-list { setup axis what { skip . } } {
    set list {}

    foreach { entry } [set ::${setup}::${axis}(Names)] {
	foreach { name pos } $entry break

	if { [string index $name 0] ne $skip } {
	    lappend list [set $what]
	}
    }

    return $list
}


proc ::pmac::updatenames { setup cs axis args } {
    try {
	set i 0
	set j 0
	set Names {}
	set AxLst {}
	foreach name [lookup-list $setup $cs$axis name X] pos [lookup-list $setup $cs$axis pos X] {
	    incr i
	    set Name [lookup $setup $cs$axis $name R]

	    set ::${setup}::${cs}${axis}Name${i} $Name
	    set ::${setup}::${cs}${axis}Pos${i}  $pos

	    lappend Names $Name

	    if { [string index $name 0] eq "." } { continue }

	    incr j
	    set ::${setup}::${cs}Name${i} $Name
	    set ::${setup}::${cs}Pos${i}  $pos

	    lappend AxLst $Name
	}

	set ::${setup}::${cs}${axis}NName $i
	set ::${setup}::${cs}${axis}Names $Names

	set ::${setup}::${cs}NName $j
	set ::${setup}::${cs}Names $AxLst
    } on error message {
	puts $message
	puts $::errorInfo
    }
}

proc ::lookupTable-check { setup cs axis } {
    if { ![info exists ::${setup}::${cs}${axis}(Timestamps)] } { return } 

    foreach { table time } [set ::${setup}::${cs}${axis}(Timestamps)] {
	if { [file mtime $table] > $time } {
	    lookupTable $setup $cs$axis
	    ::pmac::updatenames $setup $cs $axis
	}
    }

    after 10000 ::lookupTable-check $setup $cs $axis
}

