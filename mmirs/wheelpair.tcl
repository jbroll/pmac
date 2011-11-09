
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
    proc ::updatenames { setup name variable i args } {
	lset ::${setup}::${name}Names [expr $i-1] [set $variable]
    }
 
proc wheelpair { setup server name wheels { cases {} } } {
    set list {}
    foreach wheel $wheels {
	set i 0
	 set List {}
	foreach item [lookup-list $setup ${wheel}Wheel name X] {
	    incr i
	    if { [string index $item 0] eq "." } { continue }

	    set slot [lookup $setup ${wheel}Wheel $item R 1]

	    if { [string index $slot 0] eq "." } { continue }

	    switch -regexp $slot {
	     {^[1-9]+pixel$} {
		set ::${setup}::${wheel}WheelNameS$i ${slot}-short
		set ::${setup}::${wheel}WheelNameL$i ${slot}-long

		lappend List [list ${item}-short $item ::${setup}::${wheel}WheelNameS$i]
		lappend List [list ${item}-long  $item ::${setup}::${wheel}WheelNameL$i]
	     } 
	     default {
		lappend List [list $slot $item ::${setup}::${wheel}WheelName$i]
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
	foreach { slot value variable } $item break

	incr i
	msg_publish $server ${name}Name$i $variable
	lappend ::${setup}::${name}Names [set $variable]
	trace variable $variable  w "::updatenames $setup $name $variable $i"
    }

    msg_publish $server ${name}Names ::${setup}::${name}Names 

    if { $cases eq {} } {
	set cases [string map [list @name $name @setup $setup @w1 [lindex $wheels 0] @w2 [lindex $wheels 1]] {
	     default {
		if { [lookup-check @setup @w1Wheel $where] } {
		    set pos1 $where
		    set pos2  open
		} elseif { [lookup-check @setup @w2Wheel $where] } {
		    set pos1  open
		    set pos2 $where
		} else {
		    error "Position '$where' not defined for '@name'."
		}
	     }
	}]
    }

    msg_srvcoro $server $name { where } [string map	\
	        [list CASES $cases @name $name @setup $setup @w1 [lindex $wheels 0] @w2 [lindex $wheels 1]] {

	switch -regexp $where {
	 {.*,.*} {
	    set pos1 [lindex [split $where ,] 0]
	    set pos2 [lindex [split $where ,] 1]
	 }
	 home {
	    set pos1 home
	    set pos2 home
	 } 
	 open {
	    set pos1 open
	    set pos2 open
	 } 
	 CASES
	}

	try {
	    set move1 [@w1Wheel-check $pos1]
	    set move2 [@w2Wheel-check $pos2]
	} on error message {
	    lassign [list $pos1 $pos2] pos2 pos1	; # Swap?

	    try { set move1 [@w1Wheel-check $pos1]
	          set move2 [@w2Wheel-check $pos2]
	    } on error ignore {
		error $message
	    }
	}

	if { !$move1 && !$move2 } {
	    return
	}

	set cs {}
	if { $move1 } { lappend cs @w1 }
	if { $move2 } { lappend cs @w2 }

	::pmac::cs-try @setup $cs {
	    if { $move1 } { ::@w1Wheel $pos1 NoWait }
	    if { $move2 } { ::@w2Wheel $pos2 NoWait }

	    ::pmac::cs-while-not-done @setup @w1 @w2
	}
    }]

    updatepair $setup $name $wheels
    updatebusy $setup $name $wheels
    updatehome $setup $name $wheels
}
