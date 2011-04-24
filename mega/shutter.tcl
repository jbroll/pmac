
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

    proc shutter-write {} {
	global Shutter

	set columns { cover guide reset close2 close science2 science }

	foreach b { 0 1 } L { small large } {
	    foreach $columns [lindex [starbase_select Shutter $columns where { $inst == $::instid && $blade == $b } use b] 0] { break }

	    starbase_new    T { NAME pos }
	    foreach column $columns {
		starbase_rowapp T -1 [list $column [set $column]]
	    }
	    starbase_write T /data/mmti/etc/mega/{L}Blade_ref.tab

	    unset T

	    lookupTable mega ${L}Blade
	    ::pmac::updatenames mega $L Blade
	    set ::${L}Guide [lookup mega ${L}Blade guide]
	}
    }


    starbase_read Shutter $env(runlib)/megacamshut_$loc.tab
    shutter-write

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

    msg_srvproc PMACMEGA init      { instid } { set ::instid $instid }
    msg_srvproc PMACMEGA guide_off { }        { set ::mega::guide 0  }

    proc shutter-gvalid { blade letter name indx op } {
	set ::mega::gvalid [expr { $::mega::largeBladeActual <= $::largeGuide && $::mega::smallBladeActual >= $::smallGuide }] 
    }

    proc shutter { L lMode S sMode } {
	set ::mega::shutterSync 1		; # Force a small/large move sync

						; # Call the small blade first
	::smallBlade $S nowait {*}$sMode	; # so it is waiting at Sync
	::largeBlade $L nowait {*}$lMode	

	::pmac::cs-while-not-done mega small large

	set ::mega::statel $::State($L)
	set ::mega::states $::State($S)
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

    msg_srvproc PMACMEGA open_short { exptime } {		# NB! this returns immedietly, motion occured in coro.
	set ::date_st0 [clock format [clock seconds]]
	clk_set $exptime
	coroutine open_short-coro autoclose
    }

    msg_srvcoro PMACMEGA open_long { exptime } {
	set ::date_st0 [clock format [clock seconds]]
	clk_set $exptime

	::pmac::cs-try mega { large small } {
	    shutter science TimerStart science {}
	}
    }

    msg_srvcoro PMACMEGA autoclose {} {
	::pmac::cs-try mega { large small } {
	    set ::mega::largeBladeBrake 1
	    set ::mega::smallBladeBrake 1

	    shutter science TimerStart science  {}
	    shutter science {}         close  TimerWait
	    shutter close2  {}         close2 {}

	    shutter-guide/cover

	    set ::mega::largeBladeBrake 0
	    set ::mega::smallBladeBrake 0
	}
    }

    msg_srvcoro PMACMEGA reset {} {
	::pmac::cs-try mega { large small } {
	    shutter reset TimerStop    reset {}
	}
    }

    msg_srvcoro PMACMEGA pause {} {
	::pmac::cs-try mega { large small } {
	    set ::mega::largeBladeBrake 1
	    set ::mega::smallBladeBrake 1

	    shutter close TimerStop close {}
	    shutter-guide/cover

	    set ::mega::largeBladeBrake 0
	    set ::mega::smallBladeBrake 0
	}
    }

    msg_srvcoro PMACMEGA { cont cont-proc } { args } {
	::pmac::cs-try mega { large small } {
	    set ::mega::largeBladeBrake 1
	    set ::mega::smallBladeBrake 1

	    shutter reset   {}         reset   {}
	    shutter science TimerStart science {}

	    set ::mega::largeBladeBrake 0
	    set ::mega::smallBladeBrake 0
	}
    }

    msg_srvcoro PMACMEGA dark { exptime } {
puts dark
	::pmac::cs-try mega { large small } {
	    clk_set $exptime
	    shutter-guide/cover
	    clk_start
	}
    }

    msg_srvcoro PMACMEGA dark_cont {} {
	::pmac::cs-try mega { large small } {
	    shutter-guide/cover
	    clk_start
	}
    }

    msg_srvcoro PMACMEGA guide {} {
puts guide
	::pmac::cs-try mega { large small } {
	    shutter guide {} guide {}
	}
    }

    msg_srvcoro PMACMEGA cover { } {
puts cover
	::pmac::cs-try mega { large small }  {
	    shutter cover {} cover {}
	}
    }
