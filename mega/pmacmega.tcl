#!/bin/env tclkit8.6
#
set top /data/mmti/src/pmac

if { $env(HOST) eq "tdc" } {
    set top /home/john/mmti/pmac
}

source $top/serv/server.tcl
source $top/mega/mega.conf
source $top/mega/mega-sim.tcl
source $top/mega/mega-sources.tcl

source $top/mega/msg.tcl

source $top/mmirs/shim.tcl

set ::env(PMACMEGA) $::env(PMACMEGACAM)

#set instid $::env(INSTID)
set instid 1
set loc    $::env(Location)

if { $::env(HOST) eq "chomp" } {
    set pmac pmacbino
} else {
    set pmac pmacmega
}

    msg_server PMACMEGA
    msg_client MAGMBCR


    pmac::server  [lindex $argv 0] mega PMACMEGA $pmac

    set EStopErrorState 0

    source wfs.tcl
    source clock.tcl
    source filter.tcl
    source shutter.tcl

    shim ::abort { { cs {} } } {
	if { $cs eq {} } {
	    shim:next abort large
	    shim:next abort large
	    shim:next abort small
	    shim:next abort top
	    shim:next abort bot
	    shim:next abort wfs
	    shim:next abort wfsF
	} else {
	    shim:next abort $cs
	}
    } 


    foreach letter { l s t b m f } busy { {} 2 3 4 5 6 } cs { large small top bot wfs wfsF } axis { Blade Blade Wheel Wheel M ocus } { 
	set Letter [string toupper $letter]

	msg_publish PMACMEGA busy$busy    ::mega::${cs}Busy
	msg_publish PMACMEGA $letter      ::mega::${cs}${axis}Actual
	msg_publish PMACMEGA homed$letter ::mega::${cs}${axis}Homed

	msg_register PMACMEGA ${letter}home
	msg_register PMACMEGA ${letter}move

	proc ::PMACMEGA.${letter}home { server sock msgid cmd args } [subst {
	    return \[::PMACMEGA.${cs}${axis}  \$server \$sock \$msgid \$cmd home]
	}]

	proc ::PMACMEGA.${letter}move { server sock msgid cmd args } [subst {
	    return \[::PMACMEGA.${cs}${axis}  \$server \$sock \$msgid \$cmd {*}\$args]
	}]

	msg_srvproc PMACMEGA ${letter}abort {} [list ::abort $cs]
    }

    msg_publish PMACMEGA homedk		::mega::homedk
    msg_publish PMACMEGA fdirty 	::mega::IndicesTainted
    msg_publish PMACMEGA topoverride	::mega::IndexToggle

    set shuteng 0
    msg_publish PMACMEGA shuteng   shuteng
    set shutcleng 0
    msg_publish PMACMEGA shutcleng shutcleng

    msg_publish PMACMEGA date_st0  date_st0   
    msg_publish PMACMEGA estop     mega::EStop

    set ::mega::EStopErrorState 0


    pmac::start   [lindex $argv 0] mega PMACMEGA $pmac
    msg_allow  PMACMEGA *
    msg_up     PMACMEGA

    lookup-flt t topWheel ::mega::topWheelSlot ::mega::topBusy {} {}
    lookup-flt b botWheel ::mega::botWheelSlot ::mega::botBusy {} {}

    set ::PMAC_DEBUG 1

    vwait forever
