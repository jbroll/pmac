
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

    foreach blade { large small  } letter { t s }  {
	trace variable ::mega::${blade}BladeName   w "shutter-state  small $letter"
	trace variable ::mega::${blade}BladeActual w "shutter-gvalid large $letter"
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
	 large {
	    if { [lookup mega largeBlade $::mega::smallBladeName] == [lookup mega largeBlade $::mega::largeBladeName] } {
		set state $::mega::smallBladeName
	    }
	 }
	 small { shutter-state large l value {} w }
	}

	if { ![set ::mega::${blade}BladeHomed] } {
	    set ::mega::state$letter $::State(init)
	} else {
	    set ::mega::state$letter $::State($state)
	}
    }

    proc shutter-gvalid { blade letter name indx op } {
	set ::mega::gvalid [expr { $::mega::largeBladeActual <= $::LGuide && $::mega::smallBladeActual >= $::SGuide }] 
    }

    proc chk-state { op args } {
	switch $op {
	 at {
	    if { $::mega::smallBladeName ne $args 
	     && [lookup mega smallBlade $::mega::smallBladeName] != [lookup mega smallBlade $args] } {
		error "expecting S state is ==  $args ([lookup mega smallBlade $args])"
	    }
	    if { $::mega::largeBladeName ne $args 
	     && [lookup mega largeBlade $::mega::largeBladeName] != [lookup mega largeBlade $args] } {
		error "expecting L state is ==  $args ([lookup mega largeBlade $args])"
	    }
	 }
	 ni {
	    foreach state $args {
		if { $::mega::smallBladeName eq $state 
		 || [lookup mega smallBlade $::mega::shutterSName] == [lookup mega smallBlade $state] } {
		    error "expecting S state is !=  $state ([lookup mega smallBlade $state])"
		}
		if { $::mega::largeBladeName eq $state 
		 || [lookup mega largeBlade $::mega::largeBladeName] == [lookup mega largeBlade $state] } {
		    error "expecting L state is !=  $state ([lookup mega largeBlade $state])"
		}
	    }
	 }
	}
    }

    proc shutter { S sMode L lMode } {
	set ::mega::shutterSync 1		; # Force a small/large move sync

						; # Call the large blade first
	::largeBlade $L nowait {*}$lMode	; # so it is waiting at Sync
	::smallBlade $S nowait {*}$sMode

	::pmac::cs-while-not-done mega small large
    }
    proc shutter-guide/cover {} {
	if { $::mega::guide } {
	    shutter guide {} guide {}
	} else {
	    shutter cover {} cover {}
	}
    }

    msg_srvcoro PMACMEGA { shutter shutter-proc } { small { large {} } args } {
	if { $large eq {} } { set large $small }

	::pmac::cs-try mega { large small } {
	    shutter $small {} $large {}
	}
    }

    msg_srvcoro PMACMEGA shutter_open_short { exptime } {
	chk-state at close

	::pmac::cs-try mega { small large } {
	    clk_change $exptime

	    shutter science2  TimerStart reset TimerWait

	    shutter close2 {}         close2   {}
	    shutter-guide/cover
	    clk_stop
	}
    }

    msg_srvcoro PMACMEGA shutter_open_long { exptime } {
	chk-state at close

	::pmac::cs-try mega { large small } {
	    clk_change $exptime

	    shutter science TimerStart science {}
	}
    }

    msg_srvcoro PMACMEGA shutter_auto_close {} {
	::pmac::cs-try mega { large small } {
	    shutter science TimerStart reset  TimerWait
	    shutter close2  {}         close2 {}

	    shutter-guide/cover
	    clk_stop
	}
    }

    msg_srvcoro PMACMEGA shutter_reset {} {
	::pmac::cs-try mega { large small } {
	    shutter reset TimerStop    reset {}
	    clk_stop
	}
    }

    msg_srvcoro PMACMEGA shutter_pause {} {
	chk-state at science 

	::pmac::cs-try mega { large small } {
	    shutter close TimerStop close {}

	    shutter-guide/cover
	}
    }

    msg_srvcoro PMACMEGA shutter_continue {} {
	::pmac::cs-try mega { large small } {
	    shutter reset   {}         reset   {}
	    shutter science TimerStart science {}
	}
    }

    msg_srvcoro PMACMEGA shutter_dark { exptime } {
	chk-state at close

	::pmac::cs-try mega { large small } {
	    clk_change $exptime

	    shutter-guide/cover

	    clk_stop
	}
    }

    msg_srvcoro PMACMEGA shutter_dark_cont {} {
	chk-state ni guide

	::pmac::cs-try mega { large small } {
	    clk_continue
	    shutter-guide/cover
	}
    }

    msg_srvcoro PMACMEGA shutter_guide_short { exptime } {
	chk-state at science

	::pmac::cs-try mega { large small } {
	    shutter guide {} guide {}
	    after $exptime
	    shutter reset {} reset {}
	}
    }

    msg_srvcoro PMACMEGA shutter_guide_off { } {
	set ::mega::guide 0
    }

    msg_srvcoro PMACMEGA shutter_guide { exptime } {
	chk-state ni science close guide

	::pmac::cs-try mega { large small } {
	    shutter guide {} guide {}
	}
    }

    msg_srvcoro PMACMEGA shutter_cover { } {
	::pmac::cs-try mega { large small }  {
	    shutter cover {} cover {}
	}
    }
