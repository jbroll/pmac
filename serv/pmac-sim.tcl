
proc ::pmac::sim-post { setup } {
    namespace eval pmac {
	if { [info proc ::${setup}::sim-post] ne "" } {
	    ::${setup}::sim-post
	}
    }
}

proc ::pmac::yield-until-value { name value } {
    trace add    variable $name write "[info coroutine] ; #"
    while { [set $name] != $value } { yield }
    trace remove variable $name write "[info coroutine] ; #"
}

proc ::pmac::sim-setfid { setup axis name indx op } {
	upvar $name value

	set curr [set ::${setup}::${axis}Limits(Curr)]

	if { [string is double [set fid [lookup-pos $setup ${axis}Limits $value 2]]] } {
	    if { $curr ne {} } {
		set ::${setup}::${axis}$curr 0
		set ::${setup}::${axis}Limits(Curr) {}
	    }
	} else {
	    if { $curr ne $fid } {
		if { $curr ne {} } {
		    set ::${setup}::${axis}$curr 0
		}
		set ::${setup}::${axis}$fid 1
		set ::${setup}::${axis}Limits(Curr) $fid
	    }
	}
}

proc ::pmac::sim-setup-axis { setup cs axis } {
    if { [info exists ::${setup}::${cs}${axis}Limits(Names)] } {
	trace variable ::${setup}::${cs}${axis}Actual w "::pmac::sim-setfid ::${setup} ${cs}$axis"

	set list {}
	foreach { name pos } [set ::${setup}::${cs}${axis}Limits(Names)] {
	    lappend list [list $name $pos]

	    set ::${setup}::${cs}${axis}$name 0
	}
	set ::${setup}::${cs}${axis}Limits(Positions) [lsort -index 1 -real $list]
	set ::${setup}::${cs}${axis}Limits(Curr) {}

	set ::${setup}::${cs}${axis}MLimit 0
	set ::${setup}::${cs}${axis}PLimit 0
	set ::${setup}::${cs}${axis}Moving 0

	foreach bit $list {
	    set ::${setup}::${cs}${axis}$bit 0
	}
    }
}

proc ::pmac::simulate { setup } {
    set ::SIMCLOCK  100

    namespace eval pmac {
	if { [info proc ::${setup}::sim-setup] ne "" } {
	    ::${setup}::sim-setup
	}
	set ::pmac::programs([preprocess::SHA1]) "expr 0x$::PMAC_HASH + 0"

	foreach { cs Axes } [set ::preprocess::[string toupper $setup]] {
	    set number [preprocess::${cs}CSNumber]

	    set ::${setup}::${cs}Running        0
	    set ::${setup}::${cs}BrakeOverride  0

	    set alist {}
	    foreach { Axis Motor } $Axes {
		set ::pmac::programs(&${number}B[::preprocess::Home${cs}${Axis}]R)	\
			"::pmac::sim-home $setup $cs $Axis"

		foreach type { Abs Inc Det Dex Dbl } {
		    catch {
			set ::pmac::programs(&${number}B[::preprocess::MoveAxis${type}${cs}${Axis}]R) \
				"::pmac::sim-move $setup $cs $type $Axis"
		    }
		}
		set ::pmac::programs(&${number}#${Motor}K) "::pmac::sim-kill $setup $cs $Axis"


		lappend alist $Axis

		foreach line [split [preprocess::defaultSettings $cs$Axis] \n] {
		    if { [regexp {.*=(.*) ; *([a-zA-Z0-9]+)} $line -> value name] } {
			set value [string map { %DLR% {$} "DLR#" {$} } $value]
			regexp { *([-0-9.]+).*} $value -> value
			set ::${setup}::${name} $value
		    }
		}
		foreach line [split [preprocess::loadSettings_$cs$Axis] \n] {
		    if { [regexp {.*=(.*) ; *([a-zA-Z0-9]+)} $line -> value name] } {
			set value [string map { %DLR% {$} "DLR#" {$} } $value]
			regexp { *([0-9.]+).*} $value -> value
			set ::${setup}::${name} $value
		    }
		}

		set ::${setup}::${cs}${Axis}InPos    1
		set ::${setup}::${cs}${Axis}FolErr   0
		set ::${setup}::${cs}${Axis}AmpFault 0
		set ::${setup}::${cs}${Axis}AmpEnbl  0
		set ::${setup}::${cs}${Axis}VelZero  1
		set ::${setup}::${cs}${Axis}StopLim  0

		set ::${setup}::${cs}${Axis}PLimBit  1
		set ::${setup}::${cs}${Axis}HLimBit  1
		set ::${setup}::${cs}${Axis}ULimBit  1
		set ::${setup}::${cs}${Axis}MLimBit  1
		set ::${setup}::${cs}${Axis}OLop     1
		set ::${setup}::${cs}${Axis}Brake    0

		set ::${setup}::EStop    		 0

		set ::${setup}::${cs}${Axis}Actual XX

		after idle "if { \$::${setup}::${cs}${Axis}Actual eq {XX} } { set ::${setup}::${cs}${Axis}Actual 0 }"
		after idle "set ::${setup}::${cs}${Axis}Homed  0; set ::${setup}::${cs}${Axis}Homed  1"

		::pmac::sim-setup-axis $setup $cs $Axis

		if { [info proc ::${setup}::sim-setup-axis] ne "" } {
		    ::${setup}::sim-setup-axis $setup $cs $Axis
		}

		if { [preprocess::${cs}${Axis}HasBrake] } {
		    if { [info proc ::preprocess::${cs}${Axis}BrakeAxes] eq {} } {
			# Simple bit controlled brake
			#
			proc ::$cs${Axis}SetBrake { state } [subst { set ::${cs}${Axis}Brake \$state }]
		    } else {
			# Axis position controlled brake
			#
			proc ::$cs${Axis}SetBrake { state } [subst { 
			    if { \$state } { set target Free 
			    } else         { set target Held }

			    [: baxis [::preprocess::${cs}${Axis}BrakeAxes] { 
				set ::${setup}::${cs}${baxis}Desired \[set ::${setup}::${cs}${baxis}\$target]
			    }]
			    ::pmac::sim-move-begin $setup $cs Abs [::preprocess::${cs}${Axis}BrakeAxes]

			    if { \$state } {
				[: baxis [::preprocess::${cs}${Axis}BrakeAxes] { 
				    ::pmac::yield-until-value ::${setup}::${cs}${baxis}ULimBit 1
				    #while { \$::${setup}::${cs}${baxis}ULimBit == 0 } { vwait ::${setup}::${cs}${baxis}ULimBit }
				}]
			    } else {
				[: baxis [::preprocess::${cs}${Axis}BrakeAxes] { 
				    #::pmac::yield-until-value ::${setup}::${cs}${baxis}InPos 1
				    while { \$::${setup}::${cs}${baxis}InPos == 0 } { vwait ::${setup}::${cs}${baxis}InPos }
				}]
			    }
			}]
		    }
		} else {
		    proc ::$cs${Axis}SetBrake { state } {}
		}
	    }
	    foreach type { Abs Inc } {
		catch {
		    set ::pmac::programs(&${number}B[::preprocess::Move${type}${cs}]R) \
			    "::pmac::sim-move $setup $cs $type $alist"
		}
	    }
	    set ::pmac::programs(&${number}A) "::pmac::sim-abort $setup $cs $alist"

	    set ::${setup}::${cs}Busy   0
	    set ::${setup}::${cs}Done   1
	    set ::${setup}::${cs}Error  0
	    set ::${setup}::${cs}InPosition   1

	    set ::${setup}::${cs}SimCallBack {}
	}

	proc ::pmac:connect { pmac }      { puts "Simulating connection to $pmac" }
	proc ::pmac:command { pmac str args } {
	    if { [info exists ::pmac::programs($str)] } {
		#puts "===> $str = $::pmac::programs($str)"
		{*}$::pmac::programs($str)
	    } else {
		#puts ">>>> \"$str\""
	    }
	}

	proc ::pmac::update { setup list scan after } {
	    try {
		if { $::exit } { exit 1 }
		set ::pmac::AllowSet 0

		set ::${setup}::ServoClock  [expr [clock milliseconds] % 999999]
		set ::${setup}::ServoClock2 [expr [clock milliseconds] % 999999]

		foreach { cs Axes } [set ::preprocess::[string toupper $setup]] {
		    foreach { Axis Motor } $Axes {
			if { [preprocess::${cs}${Axis}HasBrake] } {
			    if { ![set ::${setup}::${cs}BrakeOverride] } {
				set ::${setup}::${cs}${Axis}Brake [set ::${setup}::${cs}${Axis}BrakeHeldState]
			    }
			}
		    }
		}
	    } on error message { puts $message }

	    set ::pmac::AllowSet 1
	    after $after [list ::pmac::update $setup $list $scan $after]
	}

	proc ::pmac::sim-home { setup cs axis } {
	    #puts "Homeing $setup $cs $axis"

	    set ::${setup}::${cs}${axis}Desired 50

	    set ::${setup}::${cs}SimCallBack "::pmac::sim-home-callback $setup $cs $axis"
	    ::pmac::sim-move-begin $setup $cs Inc $axis
	}
	proc ::pmac::sim-home-callback { setup cs axis } {
	    after idle "set ::${setup}::${cs}${axis}Actual [set ::${setup}::${cs}${axis}HomeAfter]"

	    set ::${setup}::${cs}${axis}Homed  	1
	    set ::${setup}::${cs}Done   	1
	    set ::${setup}::${cs}InPosition   	1
	}

	proc ::pmac::sim-move-done { setup cs } {
	    #puts "::pmac::sim-move-done $cs"

	    foreach axis [preprocess::${cs}Axes] {
		upvar ::${setup}::${cs}${axis}InPos     	InPos

		if { !$InPos } { return }
	    }

	    #puts "InPos on all axes in $cs"
	    set ::${setup}::${cs}SimCallBack ""

	    foreach axis [preprocess::${cs}Axes] {
		::${cs}${axis}SetBrake [set ::${setup}::${cs}${axis}BrakeSave]
	    }

	    #puts "Set Done on $cs"
	    set ::${setup}::${cs}Done 		1
	    set ::${setup}::${cs}InPosition   	1
	}

	proc ::pmac::sim-move { setup cs type args } {
	    set ::${setup}::${cs}SimCallBack "::pmac::sim-move-done $setup $cs"
	    ::pmac::sim-move-begin $setup $cs $type {*}$args
	}

	proc ::pmac::sim-move-nc { setup cs type args } {
	    set ::${setup}::${cs}SimCallBack ""
	    ::pmac::sim-move-begin $setup $cs $type {*}$args
	}

	proc ::pmac::sim-move-begin { setup cs type args } {
	    foreach axis $args {
		    upvar ::${setup}::${cs}${axis}Actual 	Actual
		    upvar ::${setup}::${cs}${axis}Target	Target
		    upvar ::${setup}::${cs}${axis}Desired	Desired
		    upvar ::${setup}::${cs}${axis}FeedRate	FeedRate
		    upvar ::${setup}::${cs}${axis}Commanded     Commanded
		    upvar ::${setup}::${cs}Running       	Running

		    upvar ::${setup}::${cs}${axis}VelZero   	VelZero
		    upvar ::${setup}::${cs}${axis}InPos     	InPos
		if { $type eq "Inc" } {
		    set Target [expr $Commanded + $Desired]
		} else {
		    set Target $Desired
		}


		set Commanded $Actual

		set VelZero 0
		set InPos   0

		#puts stderr "Start Servo $setup $cs $axis"

		set Running 1

		set ::${setup}::${cs}${axis}BrakeSave [set ::${setup}::${cs}${axis}Brake]
	        ::${cs}${axis}SetBrake [set ::${setup}::${cs}${axis}BrakeFreeState]

                if { [info commands ::preprocess::${cs}${axis}AxisPreMove] ne {} } {
                    after idle [list ::${setup}::${cs}${axis}AxisPreMove $setup $cs $axis]
                } else {
                    after idle [list                  ::pmac::sim-servo  $setup $cs $axis]
                }

	    }
	    set ::${setup}::${cs}InPosition   	0
	}

	proc ::pmac::sim-kill  { setup cs axis } {
	    set ::${setup}::${cs}${axis}OLop    1
	    set ::${setup}::${cs}${axis}AmpEnbl 0

	    after 250 "::${cs}${axis}SetBrake [set ::${setup}::${cs}${axis}BrakeHeldState]"
	}
	proc ::pmac::sim-abort { setup cs args } {
puts stderr "Abort $cs"

	    foreach axis [preprocess::${cs}Axes] {
		set ::${setup}::${cs}${axis}OLop    0

		if { [set ::${setup}::${cs}Running] } {
puts stderr "set ::${setup}::${cs}${axis}Running 0"
		    set ::${setup}::${cs}Running 0

puts stderr "::pmac::sim-servo $setup $cs $axis"
		    ::pmac::sim-servo $setup $cs $axis
		}
	    }
	}
	proc ::pmac::sim-servo { setup cs axis } {
	  try {
	    #puts stderr "Servo $setup $cs $axis"
		    set rotary [::preprocess::${cs}${axis}IsRotary]

		    upvar ::${setup}::${cs}${axis}Actual 	Actual
		    upvar ::${setup}::${cs}${axis}Target	Target
		    upvar ::${setup}::${cs}${axis}Commanded  Commanded

		    upvar ::${setup}::${cs}${axis}OLop	 	  OLop
		    upvar ::${setup}::${cs}${axis}AmpEnbl	Enable
		    upvar ::${setup}::${cs}${axis}VelZero      VelZero
		    upvar ::${setup}::${cs}${axis}InPos          InPos
		    upvar ::${setup}::${cs}Running             Running
		    upvar ::${setup}::${cs}${axis}Moving        Moving
		    upvar ::${setup}::${cs}${axis}FeedRate    FeedRate

		    if { [::preprocess::${cs}${axis}IsRotary] } {
			set dir [circle-dir $Actual $Target]
		    } else {
			set dir [expr { ($Target > $Actual) * 2 - 1 }]
		    }

		    set inc [expr $dir * $FeedRate * $::SIMCLOCK/1000.0]

	    if { $Enable && $Running && !$OLop } {
		set Actual [expr { $rotary ? mod360($Commanded) : $Commanded }]

		if { abs($Actual - $Target) <= abs($inc) 
		 || ( $rotary && ( int(abs($Actual - $Target))%360 <= abs($inc))) } {
		    set Actual [expr { $rotary ? mod360($Target) : $Target }]
		    set Commanded $Actual

		    set VelZero 1
		    set Moving  0
		    set InPos   1

		    #puts "Servo Done on $axis [set ::${setup}::${cs}SimCallBack]"

		    {*}[set ::${setup}::${cs}SimCallBack]

		    return
		}
	    } else {
		if { !$Running } {
		    set VelZero 1
		    set Moving  0

		    set ::${setup}::${cs}Error [preprocess::ErrNotRunning]
		    set ::${setup}::${cs}Done 1

		    return
		}
		if { $OLop } {
		    set VelZero 1
		    set Moving  0

		    set ::${setup}::${cs}Error [preprocess::ErrOpenLoop]
		    set ::${setup}::${cs}Done 1

		    return
		}
		if { abs($Actual - $Commanded) >= $inc*4 } {
		    set Actual $Target
		    set VelZero 1
		    set Moving  0
		    set InPos   1

		    set ::${setup}::${cs}Error [preprocess::ErrFolErr]
		    set ::${setup}::${cs}Done 1

		    return
		}
	    }

	    set Commanded [expr $Commanded + $inc]
	    set Moving  1
	  } on error message {
		puts stderr $message
	  }

	  set ::${setup}::${cs}Servo [after $::SIMCLOCK [list ::pmac::sim-servo $setup $cs $axis]]
	}

	proc ::pmac::setvalue { name addr bits var { indx {} } { op w } } {
	    variable AllowSet 

	    if { $AllowSet } {
		switch $op {
		 w { 
		    set str "$addr=[set $name]"

		    #puts "$name $str"
		    if { [info exists ::pmac::programs($str)] } {
			#puts "===> $str = $::pmac::programs($str)"
			{*}$::pmac::programs($str)
		    }
		 } 
		}
	    }
	}
	proc ::pmac:flush     { args } { }
    }
}
