#!/data/mmti/bin/tclkit8.6
#
package require Tk

source /data/mmti/src/mmtitcl/starbase.tcl
source /data/mmti/src/msg/msg.tcl

source 2d.tcl
source ngon.tcl

source canvas-oo.tcl
source canvas-oo-msg.tcl

msg_client PMACMMIRS
     set s PMACMMIRS

namespace eval mmirs {		# Need to be in a namespace other than :: to insert the drawing commands.
    				#
    source wheel-oo.tcl

    set mmirs [canvas-oo-msg create mmirs [canvas .c -width 575 -height 625]]
    grid  .c

    set ActiveColors   { orange black }
    set    LEDColors   { black yellow }
    set   GateColors   { red   black  }
    array set GateFill { open {} close yellow default {} }

    proc wfs { w x y s tab } { 
	csys $x $y $w -scale 2.0 {
	    rect $s:${w}XPos,0 $s:${w}YPos,0 10 10 -fill {} -outline $s:${w}XOLop@ActiveColors,black
	    oval 0 0 10 10 -fill $s:${w}LEDEnbl@LEDColors,black -outline black

	    poly 0 0 [join [starbase_select [starbase_read T $tab] { x y }]] -fill {} -outline black
	}
    }

    set params {
	       Wheel { server PMACMMIRS }

	    mosWheel { x -50 y  175 size 70 radius 50 rotoff   0 text 0 map { open obox } outline grey50 }
	 dekkerWheel { x  45 y  175 size 65 radius 45 rotoff 180 text 0 
					 map { open obox .slot1 slit .slot2 short .slot3 skip .slot4 slot } }
	filter1Wheel { x -50 y    0 size 75 radius 50 rotoff   0 }
	filter2Wheel { x  50 y    0 size 75 radius 50 rotoff 180 }
	  grismWheel { x  50 y -155 size 75 radius 50 rotoff 180 }

	shapes {
	    slit     { rect 05 25 }
	    shor     { rect 05 15 }
	    slot     { rect 15 25 }
	    obox     { rect 30 30 }

	    hole     { oval 40 40 }
	    open     { oval 45 45 }
	}
    }

    proc gate { value } { expr $value/1.665 }

    $mmirs csys 0 -50 page {
	wheel     mosWheel $params /data/mmti/etc/mmirs/mosWheel_ref.tab
	wheel  dekkerWheel $params /data/mmti/etc/mmirs/dekkerWheel_ref.tab
	wheel filter1Wheel $params /data/mmti/etc/mmirs/filter1Wheel_ref.tab
	wheel filter2Wheel $params /data/mmti/etc/mmirs/filter2Wheel_ref.tab
	wheel   grismWheel $params /data/mmti/etc/mmirs/grismWheel_ref.tab

#	wfs wfsg1 -140 50 PMACMMIRS /data/mmti/src/mmirsbox/data/mmirs-guide1.tab
#	wfs wfsg2  140 50 PMACMMIRS /data/mmti/src/mmirsbox/data/mmirs-guide2.tab


	csys -100 85 gate {
	    rect $s:gateValveActual!gate,0 0 100 10 -fill $s:gateValveName%GateFill, -outline $s:gateValveOLop@GateColors,black {
		text -70 0 Gate
	    }
	}

	csys 170 320 lamps {
	    text 0  20 "Lamps:"
	    oval 0   0 15 15 -fill {} -outline black { text 20 0 "Dim"    -justify left -anchor w }
	    oval 0 -20 15 15 -fill {} -outline black { text 20 0 "Bright" -justify left -anchor w }
	    oval 0 -40 15 15 -fill {} -outline black { text 20 0 "Penray" -justify left -anchor w }
	}

	rect PMACMMIRS:pickoffStageActual,0 300 100 10 -rot -45 -fill {} -fill grey50 {
	    text -30 60 "Cal Stage"
	}

	text -100 -250 "Detector Focus" -font bold
	rect    0 -250  65 4
	text   70 -250 $s:focusCamActual,0.0
    }
}

