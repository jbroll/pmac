
    proc stack { name x y sx sy } {
      csys $x $y $name -scale [list $sx $sy] {
	csys  0 $::s:${name}ElevActual,0 ${name}rack  -scale { 1 -1 } {
	 foreach i [iota -1 9] {
	    rect -200   [expr $i*15] 120  12		\
		    -fill grey80 -outline $::s:${name}ElevOLop@ActiveColors,black {
		text -60 0 slot$i -anchor [expr { $sx < 1 ? "e" : "w" }] -fill blue }

	    set ::${name}(slot$i,y) [expr $i*15]
	    set ::${name}(slot$i) [rect -200   [expr $i*15] 120  12		\
		    -fill grey -outline $::s:${name}ElevOLop@ActiveColors,black {
		text -60 0 $::s:${name}ElevName[expr $i+2],Slot$i -anchor [expr { $sx < 1 ? "e" : "w" }] }
	    ]
	 }
	}
      }
    }

