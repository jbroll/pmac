#!//data/mmti/bin.linux/tclkit8.6
#
package require Tk

source /data/mmti/src/mmtitcl/starbase.tcl
source /data/mmti/src/msg/msg.tcl

source wheel.tcl
source canvas.tcl
source canvas-msg.tcl

namespace import canvas::rmov canvas::amov canvas::draw
namespace import canvas-msg::*

set c [canvas .c -width 450 -height 700]
grid  [canvas::init $c]

set s PMACNIRMOS

msg_client PMACNIRMOS


proc stack { name x y sx sy } {
    csys .c $x $y $name -scale [list $sx $sy] {
     rect .c   -200   0 120  10  -fill grey -outline black { txti .c 0 0 Text }
     rect .c   -200  15 120  10  -fill grey -outline black
     rect .c   -200  30 120  10  -fill grey -outline black
     rect .c   -200  45 120  10  -fill grey -outline black
     rect .c   -200  60 120  10  -fill grey -outline black
     rect .c   -200  75 120  10  -fill grey -outline black
     rect .c   -200  90 120  10  -fill grey -outline black
     rect .c   -200 105 120  10  -fill grey -outline black
     rect .c   -200 120 120  10  -fill grey -outline black
     rect .c   -200 135 120  10  -fill grey -outline black
    }
}

stack masks 0 180 -0.8 1 
oval $c -120 0 10 10 -fill red -in masks

oval $c $s:pupilPickoffActual,0 100 50 50 -rot $s:pupilMaskActual,0 {
    foreach { x y } [::polygon 0 0 17 17 -sides 6] {
	oval $c $x $y 15 15 -fill {}
    }
    oval $c 0 0 15 15 -fill {}
}

set params {
    filterTop  { x -50 y    0 size 75 radius 50 rotoff   0 text 1 server PMACNIRMOS  map {} color {} }
    filterBot  { x  50 y    0 size 75 radius 50 rotoff 180 text 1 server PMACNIRMOS  map {} color {} }
    grismWheel { x -50 y -155 size 75 radius 50 rotoff 180 text 1 server PMACNIRMOS  map {} color {} }

    shapes {
	hole 	{ oval 40 40 }
	open	{ oval 45 45 }
    }
}

wheel $c filterTop   $params /data/mmti/etc/nirmos/filterTop_ref.tab
wheel $c filterBot   $params /data/mmti/etc/nirmos/filterBot_ref.tab
wheel $c  grismWheel $params /data/mmti/etc/nirmos/grismWheel_ref.tab

csys  $c 0 -155 camera -rot -25 {
	rect $c 0 -100 50 10 -fill {} -outline black
}
