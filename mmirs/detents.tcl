 

proc ::detents { Start finis list } {
        if { $Start == $finis } { return 0 }

	set dir [circle-dir $Start $finis]

	set start [lsearch -sorted -real $list $Start]	; # convert to list positions
	set finis [lsearch -sorted -real $list $finis]
	set llist [llength $list]

	if { $start == -1 } {
	    set start [lsearch -sorted -bisect -real $list $Start]
	    if { $dir == -1 } { incr start 1 }
	}

	if { $finis == -1 } {
	    error "Requested end position is not a detent : $finis"
	}

	if { $start < $finis && $dir ==  1 
	  || $start > $finis && $dir == -1 } {
	    return [expr $finis - $start]
	}
	if { $start < $finis && $dir == -1 } {
	    return [expr -($start) - ($llist - $finis)]
	}
	if { $start > $finis && $dir ==  1 } {
	    return [expr   $finis  + ($llist - $start)]
	}

	error "Detent count case not handled?? start $start end $finis dir $dir"
}

