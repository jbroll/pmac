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

set c [canvas .c -width 575 -height 625]
grid  [canvas::init $c]

set s PMACMMIRS

set ActiveColors { orange black }
set    LEDColors { black yellow }
set   GateColors { red   black  }
array set GateFill { open {} close yellow default {} }

proc wfs { c w x y s tab } { 
    csys $c $x $y $w -scale 2.0 {
	rect $c $s:${w}XActual,0 $s:${w}YActual,0 10 10 -fill {} -outline $s:${w}XOLop@ActiveColors,black
	oval $c 0 0 10 10 -fill black -outline black

	poly $c 0 0 [join [starbase_select [starbase_read T $tab] { x y }]] -fill {} -outline black
    }
}

msg_client PMACMMIRS

set params {
        mosWheel { x -50 y  175 size 70 radius 50 rotoff   0 text 0 server PMACMMIRS map { open obox } color {} }
     dekkerWheel { x  45 y  175 size 65 radius 45 rotoff 180 text 0 server PMACMMIRS
			             map { open obox .slot1 slit .slot2 short .slot3 skip .slot4 slot } color {} }
    filter1Wheel { x -50 y    0 size 75 radius 50 rotoff   0 text 1 server PMACMMIRS             map {} color {} }
    filter2Wheel { x  50 y    0 size 75 radius 50 rotoff 180 text 1 server PMACMMIRS             map {} color {} }
      grismWheel { x  50 y -155 size 75 radius 50 rotoff 180 text 1 server PMACMMIRS             map {} color {} }

    shapes {
	slit	{ rect 05 25 }
	shor	{ rect 05 15 }
	slot	{ rect 15 25 }
	obox	{ rect 30 30 }

	hole 	{ oval 40 40 }
	open	{ oval 45 45 }
    }
}

proc gate { value } { expr $value/1.665 }

csys $c 0 -50 page {
    wheel $c     mosWheel $params /data/mmti/etc/mmirs/mosWheel_ref.tab
    wheel $c  dekkerWheel $params /data/mmti/etc/mmirs/dekkerWheel_ref.tab
    wheel $c filter1Wheel $params /data/mmti/etc/mmirs/filter1Wheel_ref.tab
    wheel $c filter2Wheel $params /data/mmti/etc/mmirs/filter2Wheel_ref.tab
    wheel $c   grismWheel $params /data/mmti/etc/mmirs/grismWheel_ref.tab

    wfs $c wfsg1 -140 50 PMACMMIRS /data/mmti/src/mmirsbox/data/mmirs-guide1.tab
    wfs $c wfsg2  140 50 PMACMMIRS /data/mmti/src/mmirsbox/data/mmirs-guide2.tab


    csys $c -100 85 gate {
	rect $c $s:gateValveActual!gate,0 0 100 10 -fill $s:gateValveName%GateFill, -outline $s:gateValveOLop@GateColors,black {
	    txti $c -70 0 Gate
	}
    }

    csys $c 170 320 lamps {
	txti $c   0  20 "Lamps:"
	oval $c   0   0 15 15 -fill {} -outline black { txti $c 20 0 "Dim"    -justify left -anchor w }
	oval $c   0 -20 15 15 -fill {} -outline black { txti $c 20 0 "Bright" -justify left -anchor w }
	oval $c   0 -40 15 15 -fill {} -outline black { txti $c 20 0 "Penray" -justify left -anchor w }
    }

    rect $c   0 300 100 10 -rot -45 -fill {} -fill grey50 {
	txti $c -30 60 "Cal Stage"
    }

    txti $c -100 -250 "Detector Focus" -font bold
    rect $c    0 -250  65 4
    txti $c   70 -250 $s:focusCamActual,0.0
}

