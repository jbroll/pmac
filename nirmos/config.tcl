#!/data/mmti/bin/tclkit8.6
#

#. ./env

source /data/mmti/src/msg/msg.tcl

    set mask   [lindex $argv 0]
    set filter [lindex $argv 1]
    set grism  [lindex $argv 2]
    set tilt   [lindex $argv 3]

    if { $grism eq "" } { set grism $filter }
    if { $tilt  eq "" } { set tilt  $grism }

    msg_client PMACNIRMOS

    set curr [msg_cmd PMACNIRMOS "mask-changer current"]

    if { $mask ne $curr } {
	msg_cmd PMACNIRMOS "fiberArm out"		30000 wait
    	msg_cmd PMACNIRMOS "maskShield open"		30000 wait

	msg_waitgroup PMACNIRMOS wait

	msg_cmd PMACNIRMOS "mask-changer select $mask"	30000 wait
    }

    msg_cmd PMACNIRMOS "filter     $filter"		30000 wait
    msg_cmd PMACNIRMOS "grismWheel $grism"		30000 wait
    msg_cmd PMACNIRMOS "tiltArc    $tilt"		30000 wait

    msg_waitgroup PMACNIRMOS wait

    if { $mask eq "Fibers" } {
	msg_cmd PMACNIRMOS "fiberArm in"		30000 wait
	msg_cmd PMACNIRMOS "pupilArm out"		30000 wait
    } else {
	msg_cmd PMACNIRMOS "fiberArm out"		30000 wait
	msg_cmd PMACNIRMOS "pupilArm in"		30000 wait
    }

    msg_cmd PMACNIRMOS "maskShield close"		30000 wait

    msg_waitgroup PMACNIRMOS wait
