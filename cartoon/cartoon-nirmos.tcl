#!//data/mmti/bin.linux/tclkit8.6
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

set c [canvas .c -width 450 -height 550]
grid  [canvas::init $c]

set s PMACNIRMOS

msg_client PMACNIRMOS


proc stack { name x y sx sy } {
    csys .c $x $y $name -scale [list $sx $sy] {
     foreach i [iota 0 9] {
	set ::masks($i) [rect .c   -200   [expr $i*15] 120  10  -fill grey -outline black { txti .c 0 0 PMACNIRMOS:maskName$i,Slot$i }]
     }
    }
}

stack masks 0 130 -0.8 1 
oval $c -120 0 10 10 -fill red -in masks

oval $c $s:pupilArmActual,0 -50 50 50 -rot $s:pupilMaskActual,0 {
    foreach { x y } [::polygon 0 0 17 17 -sides 6] {
	oval $c $x $y 15 15 -fill {}
    }
    oval $c 0 0 15 15 -fill {}
}

set params {
    topWheel   { x -55 y   40 size 80 radius 55 rotoff   0 text 1 server PMACNIRMOS  map {} color {} }
    botWheel   { x  55 y   40 size 80 radius 55 rotoff 180 text 1 server PMACNIRMOS  map {} color {} }
    grismWheel { x -55 y -140 size 80 radius 55 rotoff 180 text 1 server PMACNIRMOS  map {} color {} }

    shapes {
	hole 	{ oval 40 40 }
	open	{ oval 45 45 }
    }
}

wheel $c topWheel   $params /data/mmti/etc/nirmos/topWheel_ref.tab
wheel $c botWheel   $params /data/mmti/etc/nirmos/botWheel_ref.tab
wheel $c grismWheel $params /data/mmti/etc/nirmos/grismWheel_ref.tab

csys  $c 0 -155 camera -rot -25 {
	rect $c 0 -100 50 10 -fill {} -outline black
}
