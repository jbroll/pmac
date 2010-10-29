#!/usr/bin/env tclsh8.5
#
lappend auto_path /data/mmti/tcl

package require Tcl  8.5
package require snit 2.1

package provide changer 1.0

snit::type changer {
	variable dash	{ - - }

	variable setup     none
	variable cslist    {}
	variable prefix	   {}
	variable current   empty
	variable changer   none
	variable command   none
	variable stateFile {}

	variable hold	   0

	variable state -array { }
	variable null  {}

	variable    axes
	variable    pins
	variable subpins

    option -subpins   { null { {} 1 } }
    option -axes    { Arm Elev }
    option -hold    0

    constructor { setupName changerName stateName args } {
	$self configurelist $args

	set setup     $setupName
	set changer   $changerName
	set prefix    ::${setup}::$changerName
	set command   [namespace tail $changerName]


	set pins    [lindex $options(-subpins) 1]
	set subpins [lindex $options(-subpins) 0]
	set axes    $options(-axes)

	set cslist    {}
	foreach axis $axes {
	    lappend cslist [preprocess::${axis}Coord]
	}
	set cslist [lsort -uniq $cslist]

	set stateFile $stateName
	$self read-state
    }
    method current { args } {
	set current {*}$args
	set ::${setup}::$command $current
	$self save-state
	set current 
    }
    method select  { slot } {
	pmac::cs-try bino $cslist {
	    $self slot    $current

	    $self pins	unlock

	    if { $hold } {
		$self arm	hold
		$self pins	lock
		$self arm	select
	    } else {
		$self arm	select
		$self pins	lock
	    }


	    $self slot    $slot
	    set  current  $slot
	    set ::$command $current
	    $self save-state

	    if { $hold } { $self arm	hold }

	    $self pins	unlock
	    $self arm	operate
	    $self pins	lock
	    $self offline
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
		set ${prefix}${which}PinsAreUnLocked 0
		set ${prefix}${which}PinsAreLocked   1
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
		set ${prefix}${which}PinsAreUnLocked 1
		set ${prefix}${which}PinsAreLocked   0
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
	$self move [lindex $axes 0] $where
    }
    method slot { where } {
	$self move [lindex $axes 1] $where
    }

    method move { what where } {
	try { 
	    $what $where
	} on error message {
	    pmac::cs-offline $setup {*}$cslist
	    error $message
	}
    }
    method home {} {
	set enga [lindex $axes 0]Engage]

	if { $enga } {
	    $self slot home
	    $self slot empty
	    $self arm  home
	} else {
	    $self arm  home
	    $self slot home
	}
    }
}
