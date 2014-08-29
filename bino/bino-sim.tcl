
namespace eval bino {}

# FB 950: maskArmLimits Clear was 444.94; set to 441.00 to match maskArm_ref.tab
#
set    ::bino::maskArmLimits(Names)   { MLimBit -1 PLimBit 428 HLimBit 10 ULimBit 280 Load 0 Clear 441.00 }

set   ::bino::maskElevLimits(Names)   { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set  ::bino::filterArmLimits(Names)   { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 Load 0 Clear 427.94 }

set ::bino::filterElevLimits(Names)   { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set  ::bino::grating1ArmLimits(Names) { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 Load 0    Clear 500 }
set ::bino::grating1TiltLimits(Names) { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set ::bino::shutter1LargeBladeLimits(Names)     { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::bino::shutter1SmallBladeLimits(Names)     { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set  ::bino::grating2ArmLimits(Names) { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 Load 0    Clear 500 }
set ::bino::grating2TiltLimits(Names) { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set ::bino::shutter2LargeBladeLimits(Names)     { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::bino::shutter2SmallBladeLimits(Names)     { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set ::bino::guide1XLimits(Names)          { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::bino::guide2XLimits(Names)          { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::bino::guideSXLimits(Names)          { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set ::bino::guide1FocusLimits(Names)      { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::bino::guide2FocusLimits(Names)      { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::bino::guideSFocusLimits(Names)      { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set ::bino::wfsXLimits(Names)             { MLimBit -1 PLimBit 300 HLimBit 0 ULimBit 100 }
set ::bino::wfsYLimits(Names)             { MLimBit -1 PLimBit 300 HLimBit 0 ULimBit 100 }
set ::bino::wfsFocusLimits(Names)         { MLimBit -1 PLimBit 300 HLimBit 0 ULimBit 100 }


proc ::bino::sim-setall { g name indx op } {
    set ::bino::grating${g}AllPinsAreLocked [expr			\
		  [set ::bino::grating${g}slot1PinsAreLocked] *  1	\
		+ [set ::bino::grating${g}slot2PinsAreLocked] *  4	\
		+ [set ::bino::grating${g}slot3PinsAreLocked] * 16	\
		+ [set ::bino::grating${g}slot4PinsAreLocked] * 64]

    set ::bino::grating${g}AllPinsAreUnLocked [expr			\
		  [set ::bino::grating${g}slot1PinsAreUnLocked] *  1	\
		+ [set ::bino::grating${g}slot2PinsAreUnLocked] *  4	\
		+ [set ::bino::grating${g}slot3PinsAreUnLocked] * 16	\
		+ [set ::bino::grating${g}slot4PinsAreUnLocked] * 64]
}

proc ::bino::sim-setpin { slot type name indx op } {
    if { $slot eq "::bino::filter" } {
	# just one pin for filter holder
        set ${slot}PinsAre$type [set ${slot}Pin$type]
    } else {
        set ${slot}PinsAre$type [expr [set ${slot}PinA$type] + [set ${slot}PinB$type] * 2]
    } 
}

# pin locking/unlocking is accomplished entirely in Tcl for simulation; no pretend PMAC
# commands are sent

proc ::bino::sim-setlock { slot pins name indx op } {

	upvar #0 ${slot}PinsLock	  lock
	upvar #0 ${slot}PinsUnLock	unlock

    # Must do this for filter to make sure its *Locked get set correctly

    if { $pins eq {} } {
	set mypins [list ""]
    } else { 
	set mypins $pins
    }

    if { $unlock ne {} && $unlock } {
	foreach pin $mypins {
	    after 100 "set ${slot}Pin${pin}Locked   0"
	    after 500 "set ${slot}Pin${pin}UnLocked 1"
	}
    } else {
	foreach pin $mypins {
	    after 100 "set ${slot}Pin${pin}UnLocked 0"
	    after 500 "set ${slot}Pin${pin}Locked   1"
	}
    }
}

proc setexpr { var expr args } {
    set ::bino::$var [expr $expr]
}

proc grating-track-frame { g args } {
    upvar ::bino::grating${g}ArmName  aname 
    upvar ::bino::grating${g}TiltName tname 

    switch $tname {
     slot1 { set ::bino::grating${g}slot1FrameSense [expr { $aname eq "select" }] }
     slot2 { set ::bino::grating${g}slot2FrameSense [expr { $aname eq "select" }] }
     slot3 { set ::bino::grating${g}slot3FrameSense [expr { $aname eq "select" }] }
     slot4 { set ::bino::grating${g}slot4FrameSense [expr { $aname eq "select" }] }
    }
}

proc check-frame-and-deployed { setup changer arm select args } {

    #DEBUG puts "bino-sim CFAD 0: setup = $setup, changer = $changer, slot = $slot, arm = $arm, select = $select"

    set isGrating 0
    if { ![string compare -nocase -length 7 ${changer} "grating"] } {
        set isGrating 1 
	# FB 1043: for grating, slot needs to be the value of gratingNTiltSlot, not Current
        set slot [set ::${setup}::${select}Slot]
	if { $slot eq {} } { return }
    } else {
	# slot is blank for filter and mask
	set slot {}
    }

    set itemName [set ::${setup}::${select}Name]

    set selName [set ::${setup}::${changer}Selected]
    set aLoad [set ::${setup}::${arm}Load]

    # DEBUG puts "bino-sim CFAD 1:  changer = $changer, slot = $slot, ${select}Name = $itemName, ${changer}Selected = $selName, ${arm}Load = $aLoad"

    # FB 1062: "open" is the changer position formerly known as "empty"; that is, the position where
    # an item cannot be loaded but the arm can enter.  A special frame will not be needed for
    # imaging.
    #
    # ${item}Name != ${changer}Selected means the elevator position is not at the slot from which
    # the current item is deployed. If they are the same, that means FrameSense would be 0 because
    # that item has been withdrawn from the slot. 
    # 
    # For mask and filter, having the elevator at the open position automatically means FrameSense = 0.
    # But for the gratings, each slot has its own FrameSense--so the grating tilt can be pointing to
    # open, and none to all 4 of the other FrameSense's could be true.
    #
    if { $slot ne "open" } {
       set ::${setup}::${changer}${slot}FrameSense                        \
           [expr { $itemName ne $selName	\
	   && $itemName ne {}                              	\
           && ($isGrating || (!$isGrating && $itemName ne "open"))                            \
           && [string range $itemName 0 3] ne "slot" }]
    }

    set ::${setup}::${changer}FrameDeployed             \
        [expr { $aLoad && $selName ne {} }]

    # DEBUG puts "bino-sim CFAD 2:   ${changer}${slot}FrameSense = [set ::${setup}::${changer}${slot}FrameSense], ${changer}FrameDeployed = [set ::${setup}::${changer}FrameDeployed]"
}

proc ::bino::sim-post {} {

    foreach changer { mask filter } {
	#set current [set ::bino::$changer]

	trace add variable ::bino::${changer}ElevName  write [list check-frame-and-deployed bino ${changer} ${changer}Arm ${changer}Elev]
	trace add variable ::bino::${changer}Selected  write [list check-frame-and-deployed bino ${changer} ${changer}Arm ${changer}Elev]
	trace add variable ::bino::${changer}ArmLoad  write [list check-frame-and-deployed bino ${changer} ${changer}Arm ${changer}Elev]

	# BOZO: why don't we need the following:
	#set ::bino::${changer}ElevSlot $current
	#set ::bino::${changer}ElevActual [lookup bino ${changer}Elev $current]

	check-frame-and-deployed bino ${changer} ${changer}Arm ${changer}Elev
    }

    foreach changer { grating1 grating2 } {
	set current [set ::bino::$changer]

	trace add variable ::bino::${changer}TiltName write [list check-frame-and-deployed bino ${changer} ${changer}Arm ${changer}Tilt]
	trace add variable ::bino::${changer}Selected write [list check-frame-and-deployed bino ${changer} ${changer}Arm ${changer}Tilt]
	trace add variable ::bino::${changer}ArmLoad write [list check-frame-and-deployed bino ${changer} ${changer}Arm ${changer}Tilt]
	trace add variable ::bino::${changer} write [list check-frame-and-deployed bino ${changer} ${changer}Arm ${changer}Tilt]

	# BOZO why don't we need to do this too:
	# set ::bino::${changer}TiltSlot $current
	set ::bino::${changer}TiltActual [lookup bino ${changer}Tilt $current]

	# See if slot # is in list of TiltNames--means it is initially an unoccupied slot, so 
	# set that up here.

	foreach slot { 1 2 3 4 } {
	    set emptySlot [lsearch [set ::bino::${changer}TiltNames] slot$slot]
	    set ::bino::${changer}slot${slot}FrameSense [expr { $emptySlot < 0 }]
	}

	# FB 1043: removing since check-frame-and-deployed working
	#
	# trace variable ::bino::${changer}ArmName w "grating-track-frame 1"
    }

    ::bino::sim-update 100

    proc ::mcu { args } {
	puts "bino-sim.tcl mcu called with $args"
	switch $args {
	   ECY { 
		set ::bino::EncoderOK 1 
		return "ECY 1"
		}
	   ECN { 
		set ::bino::EncoderOK 0 
		return "ECN 0"
		}
	}
    }
    proc ::phase-amps { args } {
	puts "bino-sim.tcl phase-amps called with $args"
	# BOZO send commands to ampsbino?
    }
}


proc ::bino::sim-setup {} {
    foreach g { 1 2 } {
	foreach s { 1 2 3 4 } {
	    foreach { l value } { Locked 1 UnLocked 0 } {

		set ::bino::grating${g}slot${s}PinA$l $value
		set ::bino::grating${g}slot${s}PinB$l $value

		trace variable ::bino::grating${g}slot${s}PinA$l w "::bino::sim-setpin ::bino::grating${g}slot${s} $l"
		trace variable ::bino::grating${g}slot${s}PinB$l w "::bino::sim-setpin ::bino::grating${g}slot${s} $l"
	    }

	    set ::bino::grating${g}slot${s}PinsAreLocked 0
	    set ::bino::grating${g}slot${s}PinsAreUnLocked 0

	    # BOZO: need to initialize ::bino::grating${g}slot${s}PinsAreUnLocked?

	    trace variable ::bino::grating${g}slot${s}PinsUnLock    w "::bino::sim-setlock ::bino::grating${g}slot${s} { A B }"
	    trace variable ::bino::grating${g}slot${s}PinsAreLocked w "::bino::sim-setall $g"
	    trace variable ::bino::grating${g}slot${s}PinsAreUnLocked w "::bino::sim-setall $g"

	    set ::bino::grating${g}slot${s}PinsLock   1
	    set ::bino::grating${g}slot${s}PinsUnLock 0

	}
    }

    # BOZO: need to initialize ::bino::maskPinsAreLocked, ::bino::maskPinsAreUnLocked?

    trace variable ::bino::maskPinsUnLock w "::bino::sim-setlock ::bino::mask { A B }"
    foreach { l value } { Locked 1 UnLocked 0 } {
	set ::bino::maskPinA$l $value
	set ::bino::maskPinB$l $value
	trace variable ::bino::maskPinA$l w "::bino::sim-setpin ::bino::mask $l"
	trace variable ::bino::maskPinB$l w "::bino::sim-setpin ::bino::mask $l"
    }

    set ::bino::maskPinsLock     1
    set ::bino::maskPinsUnLock   0

    # BOZO: need to initialize ::bino::filterPinsAreLocked, ::bino::filterPinsAreUnLocked?
    
    trace variable ::bino::filterPinsUnLock w "::bino::sim-setlock ::bino::filter [list {}]"

    foreach { l value } { Locked 1 UnLocked 0 } {
	set ::bino::filterPin$l $value
	trace variable ::bino::filterPin$l w "::bino::sim-setpin ::bino::filter $l"
    }

    set ::bino::filterPinsLock   1
    set ::bino::filterPinsUnLock 0

    set ::bino::grating1FrameDeployed	0
    set ::bino::grating2FrameDeployed 	0
    set ::bino::maskFrameDeployed 	0
    set ::bino::filterFrameDeployed 	0
    set ::bino::Safe2Move 		1
    set ::bino::EncoderOK 		1

    # Added for FB 1004 to make EStop work properly in simulator 
    set ::bino::EStopErrorState 	1

    # Initialize variables that get used as "current" to open, for each changer, for simulation:
    # Do this by removing any .current state files in /data/mmti/etc/bino.
    # BOZO: remove this if change simulator to initialize everything based on .current file
 
    set curpath "/data/mmti/etc/bino"
 
    foreach changer { mask filter grating1 grating2 } { 
        set cfile ${curpath}/${changer}.current
        if {[file exists $cfile]} {
            file delete -force $cfile
        }
    }
}


set ::bino::shutter1clkexposeMode      0
set ::bino::shutter1clkexposing        0
set ::bino::shutter1clktottimer -8388608
set ::bino::shutter1clkexptimer -8388608

set ::bino::shutter1shutterSync  0
set ::bino::shutter1shutterWait  0

set ::bino::shutter2clkexposeMode      0
set ::bino::shutter2clkexposing        0
set ::bino::shutter2clktottimer -8388608
set ::bino::shutter2clkexptimer -8388608

set ::bino::shutter2shutterSync  0
set ::bino::shutter2shutterWait  0


proc update-clk { update setup tag } {
	upvar ::${setup}::${tag}clkexposeMode	exposeMode
	upvar ::${setup}::${tag}clkexptimer	exptimer
	upvar ::${setup}::${tag}clktottimer	tottimer
	upvar ::${setup}::${tag}clkexposing	exposing
	upvar ::${setup}::${tag}clktimeleft	timeleft
	upvar ::${setup}::${tag}clkelapsecs	elapsed

	upvar ::${setup}::${tag}shutterWait	shutterWait
	upvar ::${setup}::${tag}shutterSync	shutterSync

    if { [catch {
	if { [set exptimer [expr $exptimer - ($update * [preprocess::CYCLES_PER_MSEC])]] < -8388608 } {
	    set exptimer -8388608
	}
	if { [set tottimer [expr $tottimer - ($update * [preprocess::CYCLES_PER_MSEC])]] < -8388608 } {
	    set tottimer -8388608
	}
	
	if { $exposing == 1 } {
	    set p2 [expr ($exptimer + 8388607) / [preprocess::CYCLES_PER_MSEC]]

	    if { $p2 < 0 } {
		set timeleft 0
	    } else {
		set timeleft $p2
	    }
	}

	if { $exposeMode >= 1 } {
	    set elapsed [expr { int((8388600 - $tottimer) / [preprocess::CYCLES_PER_MSEC]) }]
	}
    } reply] } { puts $reply }
}

proc ::bino::sim-update { update } {
    update-clk $update bino shutter1
    update-clk $update bino shutter2 

    after $update "::bino::sim-update $update"
}

proc ::bino::LargeBladeAxisPreMove { tag setup cs axis } {
	upvar ::${setup}::${tag}clkexposeMode	exposeMode
	upvar ::${setup}::${tag}clkexptimer	exptimer
	upvar ::${setup}::${tag}clktottimer	tottimer
	upvar ::${setup}::${tag}clkexposing	exposing
	upvar ::${setup}::${tag}clkelapsed	elapsed

	upvar ::${setup}::${tag}shutterWait	shutterWait
	upvar ::${setup}::${tag}shutterSync	shutterSync

    if { $exposeMode > 1 } {
	if { $exposeMode == 3 } {
	    set tottimer   8388600
	    set exposeMode       2
	}

	set exptimer [expr [set ::${setup}::${tag}clktimeleft] * [preprocess::CYCLES_PER_MSEC] - 8388607]
	set exposing 1
    }

    if { $shutterWait } {
	set elapsed [expr int((8388600 - $tottimer + ($exptimer + 8388607)) / [preprocess::CYCLES_PER_MSEC])]
	set exposeMode 1
    }

    set shutterSync 0

    after idle [list ::pmac::sim-servo $setup $cs $axis]
}
proc ::bino::SmallBladeAxisPreMove { tag setup cs axis } {
	upvar ::${setup}::${tag}clkexposeMode	exposeMode
	upvar ::${setup}::${tag}clkexptimer	exptimer
	upvar ::${setup}::${tag}clktottimer	tottimer
	upvar ::${setup}::${tag}clkexposing	exposing
	upvar ::${setup}::${tag}clkelapsed	elapsed
	upvar ::${setup}::${tag}clktimestop	timestop

	upvar ::${setup}::${tag}shutterWait	shutterWait
	upvar ::${setup}::${tag}shutterSync	shutterSync

    while { $shutterSync } { vwait ::${setup}::${tag}shutterSync }
    #yield-while { $shutterSync } ::${setup}::${tag}shutterSync 

    if { $exposeMode > 0 } {
	if { $shutterWait } {
	    while { $exptimer !=  -8388608 } { vwait ::${setup}::${tag}clkexptimer }
	    #yield-while { $exptimer !=  -8388608 } ::${setup}::${tag}clkexptimer 
	    set shutterWait 0

	    set timestop $tottimer
	    set elapsed  [expr int((8388600 - $tottimer) / [preprocess::CYCLES_PER_MSEC])]

	    set exposeMode 1
	}

	if { $exposeMode == 1 } {
	    set exposing   0
	    set exposeMode 0
	}
    }

    after idle [list ::pmac::sim-servo $setup $cs $axis]
}

proc ::bino::shutter1LargeBladeAxisPreMove { args } { LargeBladeAxisPreMove shutter1 {*}$args }
proc ::bino::shutter1SmallBladeAxisPreMove { args } { SmallBladeAxisPreMove shutter1 {*}$args }
proc ::bino::shutter2LargeBladeAxisPreMove { args } { LargeBladeAxisPreMove shutter2 {*}$args }
proc ::bino::shutter2SmallBladeAxisPreMove { args } { SmallBladeAxisPreMove shutter2 {*}$args }

