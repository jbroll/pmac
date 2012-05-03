#!/usr/bin/env tclkit8.6
#
package require Tk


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



    msg_client PMACMMIRS


layout.register msg_stat -positional 3

set mosBrakeOverride    0
set EStopErrorState 	0
set EStop 		0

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
	msg_cmd PMACMMIRS "live add $item"
    }
}

msg_client PMACMMIRS reconnect


layout -in . -subst {
	    . -sticky news
	    . -entry.width 5

      row {
	    . -sticky news
	    . -entry.width 8

	  msg_stat PMACMMIRS MMIRS "puts {srvinit pmacmmirs restart}"  = ServoClock >> = ServoClock2 >> 
	  [estop PMACMMIRS] 
	  [index PMACMMIRS] 
	& @ {}
    }

    & notebook {
	page "Wheels" -sticky news {
	    . -sticky news
	    . -entry.width 5

	    & @ {}
	    [axisbox PMACMMIRS Wheels mos     {     mosWheel mos      }	\
			    dekker  {  dekkerWheel dekker   }	\
			    grism   {   grismWheel grism    }	\
			    filter1 { filter1Wheel filter1  }	\
			    filter2 { filter2Wheel filter2  }]
	}

	page "WFS 1" {
	    . -sticky news
	    . -entry.width 5

	    & @ {}
	    [axisbox PMACMMIRS "WFS1" wfsg1    {       wfsg1X X	    }	\
			    wfsg1    {       wfsg1Y Y	    }	\
			    wfsg1S   {  wfsg1Select Select  }	\
			    wfsg1F   {   wfsg1Focus Focus   }]
	}
	page "WFS 2" {
	    . -sticky news
	    . -entry.width 5

	    & @ {}
	    [axisbox PMACMMIRS "WFS2" wfsg2    {       wfsg2X X	    }	\
			    wfsg2    {       wfsg2Y Y	    }	\
			    wfsg2S   {  wfsg2Select Select  }	\
			    wfsg2F   {   wfsg2Focus Focus   }]
	}
	page "Gate/Pickoff/Focus" {
	    . -sticky news
	    . -entry.width 5

	    & @ {}
	    [axisbox PMACMMIRS "GV"   gate    {    gateValve GateValve }	\
			    pickoff { pickoffStage Pickoff   }	\
			    focus   {     focusCam   Focus   }]
	}
	page Debug { [debug PMACMMIRS] }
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

    msg_subscribe PMACMMIRS ServoClock	  ServoClock	{}	.1
    msg_subscribe PMACMMIRS ServoClock2	  ServoClock2	{}	.1
    msg_subscribe PMACMMIRS EStopErrorState EStopErrorState update-estop	.1

proc stop { cs   } { msg_cmd PMACMMIRS "abort $cs"    2000 }
proc home { axis } { msg_cmd PMACMMIRS "$axis home" 120000 }


cordsub PMACMMIRS mos		Wheel
cordsub PMACMMIRS dekker	Wheel
cordsub PMACMMIRS grism		Wheel
cordsub PMACMMIRS filter1	Wheel
cordsub PMACMMIRS filter2	Wheel

cordsub PMACMMIRS wfsg1	X Y
cordsub PMACMMIRS wfsg2	X Y
cordsub	PMACMMIRS wfsg1F	ocus
cordsub PMACMMIRS wfsg1S	elect
cordsub	PMACMMIRS wfsg2F	ocus
cordsub PMACMMIRS wfsg2S	elect

cordsub PMACMMIRS gate	Valve
cordsub PMACMMIRS pickoff	Stage
cordsub PMACMMIRS focus	  Cam

set ::env(TEMP) $::env(POWSMMIRS)

msg_client TEMP

msg_subscribe TEMP     mosWheelAmp_Temp	    mosWheelMotorTemp
msg_subscribe TEMP   grismWheelAmp_Temp	  grismWheelMotorTemp
msg_subscribe TEMP  dekkerWheelAmp_Temp	 dekkerWheelMotorTemp
msg_subscribe TEMP filter1WheelAmp_Temp	filter1WheelMotorTemp
msg_subscribe TEMP filter2WheelAmp_Temp	filter2WheelMotorTemp

msg_subscribe TEMP gateValveAmp_Temp	     gateValveMotorTemp
msg_subscribe TEMP calibPickoffAmp_Temp   pickoffStageMotorTemp

msg_subscribe TEMP wfsg1XAmp_Temp 	        wfsg1XMotorTemp
msg_subscribe TEMP wfsg1YAmp_Temp 	        wfsg1YMotorTemp
msg_subscribe TEMP wfsg1SelectAmp_Temp     wfsg1SelectMotorTemp
msg_subscribe TEMP wfsg1FocusAmp_Temp       wfsg1FocusMotorTemp

msg_subscribe TEMP wfsg2XAmp_Temp 	        wfsg2XMotorTemp
msg_subscribe TEMP wfsg2YAmp_Temp	        wfsg2YMotorTemp
msg_subscribe TEMP wfsg2SelectAmp_Temp     wfsg2SelectMotorTemp
msg_subscribe TEMP wfsg2FocusAmp_Temp       wfsg2FocusMotorTemp

trace variable maskBrakeOverride    w { limit    maskBrakeOverride    maskbrk      { green red } {} }

