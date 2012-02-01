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

namespace import canvas::rmov canvas::amov canvas::draw
namespace import canvas-msg::*

set c [canvas .c -width 570 -height 610]
grid  [canvas::init $c]

set s PMACMMIRS

set ActiveColors { orange black }
set    LEDColors { black yellow }
set   GateColors { red   black  }
set  HomedColors { red {} }

array set GateFill { open {} close yellow default {} }

proc wfs { c w x y s tab } { 
    csys $c $x $y $w -scale 2.0 {
	txti   $c [expr 30 * ($x > 0 ? 1 : -1)] 0 "$w\nNot Homed" -font { default 12 } -fill $s:${w}Homed@HomedColors,red

	rect $c $s:${w}XPos,0 $s:${w}YPos,0 10 10 -fill {} -outline $s:${w}XOLop@ActiveColors,black
	oval $c 0 0 10 10 -fill $s:${w}LEDEnbl@LEDColors,black -outline black

	poly $c 0 0 [join [starbase_select [starbase_read T $tab] { x y }]] -fill {} -outline black
    }
}

msg_client PMACMMIRS
msg_client LAMPMMIRS

set params {
    	   Wheel { server PMACMMIRS wheelwidth 1 holewidth 1 wheelfont { default 16 bold } }

        mosWheel { x -60 y  185 size 80 radius 60 rotoff   0 text 0 map { open obox } outline grey50 }
     dekkerWheel { x  53 y  185 size 68 radius 53 rotoff 180 text 0   
			             map { open obox .long slit .short short dark slot .mos slot }
				   color { {} {} {} {} {} grey } 
	}
    filter1Wheel { x -60 y    7 size 83 radius 60 rotoff   0 map { Y hole J hole K hole H hole dark hole } color { {} {} {} grey } }
    filter2Wheel { x  60 y    7 size 83 radius 60 rotoff 180 map { HK hole zJ hole } }
      grismWheel { x  60 y -155 size 83 radius 60 rotoff 180 map { HK hole  J hole H hole } }

    shapes {
	slit	{ rect  5 25 }
	shor	{ rect  5 10 }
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


    csys $c -100 97 gate {
	rect $c $s:gateValveActual!gate,0 0 100 10 -fill $s:gateValveName%GateFill, -outline $s:gateValveOLop@GateColors,black {
	    txti $c -70 0 Gate
	}
    }

    csys $c -240 320 lamps {
	txti $c   0  20 "Lamps:"
	oval $c   0   0 15 15 -fill LAMPMMIRS:dimContinuum@LEDColors,black    -outline black { txti $c 20 0 "Dim"    -justify left -anchor w }
	oval $c   0 -20 15 15 -fill LAMPMMIRS:brightContinuum@LEDColors,black -outline black { txti $c 20 0 "Bright" -justify left -anchor w }
	oval $c   0 -40 15 15 -fill LAMPMMIRS:penray@LEDColors,black          -outline black { txti $c 20 0 "Penray" -justify left -anchor w }
    }

    csys $c -25 310 lpick {
	txti   $c 100 0 "Lamp Pickoff\nNot Homed" -font { default 12 } -fill $s:pickoffStageHomed@HomedColors,red

	rect $c   $s:pickoffStageActual,0 0 100 10 -rot -45 -fill {} -fill grey50 {
	    txti $c -30 60 "Lamp\nPickoff"
	}
    }

    txti   $c -220 -230 "Det Focus\nNot Homed" -font { default 12 } -fill $s:focusCamHomed@HomedColors,red

    txti $c -130 -230 "Detector\nFocus"     -font { default 12 }
    rect $c    0 -248  65 4
    txti $c  -70 -235 $s:focusCamActual,0.0 -font { default 12 bold }
}
