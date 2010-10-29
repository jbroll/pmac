

package provide binoClient 1.0

namespace eval binoClient {
	namespace export {[a-z]*}

	variable PSERV
	variable config {
	mask 	{ Arm  5 Elevator  6 }
	grating	{ Arm  3     Tilt  1 }
}
	variable coords {mask 1 grating 2}

	proc open {{server {}}} {

		if [regexp $server {}] {
			set server BINOPMAC
		}

		variable PSERV $server
		msg_client $PSERV
	}

	proc close { } {
		variable PSERV
		msg_close $PSERV
	}

	proc getServer { } {
		variable PSERV
		return $PSERV
	}

	proc send {args} {
		variable PSERV
		return [msg_cmd $PSERV $args 25000]
	}

	proc command {args} {
		variable PSERV
		return [msg_cmd $PSERV "command $args" 25000]
	}

	proc maskArm {pos} {
		mask $pos -
	}

	proc maskElevator {pos} {
		mask - $pos
	}

	proc mask {Arm Elevator} {
		variable PSERV
		msg_cmd $PSERV "mask $Arm $Elevator" 25000
	}

	proc gratingArm {pos} {
		grating $pos -
	}

	proc gratingTilt {pos} {
		grating - $pos
	}

	proc grating {Arm Tilt} {
		variable PSERV
		msg_cmd $PSERV "grating $Arm $Tilt" 25000
	}
}
