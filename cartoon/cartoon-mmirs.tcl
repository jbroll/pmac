#!/usr/bin/env tclkit8.6
#
package require Tk

source /$env(HOME)/src/jbr.tcl/starbase.tcl
source /$env(HOME)/src/jbr.tcl/msg/msg.tcl
source /$env(HOME)/src/jbr.tcl/func.tcl

source 2d.tcl
source ngon.tcl

source canvas-oo.tcl
source canvas-msg.tcl

msg_client PMACMMIRS
msg_client LAMPMMIRS
     set s PMACMMIRS

namespace eval mmirs {		# Need to be in a namespace other than :: to insert the drawing commands.
    				#
    source wheel.tcl

    set mmirs [canvas-msg create mmirs [canvas .c -width 570 -height 610]]
    grid  .c

    set ::ActiveColors { orange black }
    set  ::LEDColors   { black yellow }
    set ::GateColors   { red   black  }
    set ::HomedColors  { red {} }
    set ::LabelColors  { {} black }

    array set GateFill { open {} close yellow default {} }

    proc wfs { w x y s tab } { 
	csys $x $y $w -scale 2.0 {
	    text [expr 30 * ($x > 0 ? 1 : -1)] 0 "$w\nNot Homed" -font { default 12 } -fill $s:${w}Homed@HomedColors,red

	    rect $s:${w}XPos,0 $s:${w}YPos,0 10 10 -fill {} -outline $s:${w}XOLop@ActiveColors,black
	    oval 0 0 10 10 -fill $s:${w}LEDEnbl@LEDColors,black -outline black

	    poly 0 0 [join [starbase_select [starbase_read T $tab] { x y }]] -fill {} -outline black
	}
    }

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
	    slit    { rect  5 25 }
	    shor    { rect  5 10 }
	    slot    { rect 15 25 }
	    obox    { rect 30 30 }

	    hole    { oval 40 40 }
	    open    { oval 45 45 }
	}
    }

    proc ::gate { value } { expr $value/1.665 }

    $mmirs csys 0 -50 page {
	wheel     mosWheel $params /data/mmti/etc/mmirs/mosWheel_ref.tab
	wheel  dekkerWheel $params /data/mmti/etc/mmirs/dekkerWheel_ref.tab
	wheel filter1Wheel $params /data/mmti/etc/mmirs/filter1Wheel_ref.tab
	wheel filter2Wheel $params /data/mmti/etc/mmirs/filter2Wheel_ref.tab
	wheel   grismWheel $params /data/mmti/etc/mmirs/grismWheel_ref.tab

	wfs wfsg1 -145 50 $s /data/mmti/src/mmirsbox/data/mmirs-guide1.tab
	wfs wfsg2  145 50 $s /data/mmti/src/mmirsbox/data/mmirs-guide2.tab


	csys -100 97 gate {
	    rect $s:gateValveActual!gate,0 0 100 10 -outline $s:gateValveOLop@GateColors,black	\
						    -fill $s:gateValveName%GateFill,		{
		text -70 0 Gate
	    }
	}

	csys -240 320 lamps {
	    text 0  20 "Lamps:"
	    oval 0   0 15 15 -fill LAMPMMIRS:dimContinuum@LEDColors,black    -outline black { text 20 0 "Dim"    -justify left -anchor w }
	    oval 0 -20 15 15 -fill LAMPMMIRS:brightContinuum@LEDColors,black -outline black { text 20 0 "Bright" -justify left -anchor w }
	    oval 0 -40 15 15 -fill LAMPMMIRS:penray@LEDColors,black          -outline black { text 20 0 "Penray" -justify left -anchor w }
	}

	csys -25 310 lpick {
	    text 100 0 "Lamp Pickoff\nNot Homed" -font { default 12 } -fill $s:pickoffStageHomed@HomedColors,red

	    rect $s:pickoffStageActual,0 0 100 10 -rot -45 -fill {} -fill grey50 {
		text -30 60 "Lamp\npickoff"
	    }
	}

	text -220 -230 "Det Focus\nNot Homed" -font { default 12 } -fill $s:focusCamHomed@HomedColors,red

	text -130 -230 "Detector\nFocus" -font { default 12 }
	rect    0 -248  65 4
	text  -70 -235 $s:focusCamActual,0.0 -font { default 12 bold }
    }
}

