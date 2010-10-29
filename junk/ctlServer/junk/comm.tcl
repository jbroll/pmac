package provide createComm 1.0

namespace eval createComm {
	namespace export {[a-z]*}

	variable ClientFName   "Client.tcl"
	variable ServerFName   "Server.tcl"
	variable setupName     ""
	variable ClientTimeout 25000

	proc open {setup config} {

		global   commDir execDir
		variable setupName   $setup
		variable ClientFName ${setupName}Client.tcl
		variable ServerFName ${setupName}.tcl
		variable ClientTimeout

		foreach fName [list $ClientFName $ServerFName] {
			if {[catch {::open $execDir/$fName w} fD]} {
				puts stderr "ERROR -- $fD"
				exit 1
			}
			puts  $fD ""
			::close $fD
		}

		set ServerID 0.1; #[join [lappend $setupName [latestCVSDate]] /]
		AppendToFile $execDir/$ServerFName \
"source $::servDir/sim/$::simLevel.tcl

package provide ${setupName} 1.0

namespace eval ${setupName} {
	namespace export {\[a-z]*}

	variable PSERV
	variable config {$config}
	variable ServerID {$ServerID}

	proc init {server} {
		variable PSERV \$server

		msg_server \$PSERV
		msg_up     \$PSERV"

		foreach {coord axes} $config {
			foreach {axName axNumber} $axes {
				AppendToFile $execDir/$ServerFName "
		controller::init ${coord}$axName"
			}
		}

		AppendToFile $execDir/$ServerFName "
		msg_publish \$PSERV ServerID [namespace current]::ServerID
	}

	proc getServer { } {
		variable PSERV
		return \$PSERV
	}

	init $::PMACSERVER

	$::ServCode

	foreach {msgtag procname} \$::ServProcs {
		msg_srvproc \$PSERV \$msgtag args \"
		eval \$procname \\\$args\"
	}
	foreach {msgtag varname} \$::ServVars {
		msg_publish \$PSERV \$msgtag \$varname
	}

	source $commDir/introspection.tcl
	source $commDir/update.tcl
	source $commDir/gather.tcl
	source $commDir/sequence.tcl
	source $commDir/moveLookup.tcl

	msg_srvproc \$PSERV command {args} {
		return \[controller::command \[join \$args]]
	}

	msg_register \$PSERV abortCS   {} controller::abortCS
	msg_register \$PSERV killCS    {} controller::killCS
	msg_register \$PSERV setMBrake {} controller::setMBrake
	msg_register \$PSERV setCSAmp  {} controller::setCSAmp

	msg_srvproc \$PSERV killServer { } {
		putsDBG 1 {\tPMACCTL shutdown requested.}

		# close connection to the pmac
		catch {::pmacIO::close}
		set ::forever false
	}";#}

		return ""
	}
}
