
all: nmx mmx bbx mcx 

nmx: nmx.tcl
	xinc nmx.tcl > nmx
	chmod +x nmx

mmx: mmx.tcl
	xinc mmx.tcl > mmx
	chmod +x mmx

bbx: bbx.tcl \
     uuca-gui.tcl \
     msgstat.tcl \
     tweak.tcl \
     axisbox.tcl \
     axisampstatus.tcl \
     debug.tcl \
     estop.tcl \
     actions.tcl \
     logstail.tcl \
     srvui.tcl 
	xinc bbx.tcl > bbx
	chmod +x bbx

mcx: mcx.tcl
	xinc mcx.tcl > mcx
	chmod +x mcx

install:
	cp -p bbx $(MMTIBIN)
	rm -f $(MMTIBIN)/gui/bbxbino
	ln -s $(MMTIBIN)/bbx $(MMTIBIN)/gui/bbxbino
