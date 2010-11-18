#!/usr/bin/env tclkit8.6
#
package require Tk

source ../mmirs/msgstat.tcl
source ../mmirs/tweak.tcl
source ../mmirs/axisbox.tcl

source /data/mmti/src/mmtitcl/srvinitinc.tcl

source /data/mmti/src/mmtitcl/unix.tcl
source /data/mmti/src/mmtitcl/handy.tcl
source /data/mmti/src/mmtitcl/layout.tcl
source /data/mmti/src/mmtitcl/layout-optmenu.tcl
source /data/mmti/src/mmtitcl/template.tcl

source /data/mmti/src/msg/msg.tcl

    msg_client PMACMEGA


layout.register msg_stat -positional 3
set mosBrakeOverride    0

proc iota { fr to { in 1 } } {
    for { set res {} } { $fr <= $to } { incr fr $in } {lappend res $fr }
    set res
}


proc paste { args } {
    set reply {}
    foreach block $args {
	set r {}
	foreach line [split $reply \n] next [split $block \n] {
	    append r "$line $next\n"
	}
	set reply $r
    }

    return $reply
}

proc update-names { axis args } {
    [set ::L$axis] configure -values [set ::${axis}Names]
}

set StatusBits { PLimit MLimit Moving OLop VelZero StopLim AmpFault FolErr InPos }

set ::LIVE {}

proc reconnect {} {
    foreach item $::LIVE {
	msg_cmd PMACMEGA "live add $item"
    }
}

msg_client PMACMEGA reconnect


layout -in . -subst {
	    . -sticky news
	    . -entry.width 5

      row {
	    . -sticky news
	    . -entry.width 8

	  msg_stat PMACMEGA MEGA "puts {srvinit pmacmega restart}"  = ServoClock >> = ServoClock2 >> 
	& @ {}
    }

    & notebook {
	page "Camera" -sticky news {
	    . -sticky news
	    . -entry.width 5

	    & @ {}
	    & @ {} - - - - - - - - - - - - @ exptime - = exptime >> - -
	    & @ {} - - - - - - - - - - - - @ "State L" - = statel >> - -
	    & @ {} - - - - - - - - - - - - @ "State S" - = states >> - -
	    & @ {} - - - - - - - - - - - - -           - @ ::wgv gvalid >> - -
	    [axisbox PMACMEGA Camera			\
			    top     { topWheel T }	\
			    bottom  { botWheel B }	\
			    large   { largeBlade L }	\
			    small   { smallBlade S }]
	}

	page "WFS" {
	    . -sticky news
	    . -entry.width 5

	    & @ {}
	    & @ {} - - - - @ kstatus - - = k            >> -
	    & @ {} - - ! ::khm khome - - ! sky - ! led -
	    & @ {}
	    [axisbox PMACMEGA "WFS" 			\
			    wfs     {   wfsM M }	\
			    wfs     {   wfsF F }]
	}
	page Debug {
	      @ 0: = dbg0
	    & @ 1: = dbg1
	    & @ 2: = dbg2
	    & @ 3: = dbg3
	    & @ 4: = dbg4
	    & @ 5: = dbg5
	    & @ 6: = dbg6
	    & @ 7: = dbg7
	    & @ 8: = dbg8
	    & @ 9: = dbg9
	}
    }

    & row { @ > = ::cmd command -width 40
	  & x   = reply }
}

bind $::cmd <KeyPress-Return> {
   set ::reply [msg_cmd PMACMMIRS "pmac $::command" 10000]
   set ::command {}
}


    proc limit { var w { colors { green red } } { text {} } args } {
	foreach w [set ::$w] {
	    set value [set ::$var]

	    if { $value ne {} } {
		$w configure -background [lindex $colors $value]
		if { $text ne {} } {
		    $w configure -text [lindex $text $value]
		}
	    }
	}
    }


    proc abrak { w assembly list } {
	set value [expr ![set ::$assembly]]
	set ::$assembly $value
	foreach var $list {
	    set ::$var $value
	    msg_set PMACMMIRS $var $value
        }

	$w configure -background [lindex { green red } $value]
    }
    proc brake { list } {
	foreach var $list {
	    set value [expr ![set ::$var]]
	    set ::$var $value
	    msg_set PMACMMIRS $var $value
        }
    }

    proc vformat { format name indx op } {
	upvar 1 $name var
	catch { set var [format $format $var] }
    }

    msg_subscribe PMACMEGA ServoClock	  ServoClock	{}	.1
    msg_subscribe PMACMEGA ServoClock2	  ServoClock2	{}	.1
    msg_subscribe PMACMEGA exptime	  exptime	{}	.1
    msg_subscribe PMACMEGA statel	  statel	{}	.1
    msg_subscribe PMACMEGA states	  states	{}	.1
    msg_subscribe PMACMEGA gvalid	  gvalid	{ limit gvalid ::wgv { red green } {} }	.1



    msg_subscribe PMACMEGA dbg0		  dbg0		{}	.1
    msg_subscribe PMACMEGA dbg1		  dbg1		{}	.1
    msg_subscribe PMACMEGA dbg2		  dbg2		{}	.1
    msg_subscribe PMACMEGA dbg3		  dbg3		{}	.1
    msg_subscribe PMACMEGA dbg4		  dbg4		{}	.1
    msg_subscribe PMACMEGA dbg5		  dbg5		{}	.1
    msg_subscribe PMACMEGA dbg6		  dbg6		{}	.1
    msg_subscribe PMACMEGA dbg7		  dbg7		{}	.1
    msg_subscribe PMACMEGA dbg8		  dbg8		{}	.1
    msg_subscribe PMACMEGA dbg9		  dbg9		{}	.1

    msg_subscribe PMACMEGA k k
    msg_subscribe PMACMEGA homedk homedk { limit khomed ::khm { red green } {} }


proc  stop { cs   } { msg_cmd PMACMEGA "abort $cs" 2000	 	}
proc  home { axis } { msg_cmd PMACMEGA "$axis home" 120000	}

proc  khome { }     { msg_cmd PMACMEGA "kmove home" 120000	}
proc  sky   { }     { msg_cmd PMACMEGA "kmove sky"   90000	}
proc  led   { }     { msg_cmd PMACMEGA "kmove led"   90000	}


cordsub PMACMEGA top	Wheel
cordsub PMACMEGA bot	Wheel
cordsub PMACMEGA large	Blade
cordsub PMACMEGA small	Blade

cordsub PMACMEGA wfs M
cordsub PMACMEGA wfs F



