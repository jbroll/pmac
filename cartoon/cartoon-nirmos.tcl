#!/usr/bin/env tclkit8.6
#
package require Tk

source /$env(HOME)/src/jbr.tcl/starbase.tcl
source /$env(HOME)/src/jbr.tcl/msg/msg.tcl
source /$env(HOME)/src/jbr.tcl/func.tcl

source 2d.tcl
source ngon.tcl

source canvas-oo.tcl
source canvas-msg.tcl


set ::env(PMACNIRMOS) .:3422

msg_client PMACNIRMOS
     set s PMACNIRMOS


namespace eval nirmos {
    source wheel.tcl
    source stack.tcl

    set nirm [canvas-msg create nirm [canvas .c -width 600 -height 750]	\
		[list [transforms [scale 1.4 1.4] [translate -120 -150]]]]
    grid  .c

    set ::ActiveColors  { orange grey20 }
    set ::BrakesColors  { green yellow }

    proc brakerect { brk { bit ULimBit } } {
	rect PMACNIRMOS:${brk}Actual,0 0 10 10		\
	  -outline PMACNIRMOS:${brk}OLop@ActiveColors,black	\
	  -fill    PMACNIRMOS:${brk}$bit@BrakesColors,black
    }


    nirm csys 0 0 page {
	stack masks 5 0 130 -0.8 1 19

	csys 50 0 maskArmCS -scale { -1 1 } -in masks {
	    set maskArm [oval PMACNIRMOS:maskArmActual,0 0 10 10 -fill pink -scale { -1 1 }]
	}

	text 60 255 "Mask Changer" -font { default 16 bold }

	rect -130   PMACNIRMOS:maskGateActual,0 10 30 -in masks
	csys -120 15 maskshield -in masks -rot PMACNIRMOS:maskShieldActual,0 { rect 0 15 5 30 }

	csys -265 0 maskPins -in masks -scale { -1 1 } { brakerect maskPins AreUnLocked }

	csys 0 0 Mainfest -rot -10 -in masks {
	    csys PMACNIRMOS:fiberArmActual,0 0 manifest {
		rect 100 7 190 15 -fill grey60
		rect 4 5 4 10 -rot 10 -outline {} -fill grey60
		rect 0 0 10 2 -rot 10 -outline {} -fill grey60
		line 0 0 [list {*}[polygon 15 0 15 15 -start 180 -extent -100] 200 15] -width 3
	    }
	}
	text  -185 145 "Fibers" -font { default 16 bold }

	text  -80 -50  "Pupil Mask" -font { default 14 bold }
	oval $s:pupilArmActual,0 -50 50 50 -rot $s:pupilMaskActual,0 -outline PMACNIRMOS:pupilMaskOLop@ActiveColors,black {

	    foreach { x y } [::polygon 0 0 17 17 -sides 6] {
		oval $x $y 15 15 -fill {} -outline PMACNIRMOS:pupilMaskOLop@ActiveColors,black
	    }
	    oval 0 0 15 15 -fill {} -outline PMACNIRMOS:pupilMaskOLop@ActiveColors,black
	}

	set params {
	    topWheel   { x -55 y   40 size 80 radius 55 rotoff   0 text 1 server PMACNIRMOS  map {} color {} }
	    botWheel   { x  55 y   40 size 80 radius 55 rotoff 180 text 1 server PMACNIRMOS  map {} color {} wheelcolor grey85 }
	    grismWheel { x -55 y -140 size 80 radius 55 rotoff   0 text 1 server PMACNIRMOS  map {} color {} }

	    shapes {
		hole 	{ oval 40 40 }
		open	{ oval 45 45 }
	    }
	}

	text  -180 80 "Filter\nWheels" -font { default 16 bold }

	wheel botWheel   $params /data/mmti/etc/nirmos/botWheel_ref.tab
	wheel topWheel   $params /data/mmti/etc/nirmos/topWheel_ref.tab

	 csys -55 40 topBrake1 -rot 140 { csys 80 0 topBrake1x { brakerect topBrake1 } }
	 csys -55 40 topBrake2 -rot 170 { csys 80 0 topBrake2x { brakerect topBrake2 } }
	 csys  55 40 botBrake1 -rot  40 { csys 80 0 botBrake1x { brakerect botBrake1 } }
	 csys  55 40 botBrake2 -rot  10 { csys 80 0 botBrake2x { brakerect botBrake2 } }

	text  -180 -90 "Grism\nWheel" -font { default 16 bold }

	wheel grismWheel $params /data/mmti/etc/nirmos/grismWheel_ref.tab
	 csys -55 -140 grismBrake1 -rot 140 { csys 80 0 grismBrake1x { brakerect grismBrake1 } }
	 csys -55 -140 grismBrake2 -rot 170 { csys 80 0 grismBrake2x { brakerect grismBrake2 } }


	line  0 -50 [polygon 0 0 205 205 -sides 200 -start  90 -extent 50] -width 6 -fill grey80
	line  0 -50 [polygon 0 0 205 205 -sides 200 -start 100 -extent 10] -width 6 -fill grey40
	csys  0 -50 camera -rot PMACNIRMOS:tiltArcActual,0 -scale { -1 1 } {
	    rect 0 -190 50 10 -fill {} -outline black
	    line 0    0 [polygon 0 0 200 200 -sides 200 -start 35 -extent -60] -width 6 -fill grey60
	    csys 0 0 tiltTherm  -rot  93 { csys 200 0 tiltThermx  { brakerect tiltTherm  } }
	}
	 csys 0 -50 tiltBrake1 -rot  99 { csys 205 0 tiltBrake1x { brakerect tiltBrake1 } }
	 csys 0 -50 tiltBrake2 -rot  92 { csys 205 0 tiltBrake2x { brakerect tiltBrake2 } }

	text  170 -150 "Camera\n      Tilt" -font { default 16 bold }

	proc maskSelected { args } {
	    set slot [msg_get PMACNIRMOS maskElevSlot]

	    if { $::maskSelected ne "" } {
		amov $::c $::masks($slot)  -50 0 0 $::maskArm
		draw $::c $::masks($slot)
	    } else {
		amov $::c $::masks($slot) -200 $::masks($slot,y) 0 rack
		draw $::c $::masks($slot)
	    }
	}

	msg_subscribe PMACNIRMOS maskSelected maskSelected maskSelected
    }
}
