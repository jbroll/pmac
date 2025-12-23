#!/usr/bin/env tclkit8.6
#
package require Tk

set src $env(HOME)/src/pmac/bino

source /$env(HOME)/src/jbr.tcl/starbase.tcl
source /$env(HOME)/src/jbr.tcl/msg/msg.tcl
source /$env(HOME)/src/jbr.tcl/func.tcl

source 2d.tcl
source ngon.tcl

set ledStalk [join [starbase_select [starbase_read T $::src/data/led-stalk.tab] { x y }]]

source canvas-oo.tcl
source canvas-msg.tcl

# FB 984: confirm runtime environment is set to bino
#
set inst $::env(inst)
set INST $::env(INST)

if { $inst ne "bino" || $INST ne "BINO" } {
    puts ""
    puts "cartoon-bino error: runtime environment not set up for binospec (check inst/INST)"
    puts ""
    exit
}

set ::env(UUCABINO) $::env(UUCASERVBINO)

msg_client UUCABINO
msg_client PMACBINO
     set s PMACBINO

proc grarm-scale { x } { return [expr { $x*.21 - 50 }] }
proc ftarm-scale { x } { return [expr { $x*.45 - 0 }] }
proc mkarm-scale { x } { return [expr { $x*.38 - 0 }] }

set incand 0
set penray 0
set henear 0

# updateLamps proc is called when any UUCA lamp conrol variable changes.
#
proc updateLamps { args } {
    set ::lamps  {} 

    catch { if { $::incand } { set ::lamps yellow } }
    catch { if { $::penray } { set ::lamps pink   } }
    catch { if { $::henear } { set ::lamps orange } }

    set ::BeamColor [list {} $::lamps]

    # Make the screen dissapear when lamps are off and it is "out of the way".
    #
    if { $::screenAxisActual < 174.0 } {
	array set  ::MirrColors { grey85 red {} red yellow red   pink red   orange red   default {} }
    } else {
	array set  ::MirrColors { grey85 {}  {} {} yellow red   pink red   orange red   default {} }
    }
}

set TextColor { {} black }
set BeamColor { {} Black }
array set  BallColors { grey85 {} {} {} yellow black pink black orange black default {} }
array set  MirrColors { grey85 {} {} {} yellow red   pink red   orange red   default {} }

namespace eval bino {
    source stack.tcl

    set bino [canvas-msg create bino [canvas .c -width 600 -height 800]]
    grid  .c

    set ::ActiveColors  { orange grey20 }

    proc grating { n x y sx sy } {
	variable grating${n}Arm

	csys $x $y grating${n}rack -scale [list $sx $sy] -rot -30 {
	 csys 0 0 g{$n}table -rot $::s:grating${n}TiltActual,0 {
	       oval   0 0  90  90 -fill white                                       -outline $::s:grating${n}TiltOLop@ActiveColors,black
	       rect   0 0  80  10 -fill grey                                        -outline $::s:grating${n}TiltOLop@ActiveColors,black
	     set grating${n}Arm	\
	      [oval $::s:grating${n}ArmActual!grarm-scale,0 0   10   10 -scale { 1 1 } -fill green -outline $::s:grating${n}ArmOLop@ActiveColors,black]
	 }

	 if { $sx < 1 } {
	    set anchor1 w
	    set anchor2 w
	    set total -total
	 } else {
	    set anchor1 w
	    set anchor2 w
	    set total  total
	 }

	 # Grating slots are numbered 1 - 4, unlike mask and filter slots, which start from 0.
	 #
	 foreach rot {  0 15 30 45 60 } i { 1 2 3 4 5 } {
	    csys 0 0 grating${n}slot$i -rot $rot {
	      if { $i eq 5 } {
		# depict the open position without outline and without associating it with a "slotN" string:
		set id "open"
  		rect  95 0  80 15   -fill grey -scale [list $sx $sy] {
		    text -40 0 $id -anchor $anchor1 -fill blue -rmode $total }

	        set ::grating${n}($id,y) $rot
		set ::grating${n}($id) [rect  95 0 80  15		\
			-fill grey -scale [list $sx $sy] {
		    text -40 0 $::s:grating${n}TiltName$i,Slot$id -rmode $total -anchor $anchor2 }
		]
	      } else {
  		rect  95 0  80 15   -fill grey -outline $::s:grating${n}TiltOLop@ActiveColors,black -scale [list $sx $sy] {
		    text -40 0 slot$i -anchor $anchor1 -fill blue -rmode $total }

	        set ::grating${n}(slot$i,y) $rot
		set ::grating${n}(slot$i) [rect  95 0 80  15		\
			-fill grey -outline $::s:grating${n}TiltOLop@ActiveColors,black -scale [list $sx $sy] {
		    text -40 0 $::s:grating${n}TiltName$i,Slot$i -rmode $total -anchor $anchor2 }
		]
	      }
	    }
	 }
	}
    }


    proc shutter { n x y sx sy } {
	csys $x $y s$n -scale [list $sx $sy] {
	 rect   0  0 100 100 -fill blue

	 csys  60 0 s${n}track0 {
	  rect      $::s:shutter${n}LargeBladeActual,0 0  120  120  	\
	   -outline $::s:shutter${n}LargeBladeOLop@ActiveColors,black -fill grey
	 }
	 csys -60 0 s${n}track1 {
	  rect      $::s:shutter${n}SmallBladeActual,0 0  120  120  	\
	   -outline $::s:shutter${n}SmallBladeOLop@ActiveColors,black -fill grey 
	 }
	}
    }


    $bino csys 0 70 page {

	# -200 was -150
	grating 1 -100 -200 -1 -1
	grating 2  100 -200  1 -1

	# This triangle is the beam from the ball to the 
	# UUCA screen.	
	# 
	ngon   50 225 75 400 -fill green -sides 3 -rot  90 -fill UUCABINO:ShutOpen@BeamColor,

	csys UUCABINO:screenAxisActual,0 0 calstage-x {
	    csys 0 UUCABINO:screenAxisActual,0 calstage-y {

		# This triangle is the beam frm the UUCA screen to
		# the focal surface
		#
		ngon    0 50 150 800 -fill green -sides 3 -rot 180 -fill UUCABINO:ShutOpen@BeamColor,
	    }
	    rect  225 326 450 450 -fill grey85      -rot 45
	    rect   10 215 150  10 -fill :lamps%MirrColors,red -rot 45
	}

	# Use -1 for y scale to indicate slot 0 is on the bottom of the mask elevator,
	# and lower by about one slot space to accommodate displaying open position:
	# (previous: stack   mask   11 0 110  1 -1 19.5)
	#
	stack   mask   11 0 95 -1 -1 19.5

	# lower the oval representing the arm by 1 slot space (-20 instead of 0)
	#
	csys 50 -20 maskArmCS -scale { -1 1 } -in mask {
	    set maskArm    [oval PMACBINO:maskArmActual!mkarm-scale,0 0   10 10 -fill pink -scale { -1 1 }]
	}


	#stack  filter  4 0  90 -1 1 19.5
	stack   filter  7 0   92  1 1 19.5
	csys 50  0 filterArmCS -scale { -1 1 } -in filter {
	    set filterArm [oval PMACBINO:filterArmActual!ftarm-scale,0 0 10 10 -fill pink -scale { -1 1 }]
	}

	# This oval is the integrating sphere "ball"
	#
	oval -175 225 75 75 -fill :lamps, -outline :lamps%BallColors, {
	    # Lamp names are invisible until lamp comes on (fill color == {})
	    #
	    text 0 -20 Incand -fill :incand@TextColor,
	    text 0   0 HeNeAr -fill :henear@TextColor,
	    text 0  20 Penray -fill :penray@TextColor,
	}

	canv -50 -170 200 125 shutter1 { shutter 1 0 0 1 1 }
	canv  50 -170 200 125 shutter2 { shutter 2 0 0 1 1 }


	csys 0 0 focalplane {
	    rect 0 0 200 210   -fill {} -outline black

	    poly 0 0 $ledStalk -scale { -1 1 } -fill green

	    rect PMACBINO:wfsXPos,0 PMACBINO:wfsYPos,-50 25 25 -fill {} -outline black {
		text 0 0 WFS     -fill black
	    }

#	    text 0 50 SOG      -fill black
#	    rect 0 50 25 25    -fill {} -outline black
        }

	# Guider 1
	#
	rect -270 0 40 300  -fill {} -outline black
	rect -270 PMACBINO:guide1XPos,0 40 40   -fill {} -outline black {
	    text 0 0 G1     
	}

	# Guider 2
	#
	rect  270 0 40 300  -fill {} -outline black
	rect  270 PMACBINO:guide2XPos,0 40 40   -fill {} -outline black {
	    text 0 0 G2
	}

	set savedSlot {}				;# FB 1029

	proc itemSelected { item here there args } {
		variable ${item}Arm
		variable savedSlot 			;# FB 1029

	# FB 1029: set slot to ${item} (mask/filter/grating1/grating2), which is 
	# set to "current" by changer.tcl:
	# that is, the slot for the currently selected item.  This ensures the
	# the slot box on drawing gets detached from arm appropriately.
	#
	set slot [msg_get PMACBINO ${item}]
	
	# DEBUG puts "itemSelected: item $item, slot $slot : ${item}Selected = [set ::${item}Selected]"

	if { $slot eq {} } { return }

	# DEBUG puts "shape = [set ::${item}($slot)]"


	    if { [set ::${item}Selected] ne "" } {

		# DEBUG puts "cartoon-bino 1: ${item}Selected = [set ::${item}Selected], ${item}Arm cs = [set ${item}Arm]"

		# 5th arg to amov is the coordinate system to make the object part of; here, the
		# ${item}Arm created above.
		#
		bino amov [set ::${item}($slot)]  $here 0 0 [set ${item}Arm]
		bino draw [set ::${item}($slot)]
		
		# FB 1029: save the slot associated with the selected item, so we can detach it from the
		# arm the next time through, by which time ${item}Selected will be blank again.
		#
		set savedSlot $slot

	    } else {

		if { $savedSlot eq {} } { return }

		switch $item {
		     mask -
		   filter {
		    set y [set ::${item}($savedSlot,y)]
		    set cs ${item}rack
		 }
		 grating1 -
		 grating2 {
		    set y 0
		    set cs ${item}$savedSlot
		 }
		}
		
		# DEBUG puts "cartoon-bino 2: slot = $savedSlot, ${item}Selected = [set ::${item}Selected], cs = $cs"

		# From canvas-oo.tcl: id for a csys (inside a stack) is just the name itself...
		# e.g., maskrack (created with "stack" above, from stack.tcl)
		#
		bino amov [set ::${item}($savedSlot)] $there $y 0 $cs
		bino draw [set ::${item}($savedSlot)]

		# done with the saved slot, so set it back to blank:
		set savedSlot {}
	    }
	}

	msg_subscribe PMACBINO     maskSelected     maskSelected "[namespace current]::itemSelected mask     -50 -170"
	msg_subscribe PMACBINO   filterSelected   filterSelected "[namespace current]::itemSelected filter   -50 -170"
	msg_subscribe PMACBINO grating1Selected grating1Selected "[namespace current]::itemSelected grating1  50 95 "
	msg_subscribe PMACBINO grating2Selected grating2Selected "[namespace current]::itemSelected grating2  50 95 "

	msg_subscribe UUCABINO henear          henear updateLamps
	msg_subscribe UUCABINO penray          penray updateLamps
	msg_subscribe UUCABINO LVPower         incand updateLamps

    }
}

#set henear on

trace add variable screenAxisActual write updateLamps

