
all: pmacnirmos

pmacnirmos : nirmos-sources.tcl FORCE
	xinc pmacnirmos.tcl > pmacnirmos
	chmod +x pmacnirmos

nirmos-sources.tcl : FORCE
	../serv/pmac-sources nirmos.conf setup > nirmos-sources.tcl

FORCE :
