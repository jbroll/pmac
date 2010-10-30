
    proc ::updatepair { wheel wheels args } {
	foreach { w1 w2 } $wheels break

	set x [set ::mmirs::${w1}WheelName],[set ::mmirs::${w2}WheelName]

	set x [string map  { open,mos openmos ,open {} ,slit {} ,mos {} open, {} } $x]

	set ::mmirs::${wheel}Name $x
    }

    proc ::updatebusy { wheel wheels args } {
	foreach { w1 w2 } $wheels break

	if { [set ::mmirs::${w1}Busy] || [set ::mmirs::${w2}Busy] } {
	    set ::mmirs::${wheel}Busy 1
	} else {
	    set ::mmirs::${wheel}Busy 0
	}
    }

    proc ::updatehome { wheel wheels args } {
	foreach { w1 w2 } $wheels break

	if { [set ::mmirs::${w1}Homed] && [set ::mmirs::${w2}Homed] } {
	    set ::mmirs::${wheel}Homed 1
	} else {
	    set ::mmirs::${wheel}Homed 0
	}
    }

proc wheelpair { setup server name wheels } {
	set list {}
	foreach wheel $wheels {
	    set i 0
	     set List {}
	    foreach item [lookup-list mmirs ${wheel}Wheel name X] {
		incr i
		if { [string index $item 0] eq "." } { continue }

		switch -regexp [set slit [lookup mmirs ${wheel}Wheel $item R 1]] {
		 {^[1-9]+pixel$} {
		    set ::mmirs::${wheel}WheelNameS$i ${slit}-short
		    set ::mmirs::${wheel}WheelNameL$i ${slit}-long

		    lappend List [list ${item}-short ::mmirs::${wheel}WheelNameS$i]
		    lappend List [list ${item}-long  ::mmirs::${wheel}WheelNameL$i]
		 } 
		 default {
		    lappend List [list $item ::mmirs::${wheel}WheelName$i]
		 }
		}
	    }

	    lappend list {*}$List
	    trace variable ::mmirs::${wheel}WheelName w "::updatepair $name [list $wheels]"
	    trace variable ::mmirs::${wheel}Busy      w "::updatebusy $name [list $wheels]"
	    trace variable ::mmirs::${wheel}Homed     w "::updatehome $name [list $wheels]"
	}
	set list [lsort -index 0 -uniq $list]

	msg_publish PMACMMIRS ${name}NName ::mmirs::${name}NName 
	msg_publish PMACMMIRS ${name}Name  ::mmirs::${name}Name 
	msg_publish PMACMMIRS ${name}Busy  ::mmirs::${name}Busy 
	msg_publish PMACMMIRS ${name}Homed ::mmirs::${name}Homed 

	set n [set ::mmirs::${name}NName [llength $list]]

	set i 0
	foreach item $list {
	    foreach { value variable } $item break

	    incr i
	    msg_publish PMACMMIRS ${name}Name$i $variable
	}

	updatepair $name $wheels
	updatebusy $name $wheels
	updatehome $name $wheels
    }
