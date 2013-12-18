
# wfs code will call the axis move commands in ../serv/server.tcl, where the 
# instrument check will be done

    set ledStalk [join [starbase_select [starbase_read T $::src/data/led-stalk.tab] { x y }]]

    proc abs-inc { setup axis pos type } {
	switch $type {
	 Abs { return $pos }
	 Inc { return [expr [set ::${setup}::${axis}] + $pos] }
	}
    }

    proc exclude-zone { x0 y0 x1 y1 poly } {
	if { [math::geometry::polylinesIntersect [list $x0 $y0 $x1 $y1] $poly] } {
	    error "wfs moves out of patrol region!!"
	}
    }

    shim wfsX { where { wait wait } { type Abs } } {

	switch $where {
	 home {
             if { !$::bino::wfsYHomed || $::bino::wfsYHomed && $::bino::wfsYActual < 0 } {
                        set ::bino::wfsXHomeToPLimit 0
             } else   { set ::bino::wfsXHomeToPLimit 1 }

	     shim:next wfsX $where $wait $type
	     return
	 }
	 default { if { !$::bino::wfsXHomed } { error "cannot move wfsY : wfsX not homed" } }
	}

	switch $where {
	 home {
	     shim:next wfsX $where $wait $type
	     return
	 }
	}

	foreach { xpos ypos } [transform-apply bino wfs rev [list [abs-inc bino wfsXActual $where $type] $::bino::wfsYActual]] break

	exclude-zone $::bino::wfsXPos $::bino::wfsYPos $xpos $ypos $::ledStalk 

	shim:next wfsX $where $wait $type
    }

    shim wfsY { where { wait wait } { type Abs }  } {

	switch $where {
	 home {
             if { !$::bino::wfsXHomed || $::bino::wfsXHomed && $::bino::wfsXActual > 10 } {
                        set ::bino::wfsYHomeToPLimit 0
             } else   { set ::bino::wfsYHomeToPLimit 1 }

	     shim:next wfsY $where $wait $type
	     return
	 }
	 default { if { !$::bino::wfsXHomed } { error "cannot move wfsY : wfsX not homed" } }
	}

	foreach { xpos ypos } [transform-apply bino wfs rev [list $::bino::wfsXActual [abs-inc bino wfsYActual $where $type]]] break

	exclude-zone $::bino::wfsXPos $::bino::wfsYPos $xpos $ypos $::ledStalk 

	shim:next wfsY $where $wait $type
    }

    shim wfs { x y { wait wait } { type Abs } } {

	exclude-zone $::bino::wfsXPos             $::bino::wfsYPos \
	            [abs-inc bino wfsXPos $x $type] [abs-inc bino wfsYPos $y $type] $::ledStalk 

	puts "shim:next wfs $x $y $wait $type"
	shim:next wfs $x $y $wait $type
    }

    msg_srvcoro PMACBINO wfs-led { where } {

        # general instrument status check:
        if { ![bino-check] } { return }

	switch $where {
	 enter {
	    pmac::cs-try bino wfs {
		wfs 109.000 -105
		wfs 109.000 -135.4
		wfs 104.000 -135.4
	    }
	 }
	 leave {
	    pmac::cs-try bino wfs {
		wfs 104.000 -135.4
		wfs 109.000 -135.4
		wfs 109.000 -105
	    }
	 }
	}
    }
