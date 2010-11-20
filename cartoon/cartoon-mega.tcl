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


wheel $c topWheel  100  0 80 PMACMMIRS   {} /data/mmti/etc/mega/topWheel_ref.tab
wheel $c topWheel -100  0 80 PMACMMIRS   {} /data/mmti/etc/mega/botWheel_ref.tab


