
source $top/mmirs/wheelpair.tcl

    wheelpair mega PMACMEGA filter { top bot }

    msg_publish PMACMEGA  fltnname [msg_published PMACMEGA filterName]
    msg_publish PMACMEGA tfltnname [msg_published PMACMEGA topName]
    msg_publish PMACMEGA bfltnname [msg_published PMACMEGA botName]

    set tfltid  NoId
    set bfltid  NoId
    set tfltser NoSerial
    set bfltser NoSerial

    trace add variable [msg_published PMACMEGA topBusy] write "lookup-flt t topWheel ::mega::topWheelSlot"
    trace add variable [msg_published PMACMEGA botBusy] write "lookup-flt b botWheel ::mega::botWheelSlot"

    msg_publish PMACMEGA tfltid    tfltid
    msg_publish PMACMEGA bfltid    bfltid
    msg_publish PMACMEGA tfltser   tfltser
    msg_publish PMACMEGA bfltser   bfltser

    proc lookup-flt { which axis slot name indx op } {
	upvar $name busy
	if { !$busy } {
	    set ::${which}fltid  [::lookup mega $axis [set $slot] R 1]
	    set ::${which}fltser [::lookup mega $axis [set $slot] R 2]
	}
    }

    foreach wheel { top bot  } letter { t b }  {
        foreach slot { 1 2 3 4 5 } {
	    msg_publish PMACMEGA flt${slot}${letter}n  [msg_published PMACMEGA ${wheel}Name${slot}]
	    msg_publish PMACMEGA flt${slot}${letter}na flt${slot}${letter}na
	}

    }

    msg_srvcoro PMACMEGA  scant { } { tbscan top }
    msg_srvcoro PMACMEGA  scanb { } { tbscan bot }

    msg_srvcoro PMACMEGA tbscan { { which {} } } {

	starbase_read Filters $::env(runlib)/filterdb.tab

	set top [expr { $which eq "top" || $which eq {} }]
	set bot [expr { $which eq "bot" || $which eq {} }]

puts "TBSCAN $which : $top : $bot"

	set ::mega::BarcodePwr 1 
	after  1000

	set cs {}
	if { $top } {
	    starbase_new NIKT { NAME pos }
	    starbase_new SERT { NAME pos }
	    starbase_new ID_T { NAME pos }
	    lappend cs top
	}

	if { $bot } {
	    starbase_new NIKB { NAME pos }
	    starbase_new SERB { NAME pos }
	    starbase_new ID_B { NAME pos }
	    lappend cs bot
	}


	set barcodes {}


puts $cs

	::pmac::cs-try mega $cs {
	    for {set fnum 1} {$fnum <= 5} {incr fnum} {
		if { $top } { topWheel bcr$fnum NoWait }
		if { $bot } { botWheel bcr$fnum NoWait }

	        ::pmac::cs-while-not-done mega {*}$cs


		set ::X 1; after 1000 "set ::X 0"; vwait ::X 	;# This is so the simulator works!

		foreach w { t b } W { T B } bcr { 1 2 } {
		    if { $w eq "t" && !$top } { continue } 
		    if { $w eq "b" && !$bot } { continue } 

		    set bar [msg_cmd MAGMBCR "barcode$bcr read" 10000]

		    if { $bar eq "bad read" || $bar eq  "no read" } {
			set name emp
			set nick open

			starbase_rowapp NIK$W -1 [list $nick   $name]
		    } else {
			lassign [lindex [starbase_select Filters { fullname nickname serial# }	\
						  where { $barcode == $bar } use bar] 0] 		\
			    name nick serial

			puts "wheel: $w  bar: $bar  name: $name  nick: $nick   ser: $serial"

			if { $nick eq {} } {
			    set nick unk
			}
			if { $nick eq "emp" } {
			    set nick open
			}

			starbase_rowapp SER$W -1 [list #$serial $name]
			starbase_rowapp NIK$W -1 [list $nick   #$serial]
		    }

		    set [msg_published PMACMEGA flt${fnum}${w}n] $nick
		    starbase_rowapp ID_$W -1 [list $name   slot$fnum]
		}
	    }
	}
	
	set ::mega::BarcodePwr 0

	if { $top } {
	    starbase_write SERT /data/mmti/etc/mega/topWheel_ser.tab
	    starbase_write ID_T /data/mmti/etc/mega/topWheel_flt.tab
	    starbase_write NIKT /data/mmti/etc/mega/topWheel_nick.tab
	}

	if { $bot } {
	    starbase_write SERB /data/mmti/etc/mega/botWheel_ser.tab
	    starbase_write ID_B /data/mmti/etc/mega/botWheel_flt.tab
	    starbase_write NIKB /data/mmti/etc/mega/botWheel_nick.tab
	}

    }

