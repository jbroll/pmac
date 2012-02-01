
proc ::wfsx { value } { expr $value*2 }
set  ::ShutterColors { yellow black }

proc shutter { x y s f mega } {
    csys $x $y camera -scale $s {
	rect 0    0 266 258 -fill blue
	rect 0  170  64  28 -fill blue
	rect 0 -170  64  28 -fill blue

	poly $mega:s,0    0 {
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

	poly $mega:l,0    0 {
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

	csys 460 0 wfs -scale { -1 1 } {
	    rect $mega:m!wfsx,0 0 250 250 -fill orange {
		text 0 0 "WFS" -font { times 20 }
	    }
	}
	text -105 0 :expstatus,Idle -fill red -font [list default $f bold] -anchor sw
	text -200 -100 "Large blade\nNot Homed" -font [list default $f] -fill $mega:homedl@HomedColors,red
	text  200 -100 "Small blade\nNot Homed" -font [list default $f] -fill $mega:homeds@HomedColors,red
    }
}

