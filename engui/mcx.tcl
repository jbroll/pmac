#!/usr/bin/env tclkit8.6
#
package require Tk

set env(PMACMEGA) $env(PMACMEGACAM)

source /data/mmti/src/mmtitcl/srvinitinc.tcl

source /data/mmti/src/mmtitcl/unix.tcl
source /data/mmti/src/mmtitcl/handy.tcl
source /data/mmti/src/mmtitcl/layout.tcl
source /data/mmti/src/mmtitcl/layout-optmenu.tcl
source /data/mmti/src/mmtitcl/template.tcl

source /data/mmti/src/msg/msg.tcl
source /data/mmti/src/guide/stars/layout-msg.tcl

source msgstat.tcl
source estop.tcl
source index.tcl
source tweak.tcl
source axisbox.tcl
source debug.tcl


layout.register msg_stat -positional 3

set mosBrakeOverride    0
set EStopErrorState	0

proc iota { fr to { in 1 } } {
    for { set res {} } { $fr <= $to } { incr fr $in } {lappend res $fr }
    set res
}


proc update-names { axis args } {
    [set ::L$axis] configure -values [set ::${axis}Names]
}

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

	  msg_stat PMACMEGA MEGA "srvinit pmacmega restart" 
		= ServoClock >> = ServoClock2 >>
		@ {    }
		@ ::match {Program Match} 
		[estop PMACMEGA]
		[index PMACMEGA]
	& @ {}
    }

    & notebook {
	page "Camera" -sticky news {
	    . -sticky news
	    . -entry.width 5

	    & @ {}
	    & @ {} - ! Scan    - - x     x x x x @ ::wgv gvalid >> - - @ exptime   - = exptime >> - -
	    & @ {} - @ ID  - = tfltid  - @ ID  - = bfltid  - x x x                 x x @ "State L" - = statel  >> - -
	    & @ {} - @ Ser - = tfltser - @ Ser - = bfltser - x x x                 x x @ "State S" - = states  >> - -
	    [axisbox PMACMEGA Camera			\
			    top     { topWheel T }	\
			    bot     { botWheel B }	\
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
			    wfs   {  wfsM     M }	\
			    wfsF  {  wfsFocus Focus }]
	}
	page Debug { [debug PMACMEGA] }
    }

    & row { @ > = ::cmd command -width 40
	  & x   = reply }
}

bind $::cmd <KeyPress-Return> {
   set ::reply [msg_cmd PMACMEGA "pmac $::command" 10000]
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
	    msg_set PMACMEGA $var $value
        }

	$w configure -background [lindex { green red } $value]
    }
    proc brake { list } {
	foreach var $list {
	    set value [expr ![set ::$var]]
	    set ::$var $value
	    msg_set PMACMEGA $var $value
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

    msg_subscribe PMACMEGA tfltid	  tfltid	{}	.1
    msg_subscribe PMACMEGA tfltser	  tfltser	{}	.1
    msg_subscribe PMACMEGA bfltid	  bfltid	{}	.1
    msg_subscribe PMACMEGA bfltser	  bfltser	{}	.1

    msg_subscribe PMACMEGA k k
    msg_subscribe PMACMEGA homedk homedk { limit homedk ::khm { red green } {} }

    msg_subscribe PMACMEGA EStopErrorState EStopErrorState	{}	.1



proc stop  { cs   } { msg_cmd PMACMEGA "abort $cs" 2000	 	}
proc home  { axis } { msg_cmd PMACMEGA "$axis home" 120000	}

proc scan  { }     { msg_cmd PMACMEGA "tbscan" 60000 }

proc khome { }     { msg_cmd PMACMEGA "kmove home" 120000	}
proc sky   { }     { msg_cmd PMACMEGA "kmove sky"   90000	}
proc led   { }     { msg_cmd PMACMEGA "kmove led"   90000	}


cordsub PMACMEGA XX top	Wheel
cordsub PMACMEGA XX bot	Wheel
cordsub PMACMEGA XX large	Blade
cordsub PMACMEGA XX small	Blade

cordsub PMACMEGA XX wfs  M
cordsub PMACMEGA XX wfsF ocus

catch { msg_waitgroup PMACMEGA XX } reply ; puts $reply

msg_subscribe PMACBINO Match		Match		match .1
