#!/usr/bin/env tclkit8.6
#
# bbx.tcl: Binospec main engineering display

package require Tk

option add *takeFocus 0

source /data/mmti/src/msg/msg.tcl

source /data/mmti/src/mmtitcl/starbase.tcl

source /data/mmti/src/mmtitcl/unix.tcl
source /data/mmti/src/mmtitcl/hint.tcl
source /data/mmti/src/mmtitcl/handy.tcl
source /data/mmti/src/mmtitcl/layout.tcl
source /data/mmti/src/mmtitcl/layout-msg.tcl
source /data/mmti/src/mmtitcl/layout-optmenu.tcl
source /data/mmti/src/mmtitcl/template.tcl

source /data/mmti/src/mmtitcl/trace.tcl

#
#traceproc = *



source dict.tcl

source uuca-gui.tcl

source msgstat.tcl
source tweak.tcl

source axisbox.tcl
source axisampstatus.tcl
source debug.tcl

source estop.tcl
source actions.tcl

source logstail.tcl

source /data/mmti/src/mmtitcl/srvinitinc.tcl

source srvui.tcl    ;# for Start/Stop notebook page

# FB 984: confirm runtime environment is set to bino
#
set inst $::env(inst)
set INST $::env(INST)

if { $inst ne "bino" || $INST ne "BINO" } {
    puts ""
    puts "bbx error: runtime environment not set up for bino (check inst/INST)"
    puts ""
    exit
}

set Safe2MoveColors { red green }
set Safe2MoveActive { pink lightgreen }
set OnOffColors     { red green }

set ibHoming 0   ;# 1 if currently homing Inner Bench axes from Startup page
set lbHoming 0   ;# 1 if currently homing Lower Bench axes from Startup page

set bHomingProgress ""

# Use to make relevant entry fields readonly in layout
#
set RO "-state readonly -readonlybackground white"

# All Inner Bench CS/Axis pairs 
set ibCSAxis { mask Arm mask Elev wfs X wfs Y \
	       guide1 X guide1 Focus guide2 X guide2 Focus \
	       guideS X guideS Focus }

# All Lower Bench CS/Axis pairs 
set lbCSAxis { filter Arm filter Elev \
	       grating1 Arm grating1 Tilt grating2 Arm grating2 Tilt \
	       shutter1Small Blade shutter1Large Blade \
	       shutter2Small Blade shutter2Large Blade }

font create title -size 10 -weight bold

    proc encok { args } {
	#puts "encok called and EncoderOK = $::EncoderOK"
	if { !$::EncoderOK } {
	    $::wEncOK configure -background red
	} else {
	    $::wEncOK configure -background green
	}
    }

    # Set status of homing of Inner Bench axes on Startup Page 
    proc benchHomed { which args } {
	#puts "benchHomed called with $which"

        switch $which {
	  inner {
	    set bHoming $::ibHoming
	    set csAxis $::ibCSAxis
	    upvar #0 ::wIBHomed wbHomed
	  }
	  lower {
	    set bHoming $::lbHoming
	    set csAxis $::lbCSAxis
	    upvar #0 ::wLBHomed wbHomed
	  }
          default {
	    puts "benchHomed: unknown argument $which"
	    return
	  }
	}
	
	# FB 983: don't check for homed-ness if PMACBINO is down

	set pmstat [ set ::PMACBINO(connection) ]

	if { $pmstat != "Up" } {
	    $wbHomed configure -background red 
	    $wbHomed configure -text "PMACBINO $pmstat"
	    return
	}

	if { $bHoming == 1 } {
	    $wbHomed configure -background yellow 
	    $wbHomed configure -text "$::bHomingProgress" ;# Caller will set bHomingProgress msg text appropriately
	    return
	} 

if {0} {
	# Removing this for now, for FB #983 because it seems more confusing than helpful 
	# here. bHoming does not refer to the actual state of the ${cs}${axis}Homed variables, 
	# and really means the last attempt to home failed. The only way bHoming can get reset 
	# is for the user to click Home Inner (or Lower) Bench again.

	elseif { $bHoming == -1 } {
	    # Homing failed
	    $wbHomed configure -background red 
	    $wbHomed configure -text "$which bench homing FAILED"
	    return  
	} 
}
	puts ""

	set bHomed 1

	# Set bHomed 0 if any axis isn't homed:

	foreach { cs axis } $csAxis {
		#puts "benchHomed: ${cs}${axis}Homed: [set ::${cs}${axis}Homed]"
	       	if { ![info exists ::${cs}${axis}Homed] } { set bHomed 0; break }
	       	if { ![set ::${cs}${axis}Homed] } { set bHomed 0; break }
	}

	if { !$bHomed } {
	    $wbHomed configure -background red
	    $wbHomed configure -text "$which bench not homed" 
	} else {
	    $wbHomed configure -background green
	    $wbHomed configure -text "$which bench homed" 
	}

    }

    proc power-up {} {

	# BOZO: error popups?  how to set ::wPowerStat to red if powerup fails?

	$::wPowerStat configure -background yellow

	prText powerup "Starting powsbino..."
	exec srvinit powsbino restart 		; after  4000 "set ::wait 1" ; vwait ::wait
	prText powerup "Starting ampsbino..."
	exec srvinit ampsbino restart

	prText powerup "Turning 24V power on..."
	msg_cmd POWSBINO "system24V   on"
	prText powerup "Turning MCEA power 1 on..."
	msg_cmd POWSBINO "mcea_power1 on"
	prText powerup "Turning MCEA power 2 on..."
	msg_cmd POWSBINO "mcea_power2 on"	; after  25000 "set ::wait 1" ; vwait ::wait

	prText powerup "Turning on power to PMAC..."

	msg_cmd POWSBINO "pwbrs232   on"
	msg_cmd POWSBINO "pwrpmac    on"	; after  3000 "set ::wait 1" ; vwait ::wait

	prText powerup "Starting pmacbino..."
	exec srvinit pmacbino restart 		; after  8000 "set ::wait 1" ; vwait ::wait

	prText powerup "Turning on power control..."
	msg_cmd POWSBINO "pwrcontrol on"	; after  1000 "set ::wait 1" ; vwait ::wait
	prText powerup "Turning on PWB power..."
	msg_cmd POWSBINO "pwrpwb     on" 	; after  1000 "set ::wait 1" ; vwait ::wait
	prText powerup "Turning on PWB reset..."
	msg_cmd POWSBINO "pwbreset   on" 	; after  1000 "set ::wait 1" ; vwait ::wait

	prText powerup "Turning off PWB reset..."
	msg_cmd POWSBINO "pwbreset   off" 	; after 10000 "set ::wait 1" ; vwait ::wait

	prText powerup "Starting ampsbino..."	; after  2000 "set ::wait 1" ; vwait ::wait
	exec srvinit ampsbino restart

	prText powerup "ECY to MCU..."
    
	for { set i 0 } { $i < 3 } { incr i } {
	    if { [mcu ECY] eq "ECY 1" } { break }
	}

	prText powerup "Turning on drive power..."
	msg_cmd POWSBINO "pwrdrive   on"	; after  5000 "set ::wait 1" ; vwait ::wait

	prText powerup "Phasing amplifiers..."
	msg_cmd PMACBINO "phase-amps"

	# Note: don't lock all changer pins here, in order not to mask any dangerous default
	# power up state or electrical issue

	prText powerup "DONE power up"
	$::wPowerStat configure -background green 

    }

    proc power-down {} {

	if { ![msg_isup POWSBINO] && ![msg_isup PMACBINO] } {
	    set ::InfoMsg "Power Down: powsbino and pmacbino are already stopped.  "
	    return
	} else {
	    set ckmsg "Do you really want to power down?"
	    set answer [tk_messageBox -parent . -message "$ckmsg" \
                        -icon question -type yesno ]

            switch -- $answer {
                yes {
		    $::wPowerStat configure -background yellow

		    # FB 1039: lock all changer pins on power down, to leave in safe state
		    #
		    prText powerdown "Locking mask elevator pins ...."
		    setpins mask lock {} 

		    prText powerdown "BOZO Locking filter elevator and grating changer pins ...."
		    #fgpins powerdown lock

		    after 2000

		    prText powerdown "Turn off 24V power..."
		    msg_cmd POWSBINO "system24V   off"
		    prText powerdown "Turning MCEA power 1 off..."
		    msg_cmd POWSBINO "mcea_power1 off"
		    prText powerdown "Turning MCEA power 2 off..."
		    msg_cmd POWSBINO "mcea_power2 off"

		    after 2000

		    prText powerdown "Stop pmacbino..."
		    srvinit pmacbino stop
		    prText powerdown "Stop ampsbino..."
		    srvinit ampsbino stop
		    prText powerdown "Stop powsbino..."
		    srvinit powsbino stop
		    prText powerdown "DONE power down"
		    $::wPowerStat configure -background green 
                    return
                    }
                no {
                    return
                   }
                default     { ;# this might happen if they dismiss the popup
                    return
                   }
            }
	}
    }

    proc homegrp { server grouptag args } { 
	foreach { cs axis } $args {
	    msg_cmd $server "${cs}${axis} home" 120000 $grouptag 
        }
    }

    proc prText { which progressText } {
       # print progress message to log file and status field

        switch $which {
	  inner {
	    upvar #0 ::wIBHomed statusField
	  }
	  lower {
	    upvar #0 ::wLBHomed statusField
	  }
	  chkpowerup -
	  powerup -
	  powerdown {
	    upvar #0 ::wPowerStat statusField
	  }
          default {
	    puts "prText: unknown argument $which"
	    return
	  }
	}

	puts $progressText
	$statusField configure -text "$progressText"
	# This is so benchHomed will know about it in case the status field is overwritten
	# with PMACBINO status
	set ::bHomingProgress $progressText
    }

    proc chkpowerup {} {

	# Read binopowerup.tab (if it exists) and check the criteria to see if the system 
	# is powered up (FB 1013).

	set Table ${::env(MMTIETC)}/${::env(inst)}/binopowerup.tab
	if {![file exist $Table]} {
	    prText chkpowerup "$Table not found"
	    puts "chkpowerup: Power status unknown: no file $Table"
	    return
	} else {

	    starbase_read T $Table

	    set upservers [starbase_hdrget T servers]

	    # This does assume that we have msg_subscribed to everything in binopowerup.tab:
	    #
	    starbase_foreachrow T -colvars {
		if { [set ::$var] != $upvalue } {
	    	    prText chkpowerup "System not powered up: $var != $upvalue"
		    return
		}		
	    }

	    # Check servers after the above check, to avoid possible confusing message about 
	    # server down before statuses on bbx are set 
	    #
	    foreach upserver $upservers {
		if { ![msg_isup $upserver] } {
		    prText chkpowerup "System not powered up: Server $upserver DOWN"
		    return
		}
	    }

	}
	prText chkpowerup "System powered up."
    }

    proc hbErr { which msg { errinfo "" } } {

        # Error handling for inner and lower bench homing:
	# errinfo is just any extra info caller wants to add about the error

        switch $which {
	  inner {
	    upvar #0 ::ibHoming bHoming
	  }
	  lower {
	    upvar #0 ::lbHoming bHoming
	  }
          default {
	    puts "hbErr: unknown argument $which"
	    return
	  }
	}
	set errMsg "home-$which-bench $errinfo error: $msg"
	puts "$errMsg"  ;# so it goes to log
	tk_messageBox -type ok -parent . -message "$errMsg"

	# BOZO restore when there's a fix for FB 1020
	# set bHoming -1 
	benchHomed $which 
	return
    }

    # home-inner-bench:
    # Home all inner bench axes (mask, guide1, guide2, SOG (guideS), wfs); called by Home Inner Bench button
    # See pmac::axes in ../bino/bino.conf
    # 
    proc home-inner-bench {} {

	msg_initgroup PMACBINO IHG1 			;# FB 1003: clear out any old error messages that might not have been waited for:
	msg_initgroup PMACBINO IHG2
	msg_initgroup PMACBINO IMASKARM
	msg_initgroup PMACBINO IWFSY

	chkbino  		;# so don't have to wait for EStop and Safe2Move errors

	# Rules:
	# Must home wfsY before wfsX
	# Must home SOGX (guideSX) before maskArm
	# Can home focuses at the same time as translation axes
	# Can home mask elevator at the same time as anything else except the arm
	#
	set ::bHomingProgress ""
	prText inner "Homing inner bench...."

	set ::ibHoming 1 
	$::wIBHomed configure -background yellow 

	# Lock the mask elevator pins just in case they got left unlocked by a previous 
	# failed attempt to home all, or for any other reason:
	#
	prText inner "  Lock mask elev pins..."

	if { [catch { setpins mask lock {} } reply] } {
	    hbErr inner $reply
	    return
	}

	# Start homing the various axes that take the longest time to home, in the 
	# first group.  For example, Guider 1 X and Guider 2 X have far
	# to travel when homing, but are independent of any other axes.  We wait 
	# until the end of this proc to check for completion of the homes started 
	# in group IHG1.
	#
	# FB 1014: moved all focus stages from last to first group 
	#
	prText inner "  Mask elev pins locked."
	prText inner "  Homing gdr1 X, gdr2 X, all Focus..."

	homegrp PMACBINO IHG1 guide1 X guide2 X guideS Focus guide1 Focus guide2 Focus wfs Focus

	# And start wfs Y in its own group since it is slow but we don't want to wait for it in IHG1:
	# (FB 1019)
	#
	prText inner "  Homing wfsY..."
	homegrp PMACBINO IWFSY wfs Y

	# Start next group: SOGX, mask Elev:
	#
	prText inner "  Homing mask Elev, SOG X..." 

	homegrp PMACBINO IHG2 mask Elev guideS X

	# wait for wfsY to be done (FB 1019):
	#
	if { [catch { msg_waitgroup PMACBINO IWFSY } reply] } {

	    # BOZO (FB 1020): Need to Kill PMAC action as this will return before IHG1 and IGH2 is waited for.
	    # AND NEED TO DEAL WITH THIS FOR ALL THE ERRORS THAT CAN OCCUR BEFORE waitgroup IHG1
	    #
	    hbErr inner $reply IWFSY
	    setpins mask lock {}   ;# leave changer in safe state
	    return
	}

	# Now add wfsX to IHG2, since wfsY is done (FB 1019):
	#
	prText inner "  wfs Y homed."
	prText inner "  Adding wfs X to second home group..." 

	homegrp PMACBINO IHG2 wfs X

	if { [catch { msg_waitgroup PMACBINO IHG2 } reply] } {
	    hbErr inner $reply IHG2
	    setpins mask lock {}  ;# leave changer in safe state
	    return
	}

	# Now move the mask elevator to the open position, to make sure no
	# mask can fall out when the pins are unlocked before homing the 
	# mask arm:
	#
	prText inner "  Mask Elev, SOG X, wfs X homed."
	prText inner "  Move mask elev to Open position..."

        if { [catch { msg_cmd PMACBINO "maskElev open" 50000 } reply] } {
	    hbErr inner $reply
	    return
	}

	# Must first unlock elevator pins to move maskArm
	#
	prText inner "  Mask Elev at open position."
	prText inner "  Unlock mask elev pins..."

	if { [catch { setpins mask unlock {} } reply] } {
	    hbErr inner $reply
	    return
	}
	
	prText inner "  Mask Elev pins unlocked."
	prText inner "  Homing mask Arm..."

	homegrp PMACBINO IMASKARM mask Arm

	if { [catch { msg_waitgroup PMACBINO IMASKARM } reply] } {
	    hbErr inner $reply IMASKARM
	    setpins mask lock {}   ;# leave changer in safe state
	    return
	}

	prText inner "  Mask arm homed."
	prText inner "  Waiting on home gdr1 & 2 X, all Focus..."

	# Finally, check on homing all the axes in homegrp IHG1 above:
	#
	if { [catch { msg_waitgroup PMACBINO IHG1 } reply] } {
	    hbErr inner $reply IHG1
	    setpins mask lock {}   ;# leave changer in safe state
	    return
	}

	prText inner "  gdr1 X, gdr2 X, all Focus homed."

	# And lock the mask elevator pins again to leave changer in safe state:
	#
	prText inner "  Final lock mask elev pins..."

	if { [catch { setpins mask lock {} } reply] } {
	    hbErr inner $reply
	    return
	}
	prText inner "  Mask elev pins locked."
	prText inner "DONE home-inner-bench"
	set ::ibHoming 0 
	benchHomed inner
    }

    # home-lower-bench:
    # Home all lower bench axes; called by Home Lower Bench button
    # BOZO: the name Lower Bench may change

    # Lower bench axes: (see pmac::axes in ../bino/bino.conf)
    # filter		Arm Elev
    # grating1		Arm Tilt
    # grating2		Arm Tilt
    # shutter1Small	Blade
    # shutter1Large	Blade
    # shutter2Small	Blade
    # shutter2Large	Blade

    proc home-lower-bench {} {

	# FB 1003: clear out any old error messages that might not have been waited for:

	msg_initgroup PMACBINO LHG1
	msg_initgroup PMACBINO LHG2

	chkbino   ;# so don't have to wait for EStop and Safe2Move errors

	set ::bHomingProgress ""
	set ::lbHoming 1 
	$::wLBHomed configure -background yellow 
	
	prText lower "Homing lower bench...."

        # Rules: home Arms, Elev/Tilt in separate groups
        # Do shutter Small Blades with Arms, Large Blades with Elev/Tilt as 
        # (BOZO) not sure if they can physically collide when homing (14 Jan 2014)

	# Lock the filter and grating elevator pins just in case they got left unlocked by 
	# a previous failed attempt to home all:
	#
	prText lower "  Locking filter elevator and grating changer pins...."

	fgpins lower lock

	prText lower "  Filter elevator and grating changer pins locked."
    	        	        
	# First group: Elev, Tilt, and shutter<n>Large Blades
	#
	prText lower "  Homing filter Elev, grating 1&2 Tilt, shutter 1&2 Large Blade..."

	homegrp PMACBINO LHG1 filter Elev grating1 Tilt grating2 Tilt shutter1Large Blade shutter2Large Blade

	if { [catch { msg_waitgroup PMACBINO LHG1 } reply] } {
	    hbErr lower $reply LHG1
	    fgpins lower lock
	    return
	}

	prText lower "  filter Elev, grating 1&2 Tilt, shutter 1&2 Large Blade homed."

	# Now move the filter and grating changers to their open positions, to make sure no
	# filter or grating can fall out when the pins are unlocked before homing the 
	# filter and grating arms:

	prText lower "  Moving filter elevator to open position..."
        if { [catch { msg_cmd PMACBINO "filterElev open" 50000 } reply] } {
	    hbErr lower $reply 
	    fgpins lower lock
	    return
	}

	prText lower "  Filter Elev at open position."

    	foreach g { 1 2 } {
	    prText lower "  Moving grating changer${g} to open position..."
            if { [catch { msg_cmd PMACBINO "grating${g}Tilt open" 50000 } reply] } {
	        hbErr lower $reply 
	        fgpins lower lock
	        return
	    }
	}	

	prText lower "  Grating changers in open position."

	# Second group: Arms and shutter<n>Small Blades

	prText lower "  Unlocking filter elevator and grating pins...."

	fgpins lower unlock

	prText lower "  Filter elevator and grating changer pins unlocked."

	prText lower "  Homing filter Arm, grating 1&2 Arm, shutter 1&2 Small Blade..."

	homegrp PMACBINO LHG2 filter Arm grating1 Arm grating2 Arm shutter1Small Blade shutter2Small Blade

	if { [catch { msg_waitgroup PMACBINO LHG2 } reply] } {
	    hbErr lower $reply LHG2
	    fgpins lower lock
	    return
	}
       
	prText lower "  Filter Arm, grating 1&2 Arm, shutter 1&2 Small Blade homed."

	# And lock the filter and grating changer pins since we are done homing everything:
	prText lower "  Final lock filter elevator and grating changer pins ...."

	fgpins lower lock

	prText lower "  Filter elevator and grating changer pins locked."

	prText lower "DONE home-lower-bench"
	set ::lbHoming 0 
	benchHomed lower
    }

    proc fgpins { which where } {

        # Lock or unlock all filter and grating pins (FB 985)
	# 
	set eText {}

	if { [catch { setpins filter $where {} } reply] } {
	    set eText "fgpins setpins filter error: $reply"
	    prText $which "$eText"
	    error "$eText"
	}

	#prText $which "  Filter elevator pins ${where}ed."

    	foreach g { 1 2 } {
	    foreach slot { 1 2 3 4 } {
		if { [catch { setpins grating$g $where $slot } reply] } {
	    	    set eText "fgpins: setpins grating$g $where $slot error: $reply"
	    	    prText $which "$eText"
	    	    error "$eText"
	        }
	    }
	}

	#prText $which "  Grating changer pins ${where}ed."

    }

set ::LIVE {}

# BOZO how does this get called when set value in GUI?  Should it call chkbino?
# Why is it called from msg_subscribe?

proc setWFSLED { args } {
    msg_set PMACBINO WFSLED $::WFSLED
}


proc wfs-small { args } { chkbino; msg_set PMACBINO WFSRetract  1 }
proc wfs-large { args } { chkbino; msg_set PMACBINO WFSRetract -1 }

proc reconnect {} {
    foreach item $::LIVE {
	msg_cmd PMACBINO "live add $item"
    }
}

msg_client PMACBINO reconnect

set ::env(UUCABINO) $::env(UUCASERVBINO)
msg_client UUCABINO

msg_subscribe PMACBINO EStopErrorState	EStopErrorState	
msg_subscribe PMACBINO EStop EStop

proc chkbino {} {

# FB 1008: Basic proc to check EStop and Safe2Move and error out 
# instead of doing nothing and mystifying the user.  Don't need
# to call this before any of the *-changer commands as those do the check.

    set errMsg {}

    if { $::EStop == $::EStopErrorState } {
	set errMsg "EStop is pressed"
    } 

    if { !$::Safe2Move } {
	set errMsg "Safe2Move not set? "
    } 

    if { $errMsg != {} } {
	error "$errMsg"
    } 

}

layout.register msg_stat -positional 3

set fslots "[: s [iota 0 9] { slot$s }] open"
set mslots "[: s [iota 0 9] { slot$s }] open"
set gslots "[: s [iota 1 4] { slot$s }] open"

# setpins uses the changer command to lock/unlock pins instead of  
# msg_set PMACBINO ${type}PinsUnLock  1 (or 0) as in proc pins below.
# This also needs to be done for the simulator to work.
# The pins take "real" time to move, so the simulator won't set the 
# Are(Un)Locked value until after a second or so after the Pins(Un)Lock value 
# is sent.  This is simulating the real hardware which takes time to 
# move and is the reason that there is all the "yield-while" code in 
# the changer pins method.  The changer pins method knows how to wait 
# properly for the pins to arrive in the desired position.

# See also http://hopper.si.edu/wiki/mmti/MMTI/Binospec/pmacbino+pins+locking+and+unlocking

proc setpins { type where which args } {

    chkbino

    #msg_set PMACBINO ${type}PinsUnLock  1

    if { $which eq {} } {
	set slotarg {}
    } else {
	set slotarg slot${which}
    }

    switch $where {
	unlock -
	lock {
	    # Possible BOZO: this needs a timeout of at least 8000 if it gets called
	    # while other PMAC commands are happening...
	    # It also occasionally seems to timeout for the gratings in the simulator...
    	    #msg_cmd PMACBINO "${type}-changer pins $where" 7000
	    if { [catch { msg_cmd PMACBINO "${type}-changer pins $where [list $slotarg]" 60000 } reply] } {
		error "bbx setpins: $reply"
	    }
	}
	default {
	    error "bbx setpins: unknown argument where $where"
	}
    }
}

# Use the direct variable to unlock/lock grating pins for a slot.
# No longer used as of FB 1009 fix, but retained just in case it's needed again.
#
proc pins { g where which args } {

    # Note we manipulate locking and unlocking only with the PinsUnLock variable

    puts "BOZO: calling proc pins in bbx; should use setpins?  See FB 1009"
   
    # FB 1008: call chkbino to warn user about EStop and Safe2Move
    chkbino

    switch $where {
	unlock {
	    #msg_set PMACBINO grating${g}slot${which}PinsLock    0
	    msg_set PMACBINO grating${g}slot${which}PinsUnLock  1
	}
	lock {
	    #msg_set PMACBINO grating${g}slot${which}PinsLock    1
	    msg_set PMACBINO grating${g}slot${which}PinsUnLock  0
	}
    }
}


# These commands are invoked by the "Current" button for the mask, filter, and gratings 
# sections of the display. They change what mask/filter/grating is believed to be in the 
# deployment area.  The "current" command does not cause any motion to occur, but affects
# the select command, and is called at the end of the select command.
# It would not ordinarily be invoked outside of the select command.  But it is 
# available for manual use here by engineering, for example, for the case where you 
# take a mask out of one slot and move it to another slot.

# See http://hopper.si.edu/wiki/mmti/MMTI/Binospec/pmacbino+changers for more details

proc slot-g { g args } { if { $::MsgSetting eq {} } { msg_cmd PMACBINO "grating$g-changer current [set ::grating$g]" } }
proc slot-m { args }   { if { $::MsgSetting eq {} } { msg_cmd PMACBINO "     mask-changer current [set ::mask]"      } }
proc slot-f { args }   { if { $::MsgSetting eq {} } { msg_cmd PMACBINO "   filter-changer current [set ::filter]"    } }

proc grhome  { g args } { chkbino; msg_cmd PMACBINO "grating$g-changer home"             180000 }

# FB 1042: procs to home all axes of equipment, called by Home buttons for each

# home mask or filter changer
#
proc mfhome  { which args } { chkbino; msg_cmd PMACBINO "${which}-changer home"             180000 }

# home Large and Small Blades of shutter 1 or 2; do Large before Small, following sequence in
# home-lower-bench
#
proc shutterhome { which args } {

    chkbino

    if { [catch { msg_cmd PMACBINO "shutter${which}LargeBlade home" 120000 } reply] } {
	error "shutterhome Large Blade failed: $reply"
    }

    if { [catch { msg_cmd PMACBINO "shutter${which}SmallBlade home" 120000 } reply] } {
	error "shutterhome Small Blade failed: $reply"
    }

}

# home SOG : X and Focus
#
proc soghome { args } { 
    chkbino

    # BOZO: could X and Focus be done together in a group?  They are done separately in home-inner-bench.

    if { [catch { msg_cmd PMACBINO "guideSX home" 120000 } reply] } {
	error "soghome X failed: $reply"
    }

    if { [catch { msg_cmd PMACBINO "guideSFocus home" 120000 } reply] } {
	error "soghome Focus failed: $reply"
    }

}

# home X, Y, and Focus axes of WFS; must do Y before X
#
proc wfshome { args } {

    chkbino

    # Do Focus in its own group while home Y, then X, as Focus is so slow.

    set grptag IWFSF

    msg_initgroup PMACBINO $grptag

    homegrp PMACBINO $grptag wfs Focus 

    if { [catch { msg_cmd PMACBINO "wfsY home" 120000 } reply] } {
	error "wfshome Y failed: $reply"
    }

    if { [catch { msg_cmd PMACBINO "wfsX home" 120000 } reply] } {
	error "wfshome X failed: $reply"
    }

    if { [catch { msg_waitgroup PMACBINO $grptag } reply] } {
	error "wfshome Focus failed: $reply"
    }

}

# home guider 1 or 2: do X and Focus axes at same time
#
proc gdrhome { which args } { 
    chkbino

    set grptag IGDH${which}

    msg_initgroup PMACBINO $grptag

    homegrp PMACBINO $grptag guide${which} X guide${which} Focus 

    if { [catch { msg_waitgroup PMACBINO $grptag } reply] } {
	error "gdrhome $which failed: $reply"
    }
}

proc slot  { changer slot } {
    switch $slot {
     open { msg_cmd PMACBINO "$changer-changer select     $slot"  90000 }
     default { msg_cmd PMACBINO "$changer-changer select slot$slot"  90000 }
    }
}

set shuttype1  short
set shutwhich1 1
set expose1    1

set shuttype2  short
set shutwhich2 2
set expose2    1

proc shutter-op { s op } {
    switch $op {
	Expose { msg_cmd PMACBINO "shut-open [expr [set ::expose$s]*1000] [set ::shuttype$s] [set ::shutwhich$s]" 60000 }
	Close  { msg_cmd PMACBINO "shut-close  [set ::shutwhich$s]" 60000 }
	Pause  { msg_cmd PMACBINO "shut-pause  [set ::shutwhich$s]" }
	Resume { msg_cmd PMACBINO "shut-resume [set ::shutwhich$s]" }
	Reset  { msg_cmd PMACBINO "shut-reset  [set ::shutwhich$s]" }
	Cover  { msg_cmd PMACBINO "cover       [set ::shutwhich$s]" }
    }
}


layout.define sidebox { g } {
    . -sticky news
    . -entry.width 8


    & @ { }
row {
    . -sticky news
    . -entry.width 8
    & @ { }

    & x x @ "Grating Changer $g" -font title -anchor w - - - - -
    & @ { }
    & row {
    & ! open -command "slot grating$g open" -hint "Move changer to open position" x 
      @ Current optmenu -textvariable grating$g -listvariable gslots -command "slot-g $g" -hint "Slot of grating currently deployed (open is the open position)" - 
    & ! ::g${g}s1s "1" -command "slot grating$g 1" -hint "Deploy grating in this slot" x @ {  Pins A } -hint "Pin A state" ! ::g${g}a1p + -command "setpins grating$g lock 1" -hint "Lock slot 1 pins" 
								! ::g${g}a1m - -command "setpins grating$g unlock 1" -hint "Release slot 1 pins" 
						  	  @ B -hint "Pin B state" @ ::g${g}b1p + -width 3 @ ::g${g}b1m - -width 3 @ { } @ ::g${g}s1sens Sense -hint "Red if grating in current tilt slot; grating${g}slot1FrameSense"
    & ! ::g${g}s2s "2" -command "slot grating$g 2" -hint "Deploy grating in this slot" x @ {  Pins A } -hint "Pin A state" ! ::g${g}a2p + -command "setpins grating$g lock 2" -hint "Lock slot 2 pins"
								! ::g${g}a2m - -command "setpins grating$g unlock 2" -hint "Release slot 2 pins"
							  @ B -hint "Pin B state" @ ::g${g}b2p + -width 3 @ ::g${g}b2m - -width 3 @ { } @ ::g${g}s2sens Sense -hint "Red if grating in current tilt slot; grating${g}slot2FrameSense"
    & ! ::g${g}s3s "3" -command "slot grating$g 3" -hint "Deploy grating in this slot" x @ {  Pins A } -hint "Pin A state" ! ::g${g}a3p + -command "setpins grating$g lock 3" -hint "Lock slot 3 pins"
								! ::g${g}a3m - -command "setpins grating$g unlock 3" -hint "Release slot 3 pins" 
							  @ B -hint "Pin B state" @ ::g${g}b3p + -width 3 @ ::g${g}b3m - -width 3 @ { } @ ::g${g}s3sens Sense -hint "Red if grating in current tilt slot; grating${g}slot3FrameSense"
    & ! ::g${g}s4s "4" -command "slot grating$g 4" -hint "Deploy grating in this slot" x @ {  Pins A } -hint "Pin A state" ! ::g${g}a4p + -command "setpins grating$g lock 4" -hint "Lock slot 4 pins"
								! ::g${g}a4m - -command "setpins grating$g unlock 4" -hint "Release slot 4 pins"
							  @ B -hint "Pin B state" @ ::g${g}b4p + -width 3 @ ::g${g}b4m - -width 3 @ { } @ ::g${g}s4sens Sense -hint "Red if grating in current tilt slot; grating${g}slot4FrameSense" 
} - - - - - - - - - -
    & @ { }
    & row { 
		    . -label.width 8
    		    ! ::g${g}Home "Home  " -command "grhome $g" -hint "Home grating changer $g" @ { } -width 3
		    @ ::g${g}load Loaded -hint "Red if grating arm in load position grating${g}ArmLoad" @ ::g${g}clear Clear -hint "Red if grating arm in select position; grating${g}ArmClear" @ ::g${g}fram Frame -hint "Red if grating deployed; grating${g}FrameDeployed" 
          } - - - - - - - - - -

    & @ { }

} - - - - - - - - - 
row { 
        & @ { }
	& x x @ "Shutter $g" -font title -anchor w - - - 

	. -command.prefix "shutter-op $g"
	  -entry.width 5

	& @ {  }
	& x ! Expose -hint "Start exposure timer and open shutter" = expose$g >> @ sec -hint "Exposure time in seconds" 	@ { } = shutter${g}clktimeleft [subst {$::RO}] >> @ left -hint "Countdown to exposure start"
	& x ! Close -hint "Close shutter when timer finishes"  x		x	. -radiobutton.variable shutwhich$g	* "$g     " -hint "Apply to just this shutter"   * both -hint "Apply to both shutters 1 and 2"
	& x ! Pause -hint "Pause timer and close shutter; do not read detector out"  x		x	. -radiobutton.variable shuttype$g	* short * long
	& x ! Resume -hint "Open shutter and resume timer" ! Reset -hint "Reset shutter blades to ready position"  - ! Cover -hint "Cover guide chips" -
	& x ! Home -command "shutterhome $g" -hint "Home shutter${g} Large and Small Blades" x x

    . -sticky news
    . -entry.width 8
} - - - - - - 

    [axisbox PMACBINO side$g	\
		grating${g} 	 [list grating${g}Arm    Arm ]	\
		grating${g}	 [list grating${g}Tilt   Tilt]	\
		shutter${g}Small [list shutter${g}SmallBlade Small]	\
		shutter${g}Large [list shutter${g}LargeBlade Large] ]
}

layout.define guiderbox { g } {
    . -sticky news
    . -entry.width 5

    [axisbox PMACBINO guide$g					\
		guide${g} 	[list guide${g}X     X   ]	\
		guide${g}F	[list guide${g}Focus Focus  ]]
}


# FB 995: Filter changer has only 1 pin, and it isn't called pin A. So
# only show pin B label for mask, and call Pins A just "Pin" for filter.
# FB 1031: Filter has 6 slots, not 4, so we need to show 4 and 5

# BOZO: -hint doesn't seem to work with layout's command prefix, that's why it 
# is repeated for the slot buttons.

layout.define frchanger { type prefix } {
    row {
	. -command.prefix "slot $type" -hint "Deploy mask or filter in this slot"

	  ! 0 -hint "Deploy item in this slot" ! open -hint "Move changer to open position" - @ Current       optmenu -textvariable $type -listvariable ${prefix}slots -command "slot-$prefix" -hint "Slot of mask or filter currently deployed (open for none)"  - - - -
	& ! 1 -hint "Deploy item in this slot" ! 2 -hint "Deploy item in this slot" ! 3 -hint "Deploy item in this slot"   [? { $type eq "mask" } { @ { Pins A } -hint { Pin A state } } : { @ {    Pin } -hint { Pin state } }]    ! ::${prefix}ain  + -command "setpins $type lock {}" -hint "Lock $type pins"
				        ! ::${prefix}aout - -command "setpins $type unlock {}" -hint "Release $type pins"
	& ! 4 -hint "Deploy item in this slot" ! 5 -hint "Deploy item in this slot" [? { $type eq "mask" } { ! 6 -hint "Deply item in this slot" @ {       B } -hint { Pin B state } ! ::${prefix}bin  + -command "setpins $type lock {}" -hint "Lock $type pins"
                                        ! ::${prefix}bout - -command "setpins $type unlock {}" -hint "Release $type pins"} : { x x x x }]    
	& [? { $type eq "mask" } { ! 7 -hint "Deploy item in this slot" ! 8 -hint "Deploy item in this slot" ! 9 -hint "Deploy item in this slot" }]
    }
}

proc mcu { str } {

    switch $str {
	  ECY -
	  ECN {
	      return [msg_cmd PMACBINO "mcu $str" 20000]
	  }
          default {
	    error "bbx mcu: unknown argument $str"
	  }
    }

}

proc wfs-go    {} { chkbino; msg_cmd PMACBINO "wfs $::wfsX $::wfsY" 20000 }
proc enter-led {} { chkbino; msg_cmd PMACBINO "wfs-led enter" 20000 }
proc leave-led {} { chkbino; msg_cmd PMACBINO "wfs-led leave" 20000 }


layout.define output { server name io } {
    [set ::$io 0
     proc $io {} "msg_cmd $server \"$io \[expr !\$::$io]\""
    ]
    @ "$name" -anchor e ! ::w$io Off -command $io 
}
layout.define  input { server io } {
    [set ::$io 0
     proc $io {} "msg_set $server $io \$::$io]"
    ]
    @ $io -anchor e @ ::w$io $io << -anchor w
}

 

layout -in . -subst {
	    . -sticky news
	    . -entry.width 5

      row {
	    . -sticky news
	    . -entry.width 8

	  msg_stat PMACBINO Binospec "srvinit pmacbino restart" -hint "Start/Stop pmacbino"  = ServoClock -hint "Servo Clock" [subst {$::RO}] >> = ServoClock2 -hint "Servo Clock 2" [subst {$::RO}] >>
			@ ::match {Program Match} -hint "Program matches what's loaded in PMAC" @ {    } [estop PMACBINO]
			@ ::wEncOK EncOK -background PMACBINO:EncoderOK@OnOffColors,red -hint "Encoder state"
			! Safe2Move -background PMACBINO:Safe2Move@Safe2MoveColors,red
			      -activebackground PMACBINO:Safe2Move@Safe2MoveActive,pink -hint "Toggle Safe2Move bit"
	& @ {}
    }

    & notebook {
	page "Start Up" {
	    . -sticky new

	  & @ { }
	  & x ! "Power Up" -hint "Start/restart pmacbino and powsbino" @ ::wPowerStat {} -relief sunken -width 30 -sticky nws - -  @ {    } ! "Power Down" -hint "Stop pmacbino and powsbino" -sticky nws @ {   } ! ECY -command "mcu ECY" -hint "Override master interlock" @ {   } ! ECN -command "mcu ECN" -hint "Set master interlock"  
	  & @ { }
	  & x ! "Home Inner Bench" -hint "Home all inner bench axes: mask, guide1, guide2, SOG, wfs" @ ::wIBHomed {inner bench status} -relief sunken -width 30 -sticky nws - -
	  & @ { }
	  & x ! "Home Lower Bench" -hint "Home all lower bench axes: filter, grating1, grating2, shutter1, shutter2" @ ::wLBHomed {lower bench status} -relief sunken -width 30 -sticky nws - -
	  & @ { }
	  & @ { }
	  & @ { }
	  & @ {    } x x				@ {   }
	  & x msg_stat POWSBINO PowerCtrl "srvinit powsbino restart" -hint "Start/Stop powsbino" ! Log -command "logstail powsbino" -hint "Display powsbino log file" 
	  & x msg_stat PMACBINO Binospec  "srvinit pmacbino restart" -hint "Start/Stop pmacbino" ! Log -command "logstail pmacbino" -hint "Display pmacbino log file" 
	  & @ { } -height 23 x                                       x                                  
	}
	page "Mask/Filter" -sticky news {
	    . -sticky news

	    & @ { }
	    & x x @ "Mask Changer" -font title -anchor w - - - x x x x @ "Filter Changer" -font title -anchor w - - - 
	    & @ { }
	    & x x [frchanger mask   m] - - - - - - - 
                  [frchanger filter f] - - - - - - - 

	    & @ {}
	    & x x row { ! Home -command "mfhome mask" -hint "Home all axes of mask changer" @ { } -width 3 @ ::maskload Loaded -hint "Red if mask arm in load position (LOAD switch; maskArmLoad)" @ ::maskclear Clear -hint "Red if mask arm in select position (CLEAR switch; maskArmClear)" @ ::masksens Sense -hint "Red if mask in current elevator slot; maskFrameSense" @ ::maskfram Frame -hint "Red if mask deployed on focal surface; maskFrameDeployed" } - - - - - 
	      x x row { ! Home -command "mfhome filter" -hint "Home all axes of filter changer" @ { } -width 3 @ ::filtload Loaded -hint "filterArmLoad" @ ::filtclear Clear -hint "filterArmClear" @ ::filtsens Sense -hint "filterFrameSense"  @ ::filtfram Frame -hint "filterFrameDeployed" } - - - - - 
	    & @ {}
	    [axisbox PMACBINO frchanger mask   { maskArm    Arm  }	\
				        mask   { maskElev   Elev }	\
				        filter { filterArm  Arm  }	\
				        filter { filterElev Elev }]
	}
	page "Side 1" -sticky news { [sidebox 1] }
	page "Side 2" -sticky news { [sidebox 2] }
	page "WFS"     {
	    . -sticky news

	    & @ { }
	    & x x @ "Wave Front Sensor" -font title -anchor w - - - - - - -
	    & @ { }
	    & x x ! Home -command "wfshome" -hint "Home all axes of WFS" -width 6 - - x x x x x 
	    & @ { }
	    & x x @ "Move WFS:" - @ X = wfsX >> -width 10 - - @ Y = wfsY >> -width 10 - - ! Go -command wfs-go -hint "Move WFS to specified X and Y" - - -
	    & x x @ "LED Stalk:" - x ! "Enter LED" - - x ! "Leave LED" - - @ "LED Brightness:" = WFSLED -width 8 -hint "Enter value for LED brightness between 0 and 32768" >>
	    & x x @ "WFS Aperture:" - - ! Small -command wfs-small -hint "Select small WFS aperture" ! Large -command wfs-large -hint "Select large WFS aperture"
	    & @ { }
	
	    [axisbox PMACBINO wfs	\
			wfs 	[list wfsX     X   ]	\
			wfs 	[list wfsY     Y   ]	\
			wfsF	[list wfsFocus Focus  ]]
	}
	page "Guide" { 
	    . -sticky news

	    & @ { }
	    & x x @ "Guider 1" -font title -anchor w - - - x x x x @ "Guider 2" -font title -anchor w - - - 
	    & @ { }
	    & x x ! Home -command "gdrhome 1" -hint "Home all axes of Guider 1" -width 6 - - x x x x x ! Home -command "gdrhome 2" -hint "Home all axes of Guider 2" -width 6 - - 
	    & @ { }
	    [axisbox PMACBINO guide1			 \
			guide1 	[list guide1X     X    ] \
			guide1F	[list guide1Focus Focus] \
			guide2 	[list guide2X     X   ]	 \
			guide2F	[list guide2Focus Focus]
	    ]
	}
	page "SOG"      {
	    . -sticky news

	    & @ { }
	    & x @ "Single Object Guider" -font title -anchor w x  @ Lamps -font title -anchor w
	    & x row {! "Home" -command soghome -hint "Home all axes of SOG" -width 6 }
	    & x x x row {
		& ! Shutter -background UUCABINO:shutter@OnOffColors,red ! HeNeAr -background UUCABINO:henear@OnOffColors,red 
		& ! Penray  -background  UUCABINO:penray@OnOffColors,red ! Incand -background UUCABINO:incand@OnOffColors,red
		}
		& @ { }

	   & @ { }
 	     row {
	    [axisbox PMACBINO guideS			\
			guideS 	[list guideSX     X   ]	\
			guideSF	[list guideSFocus Focus ]
	    ] }

	    @ {       }

	    row { [axisbox UUCABINO stage			\
			stage 	[list stageAxis    stage]
	    ]
	    }
	}

	page "MCEA/PCEA" {
	    . -sticky new

	  & @ {   } 
	  & @ {   }  x x
	    row {
		  -sticky news

		#  @ {    } x x x				 @ {   } x x x
	 	& [output POWSBINO "PMAC Power"     pwrpmac]	 [input POWSBINO pwrpmac?]
		  [output POWSBINO "Control Power"  pwrcontrol]	 [input POWSBINO pwrcontrol?]
		& [output POWSBINO "PWB Power"      pwrpwb]	 [input POWSBINO pwrpwb?]
		  [output POWSBINO "PWB Reset"      pwbreset]	 [input POWSBINO encpwb?]
		& [output POWSBINO "PWB rs232"      pwbrs232]	 
		& [output POWSBINO "Drive Power"    pwrdrive]	 [input POWSBINO pwrdrive?]
		  [output POWSBINO "Bar Code Power" pwrbarcode]	 [input POWSBINO estop?]


		& @ {}
		& @ "MCEA Temperatures" -background yellow -font "-weight bold" << -anchor w - - - - - - - - -

			. -entry.width 5

		&      @ {} >>
		& 	@ PMAC -anchor e	= MCEATempPMAC [subst {$::RO}]          	>>
		& 	@ ACAir -anchor e	= MCEATempACAir [subst {$::RO}]          	>>
			@ PlateAir -anchor e	= MCEATempPlateAir [subst {$::RO}]    	>>
			@ RackAir -anchor e	= MCEATempRackAir [subst {$::RO}]     	>>
		& 	@ ColdPlate -anchor e	= MCEATempColdPlate [subst {$::RO}]   	>>
			@ CommPlate -anchor e	= MCEATempCommPlate [subst {$::RO}]   	>>
			@ PowerPlate -anchor e	= MCEATempPowerPlate [subst {$::RO}]  	>>
		& 	@ BleedResistor -anchor e	= MCEATempBleedResistor	[subst {$::RO}] >>
			@ MiscBoard -anchor e	= MCEATempMiscBoard [subst {$::RO}]     >>
			@ SidePanel -anchor e	= MCEATempSidePanel [subst {$::RO}]   	>>
		& 	@ MaskArmMotor -anchor e	= MCEATempMaskArmMotor [subst {$::RO}]	>>
			@ MaskArmStructure -anchor e	= MCEATempMaskArmStructure [subst {$::RO}]	>>
			@ MaskClampStructure -anchor e	= MCEATempMaskClampStructure [subst {$::RO}]	>>
		& 	@ MaskElevMotor	-anchor e	= MCEATempMaskElevMotor [subst {$::RO}]	>>
			@ MaskElevStructure -anchor e	= MCEATempMaskElevStructure [subst {$::RO}]	>>
		&     @ {} >>
		&	@ Guide1Camera -anchor e	= MCEATempGuide1Camera [subst {$::RO}]	>>
			@ Guide1XMotor -anchor e	= MCEATempGuide1XMotor [subst {$::RO}]	>>
			@ Guide1XStructure -anchor e	= MCEATempGuide1XStructure [subst {$::RO}]	>>
		& 	@ Guide2Camera -anchor e	= MCEATempGuide2Camera [subst {$::RO}]	>>
			@ Guide2XMotor -anchor e	= MCEATempGuide2XMotor [subst {$::RO}]	>>
			@ Guide2XStructure -anchor e	= MCEATempGuide2XStructure [subst {$::RO}]	>>
		& 	@ GuideSCamera -anchor e	= MCEATempGuideSCamera [subst {$::RO}]	>>
			@ GuideSXMotor -anchor e	= MCEATempGuideSXMotor [subst {$::RO}]	>>
			@ GuideSXStructure -anchor e	= MCEATempGuideSXStructure [subst {$::RO}]	>>
		& 	@ GuideSFocusStructure -anchor e	= MCEATempGuideSFocusStructure	[subst {$::RO}] >>
		&      @ {} >>
		& 	@ WFSCamera -anchor e	= MCEATempWFSCamera [subst {$::RO}]	>>
			@ WFSXMotor -anchor e	= MCEATempWFSXMotor [subst {$::RO}]	>>
			@ WFSXStructure	-anchor e	= MCEATempWFSXStructure	[subst {$::RO}] >>
		& 	@ WFSFocusStructure -anchor e	= MCEATempWFSFocusStructure [subst {$::RO}]	>>
			@ WFSYMotor -anchor e	= MCEATempWFSYMotor [subst {$::RO}]	>>
			@ WFSYStructure -anchor e	= MCEATempWFSYStructure	[subst {$::RO}] >>

		& @ {}
		& @ "PCEA Temperatures" -background yellow -font "-weight bold" << -anchor w - - - - - - - - -

			. -entry.width 5

		&      @ {} >>
		&	@ 24VPS -anchor e	= PCEATemp24VPS [subst {$::RO}] >>
			@ BINS656 -anchor e	= PCEATempBINS656 [subst {$::RO}] >>
			@ Chassis -anchor e	= PCEATempChassis [subst {$::RO}] >>
		& 	@ FreeAir -anchor e	= PCEATempFreeAir [subst {$::RO}] >>
			@ GuiderLVDC1 -anchor e	= PCEATempGuiderLVDC1 [subst {$::RO}] >>
			@ GuiderLVDC2 -anchor e	= PCEATempGuiderLVDC2 [subst {$::RO}] >>
		& 	@ HA7NET -anchor e	= PCEATempHA7NET [subst {$::RO}] >>
			@ PowerPlate -anchor e	= PCEATempPowerPlate [subst {$::RO}] >>
		&       @ {} >>

	    }
	}

	page "Amps" {
	    . -sticky new

	    & @ {}
	    & @ "Accelnet Amplifiers Status" -background yellow -font "-weight bold" << -anchor w - - - - - - - - - - - - 
	    & @ {} 
	    & @ "Inner Bench:" -font "-weight bold" << -anchor w - - - - - - - - - - - - 
	    & @ {} 
	    & [axisampstatus $iBAmpAxes]
	    & @ {} 
	    & @ "Lower Bench:" -font "-weight bold" << -anchor w - - - - - - - - - - - - 
	    & @ {} 
	    & [axisampstatus $lBAmpAxes]
	}

	page UUCA  { [uuca-gui] }
	page Debug { [debug PMACBINO] }
	page {Start/Stop}     { [srvinit-ui] }
    }

    & row { @ > = ::cmd command -width 40
	  & x   = reply }
    & @ {}
    & @ {} -textvariable InfoMsg -bg LightBlue -width 40 - - -
    & @ .hint Status -width 40 - - -
}

uuca-gui-init

hints .hint

bind $::cmd <KeyPress-Return> {
   set ::reply [msg_cmd PMACBINO "pmac $::command" 10000]
   set ::command {}
}
focus $::cmd


    set  incolors { { green lightgreen } { yellow lightyellow } }
    set outcolors { { red   pink       } { yellow lightyellow } }

    proc filterpins { axis prefix x io colors args } {
	upvar #0 ${axis}Pins$io pins

	# Added this proc for FB 995:
	# Filter has only 1 pin (and it isn't actually called Pin A, except in the layout proc frchanger)
	if { $pins ne {} } {
	    [set ::${prefix}a$x]   configure -background       [lindex [lindex $colors [expr !!($pins & 1)]] 0]
	    [set ::${prefix}a$x]   configure -activebackground [lindex [lindex $colors [expr !!($pins & 1)]] 1]
	}
    }

    proc maskpins { axis prefix x io colors args } {
	upvar #0 ${axis}Pins$io pins

	#puts "maskpins: ${axis}Pins$io = $pins; setting a$x, b$x"
	if { $pins ne {} } {
	    [set ::${prefix}a$x]   configure -background       [lindex [lindex $colors [expr !!($pins & 1)]] 0]
	    [set ::${prefix}a$x]   configure -activebackground [lindex [lindex $colors [expr !!($pins & 1)]] 1]
	    [set ::${prefix}b$x]   configure -background       [lindex [lindex $colors [expr !!($pins & 2)]] 0]
	    [set ::${prefix}b$x]   configure -activebackground [lindex [lindex $colors [expr !!($pins & 2)]] 1]
	}
    }

    proc slotpins { g slot x io colors args } {
	upvar #0 grating${g}slot${slot}Pins$io pins

	if { $pins ne {} } {
	    [set ::g${g}a$slot$x] configure -background       [lindex [lindex $colors [expr !!($pins & 1)]] 0]
	    [set ::g${g}a$slot$x] configure -activebackground [lindex [lindex $colors [expr !!($pins & 1)]] 1]
	    [set ::g${g}b$slot$x] configure -background       [lindex [lindex $colors [expr !!($pins & 2)]] 0]
	    [set ::g${g}b$slot$x] configure -activebackground [lindex [lindex $colors [expr !!($pins & 2)]] 1]
	}
    }

    proc slotframe { g slot args } {
	# FB 1031: Eliminating coloring the grating slot button since we now have FrameSense showing for each one, and the slot buttons are not colored for mask and filter
	#
	return;
	upvar #0 grating${g}slot${slot}FrameSense frame

#	if { $frame ne {} } { [set ::g${g}s${slot}s] configure -background [lindex { yellow green } [expr !!($frame & 1)]] }
	if { $frame ne {} } { [set ::g${g}s${slot}s] configure -background [lindex { green yellow } [expr !!($frame & 1)]] }
    }

    # BOZO where is this proc used?
    proc move { line args } {
	chkbino
	foreach axis $args {
		set where [set ::$axis$line]
	    if { $where eq {} } {
		error "no place to move?"
	    }
	    lappend command $axis [set ::$axis$line]
	}
	msg_cmd PMACBINO "move $command" 30000
    }

    proc vformat { format name indx op } {
	upvar 1 $name var
	catch { set var [format $format $var] }
    }

    msg_subscribe PMACBINO ServoClock	  ServoClock	{}	.1
    msg_subscribe PMACBINO ServoClock2	  ServoClock2	{}	.1

    msg_subscribe PMACBINO mask		  	  mask
    msg_subscribe PMACBINO maskPinsAreLocked      maskPinsAreLocked     "maskpins   mask   m out AreLocked     [list $outcolors]"
    msg_subscribe PMACBINO maskPinsAreUnLocked    maskPinsAreUnLocked   "maskpins   mask   m  in AreUnLocked   [list $incolors]"

    # FB 1016: Use GreenRed4 instead of RedGreen4 for these 4, so behavior matches limit switches

    msg_subscribe PMACBINO maskArmLoad            maskArmLoad      	"limit maskArmLoad   maskload { $GreenRed4 } {}"
    msg_subscribe PMACBINO maskArmClear           maskArmClear    	"limit maskArmClear maskclear { $GreenRed4 } {}"
    msg_subscribe PMACBINO maskFrameSense         maskFrameSense  	"limit maskFrameSense    masksens { $GreenRed4 } {}"
    msg_subscribe PMACBINO maskFrameDeployed      maskFrameDeployed  	"limit maskFrameDeployed maskfram { $GreenRed4 } {}"

    msg_subscribe PMACBINO filter		  filter

    msg_subscribe PMACBINO WFSLED	  	  WFSLED  		setWFSLED

    # FB 995: call filterpins instead of mask pins

    msg_subscribe PMACBINO filterPinsAreLocked    filterPinsAreLocked   "filterpins   filter f out AreLocked     [list $outcolors]"
    msg_subscribe PMACBINO filterPinsAreUnLocked  filterPinsAreUnLocked "filterpins   filter f  in AreUnLocked   [list $incolors]"

    # FB 1016: Use GreenRed4 instead of RedGreen4 for these 4, so behavior matches limit switches

    msg_subscribe PMACBINO filterArmLoad          filterArmLoad    	"limit filterArmLoad   filtload { $GreenRed4 } {}"
    msg_subscribe PMACBINO filterArmClear        filterArmClear  	"limit filterArmClear filtclear { $GreenRed4 } {}"
    msg_subscribe PMACBINO filterFrameSense       filterFrameSense  	"limit filterFrameSense    filtsens { $GreenRed4 } {}"
    msg_subscribe PMACBINO filterFrameDeployed    filterFrameDeployed   "limit filterFrameDeployed filtfram { $GreenRed4 } {}"

    foreach g { 1 2 } {
	msg_subscribe PMACBINO grating$g		grating$g

        foreach s { 1 2 3 4 } {
	    # need PinsLock, PinsUnLock for proc pins above
	    msg_subscribe PMACBINO grating${g}slot${s}PinsLock grating${g}slot${s}PinsLock
	    msg_subscribe PMACBINO grating${g}slot${s}PinsUnLock grating${g}slot${s}PinsUnLock

	    msg_subscribe PMACBINO grating${g}slot${s}PinsAreLocked   grating${g}slot${s}PinsAreLocked   "slotpins $g $s m AreLocked [list $outcolors]"
	    msg_subscribe PMACBINO grating${g}slot${s}PinsAreUnLocked grating${g}slot${s}PinsAreUnLocked "slotpins $g $s p AreUnLocked   [list $incolors]"
	    msg_subscribe PMACBINO grating${g}slot${s}FrameSense      grating${g}slot${s}FrameSense    	 "slotframe $g $s; limit grating${g}slot${s}FrameSense g${g}s${s}sens { $GreenRed4 } {}"

        }

        # FB 1016: Use GreenRed4 instead of RedGreen4 for these 3, so behavior matches limit switches

	msg_subscribe PMACBINO grating${g}ArmLoad       grating${g}ArmLoad      "limit grating${g}ArmLoad   g${g}load { $GreenRed4 } {}"
	msg_subscribe PMACBINO grating${g}ArmClear	grating${g}ArmClear    "limit grating${g}ArmClear g${g}clear { $GreenRed4 } {}"
	msg_subscribe PMACBINO grating${g}FrameDeployed     grating${g}FrameDeployed  	"limit grating${g}FrameDeployed  g${g}fram { $GreenRed4 } {}"
    }

# FB 1008: clear any errors from server message group:

catch { msg_initgroup PMACBINO XX } reply
catch { msg_initgroup AMPSBINO AmpAxisGroup } reply

cordsub PMACBINO XX mask		Arm Elev
cordsub PMACBINO XX filter		Arm Elev
cordsub PMACBINO XX grating1		Arm Tilt
cordsub PMACBINO XX grating2		Arm Tilt
cordsub PMACBINO XX wfs			X Y
cordsub PMACBINO XX wfsF		ocus
cordsub PMACBINO XX guide1		X Focus
cordsub PMACBINO XX guide2		X Focus
cordsub PMACBINO XX guideS		X Focus
cordsub PMACBINO XX shutter1Small	Blade
cordsub PMACBINO XX shutter1Large	Blade
cordsub PMACBINO XX shutter2Small	Blade
cordsub PMACBINO XX shutter2Large	Blade
cordsub UUCABINO XX stage		Axis

axisampsub AMPSBINO AmpAxisGroup $AmpAxes

catch { msg_waitgroup AMPSBINO AmpAxisGroup }


catch { msg_waitgroup PMACBINO XX } reply

msg_subscribe PMACBINO EncoderOK	EncoderOK	encok .1
msg_subscribe PMACBINO Match		Match		match .1
msg_subscribe PMACBINO Safe2Move	Safe2Move 	   {} .1

msg_subscribe UUCABINO shutter shutter
msg_subscribe UUCABINO henear  henear
msg_subscribe UUCABINO penray  penray
msg_subscribe UUCABINO incand  incand

proc shutter { args } { msg_cmd UUCABINO "shutter [expr { !$::shutter }]" }
proc henear  { args } { msg_cmd UUCABINO "henear  [expr { !$::henear  }]" }
proc penray  { args } { msg_cmd UUCABINO "penray  [expr { !$::penray  }]" }
proc incand  { args } { msg_cmd UUCABINO "incand  [expr { !$::incand  }]" }

msg_subscribe POWSBINO pwrpmac     pwrpmac     "limit pwrpmac     wpwrpmac     { $RedGreen4 } { Off On }"
msg_subscribe POWSBINO pwrdrive    pwrdrive    "limit pwrdrive    wpwrdrive    { $RedGreen4 } { Off On }"
msg_subscribe POWSBINO pwrcontrol  pwrcontrol  "limit pwrcontrol  wpwrcontrol  { $RedGreen4 } { Off On }"
msg_subscribe POWSBINO pwrbarcode  pwrbarcode  "limit pwrbarcode  wpwrbarcode  { $RedGreen4 } { Off On }"
msg_subscribe POWSBINO pwrpwb      pwrpwb      "limit pwrpwb      wpwrpwb      { $RedGreen4 } { Off On }"
msg_subscribe POWSBINO pwbreset    pwbreset    "limit pwbreset    wpwbreset    { $RedGreen4 } { Off On }"
msg_subscribe POWSBINO pwbrs232    pwbrs232    "limit pwbrs232    wpwbrs232    { $RedGreen4 } { Off On }"

msg_subscribe POWSBINO system24V   system24V   
msg_subscribe POWSBINO mcea_power1 mcea_power1
msg_subscribe POWSBINO mcea_power2 mcea_power2

msg_subscribe POWSBINO pwrpmac?    pwrpmac?    "limit pwrpmac?    wpwrpmac?    { $RedGreen4 } { Off On }"
msg_subscribe POWSBINO pwrdrive?   pwrdrive?   "limit pwrdrive?   wpwrdrive?   { $GreenRed4 } { On Off }"
msg_subscribe POWSBINO pwrcontrol? pwrcontrol? "limit pwrcontrol? wpwrcontrol? { $GreenRed4 } { On Off }"
msg_subscribe POWSBINO pwrpwb?     pwrpwb?     "limit pwrpwb?     wpwrpwb?     { $GreenRed4 } { On Off }"
msg_subscribe POWSBINO encpwb?     encpwb?     "limit encpwb?     wencpwb?     { $GreenRed4 } { On Off }"
msg_subscribe POWSBINO estop?      estop?      "limit estop?      westop?      { $GreenRed4 } { On Off }"

# All the MCEA-related Temp sensors (31):
msg_subscribe POWSBINO MCEATempACAir         MCEATempACAir        	"vformat %.1f"
msg_subscribe POWSBINO MCEATempBleedResistor MCEATempBleedResistor	"vformat %.1f"
msg_subscribe POWSBINO MCEATempColdPlate     MCEATempColdPlate    	"vformat %.1f"
msg_subscribe POWSBINO MCEATempCommPlate     MCEATempCommPlate    	"vformat %.1f"
msg_subscribe POWSBINO MCEATempGuide1Camera	MCEATempGuide1Camera	"vformat %1.f"
msg_subscribe POWSBINO MCEATempGuide1XMotor	MCEATempGuide1XMotor	"vformat %1.f"
msg_subscribe POWSBINO MCEATempGuide1XStructure	MCEATempGuide1XStructure	"vformat %1.f"
msg_subscribe POWSBINO MCEATempGuideSCamera	MCEATempGuideSCamera	"vformat %1.f"
msg_subscribe POWSBINO MCEATempGuideSFocusStructure	MCEATempGuideSFocusStructure	"vformat %1.f"
msg_subscribe POWSBINO MCEATempGuideSXMotor	MCEATempGuideSXMotor	"vformat %1.f"
msg_subscribe POWSBINO MCEATempGuideSXStructure	MCEATempGuideSXStructure	"vformat %1.f"
msg_subscribe POWSBINO MCEATempGuide2Camera	MCEATempGuide2Camera	"vformat %1.f"
msg_subscribe POWSBINO MCEATempGuide2XMotor	MCEATempGuide2XMotor	"vformat %1.f"
msg_subscribe POWSBINO MCEATempGuide2XStructure	MCEATempGuide2XStructure	"vformat %1.f"
msg_subscribe POWSBINO MCEATempMaskClampStructure	MCEATempMaskClampStructure	"vformat %1.f"
msg_subscribe POWSBINO MCEATempMaskArmMotor	MCEATempMaskArmMotor	"vformat %1.f"
msg_subscribe POWSBINO MCEATempMaskArmStructure	MCEATempMaskArmStructure	"vformat %1.f"
msg_subscribe POWSBINO MCEATempMaskElevMotor	MCEATempMaskElevMotor	"vformat %1.f"
msg_subscribe POWSBINO MCEATempMaskElevStructure	MCEATempMaskElevStructure	"vformat %1.f"
msg_subscribe POWSBINO MCEATempMiscBoard     MCEATempMiscBoard     	"vformat %.1f"
msg_subscribe POWSBINO MCEATempPlateAir      MCEATempPlateAir     	"vformat %.1f"
msg_subscribe POWSBINO MCEATempPMAC          MCEATempPMAC         	"vformat %.1f"
msg_subscribe POWSBINO MCEATempPowerPlate    MCEATempPowerPlate   	"vformat %.1f"
msg_subscribe POWSBINO MCEATempRackAir       MCEATempRackAir      	"vformat %.1f"
msg_subscribe POWSBINO MCEATempSidePanel     MCEATempSidePanel    	"vformat %.1f"
msg_subscribe POWSBINO MCEATempWFSCamera	MCEATempWFSCamera	"vformat %1.f"
msg_subscribe POWSBINO MCEATempWFSXMotor	MCEATempWFSXMotor	"vformat %1.f"
msg_subscribe POWSBINO MCEATempWFSXStructure	MCEATempWFSXStructure	"vformat %1.f"
msg_subscribe POWSBINO MCEATempWFSYMotor	MCEATempWFSYMotor	"vformat %1.f"
msg_subscribe POWSBINO MCEATempWFSFocusStructure	MCEATempWFSFocusStructure	"vformat %1.f"
msg_subscribe POWSBINO MCEATempWFSYStructure	MCEATempWFSYStructure	"vformat %1.f"

# And the PCEA ha7net temp sensors (8):

msg_subscribe POWSBINO PCEATemp24VPS	PCEATemp24VPS	"vformat %1.f"
msg_subscribe POWSBINO PCEATempBINS656	PCEATempBINS656	"vformat %1.f"
msg_subscribe POWSBINO PCEATempChassis	PCEATempChassis	"vformat %1.f"
msg_subscribe POWSBINO PCEATempFreeAir	PCEATempFreeAir	"vformat %1.f"
msg_subscribe POWSBINO PCEATempGuiderLVDC1	PCEATempGuiderLVDC1	"vformat %1.f"
msg_subscribe POWSBINO PCEATempGuiderLVDC2	PCEATempGuiderLVDC2	"vformat %1.f"
msg_subscribe POWSBINO PCEATempHA7NET	PCEATempHA7NET	"vformat %1.f"
msg_subscribe POWSBINO PCEATempPowerPlate	PCEATempPowerPlate	"vformat %1.f"


msg_subscribe PMACBINO shutter1clktimeleft shutter1clktimeleft	"vformat %0.f"
msg_subscribe PMACBINO shutter2clktimeleft shutter2clktimeleft	"vformat %0.f"

# SLIGHT BOZO: uuca-gui-init also does a msg_client UUCABINO, and this causes the message
# "Global variable UUCABINO exists : cannot open client connection"
# to appear in bbxbino.log.

proc safe2move { args } {
    msg_set PMACBINO Safe2Move [set ::Safe2Move [expr !$::Safe2Move]]
}

trace variable maskBrakeOverride     w "limit    maskBrakeOverride  frchangerbrk { $GreenRed4 } {}"
trace variable grating1BrakeOverride w "limit grating1BrakeOverride    side1brk  { $GreenRed4 } {}"
trace variable grating2BrakeOverride w "limit grating2BrakeOverride    side2brk  { $GreenRed4 } {}"

# FB 1000: set these after above traces instead of before, to make sure they fire, so the "Brake" 
# button will get its color at startup on Mask/Filter tab

catch { 
    set maskBrakeOverride    0
    set grating1BrakeOverride 0
    set grating2BrakeOverride 0
}

# trace these inner bench axis Homed variables for home indicator status wIBHomed on Startup page
# These are msg_subscribed to in axisbox.tcl

foreach { cs axis } $::ibCSAxis {
	trace variable ::${cs}${axis}Homed w "benchHomed inner"
}

# trace these inner bench axis Homed variables for home indicator status wLBHomed on Startup page
foreach { cs axis } $::lbCSAxis {
	trace variable ::${cs}${axis}Homed w "benchHomed lower"
}

proc print { value name indx op } {
	puts [format %x [set $value]]
}


trace variable PMACBINO(connection) w "benchHomed inner; benchHomed lower"

# Need to run these to update wIBHomed, wLBHomed initially 
# BOZO why don't these get called initially by any of the traces above?

catch { benchHomed inner } reply
catch { benchHomed lower } reply

# Check and show the state of powered up, in case we restart bbx after power up
#
chkpowerup			;# FB 1013


