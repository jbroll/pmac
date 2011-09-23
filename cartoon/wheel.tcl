

proc rt { r t } {
    set DEG2RAD [expr {4*atan(1)*2/360}]

    set x [expr cos($t*$DEG2RAD) * $r]
    set y [expr sin($t*$DEG2RAD) * $r]

    return [list $x $y]
}

proc wheel { c w params tab } {
    set DEG2RAD [expr {4*atan(1)*2/360}]

    set wheelcolor {}

    set default { server {} outline black text 1 map {} color {} }

                                                   dict with default {}
    catch { set dparams [dict get $params Wheel];  dict with dparams {} }
    catch { set wparams [dict get $params    $w];  dict with wparams {} }

    starbase_read T $tab

    csys $c $x $y $w -rot $rotoff -scale { 1 1 } {
	oval $c 0 0 [expr $size*2] [expr $size*2]				\
		-fill $wheelcolor -outline $server:${w}OLop@ActiveColors,black 	\
		-rot $server:${w}Actual,0 -tags $w {
	    set n 0
	    starbase_foreachrow T -colvars {
		if { $NAME ne ".home" } { incr n }

		try {
		    foreach { shape sx sy } [dict get $params shapes [string range [string map $map $NAME] 0 3]] { break }
		} on error message {
		    continue
		}

		foreach { x y } [rt $radius $WHEEL] break

		$shape $c $x $y $sx $sy -rot [expr atan2($x,$y)/$DEG2RAD] -fill [lindex $color $row-1] -outline $outline -tags [list $w.holes $w.$NAME]
		if { $text && $NAME ne "open" } { txti $c {*}[rt [expr $radius] $WHEEL] $server:${w}Name$n,$NAME -font { default 12 } -tags [list $w.labels $w.$NAME] }
	    }
	    txti $c 0 0 $server:${w}Name,unk -font { default 18 bold } -tags $w.current
	}
    }
}

