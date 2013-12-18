

    array set ShutWhich { 1 shutter1 2 shutter2 both { shutter1 shutter2 } }
    array set ShutCoord { 1 { shutter1Large shutter1Small } 
			  2 { shutter2Large shutter2Small }
		       both { shutter1Large shutter1Small shutter2Large shutter2Small } }

    proc shut-set { which args } {
	foreach shut $::ShutWhich($which) { foreach { name value } $args { set ::bino::$shut$name $value } }
    }

    proc shutter { which args } {

        # general instrument status check:
        if { ![bino-check] } { return }

	set cs     $::ShutCoord($which)

	::pmac::cs-try bino $cs {
	    shut-set $which LargeBladeBrake 1 SmallBladeBrake 1 shutterSync 1

	    foreach where $args {
		if { [string index $where 0] eq "*" } {
		    shut-set $which shutterWait 1
		    set where [string range $where 1 end]
		} else {
		    shut-set $which shutterWait 0
		}

puts "SHUTTER $where"
		switch $which {
		 both { 
		    ::shutter1SmallBlade $where nowait 		; # so it is waiting at Sync
		    ::shutter2SmallBlade $where nowait 		; # so it is waiting at Sync
		    ::shutter1LargeBlade $where nowait
		    ::shutter2LargeBlade $where nowait
		
		    ::pmac::cs-while-not-done bino {*}$cs
		}
		 s1 -
		 s2 {
		    ::shutter${which}SmallBlade $where nowait	; # so it is waiting at Sync
		    ::shutter${which}LargeBlade $where nowait 
		    
		    ::pmac::cs-while-not-done bino {*}$cs
		 }
		}
	    }

	    shut-set $which LargeBladeBrake 0
	    shut-set $which SmallBladeBrake 0
	}
    }

    msg_srvcoro PMACBINO { shutter shutter-proc } { where { which both } } {
	shut-set $which clkexposeMode 0

	shutter $which $where
    }

    msg_srvcoro PMACBINO shut-open { exptime { type long } { which both } } {
	shut-set $which clkexposing   0 clkexposeMode 3

	set ::date_st0 [clock format [clock seconds]]

	clk_set $exptime $which

	if { $type eq "long" } {
	    shutter $which reset open
	} else {
	    shutter $which reset open *close1 close2 cover
	}
    }

    msg_srvcoro PMACBINO shut-close { { which both } } {
	shutter $which open *close1 close2 cover
    }

    msg_srvcoro PMACBINO shut-reset { { which both } } {
	shut-set $which clkexposing   0 clkexposeMode 0

	shutter $which reset
    }

    msg_srvcoro PMACBINO shut-pause { { which both } } {
	shut-set $which clkexposeMode 1

	shutter $which close1 close2 cover

	shut-set $which clkexposeMode 2
    }

    msg_srvcoro PMACBINO shut-resume { { which both } args } {
	shut-set $which clkexposeMode 2

	shutter  $which reset open
    }

    msg_srvcoro PMACBINO dark { exptime { which both } } {
	clk_set $exptime $which
	clk_start        $which

	shutter $which dark
    }

    msg_srvcoro PMACBINO dark_cont { { which both } } {
	clk_start $which 
	shutter $which dark
    }


    msg_srvcoro PMACBINO cover { { which both } } {
	shut-set $which clkexposeMode 0

	shutter $which cover
    }
