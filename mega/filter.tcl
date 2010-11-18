
source $top/mmirs/wheelpair.tcl

    wheelpair mega PMACMEGA filter { top bot }

    msg_publish PMACMEGA tfltnname [msg_published PMACMEGA topName]
    msg_publish PMACMEGA bfltnname [msg_published PMACMEGA botName]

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
		    starbase_rowapp $W -1 [list $flt pos$fnum]
		}
	    }
	}
	
	set ::mega::BarcodePwr 0

	starbase_write T /data/mmti/etc/mega/topWheel_flt.tab
	starbase_write B /data/mmti/etc/mega/botWheel_flt.tab
    }

    msg_srvproc PMACMEGA filtdb { } {
	global Filters

	upvar 1 sock sock
	starbase_readfp Filters $sock
    }

    msg_srvproc PMACMEGA shuttab { } {
	global Shutter

	upvar 1 sock sock
	starbase_readfp Shutter $sock

	shutter-write
    }
