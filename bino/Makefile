


pmacbino : bino-sources.tcl FORCE
	xinc pmacbino.tcl > pmacbino
	chmod +x pmacbino

bino-sources.tcl : FORCE
	../serv/pmac-sources bino.conf setup > bino-sources.tcl

docs: FORCE
	../serv/pmac-docs bino.conf setup > pmacbino-axes.html
	../serv/gdocs jroll@cfa.harvard.edu ${PASS} pmacbino-axes.html pmacbino-axes.html text/html

install:
	cp pmacbino /data/mmti/sbin/.

offsets:
	< offset.log compute "+off=pha-int(rap/32768.0*4*360)%360" | pivottable axis -- -avg off

FORCE :

