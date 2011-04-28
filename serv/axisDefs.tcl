
namespace eval preprocess {
    proc setupGeneric {vType vName vMapStatus args} {

	    #puts "setupGeneric ($vType) ($vName) ($vMapStatus) ($args)"

	    set a $::PMACVarTarget(axis_name)
	    set m $::PMACVarTarget(axis_number)

	    set args [subst $args]

	    # Error if copy on DPVar type -- it should be map.
	    if {$vType      eq "DPVar"
	    &&  $vMapStatus eq "copy"
	    &&  [regexp {int|long|double} $args]} {
		    error "setupGeneric: DPVar ($vName) of mapStatus 'copy' should be 'map'"
	    }

	    if { $vType eq "PVar" } {
		if { $m eq {} } {
		    set args [requestGPVar]
		} else {
		    if { ![info exists ::PMAC_PVAR($vName)] } {
			set ::PMAC_PVAR($vName) [requestPVar] 
		    }
		    set args $::PMAC_PVAR($vName)
		}
	    }

	    if { $vType      eq "DPVar"
	     &&  $vMapStatus eq "map"  } {
		    # map with type int or double, keep it simple
		    #
		    if [regexp int|double $args] {
			    declare$vType $a $m $vName {*}$args
			    set vMapStatus nothing
		    } else {
			error "Don't use this : use int or double type."
		    }

	    } elseif { $vType      eq "DPVar"
		   &&  $vMapStatus eq "pmac" } {
		error "Don't use this use a PVar."
	    } else {
		declare$vType $a $m $vName {*}$args
	    }

	    foreach statusTag $vMapStatus {
		    switch $statusTag {
		    copy 	{
			    # Copy this variable into DPRAM using CopyPLC.
			    if     [regexp {^[dD] } $args] {set type long} \
			    elseif [regexp {^[lL] } $args] {set type double} \
			    else                           {set type int}

			    declareDPVar $a $m ${vName}DP $type

			    # Type int/double, just copy from X/Y to DP.
			    if [regexp int|double $type] {
				    append ::CopyPLCBody "[$a${vName}DP] = [$a$vName]	; $a$vName\n"

			    # Type long, copy X-reference to DP, Y-reference to DP+1.
			    } else {
				error "Don't use this use int or double"
			    }
		    }
		    factor	{
			    # The variable should be factored by this axis's scale.
			    set ::FactorVars($a$vName) [${a}Scale]
		    }
		    gather	{
			    # Candidate variables for user-selected gathering.
			    # I need a list of gather variable names, without axes.
			    # I need a pmac mask-variable to save the current toggles.
			    if {![info exists ::GatherTags]
			    ||  ([lsearch $::GatherTags $vName] == -1)} {

				    set PMACVarTarget(axis_name)   ""
				    set PMACVarTarget(axis_number) ""

				    lappend ::GatherTags $vName
				    #PVar ${vName}Mask 	pmac
				    #PVar ${vName}ActiveMask pmac
				    #append ::GatherProgBody "[${vName}ActiveMask] = [${vName}Mask]\n"

				    append ::GatherProgBody  {}

				    set PMACVarTarget(axis_name)   $a
				    set PMACVarTarget(axis_number) $m
			    }
		    }
		    serv 	{
			    # Only changes by server-side request (most I-Vars).
			    set ::ServerVars($a$vName) 1
		    }
		    pmac	{
			    # Pay no heed -- variable to be used internally only.
			    set ::InternalVars($a$vName) 1
		    }
		    array	{
			    # Generate MAXArrayLength consecutive variables.
			    set max [MAXArrayLength]
			    for { set i 1 } { $i < $max } { incr i } {
				    MVar $vName[format %02d $i] pmac [requestMVar] *
			    }
		    }
		    nothing	{ ;# do nothing
			    }
		    XStatus -
		    YStatus -
		    ZStatus {
			set ::PMAC_DRAM([preprocess::$a$vName]) $a$vName
			lappend ::PMAC_BITS($a$vMapStatus) ::${::setup}::$a$vName [lindex $args end]
		    
		    }
		    default {
			#puts stderr "Huh? $vMapStatus : $a$vName"
		    }
		}
	    }
    }
    foreach vType {PVar IVar MVar QVar ICVar DPVar MPtr MStar } {
	    proc $vType args "eval {setupGeneric $vType} \$args"
    }

    # - - - - - - - - - - - - - - - - - - - - - - - - - - - #
    #
    # Request procedures for variables.
    # It is suggested that one request a variable number before
    # using it, to ensure that a unique number is assigned.
    #

    proc requestXVar {X max} {

	    global Vars OpenVars

	    if {$X eq "i"} {
		    error "You must know your i-variable."
	    }

	    # Increment variable number.
	    if ![info exists OpenVars($X)] {
		    set OpenVars($X) 0
	    }
	    incr OpenVars($X) ;# Don't assign to 0.

	    # Skip number if predefined.
	    while {[info exists Vars(${X}$OpenVars($X))]} {
		    incr OpenVars($X)
	    }

	    # Error if maxed out.
	    if {$OpenVars($X) >= $max} {
		    error "All $max ${X}-variables are taken!"
	    }

    #	puts "requestXVar ($X) ($max) -> return $OpenVars($X)"
	    return $OpenVars($X)
    }
    foreach {vType vMax} { GP 2000 P 100  I 0 M 4999 Q 399 Prog 256 PLC 256 Axis 256 } {

	    set lowType [string tolower $vType]

	    proc request${vType}Var { } \
	    "return \[requestXVar $lowType $vMax]"
    }
    proc requestGPVar { } {
	    set GPnum [requestXVar GP 2000]

	    return [expr 3000 + $GPnum]
    }
    proc requestGatVar { } {
	    set GVnum [requestXVar gat 49]
    #	set ::Vars(gat$GVnum) 1

	    return [expr 5000 + $GVnum]
    }
    proc clearGatVars { } {
	    array unset ::OpenVars gat
	    array unset ::Vars     gat*
    }

    variable DPRAM_BaseAddr 0x63500
    variable DPRAM_NextAddr $DPRAM_BaseAddr
    variable DPRAM_MaxAddr  0x63FFF
    variable DPRAM_IncrBy	1

    proc requestDPRAM { } {
	    variable DPRAM_NextAddr
	    variable DPRAM_MaxAddr
	    variable DPRAM_IncrBy

	    if {$DPRAM_NextAddr >= $DPRAM_MaxAddr} {
		    error [format "Out of DPRAM at address: 0x%X" $DPRAM_NextAddr]
	    }

	    set give $DPRAM_NextAddr
	    incr DPRAM_NextAddr $DPRAM_IncrBy

	    return [format %x $give]
    }

    variable UBUFF_MVarAddr 0x4000
    variable UBUFF_BaseAddr 0x30000
    variable UBUFF_NextAddr $UBUFF_BaseAddr
    variable UBUFF_MaxAddr  0x3FFFF
    variable UBUFF_IncrBy   100
    proc requestUBUFF { } {
	    variable UBUFF_NextAddr
	    variable UBUFF_MaxAddr
	    variable UBUFF_IncrBy

	    if {$UBUFF_NextAddr >= $UBUFF_MaxAddr} {
		    error [format "Out of UBUFFER at address: 0x%X" $UBUFF_NextAddr]
	    }

	    set give $UBUFF_NextAddr
	    incr UBUFF_NextAddr $UBUFF_IncrBy

	    return [format %x $give]
    }

    # - - - - - - - - - - - - - - - - - - - - - - - - - - - #
    #
    # Simple declaration procedures for variables.
    #

    proc declareXVar { name type motor number { addr {} } } {
	    if { $motor ne "" } {
		set variable $type$motor[format %02d [scan $number %d]]
	    } else {
		set variable $type$number
	    }

	    if { [info exists ::PMAC_VARS($name)] } {
	  	puts stderr "Warning: redefinition of $name $variable : $::PMAC_VARS($name)"
	    }
	    if { $addr ne {} } {
		if { $addr ne "*" && [info exists ::PMAC_ADDR($addr)] } {
		    puts stderr "Alias $name $number $addr is also $::PMAC_ADDR($addr)"
		}
		set ::PMAC_ADDR($addr) $name
	    }
	    set ::PMAC_VARS($name)      [list $variable $addr]
	    var $name $variable
    }

    proc declarePVar { a m name number      } { declareXVar $a$name p $m $number }
    proc declareIVar { a m name number      } { declareXVar $a$name i $m $number }
    proc declareMVar { a m name number addr } { declareXVar $a$name m $m $number $addr }
    proc declareQVar { a m name number      } { declareXVar $a$name q $m $number }

    # - - - - - - - - - - - - - - - - - - - - - - - - - - - #
    #
    # Complex declaration procedures for variables.
    #
    proc declareICVar {a m name number} {
	    # For Channel-Specific Servo IC I-Vars.
	    set servoIC [expr 2 + (($m - 1) / 4)]
	    set channel [expr 1 + (($m - 1) % 4)]

	    set iNumber 7$servoIC$channel$number
    #puts "ICVar $name $iNumber"
	    declareIVar $a "" $name $iNumber
    }

    proc declareDPVar {a m name type} {
	    variable DPRAM_BaseAddr
	    set addr [requestDPRAM]

	    if [string equal $type double] {set dpType F} \
	    else                           {set dpType DP}

	    if [string equal $type double] { set dpScan f
	    } else                         { set dpScan i }

	    set mvar [requestMVar]

	 append ::PMAC_SCAN $dpScan
	 set pmac [regsub {DP$} $name {}]

	lappend ::PMAC_LIST ::${::setup}::$a$pmac

	if { [catch { set pmacvar [::preprocess::$a$pmac] } reply] } {
	    set pmacvar m$mvar
	}
	set ::PMAC_DRAM($pmacvar) $a$name

	declareMVar $a "" $name $mvar "${dpType}:DLR#$addr"
    }

    proc ::pmac::acc11 { name dir bit } {
        switch $dir {        
         base { set ::ACC11($name) $bit; return }
        }
        
        set dir [string map { in 0 out 1 } $dir]

        return "Y:\$[format %X [expr $::ACC11($name) + ($bit%32+32*$dir)/8]],[expr $bit%8 + 8 * ($bit/32)],1"
    }           

    proc ::pmac::acc24 { card axis bit } {
        switch $axis {        
         base { set ::ACC24($card) $bit; return }
        }
	

	switch $bit {
	 dir {
	     set mem Y
	     set off  4
	     set bit 23
	 }
	 default {
	     set mem X
	     set off 0
	     set bit [string map { plim 16 mlin 17 user 18 home 19 } $bit]
	 }
	}


	return "$mem:\$[format %X [expr $::ACC24($card) + ($axis - 1) % 4 * 0x8 + $off]],$bit,1"
    }
    proc declareMPtr {a m name type base stride {offset 0} {size 1} {form U}} {
	#puts stderr "declareMPtr:  ($a) ($m) ($name) ($type) ($base) ($stride)"

	    set type [string tolower $type]

	    set number [requestMVar]

	    if { $size == 1 } { set form ""
	    } else            { set form ",$form" }

	    switch $type {
	     d - l { declareMVar $a "" $name $number "$type:\$[format %04X [expr $base + ($m-1)*$stride]]" }
	     x - y { declareMVar $a "" $name $number "$type:\$[format %04X [expr $base + ($m-1)*$stride]],$offset,$size$form" }
	     acc11 { declareMVar $a "" $name $number [::pmac::acc11 $base $stride $offset] }
	     acc24 { declareMVar $a "" $name $number [::pmac::acc24 $base $stride $offset]
	     }
	    }
    }

    proc declareMStar {a m name} {
	    set number [requestMVar]
	    declareMVar $a "" $name [requestMVar] *
    }
}
