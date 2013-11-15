

proc rt { r t } {
    set DEG2RAD [expr {4*atan(1)*2/360}]

    set x [expr cos($t*$DEG2RAD) * $r]
    set y [expr sin($t*$DEG2RAD) * $r]

    return [list $x $y]
}

proc wheel { w params tab } {
    set DEG2RAD [expr {4*atan(1)*2/360}]

    set default { server {} outline black text 1 map {} wheelcolor {} color {}
        wheelwidth 1 holewidth 1
        wheelfont  { deafult 18 bold } holefont { default 12 } }

                                                   dict with default {}
    catch { set dparams [dict get $params Wheel];  dict with dparams {} }
    catch { set wparams [dict get $params    $w];  dict with wparams {} }

    starbase_read T $tab

    csys $x $y $w -rot $rotoff -scale { 1 1 } {
	oval 0 0 [expr $size*2] [expr $size*2]					\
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

		$shape $x $y $sx $sy -rot [expr atan2($x,$y)/$DEG2RAD] 		\
			-fill [lindex $color $row-1] -outline $outline		\
			-width $holewidth -tags [list $w.holes $w.$NAME]
		if { $text && $NAME ne "open" } {
		    text {*}[rt [expr $radius] $WHEEL] $server:${w}Name$n,$NAME	\
			-font $holefont -tags [list $w.labels $w.$NAME] }
	    }
	    text 0 0 $server:${w}Name,unk -font $wheelfont -fill $server:${w}Homed@LabelColors, -tags $w.current

	}
	text 0 0 "$w\nNot Homed" -font $holefont -fill $server:${w}Homed@HomedColors,red
    }
}
