
    proc stack { name n x y sx sy spacing } {
      csys $x $y $name -scale [list $sx $sy] {
	csys  0 $::s:${name}ElevActual,0 ${name}rack  -scale { 1 -1 } {
	 foreach i [iota 0 [expr $n-1]] {
	    rect -170   [expr $i*$spacing] 120  15		\
		    -fill grey80 -outline $::s:${name}ElevOLop@ActiveColors,black {
		text -55 0 slot$i -anchor [expr { $sx < 1 ? "e" : "w" }] -fill blue }

	    set ::${name}(slot$i,y) [expr $i*$spacing]
	    set ::${name}(slot$i) [rect -170   [expr $i*$spacing] 120  15		\
		    -fill grey -outline $::s:${name}ElevOLop@ActiveColors,black {
		text -55 0 $::s:${name}ElevName[expr $i+1],Slot$i -anchor [expr { $sx < 1 ? "e" : "w" }] }
	    ]
	 }
	}
      }
    }

