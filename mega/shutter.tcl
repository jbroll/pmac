
    set ::mega::guide_is_cover 0

    msg_publish PMACMEGA guide_is_cover ::mega::guide_is_cover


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

	foreach b { 0 1 } L { small large } fudge { -1 1 } {
	    foreach $columns [lindex [starbase_select Shutter $columns where { $inst == $::instid && $blade == $b } use b] 0] { break }

	    starbase_new    T { NAME pos }
	    foreach column $columns {
		starbase_rowapp T -1 [list $column [set $column]]
	    }
	    starbase_write T /data/mmti/etc/mega/${L}Blade_ref.tab

	    unset T

	    lookupTable mega ${L}Blade
	    ::pmac::updatenames mega $L Blade
	    set ::${L}Guide [expr [lookup mega ${L}Blade guide] + $fudge]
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

    trace add variable ::mega::largeBladeActual write shutter-gvalid
    trace add variable ::mega::smallBladeActual write shutter-gvalid
    trace add variable ::mega::gblk write shutter-gvalid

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
    msg_srvproc PMACMEGA guideoff { }        { set ::mega::guide 0  }

    proc shutter-gvalid { name indx op } {
	set ::mega::gvalid [expr { $::mega::largeBladeActual <= $::largeGuide && $::mega::smallBladeActual >= $::smallGuide && !$::gblk } ] 
    }

    proc shutter { L lMode S sMode } {
	set ::mega::shutterSync 1		; # Force a small/large move sync

						; # Call the small blade first
	::smallBlade $S nowait 			; # so it is waiting at Sync
	catch { ::largeBlade $L nowait } reply; puts $reply

	::pmac::cs-while-not-done mega small large

	set ::mega::statel $::State($L)
	set ::mega::states $::State($S)
    }

    proc shutter-guide/cover-check { { mode science } } {
	if { $mode eq "science" && ( $::mega::guide || $::mega::guide_is_cover ) } {
	    return [expr [largeBlade-check guide] || [smallBlade-check guide]]
	} else {
	    return [expr [largeBlade-check cover] || [smallBlade-check cover]]
	}
    }

    proc shutter-guide/cover { { mode science } } {
	if { $mode eq "science" && ( $::mega::guide || $::mega::guide_is_cover ) } {
	    shutter guide {} guide {}
	} else {
	    shutter cover {} cover {}
	}
    }

    msg_srvcoro PMACMEGA { shutter shutter-proc } { small { large {} } args } {
	set exposeMode 0

	if { $large eq {} } { set large $small }

	set ::mega::shutterWait 0

	::pmac::cs-try mega { large small } {
	    shutter $small {} $large {}
	}
    }

    msg_srvcoro PMACMEGA open_long { exptime } {
	set ::mega::exposing   0
	set ::mega::exposeMode 3

   	if { [largeBlade-check reset] || [smallBlade-check reset] } {
	    puts "error - can't open shutter unless in reset position"
            error "Can't open shutter unless blades in reset position"
        }

	set ::date_st0 [clock format [clock seconds]]
	clk_set $exptime

	::pmac::cs-try mega { large small } {
	    shutter science {} science {}
	}
    }

    msg_srvproc PMACMEGA open_short { exptime } {		# NB! this returns immedietly, motion occures in coro.
	set ::mega::exposing   0
	set ::mega::exposeMode 3

   	if { [largeBlade-check reset] || [smallBlade-check reset] } {
	    puts "error - can't open unless in reset position"
            error "Can't open shutter unless blades in reset position"
        }
	set ::date_st0 [clock format [clock seconds]]

	clk_set $exptime
	coroutine open_short-coro autoclose science
    }
    msg_srvproc PMACMEGA guide_short { exptime } {		# NB! this returns immedietly, motion occures in coro.
	set ::mega::exposing   0
	set ::mega::exposeMode 3

	set ::date_st0 [clock format [clock seconds]]

	clk_set $exptime
	coroutine open_short-coro autoclose guide
    }

    msg_srvproc PMACMEGA { autoclose auroclose-proc } { { start science } } {
	coroutine autoclose-coro autoclose science
    }

    msg_srvcoro PMACMEGA autoclose { { start science } } {
	set ::mega::shutterWait 1				; # The shutter is going to close

	::pmac::cs-try mega { large small } {
	    set ::mega::largeBladeBrake 1
	    set ::mega::smallBladeBrake 1
	    after 100

	    shutter $start {}  close  {}
	    shutter $start {}  close2 {}

	    shutter-guide/cover $start

	    set ::mega::largeBladeBrake 0
	    set ::mega::smallBladeBrake 0
	}
    }

    msg_srvcoro PMACMEGA reset {} {
	set ::mega::exposing   0
	set ::mega::exposeMode 0

	if { ![largeBlade-check reset] && ![smallBlade-check reset] } { 
	    set ::mega::statel $::State(reset)
	    set ::mega::states $::State(reset)

	    return
	}

	# if { ![largeBlade-check reset] && ![smallBlade-check reset] } { return }

	::pmac::cs-try mega { large small } {
	    shutter reset {}    reset {}
	}
    }

    msg_srvcoro PMACMEGA pause {} {
	set ::mega::exposeMode 1

	::pmac::cs-try mega { large small } {
	    set ::mega::largeBladeBrake 1
	    set ::mega::smallBladeBrake 1
	    after 100

	    shutter close {} close {}
	    shutter-guide/cover

	    set ::mega::largeBladeBrake 0
	    set ::mega::smallBladeBrake 0
	}
	set ::mega::exposeMode 2
    }

    msg_srvcoro PMACMEGA { cont cont-proc } { args } {
	set ::mega::exposeMode 2

	::pmac::cs-try mega { large small } {
	    set ::mega::largeBladeBrake 1
	    set ::mega::smallBladeBrake 1
	    after 100

	    shutter reset   {} reset   {}
	    shutter science {} science {}

	    set ::mega::largeBladeBrake 0
	    set ::mega::smallBladeBrake 0
	}
    }

    msg_srvcoro PMACMEGA dark { exptime } {
	clk_set $exptime
	clk_start
	if { ![shutter-guide/cover-check dark] } { return }

	::pmac::cs-try mega { large small } {
	    shutter-guide/cover dark
	}
    }

    msg_srvcoro PMACMEGA dark_cont {} {
	clk_start
	if { ![shutter-guide/cover-check dark] } { return }

	::pmac::cs-try mega { large small } {
	    shutter-guide/cover dark
	}
    }

    msg_srvcoro PMACMEGA guide {} {
	set ::mega::exposeMode 0
	set ::mega::guide 1

	if { ![largeBlade-check guide] && ![smallBlade-check guide] } {
	    set ::mega::statel $::State(guide)
	    set ::mega::states $::State(guide)

	    return
	}

	::pmac::cs-try mega { large small } {
	    shutter guide {} guide {}
	}
    }

    msg_srvcoro PMACMEGA cover { } {
	set ::mega::exposeMode 0
	if { ![largeBlade-check cover] && ![smallBlade-check cover] } {
	    set ::mega::statel $::State(cover)
	    set ::mega::states $::State(cover)

	    return
	}

	::pmac::cs-try mega { large small }  {
	    shutter cover {} cover {}
	}
    }
