# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
proc unmaskGatherVars {maskList} {
	set nsName ${createComm::setupName}

	# Determine rows -- from cs/motor, cs/motor, ...
	foreach {csName motorNames} [set ${nsName}::config] {
		foreach {mName mNumber} $motorNames \
			{lappend motorTags $csName$mName}
	}

	# Foreach mask in the list, interpret for gathers.
	foreach gTag $::GatherTags mask $maskList {
		for {set i 0} {$i < [llength $motorTags]} {incr i} {

			if [expr ($mask >> $i) & 1] {
				set varName [lindex $motorTags $i]$gTag

				# If there is a ...Cts var, point to it.
				if [info exists ::ReverseVars(${varName}Cts)] \
					{set varName ${varName}Cts}

				lappend varList $varName
			}
		}
	}

	# Pass back the list of gather vars.
	return $varList
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
msg_srvproc $PSERV postGather {args} {

	set gMask1   0; set gMask2 0
	set nsName   ${createComm::setupName}

	# Determine gather variables from passed masks.
	set varList [eval {${nsName}::unmaskGatherVars} $args]

	# Foreach variable, setup the gather.
	foreach vName $varList {
		set pmacVar $::ReverseVars($vName)
		set pmacPtr [lindex $::Vars($pmacVar) end]
		set gvarPtr 0x[lindex [split $pmacPtr {#$,}] 1]

		switch -glob $pmacPtr {
			Y:* {set gvarPtr [expr $gvarPtr | 0x000000]}
			X:* {set gvarPtr [expr $gvarPtr | 0x400000]}
			D:* {set gvarPtr [expr $gvarPtr | 0x800000]}
			L:* {set gvarPtr [expr $gvarPtr | 0xC00000]}
			default {error "Unsupported gather variable $vName, addr: $pmacPtr"}
		}

		lappend gatherList $vName $gvarPtr
	}

	# Propogate gather settings to the PMAC.
	preprocess::clearGatVars
	foreach {gName gPtr} $gatherList {
		set gNumber [preprocess::requestGatVar]

		if {$gNumber <= 5024} {
			set gMask1 [expr $gMask1 | (1 << ($gNumber - 5001))]
		} else {
			set gMask2 [expr $gMask2 | (1 << ($gNumber - 5025))]
		}

		setVar mGather$gNumber $gPtr false
	}

	setVar mGatherMask1 $gMask1 false
	setVar mGatherMask2 $gMask2 false
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
msg_srvproc $PSERV getGather { } {

	set nsName ${createComm::setupName}

	# If a gather isn't ready, return "", else toggle.
	if {[set ${nsName}::GatherSlurp] == 0} {return ""}
	set      ${nsName}::GatherSlurp     0

	# Retrieve gather masks from PMAC.
	foreach vName $::GatherTags \
		{lappend maskList [set ${nsName}::${vName}ActiveMask]}

	# Determine memory sequencing from mask variables.
	set vOffset 0

	foreach vName [${nsName}::unmaskGatherVars $maskList] {

		set pmacVar $::ReverseVars($vName)
        set varDefn [lindex $::Vars($pmacVar) end]
		switch -glob $varDefn {
			Y:*,1 {regexp {^.*,([0-9]*),1$} $varDefn -> bitnum; set vType [list bit $bitnum]}
			X:*,1 {regexp {^.*,([0-9]*),1$} $varDefn -> bitnum; set vType [list bit $bitnum]}
			Y:*   {set vType int}
			X:*   {set vType int}
			D:*   {set vType long}
			L:*   {set vType double}
		}
		lappend vList $vName $vType $vOffset

		if {$vType eq "long" || $vType eq "double"} \
            {incr vOffset 2} else {incr vOffset 1}
	}

	# Retrieve memory block from PMAC.
	set baseAddr [expr [GAT_BaseAddr] - [GAT_PMACOffset]]
	set maxAddr  [expr [GAT_MaxAddr ] - [GAT_PMACOffset]]

	controller::updateDP [expr $maxAddr * 4]

	# Pull sequenced data from memory block.
	set SCALE   [::preprocess::SCALE]
	set dLength $vOffset
	set i       0

	while {[expr $baseAddr + (($i + 1) * $dLength)] < $maxAddr} {
		foreach {vName vType vOffset} $vList {

			set targAddr [expr $baseAddr + ($i * $dLength) + $vOffset]
			set result   [controller::readDP $targAddr $vType]

			# If this is a variable to be factored, apply scale.
			if [info exists ::FactorVars($vName)] \
				{set result [expr ($result / $::FactorVars($vName)) / $SCALE]}

			# If vName ends in Cts, rename.
			if {[regexp {(.*)Cts$} $vName -> smallName]
			&&  [info exists ::ReverseVars($vName)]} \
				{set vName $smallName}

			lappend data($vName) $result

#			puts -nonewline [format "(%x - <$vType> %x) " \
#				$targAddr [lindex $data($vName) end]]
		}

		incr i
	}
#	puts \n\n

	# Return list of lists of data to the caller.
	return [array get data]
}
