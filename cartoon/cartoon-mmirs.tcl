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

set c [canvas .c -width 575 -height 600]
grid  [canvas::init $c]

set s PMACMMIRS

set ActiveColors { yellow black }
set    LEDColors { black yellow }
set   GateColors { red   black  }
array set GateFill { open {} close yellow default {} }

proc wfs { c w x y s tab } { 
    csys $c $x $y $w -scale 2.0 {
	rect $c $s:${w}XActual,0 $s:${w}YActual,0 10 10 -fill {} -outline $s:${w}XOLop@ActiveColors,black
	oval $c 0 0 5 5 -fill black -outline black

	poly $c 0 0 [join [starbase_select [starbase_read T $tab] { x y }]] -fill {} -outline black
    }
}

msg_client PMACMMIRS

set mos { open obox }

set params {
        mosWheel { x -50 y  175 size 75 radius 55 rotoff   0 text 0 server PMACMMIRS map { open obox } color {} }
     dekkerWheel { x  50 y  175 size 75 radius 55 rotoff 180 text 0 server PMACMMIRS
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

    wfs $c wfsg1 -145 50 PMACMMIRS /data/mmti/src/mmirsbox/data/mmirs-guide1.tab
    wfs $c wfsg2  145 50 PMACMMIRS /data/mmti/src/mmirsbox/data/mmirs-guide2.tab


    csys $c -100 85 gate {
	rect $c $s:gateValveActual!gate,0 0 100 10 -fill $s:gateValveName%GateFill,black -outline $s:gateValveOLop@GateColors,black {
	    txti $c -70 0 Gate
	}
    }

    oval $c 170 335 15 15 -fill {} -outline black
    oval $c 170 325 15 15 -fill {} -outline black
    oval $c 170 295 15 15 -fill {} -outline black

    rect $c   0 300 100 10 -rot -45 -fill {} -outline black {
	txti $c -30 60 "Cal Stage"
    }
}

