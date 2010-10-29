#!/data/mmti/bin/wish
#
package require Tcl 8.5
package require Tk  8.5

set width	1000
set height	 650

set env(PMACBINO) .:2345

source    /data/mmti/src/msg/msg.tcl
source canvas.tcl


grid [canvas .c -width $width -height $height] -sticky news

wm title 	. "Binospec Status"
wm geometry 	. ${width}x${height}

set bx1 230
set bx2 770

set my  195
set mw  ($bw-15)
set mh   12
set mp	$bw+5

set msy	-1 

set mstep 15
    foreach { beam msx bx } { 1 -1.0 $::bx1 } {
	set ::mA [rect .c 0 $my $mw $mh -fill white -outline black]
	cs $mA $bx $my  0 1                        0  0  $msx $msy 0 1
	axmove .c $::mA 0 0 0 0

	foreach i { 0 1 2 3 4 5 6 7 8 9 } {
	    set ::m$beam$i [rect .c $bx $my $mw $mh -fill white -outline black]
	    cs [set ::m$beam$i] $bx $my  0 1  0 0 $msx $msy 0 1
	    axmove .c [set ::m$beam$i] $mp  $mstep*($i+1) 0 0

	    set ::m$beam$i [rect .c $bx $my $mw $mh -fill cyan  -outline black]
	    set ::M$beam$i [text .c $bx $my "Mask  $i" -anchor w]

	    cs [set ::m$beam$i] $bx $my  0 1  0 0 $msx $msy 0 1 [list [set ::M$beam$i] -($msx)*($mw/2-5) -1 0 0]
	    axmove .c [set ::m$beam$i] $mp $mstep*($i+1) 0 0
	}
    }


set fx  ($bx+$bw+5)
set fy  365
set fw  ($bw-15)
set fh   12
set fp   $bw+5

set fsx	 -0.3
set fsy	-1 

set fstep 15
    foreach { beam fsx bx } { 1  1.0 $::bx1 } {
	set ::fA [rect .c 0 $fy $fw $fh -fill white -outline black]
	cs $fA $bx $fy  0 1   0  0  .3 -1 0 1
	axmove .c $::fA 0 0 0 0

	foreach i { 0 1 2 3 4 5 6 7 8 9 } {
	    set ::f$beam$i [rect .c $bx $fy $fw $fh -fill white -outline black]
	    cs [set ::f$beam$i] $bx $fy  0 1  0 0 $fsx $fsy 0 1
	    axmove .c [set ::f$beam$i] $fp  $fstep*($i+1) 0 0

	    set ::f$beam$i [rect .c $bx $fy $fw $fh -fill cyan  -outline black]
	    set ::F$beam$i [text .c $bx $fy "Filter  $i" -anchor w]

	    cs [set ::f$beam$i] $bx $fy  0 1  0 0 $fsx $fsy 0 1 [list [set ::F$beam$i] -($fsx)*($fw/2-5) -1 0 0]
	    axmove .c [set ::f$beam$i] $fp  $fstep*($i+1) 0 0
	}
   }



set gy  365
set gw  125
set gh  $fh
set gg   25


set step 15
    foreach { beam gsx bx } { 1  1.0 $::bx1
			      2 -1.0 $::bx2 } {
	circ .c $bx $gy $gw $gw -fill white -outline black
	set ::g$beam [rect .c 0 $gy $gw $gh -fill white -outline black]
	cs [set g$beam] $bx $gy  0 $bx   0  0  1 1 0 1

	foreach i { 0 1 2 3 } {
	    set ::g$beam$i [rect .c $bx $gy $gw $gh -fill white -outline black]
	    cs [set ::g$beam$i] $bx $gy 0 $gsx 0  0 $gsx 1 0 1
	    axmove .c [set ::g$beam$i] -($gw+$gg) 0 -$step*$i 0

	    set ::g$beam$i [rect .c $bx $gy $gw $gh -fill cyan  -outline black]
	    set ::G$beam$i [text .c $bx $gy "Grating  $i" -anchor w]

	    cs [set ::g$beam$i] $bx $gy 0 $gsx 0 0  $gsx 1 0 1    [list [set ::G$beam$i] -($gsx)*($gw/2-5) 1 0 0]
	    axmove .c [set ::g$beam$i] -($gw+$gg) 0 -$step*$i 0
	}
    }

set cx 375
set cy 300
set cw  50
set ch  12

set sy 20
set sw $fw

    foreach { beam cx gsx bx } { 1 375   1.0 $::bx1
			         2 600  -1.0 $::bx2 } {
	set ::s${beam}1 [rect .c $cx $cy $cw $ch -fill blue]
	set ::s${beam}2 [rect .c $cx $cy $cw $ch -fill blue]
	set an [expr atan2($cy-$gy, $cx-$bx)/$::DEG2RAD - 90 * $cx]
	cs [set s${beam}1] $cx $cy  $an $gsx 0 0 1 1 0 1
	cs [set s${beam}2] $cx $cy  $an $gsx 0 0  1 1 0 1
	axmove .c [set ::s${beam}1] -50 0 0 0 
	axmove .c [set ::s${beam}2]  50 0 0 0 
    }


set ::s0 [rect .c $bx         $sy   $fw 12 -fill red -outline black]
set ::S0 [text .c $bx-$sw/2+5 $sy+1 "Cal. Screen" -anchor w]


    msg_client	PMACBINO
    #								    X  Y  T  R
    #								    -  -  -  -
    foreach { vars command } {
	"  maskArmAxisActual     maskElevAxisActual"	{ axmove .c $::mA  %1*155/280.0 %2*15/19.05  0  0 ;# }
	"filterArmAxisActual   filterElevAxisActual"	{ axmove .c $::fA  %1 %2*15/19.05  0  0 ;# }

	"grating1ArmAxisActual grating1TiltAxisActual"	{ axmove .c $::g1  %1  0 %2  0 ;# }
	"grating2ArmAxisActual grating2TiltAxisActual"	{ axmove .c $::g2  %1  0 %2  0 ;# }

	shutter1LowerActual 				{ axmove .c $::s11  %1  0 0 0 ;# }
	shutter1UpperActual 				{ axmove .c $::s12  %1  0 0 0 ;# }

	shutter2LowerActual 				{ axmove .c $::s21  %1  0 0 0 ;# }
	shutter2UpperActual 				{ axmove .c $::s22  %1  0 0 0 ;# }
    } {
	set i 1
	foreach var [subst $vars] { set command [rx %$i $command $$var]; incr i }
	#set command [rx %p $command $p]

	    puts $command

	foreach var $vars { 
	    set var [subst $var]
	    set ::$var 0
	    msg_subscribe	PMACBINO $var $var $command .25
	}
    }
