package provide createComm 1.0

namespace eval createComm {
	namespace export {[a-z]*}

	variable ClientFName   "Client.tcl"
	variable ServerFName   "Server.tcl"
	variable setupName     ""
	variable ClientTimeout 25000

	# - - - - - - - - - - - - - - - - - - - - - - #
	# NOTE: Expensive Operation(!!)
	proc PrependToFile {fName data} {
		if {[catch {::open $fName r+} fD]} {
			puts stderr "ERROR -- $fD"
			exit 1
		}
		append data [::read $fD]
		::close $fD

		if {[catch {::open $fName w+} fD]} {
			puts stderr "ERROR -- $fD"
			exit 1
		}
		puts $fD $data
		::close $fD

		return ""
	}
		
	# - - - - - - - - - - - - - - - - - - - - - - #
	proc AppendToFile {fName data} {
		if {[catch {::open $fName a} fD]} {
			puts stderr "ERROR -- $fD"
			exit 1
		}
		puts $fD $data
		::close $fD

		return ""
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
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

		AppendToFile $execDir/$ClientFName "
package provide ${setupName}Client 1.0

namespace eval ${setupName}Client {
	namespace export {\[a-z]*}

	variable PSERV
	variable config {$config}
	variable coords {$::AllCoords}

	proc open {{server {}}} {

		if \[regexp \$server {}] {
			set server $::PMACSERVER
		}

		variable PSERV \$server
		msg_client \$PSERV
	}

	proc close { } {
		variable PSERV
		msg_close \$PSERV
	}

	proc getServer { } {
		variable PSERV
		return \$PSERV
	}

	proc send {args} {
		variable PSERV
		return \[msg_cmd \$PSERV \$args $ClientTimeout]
	}

	proc command {args} {
		variable PSERV
		return \[msg_cmd \$PSERV \"command \$args\" $ClientTimeout]
	}";#}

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

	#msg_register \$PSERV abortCS   {} controller::abortCS
	#msg_register \$PSERV killCS    {} controller::killCS
	#msg_register \$PSERV setMBrake {} controller::setMBrake
	#msg_register \$PSERV setCSAmp  {} controller::setCSAmp

	msg_srvproc \$PSERV abortCS   {} {
		return \[controller::abortCS \[join \$args]]

	msg_srvproc \$PSERV killCS    {} {
		return \[controller::killCS \[join \$args]]
	}
	msg_srvproc \$PSERV setMBrake {} {
		return \[controller::setMBrake \[join \$args]]
	}
	msg_srvproc  \$PSERV setCSAmp  {} {
		return \[controller::setCSAmp \[join \$args]]
	}

	msg_srvproc \$PSERV killServer { } {
		putsDBG 1 {\tPMACCTL shutdown requested.}

		# wait for updateDP if necessary
#		if \$::InUpdateDP {
#			vwait ::InUpdateDP
#		}

		# kill all afters
#		foreach aftid \[after info] {
#			catch \"after cancel \$aftid\"
#		}

		# close connection to the pmac
		catch {::pmacIO::close}
		set ::forever false
	}";#}

		return ""
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc close { } {

		global   execDir
		variable setupName
		variable ClientFName
		variable ServerFName

		;#{
		AppendToFile $execDir/$ClientFName "}"
		;#{
		AppendToFile  $execDir/$ServerFName "}

# halt on control-c with killServer, otherwise wait
load \$env(MMTILIB)/libtclsignal.so
signal trap INT killServer

putsDBG 1 \"\tPMACCTL Server up and running on \$::env($::PMACSERVER).\"
vwait forever"

		set globalxcpt {tcl_version argv argv0 tcl_interactive tcl_rcFileName auto_oldpath errorCode errorInfo auto_index env tcl_pkgPath tcl_patchLevel argc tcl_libPath tcl_library tcl_platform}
		set globaldata "
#============================  GLOBAL VARIABLES  ============================#"
		foreach globalvar [info globals] {
			if {[lsearch $globalxcpt $globalvar] != -1} \
				continue

			if [array exists ::$globalvar] {
				set setstr "array set"
				set getstr "array get"
			} else {
				set setstr set
				set getstr set
			}

			append globaldata "
$setstr ::$globalvar {[eval $getstr ::$globalvar]}"
		}
		foreach {envvar envval} [array get ::env] {
			append globaldata "
if {!\[info exists ::env($envvar)]} {set ::env($envvar) {$envval}}"
		}

		set helperdata "
#============================  HELPER FUNCTIONS  ============================#
namespace eval createComm { }
namespace eval preprocess { }"
		foreach helpervar "[info vars ::createComm::*] [info vars ::preprocess::*]" {

			if [array exists ::$helpervar] {
				set setstr "array set"
				set getstr "array get"
			} else {
				set setstr set
				set getstr set
			}

			append helperdata "
$setstr $helpervar {[eval $getstr $helpervar]}"
		}
		foreach helperfn [info procs ::preprocess::*] {
			# some exceptions - because they mess with xinc
			if [regexp {^::preprocess::config$} $helperfn] continue
			if [regexp {^::preprocess::run$} $helperfn] continue
			# function copy code from "tcl info" man page
			set result [list proc $helperfn]
			set formals {}
			foreach var [info args $helperfn] {
				if {[info default $helperfn $var def]} {
					lappend formals [list $var $def]
				} else {
					# Still need the list-quoting because variable
					# names may properly contain spaces.
					lappend formals [list $var]
				}
			}
			append helperdata "
[lappend result $formals [info body $helperfn]]"
		}

		PrependToFile $execDir/$ServerFName \
"#!/usr/bin/env tclsh8.5
$globaldata
$helperdata

#============================    STARTUP CODE    ============================#
source xinchead.tcl

#============================    PROGRAM CODE    ============================#"
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc mControl {coord axes} {

		global   execDir
		variable setupName
		variable ClientFName
		variable ServerFName
		variable ClientTimeout

		set nAxes [expr [llength $axes] / 2]
		for {set i 0} {$i < $nAxes} {incr i} {
			lappend lAxes -
			lappend nameAxes   [lindex $axes [expr $i * 2]]
			lappend argsAxes \$[lindex $axes [expr $i * 2]]
		}
		set argsAxes [join $argsAxes " "]

		# ------ ------ CLIENT-SIDE ------ ------ #

		set clientPackage [string range $ClientFName 0 end-4]

		# Create axis-specific moves.
		set i 0
		foreach {axis number} $axes {
			set fnName ${coord}$axis
			set posPlace [join [lreplace $lAxes $i $i \$pos] " "]

			AppendToFile $execDir/$ClientFName "
	proc $fnName {pos} {
		$coord $posPlace
	}"

			# Create axis-move executable.
			catch {file delete $execDir/$fnName}
			AppendToFile $execDir/$fnName "#!/bin/sh
# \\
exec tclsh8.5 \"\$0\" \"\$@\"

lappend auto_path \$env(MSGDIR) $execDir
package require $clientPackage

if {\[llength \$argv] != 1} {
	puts stderr \"Syntax: \$argv0 <home | stop | POSITION>\"
	exit 1
}

${clientPackage}::open
if {\[catch {${clientPackage}::$fnName \[lindex \$argv 0]} err]} {puts \$err}
${clientPackage}::close"
			file attributes $execDir/$fnName -permissions +x

			incr i
		}

		# Create coordinate-wide moves.
		AppendToFile $execDir/$ClientFName "
	proc $coord {$nameAxes} {
		variable PSERV
		msg_cmd \$PSERV \"$coord $argsAxes\" $ClientTimeout
	}"

		# Create coordinate-move executable.
		for {set i 0} {$i < $nAxes} {incr i} {
			append coordArgs "<- | home | stop | POSITION> "
		}
		catch {file delete $execDir/$coord}
		AppendToFile $execDir/$coord "#!/bin/sh
# \\
exec tclsh8.5 \"\$0\" \"\$@\"

lappend auto_path \$env(MSGDIR) $execDir
package require $clientPackage

if {\[llength \$argv] != $nAxes} {
	puts stderr \"Syntax: \$argv0 $coordArgs\"
	exit 1
}

${clientPackage}::open
if {\[catch {eval {${clientPackage}::$coord} \$argv} err]} {puts \$err}
${clientPackage}::close"
		file attributes $execDir/$coord -permissions +x

		# ------ ------ SERVER-SIDE ------ ------ #

		# Create coordinate-wide moves.
		AppendToFile $execDir/$ServerFName "
	msg_srvproc \$PSERV $coord args {
		setlist {$nameAxes} \[${setupName}::moveCSLookup $coord {$nameAxes} \$args]

		foreach axis {$nameAxes} {
			set aValue \[set \$axis]
			set fullName ${coord}\$axis

			if \[string equal \$aValue -] {
				continue
			} elseif \[string equal \$aValue home] {
				controller::home \$fullName
			} elseif \[string equal \$aValue stop] {
				controller::stop \$fullName
			} else {
				lappend isMoveCmd \$fullName \$aValue
			}
		}

		# If there was a move command. (possibly dangerous)
		if {\[info exists isMoveCmd]} {
			controller::moveAll \$isMoveCmd
		}
	}"

		return ""
	}
}
