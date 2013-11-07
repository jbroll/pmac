
    #set ledStalk [starbase_select [starbase_read T $::src/data/led-stalk.tab] { x y }]
    set ledStalk {}


    proc abs-inc { setup axis pos type } {
	switch $type {
	 Abs { return $pos }
	 Inc { return [expr [set ::${setup}::${axis}Pos] + $pos] }
	}
    }

    proc exclude-zone { x0 y0 x1 y1 poly } {
	if { [math::geometry::polylinesIntersect [list [list $x0 $y0] [list $x1 $y1]] $poly] } {
	    error "wfs moves through led stalk zone!!" 
	}
    }

    shim wfsX { where { wait wait } { type Abs } } {
	bino-Ok?

	switch $where {
	 home {
	    if { !$::bino::wfsYHomed || $::bino::wfsYActual > 2 } {
			 set ::bino::wfsXHomeToPLimit 0
	    } else     { set ::bino::wfsXHomeToPLimit 1 }
	 }
	 default { if { !$::bino::wfsYHomed } { error "cannot move wfsX : wfsY not homed" } }
	}

	exclude-zone $::bino::wfsXPos               $::bino::wfsYPos	\
	        [abs-inc bino wfsX $where $type] $::bino::wfsYPos $::ledStalk 

	shim:next wfsX $where $wait $type
    }

    shim wfsY { where { wait wait } { type Abs }  } {
	bino-Ok?

	switch $where {
	 home {
	    if { !$::bino::wfsXHomed || $::bino::wfsXActual > 2 } {
			 set ::bino::wfsYHomeToPLimit 0
	    } else     { set ::bino::wfsYHomeToPLimit 1 }
	 }
	 default { if { !$::bino::wfsXHomed } { error "cannot move wfsY : wfsX not homed" } }
	}

	exclude-zone $::bino::wfsXPos      $::bino::wfsYPos		\
		     $::bino::wfsXPos [abs-inc bino wfsY $where $type] $::ledStalk 

	shim:next wfsY $where $wait $type
    }

    shim wfs { x y { wait wait } { type Abs } } {
	bino-Ok?

	exclude-zone $::bino::wfsXPos             $::bino::wfsYPos \
	            [abs-inc bino wfsX $x $type] [abs-inc bino wfsY $y $type] $::ledStalk 

	shim:next wfs $x $y $wait $type
    }
