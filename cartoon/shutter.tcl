
proc wfsx { value } { expr $value*2 }
set ::ShutterColors { yellow black }

proc shutter { c x y s f mega } {
    csys $c $x $y camera -scale $s {
	rect $c 0    0 266 258 -fill blue
	rect $c 0  170  64  28 -fill blue
	rect $c 0 -170  64  28 -fill blue

	poly $c $mega:s,0    0 {
		0    -364
		0    -221
		203  -221
		203  -153
		0    -153
		0     153
		203   153
		203   221
		0     221
		0     288
		387   288
		387  -364
	} -scale 1 -fill $mega:smallBladeOLop@ShutterColors,black

	poly $c $mega:l,0    0 {
		0    -402
		0    -221
		-203 -221
		-203 -153
		0    -153
		0     153
		-203  153
		-203  221
		0     221
		0     403
		-387  403
		-387 -402
	} -scale 1 -fill $mega:largeBladeOLop@ShutterColors,black

	csys $c 460 0 wfs -scale { -1 1 } {
	    rect $c $mega:m!wfsx,0 0 250 250 -fill orange {
		txti $c 0 0 "WFS" -font { times 20 }
	    }
	}
	txti $c -105 0 :expstatus,None -fill red -font [list default $f bold] -anchor sw
    }
}

