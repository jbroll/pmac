#!/data/mmti/bin/tclkit8.6
#
package require Tk

source /data/mmti/src/mmtitcl/starbase.tcl
source /data/mmti/src/msg/msg.tcl

source wheel.tcl
source 2d.tcl
source ngon.tcl
source canvas.tcl
source canvas-msg.tcl

namespace import canvas::rmov canvas::amov canvas::draw
namespace import canvas-msg::*

set c [canvas .c -width 600 -height 750]
grid  [canvas::init $c [transforms [scale 1.4 1.4] [translate -120 -150]]]

set s PMACNIRMOS

msg_client PMACNIRMOS

set ::ActiveColors  { orange grey20 }
set ::BrakesColors  { green yellow }

proc brakerect { c brk { bit ULimBit } } {
    rect $c PMACNIRMOS:${brk}Actual,0 0 10 10		\
      -outline PMACNIRMOS:${brk}OLop@ActiveColors,black	\
      -fill    PMACNIRMOS:${brk}$bit@BrakesColors,black
}


proc stack { name x y sx sy } {
    csys .c $x $y $name -scale [list $sx $sy] {
    csys .c 0 $::s:maskElevActual,0 rack  -scale { 1 -1 } {
     foreach i [iota -1 9] {
	rect .c   -200   [expr $i*15] 120  12		\
		-fill grey80 -outline $::s:maskElevOLop@ActiveColors,black {
	    txti .c -60 0 slot$i -anchor e }

	set ::masks(slot$i,y) [expr $i*15]
	set ::masks(slot$i) [rect .c   -200   [expr $i*15] 120  12		\
		-fill grey -outline $::s:maskElevOLop@ActiveColors,black {
	    txti .c -60 0 $::s:maskElevName[expr $i+2],Slot$i -anchor e }
	]
     }
    }
    }
}

stack masks 0 130 -0.8 1 
csys $c  50 0 maskArmCS -scale { -1 1 } -in masks {
    set maskArm [oval $c PMACNIRMOS:maskArmActual,0 0 10 10 -fill pink -scale { -1 1 }]
}

txti $c 60 255 "Mask Changer" -font { default 16 bold }

rect $c -130   PMACNIRMOS:maskGateActual,0 10 30 -in masks
rect $c -120 PMACNIRMOS:maskShieldActual,0  5 30 -in masks

csys $c -265 0 maskPins -in masks -scale { -1 1 } { brakerect $c maskPins AreUnLocked }

csys $c 0 0 Mainfest -rot -10 -in masks {
    csys $c PMACNIRMOS:fiberArmActual,0 0 manifest {
	rect $c 100 7 190 15 -fill grey60
	rect $c 4 5 4 10 -rot 10 -outline {} -fill grey60
	rect $c 0 0 10 2 -rot 10 -outline {} -fill grey60
	line $c 0 0 [list {*}[polygon 15 0 15 15 -start 180 -extent -100] 200 15] -width 3
    }
}
txti  $c -185 145 "Fibers" -font { default 16 bold }

txti  $c -80 -50  "Pupil Mask" -font { default 14 bold }
oval $c $s:pupilArmActual,0 -50 50 50 -rot $s:pupilMaskActual,0 -outline PMACNIRMOS:pupilMaskOLop@ActiveColors,black {

    foreach { x y } [::polygon 0 0 17 17 -sides 6] {
	oval $c $x $y 15 15 -fill {} -outline PMACNIRMOS:pupilMaskOLop@ActiveColors,black
    }
    oval $c 0 0 15 15 -fill {} -outline PMACNIRMOS:pupilMaskOLop@ActiveColors,black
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

txti  $c -180 80 "Filter\nWheels" -font { default 16 bold }

wheel $c botWheel   $params /data/mmti/etc/nirmos/botWheel_ref.tab
wheel $c topWheel   $params /data/mmti/etc/nirmos/topWheel_ref.tab

 csys $c -55 40 topBrake1 -rot 140 { csys $c 80 0 topBrake1x { brakerect $c topBrake1 } }
 csys $c -55 40 topBrake2 -rot 170 { csys $c 80 0 topBrake2x { brakerect $c topBrake2 } }
 csys $c  55 40 botBrake1 -rot  40 { csys $c 80 0 botBrake1x { brakerect $c botBrake1 } }
 csys $c  55 40 botBrake2 -rot  10 { csys $c 80 0 botBrake2x { brakerect $c botBrake2 } }

txti  $c -180 -90 "Grism\nWheel" -font { default 16 bold }

wheel $c grismWheel $params /data/mmti/etc/nirmos/grismWheel_ref.tab
 csys $c -55 -140 grismBrake1 -rot 140 { csys $c 80 0 grismBrake1x { brakerect $c grismBrake1 } }
 csys $c -55 -140 grismBrake2 -rot 170 { csys $c 80 0 grismBrake2x { brakerect $c grismBrake2 } }


line  $c 0 -50 [polygon 0 0 205 205 -sides 200 -start  90 -extent 50] -width 6 -fill grey80
line  $c 0 -50 [polygon 0 0 205 205 -sides 200 -start 100 -extent 10] -width 6 -fill grey40
csys  $c 0 -50 camera -rot PMACNIRMOS:tiltArcActual,0 -scale { -1 1 } {
    rect $c 0 -190 50 10 -fill {} -outline black
    line $c 0    0 [polygon 0 0 200 200 -sides 200 -start 35 -extent -60] -width 6 -fill grey60
    csys $c 0 0 tiltTherm  -rot  93 { csys $c 200 0 tiltThermx  { brakerect $c tiltTherm  } }
}
 csys $c 0 -50 tiltBrake1 -rot  99 { csys $c 205 0 tiltBrake1x { brakerect $c tiltBrake1 } }
 csys $c 0 -50 tiltBrake2 -rot  92 { csys $c 205 0 tiltBrake2x { brakerect $c tiltBrake2 } }

txti  $c 170 -150 "Camera\n      Tilt" -font { default 16 bold }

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

proc huh? { name indx op  } { puts "$name : [set $name]" } 
msg_subscribe PMACNIRMOS maskSelected maskSelected maskSelected

