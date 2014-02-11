
all: cartoon-bino cartoon-nirmos cartoon-mega cartoon-mmirs

cartoon-bino : cartoon-bino.tcl wheel.tcl stack.tcl canvas-msg.tcl canvas-oo.tcl ngon.tcl 2d.tcl
	xinc cartoon-bino.tcl > cartoon-bino
	chmod +x cartoon-bino

cartoon-mega : cartoon-mega.tcl shutter.tcl wheel.tcl canvas-msg.tcl canvas-oo.tcl ngon.tcl 2d.tcl
	xinc cartoon-mega.tcl > cartoon-mega
	chmod +x cartoon-mega

cartoon-mmirs : cartoon-mmirs.tcl wheel.tcl canvas-msg.tcl canvas-oo.tcl ngon.tcl 2d.tcl
	xinc cartoon-mmirs.tcl > cartoon-mmirs
	chmod +x cartoon-mmirs

cartoon-nirmos : cartoon-nirmos.tcl wheel.tcl stack.tcl canvas-msg.tcl canvas-oo.tcl ngon.tcl 2d.tcl
	xinc cartoon-nirmos.tcl > cartoon-nirmos
	chmod +x cartoon-nirmos

install:
	cp cartoon-bino /data/mmti/bin/cartoon-bino
	rm -f /data/mmti/bin/gui/cartoonbino
	ln -s /data/mmti/bin/cartoon-bino /data/mmti/bin/gui/cartoonbino
