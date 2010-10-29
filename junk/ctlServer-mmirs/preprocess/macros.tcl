# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# function: defn
# purpose : Definition "macro" for PMAC functions/plcs/programs.
#           Really a procedure that returns its body substituted.
proc defn {type name args body} {

	# lowercase and remember the type->name
	# but not if it already exists
	set type [string tolower $type]

	# Allow overwriting of a previously declared variable (re: MPtr EStop) . - DLC 2009.02.24
	#if {[info exists ::PMAC_defn($type)] && [lsearch $::PMAC_defn($type) $name] != -1} \
	#	return
	#lappend ::PMAC_defn($type) $name
	if {![info exists ::PMAC_defn($type)] || [lsearch $::PMAC_defn($type) $name] == -1} \
		{ lappend ::PMAC_defn($type) $name }

	# grab arguments to this defn where applicable
	set nocmd       ""

	set name_arg    ""
	if [llength $args] {set name_arg [lindex $args 0]}

	set dollar_args ""
	foreach arg $args {append dollar_args " (\$$arg)"}

	# allows us to do some substitution magic
	# this   : defn plc foo {arg1 arg2} {...}
	# becomes: proc fooPLC {arg1 arg2} {return [subst {
	#              open plc [var foo$arg1 [requestPLCVar]] ; foo ($arg1) ($arg2)
	#              clear
	#              ...
	#              close
	#          }]}
	# this   : defn plc foo { } {...}
	# becomes: var $name [requestPLCVar]
	#          proc fooPLC { } {return [subst {
	#              open plc [foo] ; foo
	#              clear
	#              ...
	#              close
	#          }]}
	set recode_magic {
		if {$name_arg eq ""} {
			var $name [request%PLC_OR_PROG%Var]
			set inreq $name
		} else {
			set inreq "var $name\$$name_arg \[request%PLC_OR_PROG%Var]"
		}

		set body  "
			open %PLC_OR_PROG% \[$inreq] ; $name$dollar_args
			clear

			$body

			close
		"
		set name ${name}%PLC_OR_PROG%
	}

	# do some magic depending on the type
	switch $type {
	func	{ ;# PMAC function, expanded into PLCs and Programs
		}

	plc	{ ;# PMAC plc, runs as background process
		eval [regsub -all %PLC_OR_PROG% $recode_magic PLC]
		}

	prog	{ ;# PMAC prog, runs a motion program
		# if this has args we use them to define distinct programs
		eval [regsub -all %PLC_OR_PROG% $recode_magic Prog]
		}

	nocmd	{ ;# don't substitute commands
		set nocmd -nocommands
		}

	axset	{ ;# do nothing
		}

	var	{ ;# do nothing
		}

	default { ;# complain on undefined type
		error "preprocess::defn unknown type: $type \nmust be one of func/plc/prog/axset"
		}
	}

	# finally, create a proc to substitute and return the body
	proc $name $args "return \[subst $nocmd {$body}]"
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# function: axset
# purpose : Axis settings, eg gains.
proc axset {name body} {

	# the definition : axset axisFoo {xyz = 12}
	# is rewritten as: defn loadSettings_axisFoo {[axisFooxyz] = 12}

	# special case for 'default'
	if {$name eq "default"} {
		set loadname defaultSettings
		set name     "\${a}"
		set args     "a"

	# otherwise
	} else {
		set loadname loadSettings_$name
		set args     ""
		set body     [axsub $name $body]
	}
	set bodytext ""

	foreach line [split $body \n] {
		# empty
		if {[string trim $line] eq ""} \
			continue

		# comment
		if [regexp {^;.*$} [string trim $line]] \
			continue

		# assignment
		regexp {^[[:space:]]*([^[:space:]]+)[[:space:]]*(=|->)(.*)} $line -> key op value
		lappend bodytext "\[$name$key]$op$value"
	}
	set body [join $bodytext \n]

	# now it's just a defn
	defn axset $loadname $args $body
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# function: var
# purpose : Variable "macro" for PMAC functions.
proc var {name value} {

	# Same as defn with no args.
	defn var $name { } $value
	return $value
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# function: newError
# purpose : Creates a new Error "var" with unique ID.
proc newError {eName eText {eNum ""}} {

	if [regexp $eNum ""] {
		if {![info exists ::newError_Num]} {
			set  ::newError_Num 1
		} else {incr ::newError_Num}

		set eNum $::newError_Num
	}

	uplevel "var $eName $eNum"
	set ::ErrorMap($eNum) $eText
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# function: foreachMotor
# purpose : "Macro" for looping commands through motors.
# notes   : Motor letter stored in 'm', axis number in 'a'.
proc foreachMotor {body {targetNumber -1}} {
	set replStr ""

	foreach {cName cNumber mName mNumber} $::AllMotors {
		if {$targetNumber != $cNumber
		&&  $targetNumber != -1} {continue}

		set Axis $cName$mName
		append replStr [subst $body] "\n"
	}

	return $replStr
}

proc foreachCSMotor {targetNumber body} {
	return [foreachMotor $body $targetNumber]
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# function: foreachCoord
# purpose : "Macro" for looping commands through coords.
# notes   : Coord number stored in 'cs'.
proc foreachCoord {body} {
	set replStr ""

	foreach {cName cNumber} $::AllCoords {
		append replStr [subst $body] "\n"
	}

	return $replStr
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# function: axsub
# purpose : helper function for substituting axis parameters
proc axsub {name body} {

	foreach {cName cNum mName mNum} $::AllMotors {
		if {$name eq "$cName$mName"} {set axnum $mNum}
	}
	if ![info exists axnum] {error "axsub: motor $name not found in ::AllMotors"}
	set laddr [format "7%X%X%02X" [expr 0x8 + (($axnum - 1) / 8)] [expr 0x2 + (($axnum - 1) / 4) % 2] [expr 0x8 * (($axnum - 1) % 4)]]

	return [string map [subst {

		%AXIS_NAME%    $name
		%AXIS_NUMBER%  $axnum  
		%AXIS_LIMADDR% $laddr

	}] $body]
}

