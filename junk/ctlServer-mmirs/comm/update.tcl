# - - - - - - - - - - - - - - - - - - - - - - - - - - - #

catch {
	load /data/mmti/lib/libtclsignal.so
	signal error ALRM
} reply; puts stderr $reply

msg_srvproc $PSERV getVar {vName} {
	return [::controller::forceGet [::preprocess::$vName]]
}

#set ::SETVAR_TIMEOUT 2000
set ::SETVAR_TIMEOUT 3000
proc SetVarCallback {waitvar timeout args} {
	set $timeout cancel
}
msg_srvproc $PSERV setVar {vName vValue {wait true}} {

	putsDBG 3 "setVar:  ------------------------ ENTER ($vName - $vValue)"

	# Convert value if true/off/on/false.
	set cmpval [string tolower $vValue]
	if {$cmpval eq "true"  || $cmpval eq "on" } {set vValue 1}
	if {$cmpval eq "false" || $cmpval eq "off"} {set vValue 0}

	# Push the new value onto the controller.
	::controller::setValue $::ReverseVars($vName) $vValue

	# Wait for the value to change server-side.
	if $wait {
		# Skip over Internal vars, only used within the PMAC.
		if [info exists ::InternalVars($vName)] {
			error "You asked me to wait on an internal variable: $vName"
		}

		# determine callbacks used for timeout
		set ns    ${createComm::setupName}
		set fqvn  ${ns}::$vName ;# Fully Qualified Variable Name (hah)
		set trcmd "${ns}::SetVarCallback $fqvn ${ns}::SetVarTimeout"

		# while the value isn't what we asked for
		while {[set $fqvn] != $vValue} {

			putsDBG 2 "waiting on ($vName)"
			# connect var to timeout, wait on timeout variable
			set ${ns}::SetVarTimeout wait
			trace add variable $fqvn write $trcmd
			
			after $::SETVAR_TIMEOUT set ${ns}::SetVarTimeout error
			vwait ${ns}::SetVarTimeout

			# cancel trace, timeout
			trace remove variable $fqvn write $trcmd
			after cancel set ${ns}::SetVarTimeout error

			# if there's an error, report
			if {[set ${ns}::SetVarTimeout] eq "error"} {
				if {$::Error ne "OK"} {
					putsDBG 2 "waiting on ($vName) ERROR"
					error $::Error
				} else {
					putsDBG 2 "waiting on ($vName) TIMEOUT"
					error "setVar: timeout while setting '$vName'"
				}
			}
		}
		putsDBG 2 "waiting on ($vName) DONE"
	}

	putsDBG 3 "setVar:  ------------------------ EXIT"
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
proc publishVars { } {

	putsDBG 3 "publishVars:  ------------------------ ENTER"

	variable PSERV
	putsDBG 1 -nonewline "\tPublishing variable data ..."

	set putsMod10 0
	::controller::toggleSet 0
	# Foreach variable in the list.
	foreach {vPlace vName} [array get ::Vars] {

		# Special case m-vars, hold {name addr}.
		if {[regexp {^m} $vPlace]} {
			set vName [lindex $vName 0]
		}

		# Create namespace variable, then publish.
		variable $vName 1 ;# [::controller::forceGet $vPlace]

		#if [info exists ::ServerVars($vName)] {set $vName [::controller::forceGet $vPlace]}
		if [info exists ::ServerVars($vName)] \
		    {::controller::bufferGet [namespace current]::$vName $vPlace}

		msg_publish $PSERV $vName [namespace current]::$vName \
		[subst {::controller::setValue $vPlace \[set [namespace current]::$vName]}]

		#puts [format "publishVars:  published variable >> %-17s <<" $vName]
		if {$putsMod10 % 10 == 0} {putsDBG 1 -nonewline "."} ; incr putsMod10
	}
	::controller::bufferGet "" "" true
	::controller::toggleSet 1

	# And the AtoD list of power variables, and the Error variable.
	msg_publish $PSERV AtoDMap   ::AtoDMap
	msg_publish $PSERV AtoDList  ::AtoDList
	msg_publish $PSERV AtoDScale ::AtoDScale

	msg_publish $PSERV Error     ::Error
	msg_publish $PSERV ErrorFlag ::ErrorFlag
	msg_publish $PSERV WaitFlag  ::WaitFlag

	set ::Error $::ErrorMap([preprocess::Err_ALLOK])

	putsDBG 1 " done."
	putsDBG 3 "publishVars:  ------------------------ EXIT"
}
publishVars

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
proc updateVars { } {

	puts stderr "updateVars:  ------------------------ ENTER"

	# Initialize update list -- only grab pertinent variables.
	if ![info exists ::updateVars_List] {
		foreach {vPlace vName} [array get ::Vars] {

			# Special case m-vars, hold name->addr.
			if {"m" == [string range $vPlace 0 0]} {
				set vAddr [lindex $vName 1]
				set vName [lindex $vName 0]
			}

			if {[info exists ::InternalVars($vName)]
			||  [info exists ::ServerVars($vName)]} \
				continue

			lappend ::updateVars_List $vName $vPlace
		}
	}

	# Turn off 'set', which triggers when we get a new value.
	::controller::toggleSet 0

	# Grab the latest data from DP to the local buffer.
	#set tUpdate [time {
	puts stderr "updateVars: updateDP------------------Enter"
if { [catch {
	catch { alarm 2 }
	::controller::updateDP
} reply ]} {
	puts stderr "updateDP ALARM $reply"

	pmacIO::close
	pmacIO::open $::env(PMACIO)
}
catch { alarm 0 }

	puts stderr "updateVars: updateDP------------------Exit"
	#}] ;# end tUpdate

	array set ::VarTypeLookup {c.Internal 0 c.DPDP 0 c.DP 0 c.Local 0 c.Server 0 c.forceGet 0}
	# Foreach variable in the list.
	#set tForeach [time {
	foreach {vName vPlace} $::updateVars_List {

		#puts stderr "updateVars list enter :  $vName $vPlace"
		# Grab var value from the controller.
		set newValue [::controller::getValue $vName $vPlace]
		set oldValue [set [namespace current]::$vName]

		if {$oldValue != $newValue} {
			#puts stderr "updateVars:  ($vName) ($oldValue) ($newValue)"
			set [namespace current]::$vName $newValue
		}
	}
	#}] ;# end tForeach

	# Turn 'set' back on.
	::controller::toggleSet 1

	#set vtl "\[ "
	#foreach name [lsort [array names ::VarTypeLookup c.*]] {
	#	append vtl "${name}:$::VarTypeLookup($name) "
	#}
	#append vtl "]"
	#putsDBG 1 "\tupdate ($tUpdate)\t\tforeach ($tForeach)\n\t$vtl\n"
	puts stderr "updateVars:  ------------------------ EXIT"
}
proc updateVarsLooper { } {

    if { [catch { updateVars } reply] } {
	puts "catch updateVars reply: $reply"
	puts "catch updateVars $::errorInfo"
    }

    # after 400, generates 12% CPU load (16 axes on CHOMP, lab computer 2008.11.18)
    #
    after 400 [namespace current]::updateVarsLooper
}
updateVarsLooper

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
#
# ERROR HANDLING ROUTINES
#
# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
proc reportPMACError {args} {
	set eNum [set [namespace current]::PMACError]
	set ::Error $::ErrorMap($eNum)
}
trace variable [namespace current]::PMACError w [namespace current]::reportPMACError

proc watchError {args} {
	# if it's "OK", ignore
	if {$::Error eq "OK"} return

	# print or raise, as necessary
	putsDBG 2 "PMACCTL Error: $::Error"
	if $::ErrorFlag {error $::Error}
}
trace variable ::Error w [namespace current]::watchError

set ::ErrorFlag 0
set ::WaitFlag  1
