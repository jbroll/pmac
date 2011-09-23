

namespace eval preprocess {
	namespace export {[a-z]*}

	variable Programs {}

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
	    #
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
	} else {
	    set loadname loadSettings_$name
	    set args     ""
	    set body     [axsub $name $body]
	}
	set bodytext ""

	foreach line [split $body \n] {
	    if { [string trim $line] eq "" }            { continue }
	    if { [regexp {^;.*$} [string trim $line]] } { continue }

	    if { ![regexp {^[[:space:]]*([^[:space:]]+)[[:space:]]*(=|->)(.*)} $line -> key op value] } {
		error "Bad line in AxSet : $name : $line"
	    }
	    lappend bodytext "\[$name$key]$op$value ; $name$key"
	}
	set body [join $bodytext \n]

	# now it's just a defn
	#
	defn axset $loadname $args $body
    }

    # - - - - - - - - - - - - - - - - - - - - - - - - - - - #
    # function: var
    # purpose : Variable "macro" for PMAC functions.
    proc var {name value} {
	# Same as defn with no args.
	#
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
	    } else {
		incr ::newError_Num
	    }

	    set eNum $::newError_Num
	}

	uplevel "var $eName $eNum"
	set ::ErrorMap($eNum) $eText
    }

    # - - - - - - - - - - - - - - - - - - - - - - - - - - - #
    # function: foreachMotor
    # purpose : "Macro" for looping commands through motors.
    # notes   : Motor letter stored in 'm', axis number in 'a'.
    proc foreachMotor {body { targetName All }} {
	    set replStr ""

	    foreach { cName cNumber mName mNumber } $::AllMotors {
		    if { $targetName ne $cName
		    &&   $targetName ne "All" } { continue }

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

    # - - - - - - - - - - - - - - - - - - - - - - - - - - - #
    # function: compile
    # purpose : Compile all preprocessed infromation into pmac
    #           code, put in the global variable PMAC_CODE.
    proc compile { } {

	foreach { name def } [array get ::PMAC_VARS] {
	    foreach { var addr } $def {}
	    if { $addr ne {} } { append ::PMAC_CODE "$var->$addr\n" }
	}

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
			    set line [regsub { *= * } $line =]
			    set line [regsub -all {[ \t]+} $line { }]

			    append ::PMAC_CODE "$line\n"
		    }
	    }


	    # Change all 'DLR#' and '%DLR%' to '$'.
	    #
	    set ::PMAC_CODE [string map { DLR#  $ %DLR% $ } $::PMAC_CODE]

	    # Beautify the code. Beautify it. Make it beautiful.
	    #
	    beautify

	    set ::PMAC_SHA1 [sha1::sha1 $::PMAC_CODE]
	    set ::PMAC_HASH [string range $::PMAC_SHA1 0 7]

	    append ::PMAC_CODE "\n\n; SHA1 $::PMAC_SHA1\n" 
	    append ::PMAC_CODE "[preprocess::SHA1] = \$$::PMAC_HASH\n"
    }

    # - - - - - - - - - - - - - - - - - - - - - - - - - - - #
    # function: runlst
    # purpose : Create runlist from the given definition.
    proc runlst { definition } {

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

			    # Add Move Axis program to the runlist, if not predefined.
			    if {[info proc MoveAxis${fullName}Prog] ne ""} {
				    lappend runList "MoveAxis${fullName}Prog"
			    } else {
				    lappend runList "MoveAxisProg    $fullName"
				    lappend runList "MoveAxisAbsProg $fullName"
				    lappend runList "MoveAxisIncProg $fullName"
			    }
		    }

		    # Create cs-wide/-specific Programs and PLCs.
		    lappend runList "MonitorPLC $cName $cNumber"

		    if { [llength $motors] > 2 } {
			if {[info proc Move${cName}Prog] ne ""} {
				lappend runList "Move${cName}Prog"
			} else {
				lappend runList "MoveProg    $cName"
				lappend runList "MoveAbsProg $cName"
				lappend runList "MoveIncProg $cName"
			}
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

    proc config { setup defs } {
	    # Create empty defn's in case they're not defined later.
	    #
	    defn func RunCheckLimitStuff { } { }
	    foreach {cName motors} $defs {
		    foreach {mName mNumber} $motors {
			    if { [info commands $cName${mName}HomeChecks] eq {} } { defn func $cName${mName}HomeChecks { } { } }
			    if { [info commands $cName${mName}MoveChecks] eq {} } { defn func $cName${mName}MoveChecks { } { } }
		    }
	    }

	    # Foreach coordinate system.
	    set cNumber 1
	
	    set ::PMACVarTarget(axis_name)   ""
	    set ::PMACVarTarget(axis_number) ""

	    MPtr    ServoClock      copy    X 0x00000 0x0  0 24 S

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

		    set Motors {}
		    set Axes   {}

		    axset default [set preprocess::default-setup]

		    # Foreach axis.
		    foreach { mName mNumber } $motors {
			    set fullName $cName$mName

			    lappend ::AllMotors $cName $cNumber $mName $mNumber
			    lappend ::FullAxisNames $fullName

			    set Axis $fullName

			    defaultVars $fullName ;# Default first. Setup next. Allow override.

			    eval            [set preprocess::${fullName}-defs]
			    axset $fullName [set preprocess::${fullName}-setup]

			    set linrot linear
			    if { [${fullName}IsRotary] } {
				set linrot rotary
			    }

			    set aL [lindex $axisPool($linrot) 0]
			    set axisPool($linrot) [lrange $axisPool($linrot) 1 end]

			    # Axis lookup variables.
			    var ${fullName}CNumber    $cNumber
			    var ${fullName}Coord      $cName
			    var ${fullName}Motor      $mNumber
			    var ${fullName}AxisLetter $aL
			    var ${cNumber}$aL         $fullName ;# reverse lookup

			    # Generate axis pmac variables.
			    #
			    PMACVariables $fullName $mNumber

			    lappend Motors $mName $mNumber
			    lappend Axes   $mName
		    }

		    var ${cName}Motors $Motors
		    var ${cName}Axes   $Axes
		    var ${cName}Trans   0

		    incr cNumber
	    }

	    # Generate global pmac variables.
	    PMACVariables

	    MPtr    ServoClock2     copy    X 0x00000 0x0  0 24 S
    }

    proc CSHasBrakes { cName } {
	set reply 0
	foreach axis [${cName}Axes] {
	    if { [info command ::preprocess::${cName}${axis}Brake] ne {} } { set reply 1 }
 	}

	set reply
    }

    variable runList  { }
    variable srcList  { }

    variable  axisPool
    array set axisPool {
	    linear {X Y Z}
	    rotary {A B C}
    }
    set ::PMAC_CODE ""
}


