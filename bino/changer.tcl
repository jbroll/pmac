#!/usr/bin/env tclsh8.5
#

# changer.tcl: generalized class for changer equipment, applying 
# in the case of binospec to mask, filter, and grating changers;
# See mask.tcl, filter.tcl, grating.tcl.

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

    # The methods below operate on the changer

    # current: set the current item to be the one currently deployed.  Used manually only for debugging.

    method current { args } {
	set current {*}$args
	set ::${setup}::$command $current
	my save-state
	set current 
    }

    # select: stow the currently deployed item and deploy the one in the requested slot

    method select  { slot } {
	if { $current eq [lookup-pos $setup [lindex $axes 1] [::lookup $setup [lindex $axes 1] $slot]] } { 
	    puts "null move to $slot on changer $changer"
	    return
	}

	# general instrument check:
	if { ![$setup-check] } { return }

	pmac::cs-try $setup $cslist {
	    my slot    $current

	    my pins	unlock

	    if { $hold } {
		my arm	hold
		my pins	lock
		my arm	select
	    } else {
		my arm	select
		my pins	lock
	    }

	    my slot    $slot
	    set  current  [lookup-pos $setup [lindex $axes 1] [::lookup $setup [lindex $axes 1] $slot]]
	    set ::${setup}::$command $current
	    my save-state

	    if { $hold } { my arm	hold }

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

    # online: bring changer online so can send commands to it, for manual debugging and testing
    # through msg_cmd

    method  online {} { 
	# general instrument check here
	$setup-check
	pmac::cs-online  $setup {*}$cslist 
    }

    # Don't need setup-check in offline
    method offline {} { pmac::cs-offline $setup {*}$cslist }

    method brake { axis onoff } {
	set ${prefix}[string totitle $axis]AxisBrake $onoff
    }

    # pins takes care of moving the pneumatic pins in or out (locking/unlocking)

    method pins     { where } {
	if { [set index [lsearch $pins [set which [set $subpins]]]] < 0 } {
	    switch $which {
		empty { 
		    puts "null pins unlock request on empty slot"
		    return
		}
	        default {
		    error "unknown pins $which for $changer"
		}
	    }
	}
	set   valueLocked [lindex $pins $index+1]

	switch -exact -- $where {
	 lock  {
	    set ${prefix}PinsTimedOut 0

	    set timer [after 3000 [subst { set ${prefix}PinsTimedOut       1	}]]

	    set ${prefix}${which}PinsUnLock 0
	    #set ${prefix}${which}PinsLock   1

	    yield-while { ![set ${prefix}PinsTimedOut] && [set ${prefix}${which}PinsAreUnLocked] != 0 } 	\
		${prefix}${which}PinsAreUnLocked ${prefix}PinsTimedOut

	    yield-while { ![set ${prefix}PinsTimedOut] && [set ${prefix}${which}PinsAreLocked]   != $valueLocked } 	\
		${prefix}${which}PinsAreLocked   ${prefix}PinsTimedOut

	    if { [set ${prefix}PinsTimedOut] } {
		error "pins lock timeout : should be $valueLocked : [set ${prefix}${which}PinsAreLocked]"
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

	    #set ${prefix}${which}PinsLock   0
	    set ${prefix}${which}PinsUnLock 1

	    yield-while { ![set ${prefix}PinsTimedOut] && [set ${prefix}${which}PinsAreUnLocked]  != $valueLocked } 	\
		${prefix}${which}PinsAreUnLocked ${prefix}PinsTimedOut

	    yield-while { ![set ${prefix}PinsTimedOut] && [set ${prefix}${which}PinsAreLocked]    != 0 } 	\
		${prefix}${which}PinsAreUnLocked ${prefix}PinsTimedOut

	    if { [set ${prefix}PinsTimedOut] } {
		error "pins unlock timeout : should be $valueUnLocked : [set ${prefix}${which}PinsAreUnLocked]"
	    } else {
		after cancel $timer
	    }
	 }
	 default { error "changer pins lock|unlock" }
	}
    }

    method arm  { where } {
	my move [lindex $axes 0] $where
    }
    method slot { where } {
	my move [lindex $axes 1] $where
    }

    # $what-check is the axis check

    method move { what where } {
	try { 
	    if { ![$what-check $where] } { return }

	    $what       $where

	} on error message {
	    pmac::cs-offline $setup {*}$cslist
	    error "error moving $what $where : $message"
	}
    }
    method home {} {
	set enga [set [lindex $axes 0]Engage]

	if { $enga } {
	    my slot home
	    my slot empty
	    my arm  home
	} else {
	    my arm  home
	    my slot home
	}
    }
    method write-tags {} {
	set axis [lindex $axes 1]

	set n [set ::${setup}::${axis}NName]
	set x [string range [set ::${setup}::${axis}Slot] 0 3]

	set fp [open /data/mmti/etc/$setup/${axis}_tag.tab w]

	puts $fp "NAME	WHEEL"
	puts $fp "----	-----"
	for { set i 1 } { $i <= $n } { incr i } {
	    if { [string range [set ::${setup}::${axis}Name$i] 0 3] ne $x } {
		set name [set ::${setup}::${axis}Name$i]
		set slot [::lookup $setup $axis $name F 1 0]

		puts $fp "$name	$slot"
	    }
	}

	close $fp

	catch { ::lookup $setup $axis xx }
    }
}
