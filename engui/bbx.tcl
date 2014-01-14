#!/usr/bin/env tclkit8.6
#
# bbx.tcl: Binospec main engineering display

package require Tk

option add *takeFocus 0

source /data/mmti/src/mmtitcl/unix.tcl
source /data/mmti/src/mmtitcl/hint.tcl
source /data/mmti/src/mmtitcl/handy.tcl
source /data/mmti/src/mmtitcl/layout.tcl
source /data/mmti/src/mmtitcl/layout-msg.tcl
source /data/mmti/src/mmtitcl/layout-optmenu.tcl
source /data/mmti/src/mmtitcl/template.tcl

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

#BOZO for new mcu 
#source ../bino/mcu.tcl

set Safe2MoveColors { red green }
set Safe2MoveActive { pink lightgreen }
set OnOffColors     { red green }

set ibHoming 0   ;# 1 if currently homing inner bench axes from Startup page

# BOZO for new mcu; this needs to go somewhere where we know we are running in simulation
#mcu-init 1

font create title -size 10 -weight bold

    proc encok { args } {
	if { !$::EncOK } {
	    $::wEncOK configure -background red
	} else {
	    $::wEncOK configure -background green
	}
    }

    # Set status of homing of inner bench axes on Startup Page 
    proc ibHomed { args } {

	set ::IBHomed 0
	foreach cs { guide1 guide2 guideS wfs } {
	       	if { ![set ::${cs}XHomed] } { break }
	       	if { ![set ::${cs}FocusHomed] } { break }
		set ::IBHomed 1
	}
	if { !$::IBHomed || !( $::maskArmHomed && $::maskElevHomed && $::wfsYHomed) } {
		set ::IBHomed 0
	}

	if { $::ibHoming } {
	    $::wIBHomed configure -background yellow 
	    $::wIBHomed configure -text "Inner Bench Homing..." 
	} elseif { !$::IBHomed } {
	    $::wIBHomed configure -background red
	    $::wIBHomed configure -text "Inner Bench Not Homed" 
	} else {
	    $::wIBHomed configure -background green
	    $::wIBHomed configure -text "Inner Bench Homed" 
	}
    }

    proc power-up {} {
	exec srvinit powsbino restart 		; after  4000 "set ::wait 1" ; vwait ::wait

	msg_cmd POWSBINO "system24V   on"
	msg_cmd POWSBINO "mcea_power1 on"
	msg_cmd POWSBINO "mcea_power2 on"	; after  25000 "set ::wait 1" ; vwait ::wait


	msg_cmd POWSBINO "pwrpmac    on"	; after  3000 "set ::wait 1" ; vwait ::wait

	exec srvinit pmacbino restart 		; after  5000 "set ::wait 1" ; vwait ::wait

	msg_cmd POWSBINO "pwrcontrol on"	; after  1000 "set ::wait 1" ; vwait ::wait
	msg_cmd POWSBINO "pwrpwb     on" 	; after  1000 "set ::wait 1" ; vwait ::wait
	msg_cmd POWSBINO "pwbreset   on" 	; after  1000 "set ::wait 1" ; vwait ::wait

	msg_cmd POWSBINO "pwbreset   off" 	; after 10000 "set ::wait 1" ; vwait ::wait

	mcu ECY

	msg_cmd POWSBINO "pwrdrive   on"
    }

    proc power-down {} {

	# BOZO: need to do mcu ECN here too?

	if { ![msg_isup POWSBINO] && ![msg_isup PMACBINO] } {
	    set ::InfoMsg "Power Down: powsbino and pmacbino are already stopped.  "
	    return
	} else {
	    set ckmsg "Do you really want to power down?"
	    set answer [tk_messageBox -parent . -message "$ckmsg" \
                        -icon question -type yesno ]

            switch -- $answer {
                yes {
		    msg_cmd POWSBINO "system24V   off"
		    msg_cmd POWSBINO "mcea_power1 off"
		    msg_cmd POWSBINO "mcea_power2 off"

		    after 2000

		    srvinit pmacbino stop
		    srvinit powsbino stop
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

    proc homegrp { server cs axis grouptag } { msg_cmd $server "${cs}${axis} home" 120000 $grouptag }

    # home-inner-bench:
    # Home all inner bench axes (mask, guide1, guide2, SOG (guideS), wfs); called by Home Inner Bench button
    # See pmac::axes in ../bino/bino.conf
    # These axes are not on the inner bench and (BOZO) will presumably need a similar
    # home all button:
    # filter		Arm Elev
    # grating1		Arm Tilt
    # grating2		Arm Tilt
    # shutter1Small	Blade
    # shutter1Large	Blade
    # shutter2Small	Blade
    # shutter2Large	Blade

    proc home-inner-bench {} {
	# Rules:
	# Must home wfsY before wfsX
	# Must home SOGX (guideSX) before maskArm
	# Can home focuses at the same time as translation axes
	# Can home mask elevator at the same time as anything else

	# Home these all at once since they cannot physically intersect:
	# mask elevator and X translation axes

	set ::ibHoming 1 

	# BOZO
	set errMsg "home-inner-bench: must sort out deadlock between SOGX and maskArm homing!"
	puts "$errMsg"
	tk_messageBox -type ok -parent . -message "$errMsg"
	set ::ibHoming 0
	ibHomed  
	return

	# BOZO: can this go in the HG1 group if it is done before the X's?

	if { [catch { msg_cmd PMACBINO "wfsY home" 120000 } reply] } {
	    set errMsg "home-inner-bench error homing wfsY: $reply"
	    puts "$errMsg"
	    tk_messageBox -type ok -parent . -message "$errMsg"
	    set ::ibHoming 0
	    ibHomed
	    return
	}

	# BOZO this fails because SOG can't move in X without maskArm being 
	# in the operate position (see ../bino/shims/guideSX-check)...
	# but the maskArm can't be homed (and therefore in the operate position)
	# until SOG X is homed (see ../bino/mask.tcl/maskArm-check). 
        
	homegrp PMACBINO mask Elev HG1
	# Does it actually save any time to put guideS first in the list and do focus before X?
	foreach cs { guideS guide1 guide2 wfs } {
	       	homegrp PMACBINO ${cs} Focus HG1
		# ?if { $cs == "wfs" } {
	       	# ?	homegrp PMACBINO ${cs} Y HG1
		# ?}	
	       	homegrp PMACBINO ${cs} X HG1
	}

	if { [catch { msg_waitgroup PMACBINO HG1 } reply] } {
	    set errMsg "home-inner-bench HG1 error: $reply"
	    puts "$errMsg"
	    tk_messageBox -type ok -parent . -message "$errMsg"
	    set ::ibHoming 0
	    ibHomed  
	    return
	}

	# And do maskArm

	if { [catch { msg_cmd PMACBINO "maskArm home" 120000 } reply] } {
	    set errMsg "home-inner-bench HG2 error: $reply"
	    puts "$errMsg"
	    tk_messageBox -type ok -parent . -message "$errMsg"
	    set ::ibHoming 0
	    ibHomed
	    return
	}

	set ::ibHoming 0 
	ibHomed
   }


source /data/mmti/src/msg/msg.tcl

set ::LIVE {}

proc reconnect {} {
    foreach item $::LIVE {
	msg_cmd PMACBINO "live add $item"
    }
}

msg_client PMACBINO reconnect
msg_client UUCABINO

msg_subscribe PMACBINO EStopErrorState	EStopErrorState	

layout.register msg_stat -positional 3

set fslots "[: s [iota 0 9] { slot$s }] empty"
set mslots "[: s [iota 0 9] { slot$s }] empty"
set gslots "[: s [iota 1 4] { slot$s }] empty"
proc setpins { type where args } {
    switch $where {
	UnLock {
	    #msg_set PMACBINO ${type}PinsLock    0
	    msg_set PMACBINO ${type}PinsUnLock  1
	}
	Lock {
	    #msg_set PMACBINO ${type}PinsLock    1
	    msg_set PMACBINO ${type}PinsUnLock  0
	}
    }
}
proc pins { g where which args } {
    switch $where {
	UnLock {
	    #msg_set PMACBINO grating${g}slot${which}PinsLock    0
	    msg_set PMACBINO grating${g}slot${which}PinsUnLock  1
	}
	Lock {
	    #msg_set PMACBINO grating${g}slot${which}PinsLock    1
	    msg_set PMACBINO grating${g}slot${which}PinsUnLock  0
	}
    }
}

proc slot-g { g args } { if { $::MsgSetting eq {} } { msg_cmd PMACBINO "grating$g-changer current [set ::grating$g]" } }
proc slot-m { args }   { if { $::MsgSetting eq {} } { msg_cmd PMACBINO "     mask-changer current [set ::mask]"      } }
proc slot-f { args }   { if { $::MsgSetting eq {} } { msg_cmd PMACBINO "   filter-changer current [set ::filter]"    } }

proc grhome  { g args } { msg_cmd PMACBINO "grating$g-changer home"             180000 }

proc slot  { changer slot } {
    switch $slot {
     empty   { msg_cmd PMACBINO "$changer-changer select     $slot"  90000 }
     default { msg_cmd PMACBINO "$changer-changer select slot$slot"  90000 }
    }
}

layout.define sidebox { g } {
    . -sticky news
    . -entry.width 8

    & @ { }
    & x x @ "Grating Changer $g" -font title -anchor w - - - x x x x @ "Shutter $g" -font title -anchor w - - - 
    & @ { }

    & ! ::g${g}home "Home  " -command "grhome $g" - 
      @ Current >> - optmenu -textvariable grating$g -listvariable gslots -command "slot-g $g" -hint "Slot of grating currently deployed (empty for none)" - -

    & ! ::g${g}s1s "Slot 1" -command "slot grating$g 1" - x @ A ! ::g${g}a1p + -command "pins $g Lock 1"
								! ::g${g}a1m - -command "pins $g UnLock 1" 
							  x @ B @ ::g${g}b1p + @ ::g${g}b1m -
    & ! ::g${g}s2s "Slot 2" -command "slot grating$g 2" - x @ A ! ::g${g}a2p + -command "pins $g Lock 2" 
								! ::g${g}a2m - -command "pins $g UnLock 2" 
							  x @ B @ ::g${g}b2p + @ ::g${g}b2m -
    & ! ::g${g}s3s "Slot 3" -command "slot grating$g 3" - x @ A ! ::g${g}a3p + -command "pins $g Lock 3" 
								! ::g${g}a3m - -command "pins $g UnLock 3" 
							  x @ B @ ::g${g}b3p + @ ::g${g}b3m -
    & ! ::g${g}s4s "Slot 4" -command "slot grating$g 4" - x @ A ! ::g${g}a4p + -command "pins $g Lock 4" 
								! ::g${g}a4m - -command "pins $g UnLock 4" 
							  x @ B @ ::g${g}b4p + @ ::g${g}b4m -
    & ! Empty -command "slot grating$g empty" - row { 
		    . -label.width 8
		    @ ::g${g}load Loaded @ ::g${g}enga Engage @ ::g${g}fram Frame
		} - - - - - - - - - - -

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


layout.define frchanger { type prefix } {
    row {
	. -command.prefix "slot $type" -hint "Deploy mask or filter in this slot"

	  ! 0 ! empty - @ Current       optmenu -textvariable $type -listvariable ${prefix}slots -command "slot-$prefix" -hint "Slot of mask or filter currently deployed (empty for none)"  - - - -
	& ! 1 ! 2 ! 3   @ { Pins A }    ! ::${prefix}ain  + -command "setpins $type Lock" -hint "Engage changer pins"
				        ! ::${prefix}aout - -command "setpins $type UnLock" -hint "Release changer pins"

	& [? { $type eq "mask" } { ! 4 ! 5 ! 6 } : { x x x }]   @ {       B } >> -pady 4 @ ::${prefix}bin  + @ ::${prefix}bout - 
	& [? { $type eq "mask" } { ! 7 ! 8 ! 9 }]
    }
}

# BOZO: remove this when get ../bino/mcu.tcl working

proc mcu { str } {
    set    sock  [socket 192.168.1.87 4003]
    puts  $sock "$str\r"
    flush $sock
    after 100
    fconfigure $sock -blocking 0
    puts "$str -> [gets $sock]"
    close $sock
}

proc wfs-go    {} { msg_cmd PMACBINO "wfs $::wfsX $::wfsY" 20000 }
proc enter-led {} { msg_cmd PMACBINO "wfs-led enter" 20000 }
proc leave-led {} { msg_cmd PMACBINO "wfs-led leave" 20000 }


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

	  msg_stat PMACBINO Binospec "srvinit pmacbino restart" -hint "Start/Stop pmacbino"  = ServoClock >> = ServoClock2 >>
			@ ::match {Program Match} -hint "Program matches what's loaded in PMAC" @ {    } [estop PMACBINO]
			@ ::wEncOK EncOK 
			! Safe2Move -background PMACBINO:Safe2Move@Safe2MoveColors,red
			      -activebackground PMACBINO:Safe2Move@Safe2MoveActive,pink -hint "Toggle Safe2Move bit"
	& @ {}
    }

    & notebook {
	page "Start Up" {
	    . -sticky new

	  & @ {   } 
	  & x ! "Power Up" -hint "Start/restart pmacbino and powsbino"	x ! "Power Down" -hint "Stop pmacbino and powsbino" -sticky nes
	  & @ {    } x x				@ {   }
	  & x ! "Home Inner Bench" -hint "Home all inner bench axes: mask, guide1, guide2, SOG, wfs" x @ ::wIBHomed {Inner Bench Homed} -sticky nes
	  & @ {    } x x				@ {   }
	  & x     row { ! ECY -command "mcu ECY" -hint "Override master interlock" @ {   } ! ECN -command "mcu ECN" -hint "Set master interlock" }  - - 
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
	    & x x row { @ ::maskload Loaded @ ::maskenga Engage @ ::masksens Sense @ ::maskfram Frame } - - - - - 
	      x x row { @ ::filtload Loaded @ ::filtenga Engage @ ::filtsens Sense @ ::filtfram Frame } - - - - - 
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
	    & x x @ "Move WFS"  - @ X = wfsX >> -width 10 - - @ Y = wfsY >> -width 10 - - ! Go -command wfs-go - - -
	    & x x @ "LED Stalk" - x ! "Enter LED" - - x ! "Leave LED" - - 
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
	    [axisbox PMACBINO guide1			 \
			guide1 	[list guide1X     X    ] \
			guide1F	[list guide1Focus Focus] \
			guide2 	[list guide2X     X   ]	 \
			guide1F	[list guide2Focus Focus]
	    ]
	}
	page "SOG"      {
	    . -sticky news

	    & @ { }
	    & x @ "Single Object Guider" -font title -anchor w x @ Lamps -font title -anchor w
	    & @ { }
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
		& 	@ PMAC -anchor e	= MCEATempPMAC         	>>
		& 	@ ACAir -anchor e	= MCEATempACAir        	>>
			@ PlateAir -anchor e	= MCEATempPlateAir     	>>
			@ RackAir -anchor e	= MCEATempRackAir      	>>
		& 	@ ColdPlate -anchor e	= MCEATempColdPlate    	>>
			@ CommPlate -anchor e	= MCEATempCommPlate    	>>
			@ PowerPlate -anchor e	= MCEATempPowerPlate   	>>
		& 	@ BleedResistor -anchor e	= MCEATempBleedResistor	>>
			@ MiscBoard -anchor e	= MCEATempMiscBoard     >>
			@ SidePanel -anchor e	= MCEATempSidePanel    	>>
		& 	@ MaskArmMotor -anchor e	= MCEATempMaskArmMotor	>>
			@ MaskArmStructure -anchor e	= MCEATempMaskArmStructure	>>
			@ MaskClampStructure -anchor e	= MCEATempMaskClampStructure	>>
		& 	@ MaskElevMotor	-anchor e	= MCEATempMaskElevMotor	>>
			@ MaskElevStructure -anchor e	= MCEATempMaskElevStructure	>>
		&     @ {} >>
		&	@ Guide1Camera -anchor e	= MCEATempGuide1Camera	>>
			@ Guide1XMotor -anchor e	= MCEATempGuide1XMotor	>>
			@ Guide1XStructure -anchor e	= MCEATempGuide1XStructure	>>
		& 	@ Guide2Camera -anchor e	= MCEATempGuide2Camera	>>
			@ Guide2XMotor -anchor e	= MCEATempGuide2XMotor	>>
			@ Guide2XStructure -anchor e	= MCEATempGuide2XStructure	>>
		& 	@ GuideSCamera -anchor e	= MCEATempGuideSCamera	>>
			@ GuideSXMotor -anchor e	= MCEATempGuideSXMotor	>>
			@ GuideSXStructure -anchor e	= MCEATempGuideSXStructure	>>
		& 	@ GuideSFocusStructure -anchor e	= MCEATempGuideSFocusStructure	>>
		&      @ {} >>
		& 	@ WFSCamera -anchor e	= MCEATempWFSCamera	>>
			@ WFSXMotor -anchor e	= MCEATempWFSXMotor	>>
			@ WFSXStructure	-anchor e	= MCEATempWFSXStructure	>>
		& 	@ WFSFocusStructure -anchor e	= MCEATempWFSFocusStructure	>>
			@ WFSYMotor -anchor e	= MCEATempWFSYMotor	>>
			@ WFSYStructure -anchor e	= MCEATempWFSYStructure	>>

		& @ {}
		& @ "PCEA Temperatures" -background yellow -font "-weight bold" << -anchor w - - - - - - - - -

			. -entry.width 5

		&      @ {} >>
		&	@ 24VPS -anchor e	= PCEATemp24VPS >>
			@ BINS656 -anchor e	= PCEATempBINS656 >>
			@ Chassis -anchor e	= PCEATempChassis >>
		& 	@ FreeAir -anchor e	= PCEATempFreeAir >>
			@ GuiderLVDC1 -anchor e	= PCEATempGuiderLVDC1 >>
			@ GuiderLVDC2 -anchor e	= PCEATempGuiderLVDC2 >>
		& 	@ HA7NET -anchor e	= PCEATempHA7NET >>
			@ PowerPlate -anchor e	= PCEATempPowerPlate >>
		&       @ {} >>

	    }
	}

	page "Amps" {
	    . -sticky new

	  & @ {   } 
	  & @ {   }  x x
	    row {
		  -sticky news
		& @ {}
		& @ "Accelnet Amplifiers Status (UNDER CONSTRUCTION)" -background yellow -font "-weight bold" << -anchor w     

			. -entry.width 5

		&      @ {} >>
	    }

	   & @ { } x x
 	     row {
	    [axisampstatus PMACBINO \
			filter [list Arm Elev] \
			grating1 [list Arm Tilt] \
			grating2 [list Arm Tilt] \
			guide1 [list X Focus] \
			guide2 [list X Focus] \
			guideS [list X Focus] \
			mask [list Arm Elev] \
			shutter1Large Blade \
			shutter1Small Blade \
			shutter2Large Blade \
			shutter2Small Blade \
			wfs [list X Y Focus] 
	    ] }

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
#		&      @ {} >>
#		& 	@ "Short circuit" -anchor e	= MCEATempPMAC         	>>
#	    [axisampstatus PMACBINO wfs ]
#			wfs 	[list wfsX     X   ]

uuca-gui-init

hints .hint

bind $::cmd <KeyPress-Return> {
   set ::reply [msg_cmd PMACBINO "pmac $::command" 10000]
   set ::command {}
}
focus $::cmd


    set  incolors { { green lightgreen } { yellow lightyellow } }
    set outcolors { { red   pink       } { yellow lightyellow } }

    proc maskpins { axis prefix x io colors args } {
	upvar #0 ${axis}Pins$io pins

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
	upvar #0 grating${g}slot${slot}Frame frame

	if { $frame ne {} } { [set ::g${g}s${slot}s] configure -background [lindex { yellow green } [expr !!($frame & 1)]] }
    }
    proc move { line args } {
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
    msg_subscribe PMACBINO maskArmLoad            maskArmLoad      	"limit maskArmLoad   maskload { $RedGreen4 } {}"
    msg_subscribe PMACBINO maskArmEngage          maskArmEngage    	"limit maskArmEngage maskenga { $RedGreen4 } {}"
    msg_subscribe PMACBINO maskFrameSense         maskFrameSense  	"limit maskFrameSense    masksens { $RedGreen4 } {}"
    msg_subscribe PMACBINO maskFrameDeployed      maskFrameDeployed  	"limit maskFrameDeployed maskfram { $RedGreen4 } {}"

    msg_subscribe PMACBINO filter		  filter
    msg_subscribe PMACBINO filterPinsAreLocked    filterPinsAreLocked   "maskpins   filter f out AreLocked     [list $outcolors]"
    msg_subscribe PMACBINO filterPinsAreUnLocked  filterPinsAreUnLocked "maskpins   filter f  in AreUnLocked   [list $incolors]"
    msg_subscribe PMACBINO filterArmLoad          filterArmLoad    	"limit filterArmLoad   filtload { $RedGreen4 } {}"
    msg_subscribe PMACBINO filterArmEngage        filterArmEngage  	"limit filterArmEngage filtenga { $RedGreen4 } {}"
    msg_subscribe PMACBINO filterFrameSense       filterFrameSense  	"limit filterFrameSense    filtsens { $RedGreen4 } {}"
    msg_subscribe PMACBINO filterFrameDeployed    filterFrameDeployed   "limit filterFrameDeployed filtfram { $RedGreen4 } {}"

    foreach g { 1 2 } {
	msg_subscribe PMACBINO grating$g		grating$g

	msg_subscribe PMACBINO grating${g}slot1PinsAreLocked   grating${g}slot1PinsAreLocked "slotpins $g 1 m AreLocked [list $outcolors]"
	msg_subscribe PMACBINO grating${g}slot2PinsAreLocked   grating${g}slot2PinsAreLocked "slotpins $g 2 m AreLocked [list $outcolors]"
	msg_subscribe PMACBINO grating${g}slot3PinsAreLocked   grating${g}slot3PinsAreLocked "slotpins $g 3 m AreLocked [list $outcolors]"
	msg_subscribe PMACBINO grating${g}slot4PinsAreLocked   grating${g}slot4PinsAreLocked "slotpins $g 4 m AreLocked [list $outcolors]"

	msg_subscribe PMACBINO grating${g}slot1PinsAreUnLocked grating${g}slot1PinsAreUnLocked  "slotpins $g 1 p AreUnLocked   [list $incolors]"
	msg_subscribe PMACBINO grating${g}slot2PinsAreUnLocked grating${g}slot2PinsAreUnLocked  "slotpins $g 2 p AreUnLocked   [list $incolors]"
	msg_subscribe PMACBINO grating${g}slot3PinsAreUnLocked grating${g}slot3PinsAreUnLocked  "slotpins $g 3 p AreUnLocked   [list $incolors]"
	msg_subscribe PMACBINO grating${g}slot4PinsAreUnLocked grating${g}slot4PinsAreUnLocked  "slotpins $g 4 p AreUnLocked   [list $incolors]"

	msg_subscribe PMACBINO grating${g}slot1Frame        grating${g}slot1Frame    	"slotframe $g 1"
	msg_subscribe PMACBINO grating${g}slot2Frame        grating${g}slot2Frame   	"slotframe $g 2"
	msg_subscribe PMACBINO grating${g}slot3Frame        grating${g}slot3Frame   	"slotframe $g 3"
	msg_subscribe PMACBINO grating${g}slot4Frame        grating${g}slot4Frame   	"slotframe $g 4"

	msg_subscribe PMACBINO grating${g}ArmLoad       grating${g}ArmLoad      "limit grating${g}ArmLoad   g${g}load { $RedGreen4 } {}"
	msg_subscribe PMACBINO grating${g}ArmEngage     grating${g}ArmEngage    "limit grating${g}ArmEngage g${g}enga { $RedGreen4 } {}"
	msg_subscribe PMACBINO grating${g}FrameDeployed     grating${g}FrameDeployed  	"limit grating${g}FrameDeployed  g${g}fram { $RedGreen4 } {}"
    }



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

catch { msg_waitgroup PMACBINO XX } reply

# BOZO: subscribe to the amplifier status bits here with axisampsub?
bozosetup wfsX

msg_subscribe PMACBINO EncoderOK	EncOK		encok .1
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


# SLIGHT BOZO: uuca-gui-init also does a msg_client UUCABINO, and this causes the message
# Global variable UUCABINO exists : cannot open client connection
# to appear in bbxbino.log.



proc safe2move { args } {
    msg_set PMACBINO Safe2Move [set ::Safe2Move [expr !$::Safe2Move]]
}

catch { 
    set maskBrakeOverride    0
    set grating1BrakeOverride 0
    set grating2BrakeOverride 0
}

trace variable maskBrakeOverride     w "limit    maskBrakeOverride  frchangerbrk { $GreenRed4 } {}"
trace variable grating1BrakeOverride w "limit grating1BrakeOverride    side1brk  { $GreenRed4 } {}"
trace variable grating2BrakeOverride w "limit grating2BrakeOverride    side2brk  { $GreenRed4 } {}"

ibHomed  ;# force call here to see status w/o waiting for trace

# trace these inner bench axis Homed variables for home indicator status IBHomed on Startup page
foreach cs { guide1 guide2 guideS wfs } {
	trace variable ::${cs}XHomed w ibHomed
	trace variable ::${cs}FocusHomed w ibHomed
}
trace variable ::maskElevHomed w ibHomed
trace variable ::maskArmHomed w ibHomed
trace variable ::wfsYHomed w ibHomed

proc print { value name indx op } {
	puts [format %x [set $value]]
}



