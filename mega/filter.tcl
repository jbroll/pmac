
source $top/mmirs/wheelpair.tcl

    wheelpair mega PMACMEGA filter { top bot }

    msg_publish PMACMEGA tfltnname [msg_published PMACMEGA topName]
    msg_publish PMACMEGA bfltnname [msg_published PMACMEGA botName]

    set tfltid  NoId
    set bfltid  NoId
    set tfltser NoSerial
    set bfltser NoSerial

    msg_publish PMACMEGA tfltid    tfltid	;# lookup-fltid
    msg_publish PMACMEGA bfltid    bfltid	;# lookup-fltid
    msg_publish PMACMEGA tfltser   tflser	;# lookup-fltser
    msg_publish PMACMEGA bfltser   bflser	;# lookup-fltser

    starbase_read Filters $env(runlib)/filterdb.tab

    foreach wheel { top bot  } letter { t b }  {
        foreach slot { 1 2 3 4 5 } {
	    msg_publish PMACMEGA flt${slot}${letter}n  [msg_published PMACMEGA ${wheel}Name${slot}]
	    msg_publish PMACMEGA flt${slot}${letter}na flt${slot}${letter}na
	}

    }

    msg_srvcoro PMACMEGA tbscan {} {
	global Filters 

	set ::mega::BarcodePwr 1 
	after  1000

	starbase_new T { NAME pos }
	starbase_new B { NAME pos }

	set barcodes {}

	::pmac::cs-try mega { top bot }  {
	    for {set fnum 1} {$fnum <= 5} {incr fnum} {
		topWheel bcr$fnum NoWait
		botWheel bcr$fnum NoWait

	        ::pmac::cs-while-not-done mega top bot


		set ::X 1; after 1000 "set ::X 0"; vwait ::X 	;# This is so the simulator works!

		foreach w { t b } W { T B } bcr { 1 2 } {
		    set bar [msg_cmd MAGMBCR "barcode$bcr read" 10000]

		    if { [set flt [lindex [starbase_select Filters nickname where { $barcode == $bar } use bar] 0]] eq {} } {
			set flt unk
		    }
		    if { $flt eq "emp" } {
			set flt open
		    }

		    set [msg_published PMACMEGA flt${fnum}${w}n] [lindex $flt 0]
		    starbase_rowapp $W -1 [list $flt slot$fnum]
		}
	    }
	}
	
	set ::mega::BarcodePwr 0

	starbase_write T /data/mmti/etc/mega/topWheel_flt.tab
	starbase_write B /data/mmti/etc/mega/botWheel_flt.tab
    }

