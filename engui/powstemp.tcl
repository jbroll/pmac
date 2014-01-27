
source /data/mmti/src/msg/msg.tcl
source dict.tcl

source dict.tcl

proc color-scale { name } {
    lassign $::ColorScale($name) color mins maxs

    foreach min $mins {
	lassign $min mincolor min

	if { [set $name] < $min } {
	    set color $mincolor 
	    break
	}
    }
    [set ::w$name] configure -background $color
}

proc powsbino-init1 { name } {
    foreach { cmd opts } [msg_cmd POWSBINO "config $name"] {
	switch $cmd {
	 checkrange {
	    switch { [dict get? $opts command] != {} } {
		set cmd [dict get? $opts command]
		set min [dict get? $opts min]
		set max [dict get? $opts max]

		lappend mins $min MinColor$cmd
		lappend maxs $max MaxColor$cmd
	    }
	 }
	}
    }

    set ColorScale($name) [list green $mins $maxs]
}

proc powsbino-init {} {
    foreach name ::powsbinoTemps {
	powsbino-init1 $name
    }
}


msg_client POWSBINO powsbino-init

proc powsbino-temp { name } {

    if { [msg_isup POWSBINO] } {
	powsbino-init1 $name
    }
    msg_subscribe POWSBINO $name $name "color-scale $name"

    return "= ::w$name $name"
}

puts [powsbino-temp MCEATempPMAC]
