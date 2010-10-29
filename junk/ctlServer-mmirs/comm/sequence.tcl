# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
proc uploadSequence {cName seq} {
	puts "uploadSequence ($cName) ($seq)"

	# check that it will fit, build the sequence list
	if {[llength $seq] > [preprocess::SeqArrayLength]} {
		error "uploadSequence: sequence length [llength $seq] too large"
	}

	# determine the target CS (for Q-Var reference), append commands
	set cNum [preprocess::${cName}CSNumber]
	set qNum [preprocess::SeqArrayStart]

	foreach cmd $seq {
		lappend cmdstr "Q($qNum)=$cmd "
		incr    qNum
	}

	# write sequence array to memory starting at the target address
	puts "uploadSequence (&$cNum $cmdstr)"
	controller::command "&$cNum $cmdstr"
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
proc decypherSequence {cName seq} {
	puts "decypherSequence ($cName) ($seq)"

	set newSeq  ""
	set nMotors 0
	set lines   [split $seq \n]

	#
	# Look for MOVE commands.
	#
	# Foreach line in the sequence...
	set newLines ""

	foreach line $lines {

		# ...if it's blank, move along.
		if {$line eq ""} continue

		# ...if it's not a cs move command, record and continue.
		set cmd  [lindex $line 0]
		set rest [lrange $line 1 end]

		if {$cmd ne $cName} {
			lappend newLines $line
			continue
		}

		# ...otherwise it must be a cs move command, so process.
		set positions [moveCSLookup $cName $rest]
		puts "decypherSequence - positions=($positions)"

		# if there's no dash, we're moving all axes (MOVECS)
		if {[lsearch $positions -] < 0} {
			lappend newLines "MOVECS $positions"

		# otherwise, break apart motor move cmds
		} else {
			set motors ""

			foreach {thisCSName X thisMName Z} $::AllMotors {
				if {$thisCSName eq $cName} \
					{lappend motors $thisMName}
			}

			foreach pos $positions motor $motors {
				if {$pos eq "-"} continue

				set axLetter [string toupper \
				[preprocess::${cName}${motor}AxisLetter]]

				lappend newLines 
				lappend newLines "MOVE$axLetter $pos"
			}
		}
	}
	set lines $newLines
	puts "decypherSequence - lines=($lines)"

	#
	# Process all other commands
	#
	# Foreach line in the sequence...
	set newLines ""

	foreach line $lines {

		set cmd  [lindex $line 0]
		set rest [lrange $line 1 end]

		# ...if it's a command, substitute the cmd name.
		set cmdUpper [string toupper $cmd]

		if {[lsearch $::CommandVars $cmdUpper] > -1} {
			set cmd [preprocess::Command$cmdUpper]
		}

		lappend newLines "$cmd $rest"
	}
	set lines $newLines

	#
	# Append the END tag.
	#
	lappend lines [preprocess::CommandEND]
	return  [join $lines]
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
msg_srvproc $PSERV moveSequence {cName seq} {
	puts "moveSequence ($cName) ($seq)"

	set setupNS $::createComm::setupName

	# Decypher and upload the move sequence.
	set seq [uplevel "subst {$seq}"]
	${setupNS}::uploadSequence $cName \
	[${setupNS}::decypherSequence $cName $seq]

	# Call the sequence movement program.
	controller::moveSequence $cName
}
