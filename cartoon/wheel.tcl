

proc rt { r t } {
    set DEG2RAD [expr {4*atan(1)*2/360}]

    set x [expr cos($t*$DEG2RAD) * $r]
    set y [expr sin($t*$DEG2RAD) * $r]

    return [list $x $y]
}

set ::ActiveColors { yellow grey }

proc wheel { c w x y r rot s map shapes color tab } {
    set DEG2RAD [expr {4*atan(1)*2/360}]

    starbase_read T $tab

    csys $c $x $y $w -rot $rot -scale { 1 1 } {
	oval $c 0 0 200 200 -outline $s:${w}OLop@ActiveColors,black -rot $s:${w}Actual,0 {
	    txti $c 0 0 $s:${w}Name,unk

	    starbase_foreachrow T -colvars {
		try {
		    foreach { shape sx sy } [dict get $shapes [string range [string map $map $NAME] 0 3]] { break }
		} on error message {
		    continue
		}

		foreach { x y } [rt $r $WHEEL] break

		$shape $c $x $y $sx $sy -rot [expr atan2($x,$y)/$DEG2RAD] -fill [lindex $color $row-1] -outline black
		txti $c {*}[rt [expr $r] $WHEEL] $s:${w}Name$row,$NAME
	    }
	}
    }
}
