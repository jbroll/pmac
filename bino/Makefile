


pmacbino : bino-sources.tcl FORCE
	../mmirs/xinc pmacbino.tcl > pmacbino
	chmod +x pmacbino

bino-sources.tcl : FORCE
	../serv/pmac-sources bino.conf setup > bino-sources.tcl

FORCE :


Grating.exe : grating.tcl
	xinc < grating.tcl > Grating.tcl
	sdx qwrap Grating.tcl -runtime tclkit86.exe
	mv  Grating Grating.exe

Grating : grating.tcl
	xinc < grating.tcl > Grating.tcl
	sdx qwrap Grating.tcl -runtime Linux_kbsmk8.6-gui
