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

msg_client PMACMEGA

set c [canvas .c -width 500 -height 500]
grid  [canvas::init .c]

set shapes {
    slot	{ rect 55 55 }
    open	{ circ 70 70 }
}

wheel $c topWheel  100 100 65 -90 PMACMEGA   {} $shapes /data/mmti/etc/mega/topWheel_ref.tab
wheel $c topWheel -100 100 65  90 PMACMEGA   {} $shapes /data/mmti/etc/mega/botWheel_ref.tab


