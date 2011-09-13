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

source shutter.tcl

source /data/mmti/src/guide/stars/expstatus.tcl

namespace import canvas::rmov canvas::amov canvas::draw
namespace import canvas-msg::*

set env(PMACMEGA) $env(PMACMEGACAM)
msg_client PMACMEGA

set c [canvas .c -width 500 -height 500]
grid  [canvas::init .c]

set ::ActiveColors  { orange grey }
set ::ShutterColors { yellow black }

expstatus  CCDMEGACAM expstatus

set mega PMACMEGA

shutter $c 0 -125 .65 16 $mega

rect $c 0 100 600 204 -fill [.c cget -background]	;# Clip off shutters

txti $c -30 225 $mega:expsecs,0.0  -font { default 16 bold }
txti $c   0 225 /                  -font { default 16 bold }
txti $c  30 225 $mega:totsecs,0.0 -font { default 16 bold }


set params {
       Wheel { server PMACMEGA color { red blue green yellow purple } } 
    botWheel { x  115 y  120 size 110 radius 75 rotoff 180 }
    topWheel { x -115 y  120 size 110 radius 75 rotoff   0 }

    shapes { slot	{ rect 60 60 } }
}

wheel $c botWheel $params  /data/mmti/etc/mega/botWheel_ref.tab
wheel $c topWheel $params  /data/mmti/etc/mega/topWheel_ref.tab

