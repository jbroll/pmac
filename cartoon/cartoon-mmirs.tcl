#!//data/mmti/bin.linux/tclkit8.6
#
package require Tk

source /data/mmti/src/mmtitcl/starbase.tcl
source /data/mmti/src/msg/msg.tcl

source ../bino/canvas.tcl
source ../bino/canvas-msg.tcl

namespace import canvas::rmov canvas::amov canvas::draw
namespace import canvas-msg::*


canvas .c -width 600 -height 600
grid [canvas::init .c [transforms [scale 1 -1] [translate 300 300]]]

set ActiveColors { black yellow }
set LEDColors    { black yellow }

proc rt { r t } {
    return [list $x $y]
}

array set shapes {
    slit	{ rect 20  5 }
    slot	{ rect 20 20 }
    hole	{ circ 20 20 }

    obox	{ rect 22 22 }
    open	{ circ 22 22 }
}

proc wheel { c w x y r s tab map } {
    starbase_read T $tab

    circ $c $x $y 100 100 -color $s:${w}OLop@ActiveColors,black {
        starbase_foreachrow T -colvals {
	    try {
		foreach { shape sx sy } $::shapes([string range [string map $map $NAME] 0 3]) { break }
	    } on error message {
		continue
	    }

	    foreach { x y } [rt $r $WHEEL] break

	    $shape $c $x $y $sx $sy -rot [expr atan2($x,$y)]
	    txti $c {*}[rt $r $WHEEL] $s:${w}Name$row,$NAME
        }
    }
}

proc wfs { c w x y s tab } { 
    csys $c $x $y {
	rect $s:${w}Actual,0 $s:${w}Actual,0 10 10 -color $s:${w}OLop@ActiveColors,black
	circ 0 0 5 5 -color $s:${w}LED@LEDColors,black

	poly 0 0 [starbase_select [starbase_read T $tab] { x y }]
    }
}

msg_client PMACMMIRS

set mos { open obox }
set dek { open obox .mos slot .long slit .short slit }
set map { Y hole J hole H hole K hole HK hole zJ hole }

wheel $c mosWheel        -150  300 80 PMACMMIRS $mos /data/mmti/etc/mmirs/mosWheel_ref.tab
wheel $c dekkerWheel      150  150 80 PMACMMIRS $dek /data/mmti/etc/mmirs/dekkerWheel_ref.tab
wheel $c filter1mosWheel -150    0 80 PMACMMIRS $map /data/mmti/etc/mmirs/filter1Wheel_ref.tab
wheel $c filter2mosWheel  150 -150 80 PMACMMIRS $map /data/mmti/etc/mmirs/filter2mosWheel_ref.tab
wheel $c grismWheel       150 -300 80 PMACMMIRS $map /data/mmti/etc/mmirs/grismWheel_ref.tab


# wfs $c wfs1 -300 0 PMACMMIRS /data/mmti/src/mmirsbox/data/mmirs-guide1.tab
# wfs $c wfs2  300 0 PMACMMIRS /data/mmti/src/mmirsbox/data/mmirs-guide2.tab
# cal

