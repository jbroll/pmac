#!/usr/bin/env tclsh8.5
#

# changer.tcl: generalized class for changer equipment, applying 
# in the case of binospec to mask, filter, and grating changers;
# See mask.tcl, filter.tcl, grating.tcl and
# http://hopper.si.edu/wiki/mmti/MMTI/Binospec/pmacbino+changers

# FB 1062: "open" is what used to be called "empty"; that is, the 
# position on the changer where an item cannot be loaded but the
# arm can enter.

package require TclOO

source /data/mmti/src/mmtitcl/unix.tcl

oo::class create changer {
	variable dash setup     cslist    prefix	  	\
		 current   changer   command   stateFile 	\
		 hold	  null 					\
		 state axes pins subpins cdict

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
	    set current   open 

	set setup     $setupName
	set changer   $changerName
	set prefix    ::${setup}::$changerName
	set command   [namespace tail $changerName]

	set pins    [lindex $options(-subpins) 1]
	set subpins [lindex $options(-subpins) 0]
	set axes    $options(-axes)

	# The value of hold indicates whether this changer is a grating or not;
	# 1 for grating, 0 for mask/filter

	set hold    $options(-hold)

	puts "changer created: setup = $setup, changer = $changer, prefix = $prefix, command = $command,"
	puts "                 pins = $pins, subpins = $subpins, axes = $axes, hold = $hold"

	set cslist    {}
	foreach axis $axes {
	    lappend cslist [preprocess::${axis}Coord]
	}
	set cslist [lsort -uniq $cslist]

	set stateFile $stateName
	my read-state

	# FB 943: add trace to call checkpinunlock for this changer

	#puts "changer $changerName, subpins $subpins, pins $pins"

	# The "pins" structure, e.g., "slot1 3 slot 2 3" etc. is a list of value pairs, where each pair
	# is the slot name, followed by the AND value of the number of pins locking the slot.  
	# For example, the grating has 2 locking pins per slot, and the AND value
	# of 2 pins that are both 1 is 3.  See grating.tcl instantiation of changer.
	# Similarly, the mask elevator has 2 locking pins on the selected slot, 
	# but no need to specify which slot, so it has pins {} 3.  The filter has 1 locking pin per slot,
	# so its value is pins {} 1.

	# This trace is called before the trace on *PinsUnLock created via msg_publish

	# From the Tcl trace command manual:
	#
	# If there are multiple traces on a variable they are invoked in order of creation, 
	# most-recent first. If one trace returns an error, then no further traces are 
	# invoked for the variable. 

	# slotname will be blank for mask and filter, so this code will work for all changer types.
	# Use [list $slotname] to ensure that "{}" is passed if needed
 
	foreach { slotname numpins } $pins {
	    set ::${setup}::${changer}${slotname}PinsUnLockCache -1
	    trace add variable ::${setup}::${changer}${slotname}PinsUnLock write [list [self] checkpinunlock $slotname]  
	}

        # <changer> and <changer>Selected are PMACBINO variables that give info about the changer
        # object, not about the hardware; so are published here.
        #
        msg_publish PMACBINO ${changer} ::${setup}::${changer}
        msg_publish PMACBINO ${changer}Selected ::${setup}::${changer}Selected

	proc ::${changer}         { args  } { error "cannot move changer axes together" }
	proc ::${changer}-check   { args  } { error "cannot move changer axes together" }

    }

    # The methods below operate on the changer

    # current: set the current item to be the one currently deployed.  
    
    method current { args } {
	set current {*}$args

	# Set the PMAC variable for the changer (mask/filter/grating) to current.  
	# command is the changer name (see constructor above).
	#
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

	# For all changers, we don't need to lock/unlock pins when arm is approaching the open position

	set atopen false

	if { $current == "open" } { 
	    set atopen true
	}

	# general instrument check:
	if { ![$setup-check] } { return }

	# FB 1051: put all this in a catch block so can lock pins if anything goes wrong with
	# the select:

	if { [catch {

	  pmac::cs-try $setup $cslist {

	    my slot    $current

	    if { !$atopen } { my pins	unlock }

	    if { $hold } {
		# This is a grating changer.  A grating changer arm needs to be put 
		# in the hold position, then the pins locked and the
		# arm moved to select, so the grating is always under positive control.
		#
		# FB 1048: arm often gets into select position from load, with pins unlocked.
		# Make sure arm in select position, then lock pins before moving to hold.
		#
		my arm	select
		if { !$atopen } { my pins lock }
		my arm	hold
		my arm	select
	    } else {
		my arm	select
		if { !$atopen } { my pins lock }
	    }

	    my slot    $slot
	    set  current  [lookup-pos $setup [lindex $axes 1] [::lookup $setup [lindex $axes 1] $slot]]
	    set ::${setup}::$command $current
	    my save-state

	    # current has changed:

	    if { $current == "open" } { 
	        set atopen true
	    } else {
		set atopen false
	    }

	    if { $hold } { 
		my arm	hold 
	    }

	    if { !$atopen } { my pins unlock }
	    my arm	load
	    if { !$atopen } { my pins lock }
	    my offline
	  } } reply] } {
	    if { !$atopen } { my pins lock }
	    error "changer select $slot failed: $reply"
	}
    }

    method save-state { } {
	# FB 1050: update the dict with the new current variable
	# and write the whole dict out to the stateFile
	#
	try {
	    # Set any other values here in the dict, if added in future
	    #
	    dict set cdict current "$current"

	    set redirect ">"   ;# overwrite the existing stateFile with the first write

	    foreach key [dict keys $cdict] {
		set dictval [dict get $cdict $key]
		echo "$key $dictval" $redirect $stateFile
	    	set redirect ">>"    ;# so we can append the remaining pairs to the file
	    }
	} on error message {
	    error "error writing to $stateFile: $message"
	}
    }

    method read-state { } {

	try {
	    # FB 1050: read in stateFile and put the contents in dict cdict.
	    # Member cdict is dict for any changer-related name/variable info pairs, 
	    # stored in $stateFile

	    if { [file exists $stateFile] && [file size $stateFile] > 0 } {
		set dictvals [cat $stateFile]
		set cdict [dict create {*}$dictvals]
	 	set key "current"
		if { [dict exists $cdict $key] } {
	            set current [dict get $cdict $key]
		} else {
		    # stateFile does not contain a current value; write warning to log 
		    puts "changer read-state Warning: $stateFile contains no value for current"
	            set current open 
		}
	    } else {
		puts "changer read-state Warning: No $stateFile found or 0-length"
		set current open 
	    }
	    set ::${setup}::$command $current
	} on error message {
	    puts "changer read-state Error: $message"
	    set ::${setup}::$command open 
	}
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
	# FB 1004: do general instrument check:
	if { ![$setup-check] } { return }

	set ${prefix}[string totitle $axis]AxisBrake $onoff
    }

    # pins takes care of moving the pneumatic pins in or out (locking/unlocking)
    # See http://hopper.si.edu/wiki/mmti/MMTI/Binospec/pmacbino+pins+locking+and+unlocking

    # FB 1009: allow slot to be specified, so this can be called from bbx when unlocking
    # pins manually for a specific slot.  Otherwise the current slot is used.
    #
    method pins     { where { slot {} } } {

	# FB 1004: do general instrument check:
	if { ![$setup-check] } { return }

	set index [lsearch $pins [set which [set $subpins]]] 

	puts "changer method pins: where = $where, slot = $slot, subpins = $subpins, which = $which, pins = $pins, index = $index"

	# "which" is the current slot; check it here in case it is open
	if { $index < 0 } {
	    switch $which {
		open { 
		    puts "null pins unlock request on open slot"
		    return
		}
	        default {
		    error "unknown pins $which for $changer"
		}
	    }
	} 

	if { $slot ne {} } {
	    # set which to the specified slot, and reset index for use in finding valueLocked below
	    set which $slot
	    set index [lsearch $pins $which]
	}

	set   valueLocked [lindex $pins $index+1]

	switch -exact -- $where {
	 lock  {
	    set ${prefix}PinsTimedOut 0

	    set ${prefix}${which}PinsUnLock 0
	    #set ${prefix}${which}PinsLock   1

	    set timer [after 3000 [subst { 
		set ${prefix}PinsTimedOut       1	
	    }]]

	    # wait for unlocked switches to go OFF
	    yield-while { ![set ${prefix}PinsTimedOut] && [set ${prefix}${which}PinsAreUnLocked] != 0 } 	\
		${prefix}${which}PinsAreUnLocked ${prefix}PinsTimedOut

	    # wait for locked switches to go ON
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

	    # BOZO: need to decide what to do about the PinsLock state; what is the nominal state
	    #set ${prefix}${which}PinsLock   0
	    set ${prefix}${which}PinsUnLock 1

	    set timer [after 3000 [subst {
		set ${prefix}PinsTimedOut       1	
	    }]]

	    # wait for locked switches to go OFF
	    yield-while { ![set ${prefix}PinsTimedOut] && [set ${prefix}${which}PinsAreLocked]    != 0 } 	\
		${prefix}${which}PinsAreLocked ${prefix}PinsTimedOut

	    # wait for unlocked switches to go ON
	    yield-while { ![set ${prefix}PinsTimedOut] && [set ${prefix}${which}PinsAreUnLocked]  != $valueLocked } 	\
		${prefix}${which}PinsAreUnLocked ${prefix}PinsTimedOut

	    if { [set ${prefix}PinsTimedOut] } {
	 	# restore safe state if we timed out
#	        set ${prefix}${which}PinsLock   1 
	        set ${prefix}${which}PinsUnLock    0

		error "pins unlock timeout : should be $valueLocked : [set ${prefix}${which}PinsAreUnLocked]"
	    } else {
		after cancel $timer
	    }
	    # DEBUG
	 }
	 default { error "changer pins lock|unlock" }
	}
	    # DEBUG
    }

    method arm  { where } {
	my move [lindex $axes 0] $where
    }

    # Here, "slot" is used to refer to moves on the slot selection axis
    #
    method slot { where } {
	my move [lindex $axes 1] $where
    }

    # $what-check is the axis check

    method move { what where } {
	puts  "changer method move: $what to $where"
	try { 
	    if { ![$what-check $where] } { return }

	    puts  "changer method invoking $what $where"
	    $what       $where
	    puts  "changer method past $what $where"

	} on error message {
	    pmac::cs-offline $setup {*}$cslist
	    error "error moving $what $where : $message"
	}
    }

    method home {} {

	# Home both axes of the changer, doing the elevator/tilt first.  
	# Arm must be in Load position (fiducial tripped) to proceed at all.,

	puts "changer method home"
	if { ![$setup-check] } { return }		

	set axis [lindex $axes 0]
	set clear [set ::${setup}::${axis}Clear]	
	set load [set ::${setup}::${axis}Load]	
	set frameDeployed [set ${prefix}FrameDeployed]	

	# FB 1042, 996: always want to home the slotted axis first, so we can then move it 
	# to open before moving the arm to home the arm. This will ensure pins 
	# won't be unlocked with the possible risk of a changer item falling out.

	# Only Load being set means the arm is truly safely out of the way.  It is not safe
	# to move the arm if the arm is in Select (Clear) and the elevator/tilt is not homed, 
	# because the elevator/tilt could possibly be between slots.

	if { $load } {		
	  # Load sensor indicates arm is safely in the deployed position; whether or not it
	  # is holding an item, it is now safe to home the elevator/tilt:

	  if { [catch {

	    pmac::cs-try $setup $cslist {

	      my slot home
	      my slot open 

	      # Don't need to unlock pins for the open slot.  Definitely do not want to unlock pins 
	      # for the grating, as that could unlock them for one of the slots containing an item.
	
	      my arm  home
	    } } reply] } {
	       error "changer home failed: $reply"
	  }
	} else {
	    error "changer home failed: ${axis} not in Load position--cannot home elevator/tilt."
	}
    }

    method write-tags {} {
	set axis [lindex $axes 1]

	set n [set ::${setup}::${axis}NName]
	set x [string range [set ::${setup}::${axis}Slot] 0 3]

	set fp [open /data/mmti/etc/$setup/${axis}_tag.tab w]

	set namesWritten {}		;# FB 1026
	set slotsWritten {}		;# FB 1026

	puts $fp "NAME	Axis"
	puts $fp "----	----"
	for { set i 1 } { $i <= $n } { incr i } {
	    if { [string range [set ::${setup}::${axis}Name$i] 0 3] ne $x } {

		# Only write out names of items to tag file, not unoccupied slots
		#
		set name [set ::${setup}::${axis}Name$i]
		set slot [::lookup $setup $axis $name F 1 0]

		# FB 1026: check for duplicates: neither a name nor a slot should
		# appear more than once in _tag.tab.
		#
                if { $name eq $slot } {
                    error "changer write-tags: $name maps to itself"
                }

		if { [lsearch $namesWritten $name] > -1 || [lsearch $slotsWritten $slot] > -1 } {
		    error "changer write-tags found duplicate $name $slot"
		}

		# No need to write out open to the tag file, since it is not a real slot
		#
		if { $name ne "open" } {
		    puts $fp "$name	$slot"
		    lappend namesWritten $name
		    lappend slotsWritten $name
	        }
	    }
	}

	close $fp

	catch { ::lookup $setup $axis xx }
    }

    # FB 943: added checkpinunlock to do safety checks before allowing pins to unlock.
    # Don't want any masks or gratings to fall out, for example if Binospec is tilted so 
    # that the mask elevator opening was pointed to the floor.

    method checkpinunlock { args } {

	# DEBUG puts "checkpinunlock: args = $args"

	set slotname [lindex $args 0]

	# DEBUG puts "checkpinunlock: slotname = $slotname"
 
	set cUnLockCache [set ::${setup}::${changer}${slotname}PinsUnLockCache]
	set cUnLock [set ::${setup}::${changer}${slotname}PinsUnLock]

	# DEBUG puts "checkpinunlock: cUnLockCache = $cUnLockCache, cUnLock = $cUnLock"

	if { $cUnLockCache == $cUnLock } { return }	; # Only check the pins when the value changes

	# DEBUG puts "calling method checkpinunlock for changer $changer, slotname $slotname..."
	# DEBUG puts "checkpinunlock 1 ::${setup}::${changer}${slotname}PinsUnLock = $cUnLock"

	# This method is used as a trace on *PinsUnLock, so at this point PinsUnLock 
	# has been set to the desired value.
	# If that is 0, exit here since we only care about unlocking.
	#
	if { !$cUnLock } {
	    puts "checkpinunlock returning because locking pins"
	    set ::${setup}::${changer}${slotname}PinsUnLockCache $cUnLock
	    return
	}
 
	set ckError {}

	# To safely unlock the pins, the changer must be in the open position, or the current
	# slot must be unoccupied, OR (the arm must be homed and in the select position)
	#
        if { $hold } {				;# hold=1 means this is a grating
            upvar ::${setup}::${changer}TiltHomed ElevHomed
	} else {
            upvar ::${setup}::${changer}ElevHomed ElevHomed
	}

	if { !$ElevHomed } {
	    # FB 1042/996: for improved safety, don't allow pins to be unlocked if the
	    # elevator/tilt isn't homed and can't know what slot it is at.

	    set ckError "Can't unlock pins if elevator/tilt not homed."		
	} else {

	set fsense [set ::${setup}::${changer}${slotname}FrameSense]

	set ahomed [set ::${setup}::${changer}ArmHomed]
	set aname [set ::${setup}::${changer}ArmName]

	# FrameSense = 0 tells us that the changer is in "open" position (filter and mask), 
	# or that the slot is unoccupied.  For the grating, FrameSense doesn't apply to the open 
	# slot because each slot of the Tilt has its own FrameSense...but you can't unlock
	# pins for the open position.

	# MEGABOZO (FB 996):  ideally we should check if the arm is homed at all here--but we 
	# need to unlock the changer pins in order to home the arm.

	# DEBUG puts "checkpinunlock: fsense = $fsense, ahomed = $ahomed, aname = $aname"

	# FB 1053: need to know the actual location of the tilt for gratings for the check
	# below.
	# 
        if { $hold } {
            upvar ::${setup}::${changer}TiltSlot ElevSlot
        } else {
            upvar ::${setup}::${changer}ElevSlot ElevSlot
        }

	if { $fsense != 0 } {
	    # there's a frame in the slot; check if arm is pressed up against it to hold it in
	    # This is "select" for all 3 changers, and also "hold" for grating (FB 1040)
	    #
	    # FB 1053: for the grating, make sure we aren't trying to unlock the pins on a 
	    # different slot from the one the arm is pressed up at; it could have a grating in it
	    #
	    if { $hold && $ElevSlot != $slotname } {
	        set ckError "Can't unlock pins with frame in ${slotname} and arm not at ${slotname}."
	    } elseif { $ahomed && $aname != "select" && $aname != "hold" } {
	        set ckError "Can't unlock pins with frame in slot ${slotname}: $changer arm position is $aname. Arm position must be select (or hold for grating) to unlock pins."
	    } 
	}
	}

	if { $ckError ne {} } {

	    # Erroring will prevent all subsequent traces on PinsUnLock from being called.  And 
	    # must reset PinsUnLock to 0 first.
	    #
	    set ::${setup}::${changer}${slotname}PinsUnLock 0

	    set cUnLock [set ::${setup}::${changer}${slotname}PinsUnLock]

	    # DEBUG puts "checkpinunlock 2 ::${setup}::${changer}${slotname}PinsUnLock = $cUnLock"

	    puts "$ckError"
	    error "$ckError"
   
	    # BOZO: debug 1009 by catching when error is erroring: 	
	    #if { [catch { error "$ckError" } reply] } { puts $reply }
	}

	# Finally, set the cached value, since we were successful:
	#
	set ::${setup}::${changer}${slotname}PinsUnLockCache $cUnLock

    }
}

