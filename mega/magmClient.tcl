

package provide magmClient 1.0

namespace eval magmClient {
	namespace export {[a-z]*}

	variable PSERV
	variable config {
	fwheel  {T 3 B 4}
	shutter {L 1 S 2}
	wfs     {M 5 F 6}
}
	variable coords {fwheel 1 shutter 2 wfs 3}

	proc open {{server {}}} {

		if [regexp $server {}] {
			set server PMACMEGACAM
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

	proc fwheelT {pos} {
		fwheel $pos -
	}

	proc fwheelB {pos} {
		fwheel - $pos
	}

	proc fwheel {T B} {
		variable PSERV
		msg_cmd $PSERV "fwheel $T $B" 25000
	}

	proc shutterL {pos} {
		shutter $pos -
	}

	proc shutterS {pos} {
		shutter - $pos
	}

	proc shutter {L S} {
		variable PSERV
		msg_cmd $PSERV "shutter $L $S" 25000
	}

	proc wfsM {pos} {
		wfs $pos -
	}

	proc wfsF {pos} {
		wfs - $pos
	}

	proc wfs {M F} {
		variable PSERV
		msg_cmd $PSERV "wfs $M $F" 25000
	}
}
