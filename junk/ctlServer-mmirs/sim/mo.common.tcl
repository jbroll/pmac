
package require pmacIO

# Setup controller namespace to talk to the pmac.
namespace eval controller {
	namespace export {[a-z]*}

	variable SetAllowed 1

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc CatchCommand {cmd {clockcmd false}} {
#		puts "CatchCommand <ENTER> ($cmd)"

		# if it's a run command, clear error status
		if [regexp {R$} $cmd] {
			set okval [preprocess::Err_ALLOK]
			setVar PMACError $okval true

			if ![set ${createComm::setupName}::PMACError] \
				{set ::Error $::ErrorMap($okval)}
		}

		# catch pmac error
		pmacIO::flush

		if $clockcmd {pmacIO::set_clock_cmd $cmd}

		if [catch {pmacIO::command $cmd} repl] {
			set ::Error $repl
			set $repl   ""
		}

		if $clockcmd {
			set ns ${createComm::setupName}

			if ![info exists ::${ns}::ClockCmdPre] \
				{set ::${ns}::ClockCmdPre 0}
			if ![info exists ::${ns}::ClockCmdPost] \
				{set ::${ns}::ClockCmdPost 0}

			setlist [list \
					${ns}::ClockCmdPre  \
					${ns}::ClockCmdPost \
				] \
				[pmacIO::get_clock_cmd_times]
		}

#		puts "CatchCommand <EXIT>"
		return $repl
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc Run {cNumber pNumber} {

		# set busy, send move command
		setVar CSBusy${cNumber} 1 true

		CatchCommand "&${cNumber}"
		if ![set ${createComm::setupName}::AmpOverride] \
			{CatchCommand "A"}
		CatchCommand "B${pNumber}R" true

		# must unset busy manually if [R]un failed
		if { $::Error ne "OK" } {
			# catch EStop (special case)
			#if {[getValue EStop] == 0} {
			#	set ${::setup}::PMACError [preprocess::ErrEStop]
			#}

			setVar CSBusy${cNumber} 0 false
			error $::Error
		}
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc init {axis} {

		# Removed, use setups/___.tcl instead (DLC) 2008.12.07
		#foreach varName {Pos Vel Busy} {
		#	msg_publish [${createComm::setupName}::getServer] \
		#		$axis$varName ::controller::$axis$varName
		#}
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc home {axis} {

		set cNumber [preprocess::${axis}Coord]
		set homePrg [preprocess::Home${axis} ]

	 	Run $cNumber $homePrg

		if $::WaitFlag {[namespace current]::waitcs $cNumber}
		if {$::Error ne "OK"} {error $::Error}
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc move {axis to} {
		return [moveAll [list $axis $to]]
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc moveAll {setList} {
#		puts "moveAll <ENTER> ($setList)"

		# don't move if already in-position
		set needToMove false
		foreach {axis to} $setList {
			set pos  [set ${createComm::setupName}::${axis}Actual]
			set band [set ${createComm::setupName}::${axis}iInPosBand]
			set scal [::preprocess::${axis}Scale]

			if {$band eq ""} {
				set band [string trim [getVar ${axis}iInPosBand]]
				set ${createComm::setupName}::${axis}iInPosBand $band
			}

			if {abs( $pos - $to ) > ($band / $scal)} {
				set needToMove true
			}
		}

		if !$needToMove return

		# send position & move requests
		foreach {axis to} $setList {
			CatchCommand "[preprocess::${axis}Desired] = $to"
			set csTargets([preprocess::${axis}Coord]) 1
		}

		foreach {cName cNumber} $::AllCoords {
			if [info exists csTargets($cNumber)] {
				Run $cNumber [preprocess::MoveAll$cName]
			}
		}

		after 100

		# wait for motion or error accordingly
		if $::WaitFlag [namespace current]::waitall
		if {$::Error ne "OK"} {error $::Error}
#		puts "moveAll <EXIT>"
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc moveSequence {targetName} {
#		puts "--------------- moveSequence ($targetName)"

		foreach {cName cNumber} $::AllCoords {
			if [string equal $cName $targetName] {

				Run $cNumber [preprocess::MoveSeq$cName]
				if $::WaitFlag [namespace current]::waitall

				return
			}
		}
#		puts "--------------- moveSequence"
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc stop {axis} {

		CatchCommand "&[preprocess::${axis}Coord]"
		CatchCommand "#[preprocess::${axis}Motor]\nJ/"
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc waitcs {cNumber} {

		while {[set ${createComm::setupName}::CSBusy$cNumber]} \
			{vwait ${createComm::setupName}::CSBusy$cNumber}

		if {$::Error ne "OK"} {error $::Error}
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc waitall { } {
#		puts "waitAll <ENTER>"

		set one_is_running true

		while {$one_is_running} {
			set one_is_running false

			foreach {cName cNumber} $::AllCoords {

				if [set ${createComm::setupName}::CSBusy$cNumber] {
					set one_is_running true
					waitcs $cNumber
				}
			}
		}
#		puts "waitAll <EXIT>"
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc command {str {clockcmd false}} {

		return [CatchCommand [join $str] $clockcmd]
	}

        #proc abortCS {args} 
        #       set targetName [lindex $args end]
        proc abortCS { targetName } {

                foreach {cName cNumber} $::AllCoords {
                        if [string equal $targetName $cName] {
                                CatchCommand "&${cNumber}A"
                                setVar CSBusy${cNumber} 0 false
                                # MC
                                if {$::Error ne "OK"} {error $::Error}
                                return
                        }
                }
        }

        # - - - - - - - - - - - - - - - - - - - - - - #
        #proc killCS {args} 
        #       set targetName [lindex $args end]
        proc killCS { targetName } {

                set killStr  ""
                set abortStr ""

                foreach {cName cNumber mName mNumber} $::AllMotors {
                        if [string equal $targetName $cName] {
                                set abortStr "&${cNumber}A "
                                append killStr "#${mNumber}K "
                                append killStr "[preprocess::${cName}${mName}Brake]=0 "
                                setVar CSBusy${cNumber} 0 false
                        }
                }

                CatchCommand $abortStr$killStr
                if {$::Error ne "OK"} {error $::Error}
                return
        }


	# - - - - - - - - - - - - - - - - - - - - - - #
	proc setMBrake {mName onoff} {
		setVar ${mName}Brake $onoff
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc setCSAmp {cName onoff} {
		if $onoff {set onoff 1} \
		else      {set onoff 0}

		set mName    ""
		set abortStr ""
		set killStr  ""

		foreach {f_cName f_cNumber f_mName f_mNumber} $::AllMotors {
			if {$cName eq $f_cName} {
				set mName    $f_mName
				set abortStr "&${f_cNumber}A"

				if $onoff {break} \
				else      {append killStr "#${mNumber}K "}
			}
		}

		if {$abortStr eq ""} \
			{error "setCSAmp no coordinate system match for: $cName"}

		CatchCommand $abortStr$killStr
		while {[set ::${createComm::setupName}::${cName}${mName}OLop] == $onoff} \
			{vwait ::${createComm::setupName}::${cName}${mName}OLop}
	}
	# - - - - - - - - - - - - - - - - - - - - - - #
	proc bufferGet {vName vAddr {force false}} {
		
		variable VarsToGet

		# if forced make sure buffer has data
		if $force {
			if {![llength $VarsToGet]} return

		# otherwise add to list, if not at feed-max return
		} else {
			lappend VarsToGet $vName $vAddr
			if {[llength $VarsToGet] < 40} return
		}

		# request buffered values from the pmac
		foreach {vName vAddr} $VarsToGet \
			{lappend request $vAddr}
		set rest [CatchCommand $request]

		if {$rest eq ""} {error $::Error}

		set values { }
		while {[regexp {^(.*?)<CR>(.*)$} $rest -> first rest]} \
			{lappend values $first}

		# pull data from values, push into variables
		foreach {vName vAddr} $VarsToGet value $values \
			{set $vName $value}

		set VarsToGet ""
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc forceGet {vAddr} {

		if {![regexp $vAddr ""]} \
		{return [lindex [split [CatchCommand "$vAddr"] <] 0]}
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc getValue {vName {vAddr ""}} {

		if ![info exists ::VarTypeLookup($vName)] {
			if [info exists ::InternalVars($vName)  ] { set ::VarTypeLookup($vName) Internal } \
			elseif [info exists ::DPVars(${vName}DP)] { set ::VarTypeLookup($vName) DPDP } \
			elseif [info exists ::DPVars($vName)    ] { set ::VarTypeLookup($vName) DP } \
			elseif [info exists ::LocalVars($vName) ] { set ::VarTypeLookup($vName) Local } \
			elseif [info exists ::ServerVars($vName)] { set ::VarTypeLookup($vName) Server } \
			else                                      { set ::VarTypeLookup($vName) forceGet }
		}
		incr ::VarTypeLookup(c.$::VarTypeLookup($vName))

		# Look up vAddr if not supplied.
		if {$vAddr eq ""} {set vAddr $::ReverseVars($vName)}

		switch $::VarTypeLookup($vName) {
			Internal {
				# If this is an internal var, it's only used within the pmac.
				#set retVal ""
				set retVal [forceGet $vAddr]
				}

			DPDP {
				# If exists as <var>DP, set value to DP-value.
				set retVal [set ${::setup}::${vName}DP]
				}

			DP {
				# If this is a DP-Variable, get from local grab.
            	if {[llength $::DPVars($vName)] == 3} {set rDArgs $::DPVars($vName)} \
				else {set rDArgs "$::DPVars($vName) 0"}

				set retVal [eval pmacIO::readDP $rDArgs]
				}

			Local {
				# If this is a local bit-var, it targets a DP-Variable.
				set tVar [lindex $::LocalVars($vName) 0]
				set tBit [lindex $::LocalVars($vName) 1]
				set tVal [set ${::setup}::$tVar]

				if [string equal $tVal ""] {set tVal 0}
				if [string equal $tBit ""] {set tBit 0}
				set retVal [expr ($tVal >> $tBit) & 1]
				}

			Server {
				# If this is a server var, only -I- will change it.
				set retVal [set ${::setup}::$vName]
				}

			forceGet {
				# Otherwise, ask the PMAC.
				set retVal [forceGet $vAddr]
				}
		}

		return $retVal
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc setValue {vAddr vValue args} {
		variable SetAllowed

		# Not if this is a read trigger.
		if {![catch {set trig [lindex $args 2]}]
		&&   [string equal $trig r]} return

		# If this is an internal var, it's only used within the pmac.
		if {[info exists ::ReverseVars($vAddr)]
		&&  [info exists ::InternalVars($::ReverseVars($vAddr))]} \
			return

		putsDBG 3 "setValue ($vAddr) ($vValue) ($args) - ($SetAllowed)"
		# Not if set is currently toggled off.
		if {$SetAllowed} \
			{CatchCommand "$vAddr=$vValue"}
		putsDBG 3 "setValue <EXIT>"
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc toggleSet {newValue} {
		variable SetAllowed $newValue
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc updateDP {{howmuch ""}} {
		set ::InUpdateDP true ;# for clean pmac shutdown

		if {$howmuch eq ""} {
			set howmuch [expr ($preprocess::DPRAM_NextAddr - $preprocess::DPRAM_BaseAddr + 1) * 4]
		}

		set repl [pmacIO::updateDP $howmuch]

		set ::InUpdateDP false ;# for clean pmac shutdown
		return $repl
	}

	# - - - - - - - - - - - - - - - - - - - - - - #
	proc readDP {addr type} {

        if {[llength $type] == 2} {
            set typeOffset [lindex $type end]
            set type [lindex $type 0]
        } else {
            set typeOffset 0
        }

		return [pmacIO::readDP $addr $type $typeOffset]
	}
}
