# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# function: compile
# purpose : Compile all preprocessed infromation into pmac
#           code, put in the global variable PMAC_CODE.
proc compile { } {

	variable runList

	# We are compiling the entire runList.
	foreach plc $::PMAC_defn(plc) {
		# not if it has args
		if {[info args ${plc}PLC] ne ""} \
			continue

		lappend runList ${plc}PLC
	}

	# Run through the runList.
	foreach runArg "PreConfig GatherProg $runList PostConfig" {
		# Trim each line and remove blanks.
		foreach line [split [eval $runArg] \n] {

			set line [string trim $line]

			if {[string equal "" $line]} {
				continue
			}
			append ::PMAC_CODE "$line\n"
		}
	}

	# Run over the key->value pairs for m-vars to set up.
	foreach {key value} [array get ::Vars] {

		# For m-vars, create pmac key->addr code.
		if {![regexp {^m} $key]} {
			continue
		}

		set addr [lindex $value 1]
		lappend mvarCode [format "%-30s\t; %s" "$key->$addr" [lindex $value 0]]
	}
	set mvarCode [join [lsort -index end $mvarCode] \n]
	set ::PMAC_CODE "$mvarCode\n$::PMAC_CODE"

	# Change all 'DLR#' and '%DLR%' to '$'.
	set ::PMAC_CODE [string map {DLR#  $} $::PMAC_CODE]
	set ::PMAC_CODE [string map {%DLR% $} $::PMAC_CODE]

	# Beautify the code. Beautify it. Make it beautiful.
	beautify
	
	# Pull all m-Variable assignments and stuff into LoadMVars PLC.
	# This must happen after beautify, so we hand-indent the content below.
	set LoadMVarsContent "\n"
	
	foreach line [split $::PMAC_CODE \n] {
		if [regexp {^m[^;]*=} $line] {
			append LoadMVarsContent "\t\t$line\n"
		}
	}
	
	set ::PMAC_CODE [string map [list %LOAD_MVARS_CONTENT% $LoadMVarsContent] $::PMAC_CODE]

	# If requested to make clients.
	if {$::makeClients} {createComm::close}
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# function: pcode
# purpose : Grab pmac program code from passed directories.
proc pcode {args} {

	# Source all pcode (PMAC program definition) files.
	foreach pcode_dir $args {

		# don't complain if there aren't matches
		if [catch {glob -directory $pcode_dir -types {r f} *.pcode} files] \
			continue

		foreach pcode_file $files\
		{ eval source $pcode_file }
	}
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# function: runlst
# purpose : Create runlist from the given definition.
proc runlst {definition} {

	variable runList

	foreach {cName motors} $definition {

		set cNumber [lindex $::AllCoords [expr 1 + \
			[lsearch $::AllCoords $cName]]]

		foreach {mName mNumber} $motors {

			set fullName $cName$mName

			# If defaultSettings exists, add it to run list.
			lappend runList "defaultSettings $fullName"
			lappend runList "loadSettings_$fullName"

			# Add Home program to the runlist, if not predefined.
			if {[info proc Home${fullName}Prog] ne ""} {
				lappend runList "Home${fullName}Prog"
			} else {
				lappend runList "HomeProg $fullName"
			}
		}

		# Create cs-wide/-specific Programs and PLCs.
		lappend runList "MonitorPLC $cName $cNumber"

		if {[info proc MoveAll${cName}Prog] ne ""} {
			lappend runList "MoveAll${cName}Prog"
		} else {
			lappend runList "MoveAllProg $cName $cNumber"
		}

		if {[info proc MoveSeq${cName}Prog] ne ""} {
			lappend runList "MoveSeq${cName}Prog"
		} else {
			lappend runList "MoveSeqProg $cName $cNumber"
		}

		if {$::makeClients} {
			lappend runList "createComm::mControl $cName {$motors}"
		}
	}

	# Define the motors.
	lappend runList "DefineMotors"
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# function: beautify
# purpose : Run through ::PMAC_CODE and generate an
#           indented version, to be returned.
proc beautify { } {

	set      outStr ""
	set      indent ""

	foreach line [split $::PMAC_CODE \n] {

		if {[regexp {^if.*} $line] \
		||  [regexp {^while.*} $line] \
		||  [regexp {^open (Prog|PLC).*} $line]} {
			append outStr "$indent$line\n"
			append indent "\t"
			continue
		}

		if [regexp {^else} $line] {
			append outStr "[string range $indent 0 end-1]$line\n"
			continue
		}

		if {[regexp {^end.*} $line] \
		||  [regexp {^close$} $line]} {
			set indent [string range $indent 0 end-1]
		}

		append outStr "$indent$line\n"
	}

	set ::PMAC_CODE [string trim $outStr]
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# function: config
# purpose : Configure coordinate systems and motors for
#           a given 'setup' name.
proc config {setup defs} {

	# Create false defn's in case they're not defined later.
	defn func RunCheckLimitStuff { } { }
	defn func defaultSettings args { }
	foreach {cName motors} $defs {
		foreach {mName mNumber} $motors {
			defn func $cName${mName}HomeChecks { } { }
			defn func $cName${mName}MoveChecks { } { }
		}
	}

	# If it exists, load the setup-wide default settings file.
	if [file exists $::setupDir/default.setup] {
		source $::setupDir/default.setup
	}

	# Foreach CS, attempt to load the move lookup table.
	foreach {cName X} $defs {
		# MC 3/8/10
		# set cDir   $::setupDir
		set cDir   $::etcDir
		set cFile  $cDir/${cName}.tab

		puts "config/readCSLookup cName: $cName cFilt: $cFile"
		readCSLookup $cName $cFile
	}

	# Foreach coordinate system.
	set cNumber 1
	foreach {cName motors} $defs {
		if [info exists ::AvoidCS] {
			while {[regexp " $cNumber " $::AvoidCS]} {
				incr cNumber
			}
		}

		array set axisPool [array get preprocess::axisPool]
		lappend ::AllCoords $cName $cNumber

		# CS lookup variables.
		var ${cName}CSNumber $cNumber

		# Foreach axis.
		foreach {mName mNumber} $motors {
			set fullName $cName$mName

			lappend ::AllMotors $cName $cNumber $mName $mNumber
			lappend ::FullAxisNames $fullName

			defaultVars $fullName ;# Default first. Setup next. Allow override.
			source $::setupDir/${fullName}.setup

			set linrot linear
			if [${fullName}IsRotary] {set linrot rotary}

			set aL [lindex $axisPool($linrot) 0]
			set axisPool($linrot) [lrange $axisPool($linrot) 1 end]

			# Axis lookup variables.
			var ${fullName}Coord      $cNumber
			var ${fullName}CName      $cName
			var ${fullName}Motor      $mNumber
			var ${fullName}AxisLetter $aL
			var ${cNumber}$aL         $fullName ;# reverse lookup

			# Generate axis pmac variables.
			PMACVariables $fullName $mNumber
		}

		incr cNumber
	}

	# Generate global pmac variables.
	PMACVariables

	# If requested to make clients.
	if {$::makeClients} {
		createComm::open $setup $defs
	} else {
		set createComm::setupName $setup
	}
}
