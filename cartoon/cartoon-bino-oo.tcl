#!/usr/bin/env tclkit8.6
#
package require Tk

source /data/mmti/src/mmtitcl/starbase.tcl
source /data/mmti/src/msg/msg.tcl

source 2d.tcl
source ngon.tcl

source canvas-oo.tcl
source canvas-oo-msg.tcl

msg_client PMACBINO
     set s PMACBINO

proc grarm-scale { x } { return [expr { $x*.21 - 50 }] }
proc ftarm-scale { x } { return [expr { $x*.45 - 0 }] }
proc mkarm-scale { x } { return [expr { $x*.45 - 0 }] }

namespace eval bino {
    source stack-oo.tcl

    set bino [canvas-oo-msg create bino [canvas .c -width 600 -height 600]]
    grid  .c

    set ::ActiveColors  { orange grey20 }

    proc grating { n x y sx sy } {
	csys $x $y g$n -scale [list $sx $sy] {
	 csys 0 0 g${n}table -rot $::s:grating${n}TiltActual,0 {
	     oval   0 0 100 100 -fill white -outline $::s:grating${n}ElevOLop@ActiveColors,black
	     rect   0 0  90  10 -fill grey  -outline $::s:grating${n}ElevOLop@ActiveColors,black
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
		rect 105 0  90 15   -fill grey -outline $::s:grating${n}ElevOLop@ActiveColors,black {
		    text -40 0 slot$i -anchor $anchor -fill blue -rmode $total }

	        set ::grating${n}(slot$i,y) $rot
		set ::grating${n}(slot$i) [rect 105 0 90  15		\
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

	 rect   -160   0 120 120 -fill [.c cget -background] -outline [.c cget -background]
	 rect    160   0 120 120 -fill [.c cget -background] -outline [.c cget -background]

	}
    }

    $bino csys 0 0 page {
	shutter 1    0    5 1 1
	shutter 2    0 -120 1 1

	grating 1  100 -200  1 -1
	grating 2 -100 -200 -1 -1

	stack   filter 0 110  1 1 19.5
	csys 50  0 filterArmCS -scale { -1 1 } -in filter {
	    set filterArm [oval PMACBINO:filterArmActual!ftarm-scale,0 0 10 10 -fill pink -scale { -1 1 }]
	}
	stack   mask   0  90 -1 1 19.5
	csys 50  0 maskArmCS -scale { -1 1 } -in mask {
	    set maskArm    [oval PMACBINO:maskArmActual!mkarm-scale,0 0   10 10 -fill pink -scale { -1 1 }]
	}

	csys 0 200 focalplane {
	    rect 0 0 150 150   -fill {} -outline black

	    rect PMACBINO:wfsXPos,0 PMACBINO:wfsYPos,-50 25 25 -fill {} -outline black {
		text 0 0 WFS     -fill black
	    }

	    text 0 50 SOG      -fill black
	    rect 0 50 25 25    -fill {} -outline black

	    rect -90 0 25 150  -fill {} -outline black
	    rect -90 0 25 25   -fill {} -outline black
	    text -90 0 G1     

	    rect  90 0 25 150  -fill {} -outline black
	    rect  90 0 25 25   -fill {} -outline black
	    text  90 0 G2     -tag xxx
        }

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

	msg_subscribe PMACBINO   maskSelected   maskSelected "[namespace current]::itemSelected mask"
	msg_subscribe PMACBINO filterSelected filterSelected "[namespace current]::itemSelected filter"
    }
}

