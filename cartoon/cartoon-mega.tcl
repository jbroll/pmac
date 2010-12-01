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

set ::ShutterColors { yellow black }

set mega PMACMEGA

proc wfsx { value } { expr $value*2 }


csys $c 0 -125 camera -scale .7 {
    rect $c 0   0 266 258 -fill blue
    rect $c 0  150  64  28 -fill blue
    rect $c 0 -150  64  28 -fill blue

    poly $c $mega:s,0    0 {
	    0    -364
	    0    -221
	    203  -221
	    203  -153
	    0    -153
	    0     153
	    203   153
	    203   221
	    0     221
	    0     288
	    387   288
	    387  -364
    } -scale .85 -fill $mega:largeBladeOLop@ShutterColors,black

    poly $c $mega:l,0    0 {
	    0    -402
	    0    -221
	    -203 -221
	    -203 -153
	    0    -153
	    0     153
	    -203  153
	    -203  221
	    0     221
	    0     403
	    -387  403
	    -387 -402
    } -scale .85 -fill $mega:largeBladeOLop@ShutterColors,black

    csys $c 460 0 wfs -scale { -1 1 } {
	rect $c $mega:wfsMActual!wfsx,0 0 250 250 -fill orange {
	    txti $c 0 0 "WFS" -font { times 20 }
	}
    }

}

rect $c 0 100 600 204 -fill [.c cget -background]	;# Clip off shutters

set params {
    botWheel { x -110 y  120 size 100 radius 65 rotoff   0 text 1 server PMACMEGA map {} color { red green purple blue yellow } }
    topWheel { x  110 y  120 size 100 radius 65 rotoff 180 text 1 server PMACMEGA map {} color { red green purple blue yellow } }

    shapes {
	slot	{ rect 55 55 }
	open	{ oval 70 70 }
    }
}

wheel $c botWheel $params  /data/mmti/etc/mega/botWheel_ref.tab
wheel $c topWheel $params  /data/mmti/etc/mega/topWheel_ref.tab

