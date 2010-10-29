
set DEG2RAD [expr {4*atan(1)*2/360}]


proc rp { xm ym rx ry args} {

    array set V {-sides 0 -start 90 -extent 360} ;# Default values
	foreach {a value} $args {
	    if {! [info exists V($a)]} {error "unknown option $a"}
	    if {$value == {}} {error "value of \"$a\" missing"}
	    set V($a) $value
	}
    if {$V(-extent) == 0} {return {}}

	set n $V(-sides)
	if {$n == 0} {                              ;# 0 sides => circle
	    set n [expr {round(($rx+$ry)*0.5)}]
		if {$n < 2} {set n 4}
	}

    set dir [expr {$V(-extent) < 0 ? -1 : 1}]   ;# Extent can be negative
	if {abs($V(-extent)) > 360} {
	    set V(-extent) [expr {$dir * (abs($V(-extent)) % 360)}]
	}
    set step [expr {$dir * 360.0 / $n}]
	set numsteps [expr {1 + double($V(-extent)) / $step}]

	set xy {}

	for {set i 0} {$i < int($numsteps)} {incr i} {
	    set rad [expr {($V(-start) - $i * $step) * $::DEG2RAD}]
		set x [expr {$rx*cos($rad)}]
		set y [expr {$ry*sin($rad)}]
		lappend xy [expr {$xm + $x}] [expr {$ym - $y}]
	}

    # Figure out where last segment should end
    if {$numsteps != int($numsteps)} {
	# Vecter V1 is last drawn vertext (x,y) from above
	# Vector V2 is the edge of the polygon
	set rad2 [expr {($V(-start) - int($numsteps) * $step) * $::DEG2RAD}]
	    set x2 [expr {$rx*cos($rad2) - $x}]
	    set y2 [expr {$ry*sin($rad2) - $y}]

	    # Vector V3 is unit vector in direction we end at
	    set rad3 [expr {($V(-start) - $V(-extent)) * $::DEG2RAD}]
	    set x3 [expr {cos($rad3)}]
	    set y3 [expr {sin($rad3)}]

	    # Find where V3 crosses V1+V2 => find j s.t.  V1 + kV2 = jV3
	    set j [expr {($x*$y2 - $x2*$y) / ($x3*$y2 - $x2*$y3)}]

	    lappend xy [expr {$xm + $j * $x3}] [expr {$ym - $j * $y3}]
    }
    return $xy
}

proc rotpair { x y a { x0 0 } { y0 0 } } {
    set a [expr {$a * atan(1) * 4 / 180.0}] ;# Radians

    set x [expr {$x - $x0}]             ;# Shift to origin
    set y [expr {$y - $y0}]

    set xx [expr {$x * cos($a) - $y * sin($a)}] ;# Rotate
    set yy [expr {$x * sin($a) + $y * cos($a)}]

    set xx [expr {$xx + $x0}]           ;# Shift back
    set yy [expr {$yy + $y0}]

    list $xx $yy
}

proc rotate { w tagOrId x0 y0 a } {
	foreach id [$w find withtag $tagOrId] {     ;# Do each component separately
	    set xy {}
	    foreach {x y} [$w coords $id] {
		# rotates vector (Ox,Oy)->(x,y) by angle clockwise

		foreach { xx yy } [rotpair $x $y $a $x0 $y0] {}

		lappend xy $xx $yy
	    }
	    $w coords $id $xy
	}
}

proc rt { xm ym rx ry } {
	set x0 [expr $xm-$rx/2.] 
	set y0 [expr $ym-$ry/2.]
	set x1 [expr $xm+$rx/2.] 
	set y1 [expr $ym+$ry/2.]

    return [list $x0 $y0 $x1 $y0 $x1 $y1 $x0 $y1]
}
proc bb { xm ym rx ry } {
	set x0 [expr $xm-$rx/2.] 
	set y0 [expr $ym-$ry/2.]
	set x1 [expr $xm+$rx/2.] 
	set y1 [expr $ym+$ry/2.]

    return [list $x0 $y0 $x1 $y1]
}

proc numbers { args } { foreach num $args { uplevel set $num \[expr \$$num] } }
proc item { c type expn xm ym rx ry args } {
    numbers xm ym rx ry

    set id [$c create $type [$expn  $xm  $ym $rx $ry] {*}$args]
    set ::${c}($id) "$xm $ym 0"

    return $id
}
    	
proc rect { c args } { item $c poly rt {*}$args }
proc circ { c args } { item $c oval bb {*}$args }
proc arc  { c args } { item $c arc  bb {*}$args }

proc poly { c xm ym rx ry args } {
    numbers xm ym rx ry

    set A {}
    set B {}

    foreach { name value } $args {
	switch -- $name {
	    -sides -
	    -start -
	    -extent { lappend A $name $value }
	    default { lappend B $name $value }
	}
    }
    set id [$c create poly [rp  $xm  $ym $rx $ry {*}$A] {*}$B]
    set ::${c}($id) "$xm $ym 0"

    return $id
}
proc text { c xm ym text args } {
    numbers xm ym 

    set id [$c create text $xm  $ym -text $text {*}$args]
    set ::${c}($id) "$xm $ym 0"

    return $id
}
proc rota { c id r { x0 - } { y0 - } } {
    foreach { x y r0 } [set ::${c}($id)] {}
    if { $x0 eq "-" } { set x0 $x }
    if { $y0 eq "-" } { set y0 $y }
    numbers r x0 y0

    rotate $c $id $x0 $y0 [expr $r-$r0]
    set ::${c}($id) [list $x $y $r]
}
proc move { c id x y } {
    foreach { x0 y0 r0 } [set ::${c}($id)] {}
    if { $x eq "-" } { set x $x0 }
    if { $y eq "-" } { set y $y0 }

    numbers x y 

    $c move $id [expr $x-$x0] [expr $y-$y0]
    set ::${c}($id) [list $x $y $r0]
}

set bw  150
set bx	225

proc cs { id x0 y0 t0 st x1 y1 sx sy r0 sr { friends {} } } {
    numbers  x0 y0 t0 st x1 y1 sx sy r0 sr

    set ::cs($id) [list $x0 $y0 $t0 $st $x1 $y1 $sx $sy $r0 $sr]

    set ::cs($id,friends) {}
    foreach { _id x y t r } $friends {
	    numbers x y t r 
    	lappend ::cs($id,friends) [list $_id $x $y $t $r]
    }
}

proc axmove { c id x y t r } {
	foreach { x0 y0 t0 st x1 y1 sx sy r0 sr } $::cs($id) {}

puts "$t $t0 $st"

	move $c $id {*}[rotpair			\
	    			[expr $x0+($x+$x1)*$sx]	\
				[expr $y0+($y+$y1)*$sy]	\
				[expr ($t+$t0)*$st] $x0 $y0]
	rota $c $id [expr ($t+$t0)*$st+($r0+$r)*$sr]

	foreach friend $::cs($id,friends) {
	    foreach { id ox oy ot or } $friend {}

	    move $c $id {*}[rotpair			\
				    [expr $x0+($x+$ox+$x1)*$sx]	\
				    [expr $y0+($y+$oy+$y1)*$sy]	\
				    [expr ($t+$ot+$t0)*$st] $x0 $y0]
	    rota $c $id [expr ($t+$ot+$t0)*$st+($r0+$r+$or)*$sr]
	}
}
