proc rt { r t } {
    return [list $x $y]
}

array set shapes {
    slit	{ rect 20  5 }
    slot	{ rect 20 20 }
    hole	{ circ 20 20 }

    obox	{ rect 22 22 }
    open	{ circ 22 22 }
}

proc wheel { c w x y r s tab map } {
    starbase_read T $tab

    circ $c $x $y 100 100 -color $s:${w}OLop@ActiveColors,black {
        starbase_foreachrow T -colvals {
	    try {
		foreach { shape sx sy } $::shapes([string range [string map $map $NAME] 0 3]) { break }
	    } on error message {
		continue
	    }

	    foreach { x y } [rt $r $WHEEL] break

	    $shape $c $x $y $sx $sy -rot [expr atan2($x,$y)]
	    txti $c {*}[rt $r $WHEEL] $s:${w}Name$row,$NAME
        }
    }
}
