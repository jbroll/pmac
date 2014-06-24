
    proc stack { name n x y sx sy spacing } {
      csys $x $y $name -scale [list $sx $sy] {
	csys  0 $::s:${name}ElevActual,0 ${name}rack  -scale { 1 -1 } {
	    # depict the empty position without outline and without associating it 
	    # with a "slotN" string.

	    set id "empty"
	    set i 0
	    rect -170   [expr $i*$spacing] 120  15		\
		    -fill grey80 {
		text -55 0 $id -anchor [expr { $sx < 1 ? "e" : "w" }] -fill blue }

	    set ::${name}($id,y) [expr $i*$spacing]
	    set ::${name}($id) [rect -170   [expr $i*$spacing] 120  15		\
		    -fill grey {
		text -55 0 $::s:${name}ElevName[expr $i+1],Slot$id -anchor [expr { $sx < 1 ? "e" : "w" }] }
	    ]
	 foreach i [iota 0 [expr $n-2]] {
	    rect -170   [expr [expr $i+1]*$spacing] 120  15		\
		    -fill grey80 -outline $::s:${name}ElevOLop@ActiveColors,black {
		text -55 0 slot$i -anchor [expr { $sx < 1 ? "e" : "w" }] -fill blue }

	    # Save the ids and y-posiitons of the mask name rectangles so that they can be
	    # moved back and forth to the maskArmCS.
	    #
	    set ::${name}(slot$i,y) [expr [expr $i+1]*$spacing]
	    set ::${name}(slot$i) [rect -170   [expr [expr $i+1]*$spacing] 120  15		\
		    -fill grey -outline $::s:${name}ElevOLop@ActiveColors,black {
		text -55 0 $::s:${name}ElevName[expr $i+2],Slot$i -anchor [expr { $sx < 1 ? "e" : "w" }] }
	    ]
	 }
	}
      }
    }

