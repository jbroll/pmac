#!/usr/bin/env tclsh8.5
#

package require TclOO

oo::class create changer {
	variable dash setup     cslist    prefix	  	\
		 current   changer   command   stateFile 	\
		 hold	  null 					\
		 state axes pins subpins 

    constructor { setupName changerName stateName args } {
	    array set options {
		-subpins { null { {} 1 } }
		-axes    { Arm Elev }
		-hold    0
	    }
	    array set options $args

	    set dash	  { - - }
	    set cslist    {}
	    set prefix	  {}
	    set null      {}
	    set current   empty

	set setup     $setupName
	set changer   $changerName
	set prefix    ::${setup}::$changerName
	set command   [namespace tail $changerName]

	set pins    [lindex $options(-subpins) 1]
	set subpins [lindex $options(-subpins) 0]
	set axes    $options(-axes)
	set hold    $options(-hold)

	set cslist    {}
	foreach axis $axes {
	    lappend cslist [preprocess::${axis}Coord]
	}
	set cslist [lsort -uniq $cslist]

	set stateFile $stateName
	my read-state
    }
    method current { args } {
	set current {*}$args
	set ::${setup}::$command $current
	my save-state
	set current 
    }
    method select  { slot } {
	pmac::cs-try $setup $cslist {
	    my slot    $current

	    my pins	unlock

	    if { $hold } {
		puts HOLD
		my arm	hold
		puts LOCK
		my pins	lock
		puts select
		my arm	select
		puts DONE
	    } else {
		my arm	select
		my pins	lock
	    }

	    puts HERE


	    my slot    $slot
	    puts HERE0
	    set  current  $slot
	    set ::${setup}::$command $current
	    puts HERE1
	    my save-state
	    puts HERE2

	    if { $hold } { my arm	hold }

	    puts HERE3
	    my pins	unlock
	    my arm	operate
	    my pins	lock
	    my offline
	}
    }
    method save-state { } {
	starbase_hdrset state current $current

	starbase_write state $stateFile
    }

    method read-state { } {
	starbase_read  state $stateFile

	set current [starbase_hdrget state current]
	set ::${setup}::$command $current
    } 
    method  online {} { pmac::cs-online  $setup {*}$cslist }
    method offline {} { pmac::cs-offline $setup {*}$cslist }

    method brake { axis onoff } {
	set ${prefix}[string totitle $axis]AxisBrake $onoff
    }
    method pins     { where } {
	if { [set index [lsearch $pins [set which [set $subpins]]]] < 0 } {
	    switch $which {
		empty { return } 
	        default {
			error "unknown pins $which for $changer"
		}
	    }
	}
	set value [lindex $pins $index+1]

	switch -exact -- $where {
	 lock  {
	    set ${prefix}PinsTimedOut 0

	    set timer [after 3000 [subst {
		set ${prefix}PinsTimedOut       1	
		set ${prefix}${which}PinsAreUnLocked 1
		set ${prefix}${which}PinsAreLocked   0
	    }]]

	    set ${prefix}${which}PinsUnLock 0
	    set ${prefix}${which}PinsLock   1

	    while { ![set ${prefix}PinsTimedOut] && [set ${prefix}${which}PinsAreUnLocked]           } {
		vwait ${prefix}${which}PinsAreUnLocked
	    }
	    while { ![set ${prefix}PinsTimedOut] && [set ${prefix}${which}PinsAreLocked]  != $value } {
		vwait ${prefix}${which}PinsAreLocked 
	    }

	    if { [set ${prefix}PinsTimedOut] } {
		error "pins lock timeout"
	    } else {
		after cancel $timer
	    }
	 }
	 unlock {
	    set ${prefix}PinsTimedOut 0

	    set timer [after 3000 [subst {
		set ${prefix}PinsTimedOut       1	
		set ${prefix}${which}PinsAreUnLocked 0
		set ${prefix}${which}PinsAreLocked   1
	    }]]

	    set ${prefix}${which}PinsLock  0
	    set ${prefix}${which}PinsUnLock 1

	    while { ![set ${prefix}PinsTimedOut] && [set ${prefix}${which}PinsAreUnLocked] != $value } {
		vwait ${prefix}${which}PinsAreUnLocked
	    }

	    if { [set ${prefix}PinsTimedOut] } {
		error "pins unlock timeout"
	    } else {
		after cancel $timer
	    }
	 }
	}
    }

    method arm  { where } {
	my move [lindex $axes 0] $where
    }
    method slot { where } {
	my move [lindex $axes 1] $where
    }

    method move { what where } {
	try { 
	    if { ![$what-check $where] } { return }
	    $what       $where
	} on error message {
	    pmac::cs-offline $setup {*}$cslist
	    error $message
	}
    }
    method home {} {
	set enga [lindex $axes 0]Engage]

	if { $enga } {
	    my slot home
	    my slot empty
	    my arm  home
	} else {
	    my arm  home
	    my slot home
	}
    }
}
