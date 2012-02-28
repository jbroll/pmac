#!/data/mmti/bin/tclkit8.6
#
package require Tk

source /data/mmti/src/mmtitcl/starbase.tcl
source /data/mmti/src/msg/msg.tcl

source 2d.tcl
source ngon.tcl

source canvas-oo.tcl
source canvas-oo-msg.tcl

set env(PMACMEGA) $env(PMACMEGACAM)

msg_client PMACMEGA
set server PMACMEGA

#source /data/mmti/src/guide/stars/expstatus.tcl
#expstatus  CCDMEGACAM expstatus

namespace eval mega {		# Need to be in a namespace other than :: to insert the drawing commands.
    				#
    source wheel-oo.tcl
    source shutter-oo.tcl

    set mega [canvas-oo-msg create mega [canvas .c -width 500 -height 500]]
    grid  .c

    set ::ActiveColors { orange grey }
    set ::HomedColors  { red {} }
    set ::LabelColors  { {} black }

    $mega csys 0 0 page {
	shutter 0 -125 .65 16 $server

	rect 0 100 600 204 -fill [.c cget -background]	;# Clip off shutters

	text -30 225 $server:expsecs,0.0 -font { default 16 bold }
	text   0 225 /              -font { default 16 bold }
	text  30 225 $server:totsecs,0.0 -font { default 16 bold }

	set params {
	       Wheel { server PMACMEGA color { red blue green yellow purple } } 
	    botWheel { x  115 y  120 size 110 radius 75 rotoff 180 }
	    topWheel { x -115 y  120 size 110 radius 75 rotoff   0 }

	    shapes { slot	{ rect 60 60 } }
	}

	wheel botWheel $params  /data/mmti/etc/mega/botWheel_ref.tab
	wheel topWheel $params  /data/mmti/etc/mega/topWheel_ref.tab
    }
}
