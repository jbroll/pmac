# Load the common pmac-comm simulation file.
source sim/common.tcl

namespace eval controller {
	namespace export {[a-z]*}

	variable Delay    100

	variable LocalVars
	array set LocalVars {}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc LookupTargetNumber {targetName} {

		# Lookup target number.
		set targetNumber ""

		foreach {cName cNumber} $::AllCoords {
			if [string equal $targetName $cName] {
				set targetNumber $cNumber
				break
			}
		}

		if {$targetNumber eq ""} \
			{set ::Error "Invalid coordinate system name: abortCS $targetName"}

		return $targetNumber
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc Iterate {fullName} {

		variable Delay

		upvar [namespace current]::${fullName}Vel vel
		upvar [namespace current]::${fullName}Busy busy

		set posPlace $::ReverseVars(${fullName}Actual)
		set  toPlace $::ReverseVars(${fullName}Target)
		set pos      [getValue "" $posPlace]
		set  to      [getValue ""  $toPlace]

		if {$pos < $to} {
			set nextMove [expr $pos + $vel]
			if {$nextMove > $to} {set busy false}

		} else {
			set nextMove [expr $pos - $vel]
			if {$nextMove < $to} {set busy false}
		}

puts "Iterate ($Delay) ($fullName) ($busy) ($pos) ($to) ($vel)"
		if $busy {
			setValue $posPlace $nextMove
			after $Delay [namespace current]::Iterate $fullName
		} else {
			setValue $posPlace $to
		}
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc CatchCommand {args} \
		{set ::Error "Invalid command with server simulation: [namespace current]::CatchCommand $args"}
	# - - - - - - - - - - - - - - - - - - - - - - #
	proc Run {args} \
		{set ::Error "Invalid command with server simulation: [namespace current]::Run $args"}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc init {fullName} {

		variable ${fullName}Vel  1 ;#TODO: the real velocity?
		variable ${fullName}Busy false

		foreach varName {Vel Busy} {
			msg_publish [${createComm::setupName}::getServer] \
				$fullName$varName ::controller::$fullName$varName
		}

		setValue $::ReverseVars(${fullName}Actual) 0
		setValue $::ReverseVars(${fullName}Target) 0
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc home {fullName} {

		move $fullName 0
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc move {fullName to} {

		variable Delay

		upvar [namespace current]::${fullName}Busy busy

		if $busy {
			return "Error: $fullName is busy."
		}

		setValue $::ReverseVars(${fullName}Target) $to
		set busy true

		after $Delay [namespace current]::Iterate $fullName
		if $::WaitFlag {waitcs $cNumber}
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc moveAll {setList} {

		# Don't wait for each one individually, wait later.
		set old_WF $::WaitFlag
		set ::WaitFlag false

		# Let 'move' fn handle the logic.
		foreach {fullName to} $setList \
			{move $fullName $to}

		# Restore wait setting, wait if necessary.
		set ::WaitFlag $old_WF
		if $::WaitFlag waitall
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc moveSequence {targetName} {
		# TODO: look at common.tcl, consider how moveseq is uploaded then run
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc stop {axis} {

		# Set the target position to the current position.
		set posPlace $::ReverseVars(${fullName}Actual)
		set  toPlace $::ReverseVars(${fullName}Target)

		setValue $posPlace [getValue $toPlace]

		# Iterate will update 'busy' on its next 'after'.
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	#proc waitcs {..} {..} from common.tcl

	# - - - - - - - - - - - - - - - - - - - - - - #
	#proc waitall {..} {..} from common.tcl

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc command {args} \
		{set ::Error "Invalid command with server simulation: [namespace current]::command $args"}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc abortCS {targetName} {

		# Grab target cs number.
		set targetNumber [LookupTargetNumber $targetName]
		if {$targetNumber eq ""} return

		# Foreach motor in the cs, set target position to current position.
		foreach motor [LookupMotorNames $targetNumber] {
			stop $motor
		}
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc killCS {targetName} {
		#TODO: Same as abortCS??
		abortCS $targetName
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	#proc setMBrake {..} {..} from common.tcl

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc setCSAmp {cName onoff} {
		#TODO
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc bufferGet {vName vAddr {force false}} {
		#TODO
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc forceGet {vAddr} {
		return [getValue $::Vars($vAddr) $vAddr]
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc getValue {vName vAddr} {
#		puts ">> getValue ($vName) ($vAddr)"

		variable LocalVars
		variable LVsetter

		if {![info exists LVsetter]} {
			set LVsetter 0
		}

		if {![info exists LocalVars($vName)]} {
			set LocalVars($vName) $LVsetter
			set LVsetter [expr ($LVsetter + 1) % 2]
		}

		return $LocalVars($vName)
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc setValue {vAddr vValue args} {

		variable LocalVars

		set vName $::Vars($vAddr)
		set LocalVars($vName) $vValue
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	#proc toggleSet {..} {..} from common.tcl

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc updateDP { } {
		#TODO
	}
}
