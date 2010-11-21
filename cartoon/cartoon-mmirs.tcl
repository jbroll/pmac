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

set c [canvas .c -width 700 -height 700]
grid  [canvas::init $c [transforms [scale 1 -1] [translate 350 350]]]

set ActiveColors { black yellow }
set    LEDColors { black yellow }

proc wfs { c w x y s tab } { 
    csys $c $x $y $w -scale 2.0 {
	rect $c $s:${w}Actual,0 $s:${w}Actual,0 10 10 -fill {} -outline $s:${w}OLop@ActiveColors,black
	circ $c 0 0 5 5 -fill black -outline black

	poly $c 0 0 [starbase_select [starbase_read T $tab] { x y }] -fill {} -outline black
    }
}

msg_client PMACMMIRS

set mos { open obox }
set dek { open obox .slot1 slit .slot2 short .slot3 skip .slot4 slot }

set shapes {
    slit	{ rect 05 20 }
    shor	{ rect 05 10 }
    slot	{ rect 20 20 }
    obox	{ rect 25 25 }

    hole 	{ circ 50 50 }
    open	{ circ 55 55 }
}


wheel $c mosWheel        -80  210 80  90 PMACMMIRS $mos $shapes /data/mmti/etc/mmirs/mosWheel_ref.tab
wheel $c dekkerWheel      80  210 80 -90 PMACMMIRS $dek $shapes /data/mmti/etc/mmirs/dekkerWheel_ref.tab
wheel $c filter1mosWheel -80    0 70  90 PMACMMIRS   {} $shapes /data/mmti/etc/mmirs/filter1Wheel_ref.tab
wheel $c filter2mosWheel  80    0 70 -90 PMACMMIRS   {} $shapes /data/mmti/etc/mmirs/filter2Wheel_ref.tab
wheel $c grismWheel       80 -210 70 -90 PMACMMIRS   {} $shapes /data/mmti/etc/mmirs/grismWheel_ref.tab

wfs $c wfs1 -200 0 PMACMMIRS /data/mmti/src/mmirsbox/data/mmirs-guide1.tab
wfs $c wfs2  200 0 PMACMMIRS /data/mmti/src/mmirsbox/data/mmirs-guide2.tab

