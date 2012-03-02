
    set ledStalk [starbase_select [starbase_read T $::src/data/led-stalk.tab] { x y }]


    proc abs-inc { setup axis pos { type Abs } } {
	switch $type {
	 Abs { return $pos }
	 Inc { reutrn [expr [set ::${setup}::${axis}Pos] + $pos] }
	}
    }

    proc exclude-zone { x0 y0 x1 y1 poly } {
return
	if { [math::geometry::polylinesIntersect [list [list $x0 $y0] [list $x1 $y1]] $poly] } {
	    error "wfs moves through led stalk zone!!" 
	}
    }

    shim wfsX { where args } {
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
	        [abs-inc bino wfsX $where {*}$args] $::bino::wfsYPos $::ledStalk 

	shim:next wfsX $where {*}$args
    }

    shim wfsY { where args } {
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
		     $::bino::wfsXPos [abs-inc bino wfsY $where {*}$args] $::ledStalk 

	shim:next wfsY $where {*}$args
    }

    shim wfs { x y wait type } {
	bino-Ok?

	exclude-zone $::bino::wfsXPos                    $::bino::wfsYPos \
	        [abs-inc bino wfsX $where {*}$args] [abs-inc bino wfsY $where {*}$args] $::ledStalk 

	shim:next wfs $x $y $wait $type
    }
