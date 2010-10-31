
    proc ::updatepair { setup wheel wheels args } {
	foreach { w1 w2 } $wheels break

	set x [set ::${setup}::${w1}WheelName],[set ::${setup}::${w2}WheelName]

	set x [string map  { open,mos openmos ,open {} ,slit {} ,mos {} open, {} } $x]

	set ::${setup}::${wheel}Name $x
    }

    proc ::updatebusy { setup wheel wheels args } {
	foreach { w1 w2 } $wheels break

	if { [set ::${setup}::${w1}Busy] || [set ::${setup}::${w2}Busy] } {
	    set ::${setup}::${wheel}Busy 1
	} else {
	    set ::${setup}::${wheel}Busy 0
	}
    }

    proc ::updatehome { setup wheel wheels args } {
	foreach { w1 w2 } $wheels break

	if { [set ::${setup}::${w1}Homed] && [set ::${setup}::${w2}Homed] } {
	    set ::${setup}::${wheel}Homed 1
	} else {
	    set ::${setup}::${wheel}Homed 0
	}
    }

proc wheelpair { setup server name wheels } {
	set list {}
	foreach wheel $wheels {
	    set i 0
	     set List {}
	    foreach item [lookup-list $setup ${wheel}Wheel name X] {
		incr i
		if { [string index $item 0] eq "." } { continue }

		switch -regexp [set slit [lookup $setup ${wheel}Wheel $item R 1]] {
		 {^[1-9]+pixel$} {
		    set ::${setup}::${wheel}WheelNameS$i ${slit}-short
		    set ::${setup}::${wheel}WheelNameL$i ${slit}-long

		    lappend List [list ${item}-short ::${setup}::${wheel}WheelNameS$i]
		    lappend List [list ${item}-long  ::${setup}::${wheel}WheelNameL$i]
		 } 
		 default {
		    lappend List [list $item ::${setup}::${wheel}WheelName$i]
		 }
		}
	    }

	    lappend list {*}$List
	    trace variable ::${setup}::${wheel}WheelName w "::updatepair $setup $name [list $wheels]"
	    trace variable ::${setup}::${wheel}Busy      w "::updatebusy $setup $name [list $wheels]"
	    trace variable ::${setup}::${wheel}Homed     w "::updatehome $setup $name [list $wheels]"
	}
	set list [lsort -index 0 -uniq $list]

	msg_publish $server ${name}NName ::${setup}::${name}NName 
	msg_publish $server ${name}Name  ::${setup}::${name}Name 
	msg_publish $server ${name}Busy  ::${setup}::${name}Busy 
	msg_publish $server ${name}Homed ::${setup}::${name}Homed 

	set n [set ::${setup}::${name}NName [llength $list]]

	set i 0
	foreach item $list {
	    foreach { value variable } $item break

	    incr i
	    msg_publish $server ${name}Name$i $variable
	}

	updatepair $setup $name $wheels
	updatebusy $setup $name $wheels
	updatehome $setup $name $wheels
    }
