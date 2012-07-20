#!//data/mmti/bin.linux/tclkit8.6
#
package require Tk

source /data/mmti/src/mmtitcl/starbase.tcl
source /data/mmti/src/msg/msg.tcl

source 2d.tcl
source ngon.tcl

source canvas-oo.tcl
source canvas-oo-msg.tcl

msg_client PMACBINO
     set s PMACBINO

proc grarm-scale { x } { return [expr { $x*.21 - 50 }] }
proc ftarm-scale { x } { return [expr { $x*.45 - 0 }] }
proc mkarm-scale { x } { return [expr { $x*.45 - 0 }] }

namespace eval bino {
    source stack-oo.tcl

    set bino [canvas-oo-msg create bino [canvas .c -width 600 -height 600]]
    grid  .c

    set ::ActiveColors  { orange grey20 }

    proc grating { n x y sx sy } {
	csys $x $y g$n -scale [list $sx $sy] {
	 csys 0 0 g${n}table -rot $::s:grating${n}TiltActual,0 {
	     oval   0 0 100 100 
	     rect   0 0  90  10 -fill grey  -outline black
	     oval $::s:grating${n}ArmActual!grarm-scale,0 0   10   10 -fill green -outline red 
	 }

	 csys 0 0 g${n}track1 -rot  0 { rect 105 0  90 10   -fill grey -outline black }
	 csys 0 0 g${n}track2 -rot 15 { rect 105 0  90 10   -fill grey -outline black }
	 csys 0 0 g${n}track3 -rot 30 { rect 105 0  90 10   -fill grey -outline black }
	 csys 0 0 g${n}track4 -rot 45 { rect 105 0  90 10   -fill grey -outline black }
	}
    }

    proc shutter { n x y sx sy rot } {
	csys $x $y s$n -rot $rot -scale [list $sx $sy] {
	 csys  15 0 s${n}track1 { rect   $::s:shutter${n}LargeBladeActual,0 0  30   5  -fill grey -outline black }
	 csys -15 0 s${n}track2 { rect   $::s:shutter${n}SmallBladeActual,0 0  30   5  -fill grey -outline black }
	}
    }

    $bino csys 0 0 page {
	grating 1  130 -200  1 -1
	grating 2 -130 -200 -1 -1

	shutter 1  50 -100 1 1 -35
	shutter 2 -50 -100 1 1  35

	stack   filter 0 110  1 1 19.5
	csys 50  0 filterArmCS -scale { -1 1 } -in filter {
	    set filterArm [oval PMACBINO:filterArmActual!ftarm-scale,0 0 10 10 -fill pink -scale { -1 1 }]
	}
	stack   mask   0  90 -1 1 19.5
	csys 50  0 maskArmCS -scale { -1 1 } -in mask {
	    set maskArm    [oval PMACBINO:maskArmActual!mkarm-scale,0 0   10 10 -fill pink -scale { -1 1 }]
	}

	csys 0 200 focalplane {
	    rect 0 0 150 150   -fill {} -outline black

	    rect PMACBINO:wfsXPos,0 PMACBINO:wfsYPos,-50 25 25 -fill {} -outline black {
		text 0 0 WFS     -fill black
	    }

	    text 0 50 SOG      -fill black
	    rect 0 50 25 25    -fill {} -outline black

	    rect -90 0 25 150  -fill {} -outline black
	    rect -90 0 25 25   -fill {} -outline black
	    text -90 0 G1     

	    rect  90 0 25 150  -fill {} -outline black
	    rect  90 0 25 25   -fill {} -outline black
	    text  90 0 G2     -tag xxx
        }

	proc itemSelected { item args } {
		variable ${item}Arm

	    set slot [msg_get PMACBINO ${item}ElevSlot]

	puts "$item [set ::${item}Selected]"

	    if { [set ::${item}Selected] ne "" } {
		bino amov [set ::${item}($slot)]  -50 0 0 [set ${item}Arm]
		bino draw [set ::${item}($slot)]
	    } else {
		bino amov [set ::${item}($slot)] -190 [set ::${item}($slot,y)] 0 ${item}rack
		bino draw [set ::${item}($slot)]
	    }
	}

	msg_subscribe PMACBINO   maskSelected   maskSelected "[namespace current]::itemSelected mask"
	msg_subscribe PMACBINO filterSelected filterSelected "[namespace current]::itemSelected filter"
    }
}

