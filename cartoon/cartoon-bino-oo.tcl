#!/usr/bin/env tclkit8.6
#
package require Tk

source /data/mmti/src/mmtitcl/starbase.tcl
source /data/mmti/src/msg/msg.tcl

source 2d.tcl
source ngon.tcl

source canvas-oo.tcl
source canvas-oo-msg.tcl

msg_client LAMPBINO
msg_client PMACBINO
     set s PMACBINO

proc grarm-scale { x } { return [expr { $x*.21 - 50 }] }
proc ftarm-scale { x } { return [expr { $x*.45 - 0 }] }
proc mkarm-scale { x } { return [expr { $x*.45 - 0 }] }

set incand 0
set penray 0
set henear 0

proc lamps { args } {
    set ::lamps  {} 

    catch { if { $::incand } { set ::lamps yellow } }
    catch { if { $::penray } { set ::lamps pink   } }
    catch { if { $::henear } { set ::lamps orange } }

    set ::BeamColor [list {} $::lamps ]
}

set TextColor { {} black }
set BeamColor { {} Red }
array set  BallColors { grey85 {} {} {} yellow black pink black orange black default {} }
array set  MirrColors { grey85 {} {} {} yellow red   pink red   orange red   default {} }

namespace eval bino {
    source stack-oo.tcl

    set bino [canvas-oo-msg create bino [canvas .c -width 600 -height 600]]
    grid  .c

    set ::ActiveColors  { orange grey20 }

    proc grating { n x y sx sy } {
	csys $x $y g$n -scale [list $sx $sy] -rot -30 {
	 csys 0 0 g${n}table -rot $::s:grating${n}TiltActual,0 {
	     oval   0 0  90  90 -fill white -outline $::s:grating${n}ElevOLop@ActiveColors,black
	     rect   0 0  80  10 -fill grey  -outline $::s:grating${n}ElevOLop@ActiveColors,black
	     oval $::s:grating${n}ArmActual!grarm-scale,0 0   10   10 -fill green -outline $::s:grating${n}ArmOLop@ActiveColors,black 
	 }

	 if { $sx < 1 } {
	    set anchor e
	    set total -total
	 } else {
	    set anchor w
	    set total  total
	 }

	 foreach rot {  0 15 30 45 } i { 0 1 2 3 } {
	    csys 0 0 g${n}track1 -rot $rot {
		rect 105 0  80 15   -fill grey -outline $::s:grating${n}ElevOLop@ActiveColors,black {
		    text -40 0 slot$i -anchor $anchor -fill blue -rmode $total }

	        set ::grating${n}(slot$i,y) $rot
		set ::grating${n}(slot$i) [rect  95 0 80  15		\
			-fill grey -outline $::s:grating${n}ElevOLop@ActiveColors,black {
		    text -40 0 $::s:grating${n}ElevName[expr $i+1],Slot$i -rmode $total -anchor $anchor }
		]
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

#	 rect   -160   0 120 120 -fill [.c cget -background] -outline [.c cget -background]
#	 rect    160   0 120 120 -fill [.c cget -background] -outline [.c cget -background]

	}
    }

    $bino csys 0 0 page {

	ngon   50 225 75 400 -fill green -sides 3 -rot  90 -fill LAMPBINO:shutter@BeamColor,

	csys LAMPBINO:stageAxisActual,0 0 calstage-x {
	    csys 0 LAMPBINO:stageAxisActual,0 calstage-y {
		ngon    0 50 150 800 -fill green -sides 3 -rot 180 -fill LAMPBINO:shutter@BeamColor,
	    }
	    rect  200 300 400 400 -fill grey85      -rot 45
	    rect   10 215 150  10 -fill :lamps%MirrColors,red -rot 45
	}

	rect 0 -80 600 300 -fill grey85


	shutter 1 -100 -225 1 1
	shutter 2  100 -225 1 1

	grating 1  100 -100  1 -1
	grating 2 -100 -100 -1 -1

	stack   filter 0 110  1 1 19.5
	csys 50  0 filterArmCS -scale { -1 1 } -in filter {
	    set filterArm [oval PMACBINO:filterArmActual!ftarm-scale,0 0 10 10 -fill pink -scale { -1 1 }]
	}

	stack   mask   0  90 -1 1 19.5
	csys 50  0 maskArmCS -scale { -1 1 } -in mask {
	    set maskArm    [oval PMACBINO:maskArmActual!mkarm-scale,0 0   10 10 -fill pink -scale { -1 1 }]
	}

	oval -175 225 75 75 -fill :lamps, -outline :lamps%BallColors, {
	    text 0 -20 Incand -fill :incand@TextColor,
	    text 0   0 HeNeAr -fill :henear@TextColor,
	    text 0  20 Penray -fill :penray@TextColor,
	}


if { 0 } {
	csys 0 200 focalplane {
	    #rect 0 0 150 150   -fill {} -outline black

	    rect PMACBINO:wfsXPos,0 PMACBINO:wfsYPos,-50 25 25 -fill {} -outline black {
		text 0 0 WFS     -fill black
	    }

	    text 0 50 SOG      -fill black
	    rect 0 50 25 25    -fill {} -outline black
        }
}

	# Guider 1
	#
	rect -270 0 40 300  -fill {} -outline black
	rect -270 0 40 40   -fill {} -outline black
	text -270 0 G1     

	# Guider 2
	#
	rect  270 0 40 300  -fill {} -outline black
	rect  270 0 40 40   -fill {} -outline black
	text  270 0 G2     -tag xxx

	proc itemSelected { item args } {
		variable ${item}Arm

	    set slot [msg_get PMACBINO ${item}ElevSlot]

	puts "$item [set ::${item}Selected]"

	    if { [set ::${item}Selected] ne "" } {
		bino amov [set ::${item}($slot)]  -50 0 0 [set ${item}Arm]
		bino draw [set ::${item}($slot)]
	    } else {
		bino amov [set ::${item}($slot)] -170 [set ::${item}($slot,y)] 0 ${item}rack
		bino draw [set ::${item}($slot)]
	    }
	}

	msg_subscribe PMACBINO     maskSelected     maskSelected "[namespace current]::itemSelected mask"
	msg_subscribe PMACBINO   filterSelected   filterSelected "[namespace current]::itemSelected filter"
	msg_subscribe PMACBINO grating1Selected grating1Selected "[namespace current]::itemSelected grating1"
	msg_subscribe PMACBINO grating2Selected grating2Selected "[namespace current]::itemSelected grating2"

	msg_subscribe LAMPBINO henear          henear lamps
	msg_subscribe LAMPBINO penray          penray lamps
	msg_subscribe LAMPBINO incand          incand lamps
    }
}

