#!//data/mmti/bin.linux/tclkit8.6
#
package require Tk

source /data/mmti/src/msg/msg.tcl

source ../bino/canvas.tcl
source ../bino/canvas-msg.tcl


namespace import canvas::rmov canvas::amov canvas::draw
namespace import canvas-msg::*


canvas .c -width 600 -height 600
grid [canvas::init .c [transforms [scale 1 -1] [translate 300 300]]]

set DEG2RAD [expr {4*atan(1)*2/360}]


proc filter { n x0 y0 } {
    set penta [lrange [canvas::rp 60 60 -sides 5] 0 end-2]

    csys .c $x0 $y0 flt$n {
	foreach { x y } $penta color { yellow blue purple green red } f { 1 2 3 4 5 } {
	    rect .c $x $y 50 50 -rot [expr atan2($x, $y)/$::DEG2RAD] -fill $color
	    txti .c $x $y :flt$n$f,$color
	}
    }
}

filter 1  100 0
filter 2 -100 0


