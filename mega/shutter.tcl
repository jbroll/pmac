
    proc shutter-write {} {
	global Shutter

	set columns { cover guide reset close2 close science2 science }

	foreach b { 0 1 } L { S L } {
	    foreach $columns [lindex [starbase_select Shutter $columns where { $inst == $::instid && $blade == $b } use b] 0] { break }

	    starbase_new    T { NAME pos }
	    foreach column $columns {
		starbase_rowapp T -1 [list $column [set $column]]
	    }
	    starbase_write T /data/mmti/etc/mega/shutter${L}_ref.tab

	    unset T

	    lookupTable mega shutter$L
	    ::pmac::updatenames mega shutter $L
	    set ::${L}Guide [lookup mega shutter$L guide]
	}
    }


    starbase_read Shutter $env(runlib)/megacamshut_$loc.tab
    shutter-write

    foreach blade { L S  } letter { t s }  {
	trace variable ::mega::shutter${blade}Name   w "shutter-state  $blade $letter"
	trace variable ::mega::shutter${blade}Actual w "shutter-gvalid $blade $letter"
    }

    set ::mega::statel -1
    set ::mega::states -1
    set ::mega::guide  0
    set ::mega::gvalid 0

    msg_publish PMACMEGA statel	::mega::statel
    msg_publish PMACMEGA states	::mega::states
    msg_publish PMACMEGA guide	::mega::guide
    msg_publish PMACMEGA gvalid	::mega::gvalid


	array set State {
	        {}	-1
		init    -1
		noguide  0
		reset    1
		home     2
		preclose 3
		close    4
		close2   4
		guide    5
		cover    6
		science  7
		science2 7
	}

    proc shutter-state { blade letter name indx op } {
	upvar $name value

	set state $value

	switch $blade {
	 L {
	    if { [lookup mega shutterL $::mega::shutterSName] == [lookup mega shutterL $::mega::shutterLName] } {
		set state $::mega::shutterSName
	    }
	 }
	 S { shutter-state L l value {} w }
	}

	if { ![set ::mega::shutter${blade}Homed] } {
	    set ::mega::state$letter $::State(init)
	} else {
	    set ::mega::state$letter $::State($state)
	}
    }

    proc shutter-gvalid { blade letter name indx op } {
	set ::mega::gvalid [expr { $::mega::shutterLActual <= $::LGuide && $::mega::shutterSActual >= $::SGuide }] 
    }

    proc chk-state { op args } {
	switch $op {
	 at {
	    if { $::mega::shutterSName ne $args 
	     && [lookup mega shutterS $::mega::shutterSName] != [lookup mega shutterS $args] } {
		error "expecting S state is ==  $args ([lookup mega shutterS $args])"
	    }
	    if { $::mega::shutterLName ne $args 
	     && [lookup mega shutterL $::mega::shutterLName] != [lookup mega shutterL $args] } {
		error "expecting L state is ==  $args ([lookup mega shutterL $args])"
	    }
	 }
	 ni {
	    foreach state $args {
		if { $::mega::shutterSName eq $state 
		 || [lookup mega shutterS $::mega::shutterSName] == [lookup mega shutterS $state] } {
		    error "expecting S state is !=  $state ([lookup mega shutterS $state])"
		}
		if { $::mega::shutterLName eq $state 
		 || [lookup mega shutterL $::mega::shutterLName] == [lookup mega shutterL $state] } {
		    error "expecting L state is !=  $state ([lookup mega shutterL $state])"
		}
	    }
	 }
	}
    }

    proc shutter-guide/cover { args } {
	if { $::mega::guide } {
	    shutter guide guide {*}$args
	} else {
	    shutter cover cover {*}$args
	}
    }

    msg_srvcoro PMACMEGA shutter_open_short { exptime } {
	chk-state at close

	::pmac::cs-try mega shutter {
	    shutter reset science2

	    clk_change $exptime
	    set ::mega::shutterLDesired [lookup mega shutterL science2]
	    set ::mega::shutterSDesired [lookup mega shutterS close]

	    set ::mega::shutterDone 0

	    ::pmac:command $::PMAC "RESUME PLC [preprocess::Shutter_OpenShort]" true

	    ::pmac::cs-while-not-done mega shutter

	    shutter close2 close2
	    shutter-guide/cover
	}
    }

    msg_srvcoro PMACMEGA shutter_open_long { exptime } {
	chk-state at close

	::pmac::cs-try mega shutter {
	    clk_change $exptime

	    shutter science science wait Continue
	}
    }

    msg_srvcoro PMACMEGA shutter_auto_close {} {
	::pmac::cs-try mega shutter {
	    shutter science  close wait Timer
	    shutter close2   close2

	    shutter-guide/cover
	}
    }

    msg_srvcoro PMACMEGA shutter_reset {} {
	::pmac::cs-try mega shutter {
	    shutter reset reset
	}
    }

    msg_srvcoro PMACMEGA shutter_pause {} {
	chk-state at science 

	::pmac::cs-try mega shutter {
	    shutter close close wait Pause

	    shutter-guide/cover
	}
    }

    msg_srvcoro PMACMEGA shutter_continue {} {
	::pmac::cs-try mega shutter {
	    shutter reset   reset
	    shutter science science wait Continue
	}
    }

    msg_srvcoro PMACMEGA shutter_dark { exptime } {
	chk-state at close

	::pmac::cs-try mega shutter {
	    clk_change $exptime

	    shutter-guide/cover wait Continue
	}
    }

    msg_srvcoro PMACMEGA shutter_dark_cont {} {
	chk-state ni guide

	::pmac::cs-try mega shutter {
	    shutter-guide/cover wait Continue
	}
    }

    msg_srvcoro PMACMEGA shutter_guide_short { exptime } {
	chk-state at science

	::pmac::cs-try mega shutter {
	    shutter guide guide
	    after $exptime
	    shutter reset reset
	}
    }

    msg_srvcoro PMACMEGA shutter_guide_off { } {
	set ::mega::guide 0
    }

    msg_srvcoro PMACMEGA shutter_guide { exptime } {
	chk-state ni science close guide

	::pmac::cs-try mega shutter {
	    shutter guide guide
	}
    }

    msg_srvcoro PMACMEGA shutter_cover { } {
	::pmac::cs-try mega shutter {
	    shutter cover cover
	}
    }
