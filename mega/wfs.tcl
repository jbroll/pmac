    set ::mega::poweredwfs 0
    set ::mega::poweredfinder 0
    set ::mega::poweredwfscam 0
    set ::tA 400
    msg_publish PMACMEGA tA	       tA
    msg_publish PMACMEGA k	       ::mega::k
    msg_publish PMACMEGA poweredwfs    ::mega::poweredwfs
    msg_publish PMACMEGA poweredfinder ::mega::poweredfinder
    msg_publish PMACMEGA poweredwfscam ::mega::poweredwfscam

    set ::mega::homedk 1

    proc ::updatetA args {
	    if $::mega::wfsMHomed {
		    set ::tA [expr (245 - $::mega::wfsMActual) * (405.0 / 245)]
	    } else { ;# assume it's in the light path
		    set ::tA [expr (245 -                 245) * (405.0 / 245)]
	    }
    }
    after idle trace variable ::mega::wfsMActual w ::updatetA
    after idle trace variable ::mega::wfsMHomed  w ::updatetA


    proc ::updateWFS args {
	switch $::mega::WFSStatusBits {
		2	{ set stat home  }
		4	{ set stat led   }
		8	{ set stat sky   }
		14	{ set stat moving}
		default { set stat ? }
	}
	set ::mega::WFSStatus $stat
	set ::mega::k $stat

	switch $stat {
	 home { set ::mega::homedk 1 }
	 ?    { set ::mega::homedk 0 }
	}
    }
    proc ::updateWFSHomed args {
	if {$::mega::wfsMHomed && $::mega::wfsFHomed && $::mega::homedk} {
		variable _homedwfs 1
	} else {
		variable _homedwfs 0
	}
    }
    proc ::updateWFSPowered args {
	set ::mega::poweredwfscam    $::mega::WFSCamPwr 
	set ::mega::poweredfinder    $::mega::WFSPleoraPwr
	if { ![set ::mega::poweredwfs [expr $::mega::WFSCamPwr && $::mega::WFSPleoraPwr]] } {
	    set ::mega::homedk     0
	    set ::mega::homedwfs   0
	}
    }
    trace variable ::mega::WFSStatusBits w ::updateWFS
    trace variable ::mega::wfsMHomed     w ::updateWFSHomed
    trace variable ::mega::wfsFHomed     w ::updateWFSHomed
    trace variable ::mega::homedk        w ::updateWFSHomed
    trace variable ::mega::WFSCamPwr	 w ::updateWFSPowered
    trace variable ::mega::WFSPleoraPwr	 w ::updateWFSPowered

    msg_srvproc PMACMEGA wfspower { onoff } {
	if { $onoff } { set onoff on
	} else        { set onoff off }

	# turn camera and pleora power on
	switch $onoff {
	    on	{
		set ::mega::WFSCamPwr    1
		set ::mega::WFSPleoraPwr 1
	    }

	    off	{
		set ::mega::WFSCamPwr    0
		set ::mega::WFSPleoraPwr 0
	    }

	    default {
		error "Unrecognized WFS Power toggle request '$onoff'."
	    }
	}
    }

    proc cmd-kmove { bits pos { timeout 100 } } {
	set time [clock seconds]
	set end  [expr [clock seconds] + $timeout]

	# MC 2/21/12 An explicit position may have been commanded - leaving status set - but position moved
	#set ::mega::WFSStatus 14
	set ::mega::WFSSelectBits $bits

	while { $::mega::WFSStatus ne $pos && $end >= [set time [clock seconds]] } {
	    after 1000 [info coroutine]
	    yield
	}
	set ::mega::WFSSelectBits 0

  	if { $time >= $end } { error "kmove timed out" }
    }

    msg_srvcoro PMACMEGA khome {} { cmd-kmove 2 home }

    msg_srvcoro PMACMEGA kmove { to } {
	if {!$::mega::WFSCamPwr || !$::mega::WFSPleoraPwr} {
	    error "WFS is powered off, cannot move."
	}
	if {!$::mega::homedk && $to ne "home"} {
	    error "WFS Select motor not homed."
	}
	if { $::mega::WFSStatus eq "moving"} {
	    error "WFS Select motor in transit."
	}
	if { $::mega::WFSStatus eq "?" && $to ne "home"} {
	    error "WFS Select motor error $::mega::WFSStatusBits."
	}
	if { $::mega::WFSStatus eq $to } { return }

	# command new position, wait for moving, command idle
	#
	switch $to {
	    home { cmd-kmove 2 home }
	    led  { cmd-kmove 4 led  }
	    sky  { cmd-kmove 8 sky  }
	    default	{
		error "Unrecognized WFS Select position request '$to'."
	    }
	}
    }
