


pmacbino : bino-sources.tcl FORCE
	xinc pmacbino.tcl > pmacbino
	chmod +x pmacbino

bino-sources.tcl : FORCE
	../serv/pmac-sources bino.conf setup > bino-sources.tcl

docs: FORCE
	../serv/pmac-docs bino.conf setup > pmacbino-axes.html
	../serv/gdocs jroll@cfa.harvard.edu ${PASS} pmacbino-axes.html pmacbino-axes.html text/html


# Generate PMAC code and write it to pmacbino.code for examination
#
code: bino.conf pmacbino.tcl
	./pmacbino.tcl -code > pmacbino.code

install:
	cp -p bino /data/mmti/sbin/.
	cp -p pmacbino /data/mmti/sbin/.
	cp -p wfs.transform /data/mmti/etc/bino/.
	cp -p phase.tab /data/mmti/etc/bino/.
	cp -p ./tables/*_ref.tab /data/mmti/etc/bino/.
	cp -p ./tables/binopowerup.tab /data/mmti/etc/bino/.
	cp -p pmacbino.rc $(MSGINITDIR)

offsets:
	< offset.log compute "+off=pha-int(rap/32768.0*4*360)%360" #| pivottable axis -- -avg off

FORCE :

