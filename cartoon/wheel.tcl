

proc rt { r t } {
    set DEG2RAD [expr {4*atan(1)*2/360}]

    set x [expr cos($t*$DEG2RAD) * $r]
    set y [expr sin($t*$DEG2RAD) * $r]

    return [list $x $y]
}

proc wheel { c w params tab } {
    set DEG2RAD [expr {4*atan(1)*2/360}]

    set default { server {} outline black text 1 map {} color {}
	wheelwidth 1 holewidth 1
	wheelfont  { deafult 18 bold } holefont { default 12 } }

                                                   dict with default {}
    catch { set dparams [dict get $params Wheel];  dict with dparams {} }
    catch { set wparams [dict get $params    $w];  dict with wparams {} }

    starbase_read T $tab

    csys $c $x $y $w -rot $rotoff -scale { 1 1 } {

	txti   $c 0 [expr $size/2 * ($rotoff == 180 ? 1 : -1)] "$w\nNot Homed" -font $holefont -fill $server:${w}Homed@HomedColors,red

	oval $c 0 0 [expr $size*2] [expr $size*2] -outline $server:${w}OLop@ActiveColors,black -rot $server:${w}Actual,0 -width $wheelwidth {
	    set n 0
	    starbase_foreachrow T -colvars {
		if { $NAME ne ".home" } { incr n }

		try {
		    foreach { shape sx sy } [dict get $params shapes [string range [string map $map $NAME] 0 3]] { break }
		} on error message {
		    continue
		}

		foreach { x y } [rt $radius $WHEEL] break

		$shape $c $x $y $sx $sy -rot [expr atan2($x,$y)/$DEG2RAD] -fill [lindex $color $row-1] -outline $outline -width $holewidth

		if { $text && $NAME ne "open" } { txti $c {*}[rt [expr $radius] $WHEEL] $server:${w}Name$n,$NAME -font $holefont }
	    }
	    txti $c 0 0 $server:${w}Name,unk -font $wheelfont
	}
    }
}
