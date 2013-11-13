
source $top/mmirs/wheelpair.tcl

    wheelpair mega PMACMEGA filter { top bot }


    msg_publish PMACMEGA gblk      gblk 			; # set if gblk in optical path - analgous to gvalid
    msg_publish PMACMEGA  fltnname [msg_published PMACMEGA filterName]
    msg_publish PMACMEGA tfltnname [msg_published PMACMEGA topName]
    msg_publish PMACMEGA bfltnname [msg_published PMACMEGA botName]

    set tfltid  NoId
    set bfltid  NoId
    set tfltser NoSerial
    set bfltser NoSerial

    trace add variable [msg_published PMACMEGA topBusy] write "lookup-flt t topWheel ::mega::topWheelSlot"
    trace add variable [msg_published PMACMEGA botBusy] write "lookup-flt b botWheel ::mega::botWheelSlot"
    trace add variable [msg_published PMACMEGA filterName] write filter-gvalid

    msg_publish PMACMEGA tfltid    tfltid
    msg_publish PMACMEGA bfltid    bfltid
    msg_publish PMACMEGA tfltser   tfltser
    msg_publish PMACMEGA bfltser   bfltser

    proc filter-gvalid { name indx op } {
	#puts "gblk: $::gblk filterName: $::mega::filterName"
        #puts "gblk index [string first gblk $::mega::filterName]" 
        set ::gblk [expr { [string first gblk $::mega::filterName] >= 0 } ]
    }

    filter-gvalid init  {} {}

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

	set ::mega::BarcodePwr 1 
	after  1000

	set cs {}
	set fdirtyt 0; set fdirtyb 0
	if { $::mega::IndicesTainted } {
		set fdirtyt 1
		set fdirtyb 1
	}
	if { $top } {
	    set fdirtyt 1
	    starbase_new NIKT { NAME pos }
	    starbase_new SERT { NAME pos }
	    starbase_new ID_T { NAME pos }
	    lappend cs top
	}

	if { $bot } {
	    set fdirtyb 1
	    starbase_new NIKB { NAME pos }
	    starbase_new SERB { NAME pos }
	    starbase_new ID_B { NAME pos }
	    lappend cs bot
	}


	set barcodes {}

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
	    set fdirtyt 0
	}

	if { $bot } {
	    starbase_write SERB /data/mmti/etc/mega/botWheel_ser.tab
	    starbase_write ID_B /data/mmti/etc/mega/botWheel_flt.tab
	    starbase_write NIKB /data/mmti/etc/mega/botWheel_nick.tab
	    set fdirtyb 0
	}

    	set ::mega::IndicesTainted [expr $fdirtyt + $fdirtyb ]
}

