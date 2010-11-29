
all: pmacmmirs

pmacmmirs : mmirs-sources.tcl FORCE
	./xinc pmacmmirs.tcl > pmacmmirs
	chmod +x pmacmmirs

mmirs-sources.tcl : FORCE
	../serv/pmac-sources mmirs.conf setup > mmirs-sources.tcl

FORCE :
