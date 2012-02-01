# Convert input angles (deg) to mm
#

set telescope_poly	{   0.0 589.196597164377        -20.4153344132491       775.273064568741 	}
set telescope_invs  	{   0.0 0.00169774227781367     6.21166206919715e-08    -5.78355874531469e-09 	}

#set telescope_poly	{   0.0
#			  588.950355963739
#			   -0.491895696870835
#			  492.445872987495
#			 1310.59666090758
#			 -326.514829993992
#			}
#
#set telescope_invs  	{   0.0
#			    0.00169221557903228
#			    0.0
#			   -4.6078879942649e-09
#			    0.0
#			   -8.11130790069973e-14
#			}
#
proc rttoxy { r t } { list [expr $r * sin($t)]  [expr $r * cos($t)] }
proc xytort { x y } { list [expr sqrt($x*$x + $y*$y)] [expr atan2($x, $y)]	}

proc poly { r poly } { 
    set mm [lindex $poly 0]
    set rr $r
    foreach c [lrange $poly 1 end] {
        set mm [expr $mm + $c * $rr]
	set rr [expr $rr * $r]
    }

    return $mm
}

proc radial-poly { x y poly } {
    lassign [xytort $x $y] r t
    set r [poly $r $poly]	  
    return [rttoxy $r $t]	  
}

proc distortion    {  x  y } { radial-poly [expr $x/3600.0] [expr $y/3600.0] $::telescope_poly }

proc distortion-rel { x y rx ry } {
    lassign [radial-poly $x $y $::telescope_invs] nx ny
    set xx [expr $nx*3600 + $rx]
    set yy [expr $ny*3600 + $ry]

    return [distortion $xx $yy]
}


#puts [distortion 300 0 ]
#puts [distortion 300 60]
#puts [distortion 300 120]
#puts [distortion 300 180]
#puts [distortion 300 240]
#puts [distortion 300 300]
