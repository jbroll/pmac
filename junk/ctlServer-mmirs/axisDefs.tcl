
# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
proc setupGeneric {vType vName vMapStatus args} {
#	puts "setupGeneric ($vType) ($vName) ($vMapStatus) ($args)"

	variable PMACVarTarget

	set a $PMACVarTarget(axis_name)
	set m $PMACVarTarget(axis_number)

	set args [subst $args]

	# Error if copy on DPVar type -- it should be map.
	if {$vType      eq "DPVar"
	&&  $vMapStatus eq "copy"
	&&  [regexp {int|long|double} $args]} {
		error "setupGeneric: DPVar ($vName) of mapStatus 'copy' should be 'map'"
	}

	# Special case for DPVars [rewrite them as MVars with copy].
	# Must work around 32-bit memory limitations and create two
	# vars (one for X memory, one for Y) then copy accordingly.
	if {$vType      eq "DPVar"
	&&  $vMapStatus eq "map"  } {

		# map with type int or dobule, keep it simple
		if [regexp int|double $args] {
			eval {declare$vType $a $m $vName} $args
			set vMapStatus nothing

		# otherwise, make a fuss
		} else {
			set vType MPtr
			if ![regexp copy $vMapStatus] {lappend vMapStatus copy}
			regsub map $vMapStatus {} vMapStatus
                        
			if     [regexp long   $args] {set args D} \
			elseif [regexp double $args] {set args L} \
			else                         {set args X}
                        
			lappend args 0x[requestUBUFF] 0x0 0 24 S
		}

	# Otherwise, if it's a pmac-secluded int, make it an m-star.
	} elseif {$vType      eq "DPVar"
	&&        $args       eq "int"
	&&        $vMapStatus eq "pmac" } {

		set vType MStar
		eval {declare$vType $a $m $vName}

	# Everything else declared as is.
	} else {
		eval {declare$vType $a $m $vName} $args
	}

	foreach statusTag $vMapStatus {
		switch $statusTag {
		copy 	{
			# Copy this variable into DPRAM using CopyPLC.
			if     [regexp {^[dD] } $args] {set type long} \
			elseif [regexp {^[lL] } $args] {set type double} \
			else                           {set type int}

			eval {declareDPVar $a $m ${vName}DP $type}

			# Type int/double, just copy from X/Y to DP.
			if [regexp int|double $type] {
				append ::CopyPLCBody "[$a${vName}DP] = [$a$vName]\n"

			# Type long, copy X-reference to DP, Y-reference to DP+1.
			} else {
				eval {declareMPtr  $a $m ${vName}X X} [subst [lrange $args 1 end]]
				eval {declareMPtr  $a $m ${vName}Y Y} [subst [lrange $args 1 end]]
				eval {declareDPVar $a $m ${vName}DPY $type}

				set ::InternalVars($a${vName}X) 1
				set ::InternalVars($a${vName}Y) 1
				set ::InternalVars($a${vName}DPY) 1

				append ::CopyPLCBody "[$a${vName}DP ] = [$a${vName}X]\n"
				append ::CopyPLCBody "[$a${vName}DPY] = [$a${vName}Y]\n"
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
				DPVar ${vName}Mask map int
				DPVar ${vName}ActiveMask map int
				append ::GatherProgBody "[${vName}ActiveMask] = [${vName}Mask]\n"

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
			for {set i 1} {$i < $max} {incr i} \
				{MVar $vName[format %02d $i] pmac [requestMVar] *}
			}
		nothing	{ ;# do nothing
			}
		default {
			# Must be a status bit --
			# It holds the target local name in vMapStatus,
			# and target bit as the last argument of args.
			set targetVar $a$vMapStatus
			set targetBit [lindex $args end]
			set ::LocalVars($a$vName) "$targetVar $targetBit"
			}
		}
	}
}
foreach vType {PVar IVar MVar QVar ICVar DPVar MPtr MStar} {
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
foreach {vType vMax} {P 1024 I 0 M 4999 Q 399 Prog 256 PLC 256 Axis 256} {

	set lowType [string tolower $vType]

	proc request${vType}Var { } \
	"return \[requestXVar $lowType $vMax]"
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

variable DPRAM_BaseAddr 0x63500 ;# pmacVars.tcl GAT block stops at 0x34FF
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

proc declareXVar {X name number} {
	set number $X$number

	global $name

	# Allow overwriting of a previously declared variable (re: MPtr EStop) . - DLC 2009.02.24
	## Make sure we don't overwrite another variable.
	#if {[info exists ::Vars($number)]} {
	#	error "Attempting to redeclare variable $number = $::Vars($number) to $name."
	#}
	set ::Vars($number)      $name
	set ::ReverseVars($name) $number

#	puts "declareXVar:  ($X) ($name) ($number)"
	var $name $number
}
proc declarePVar {name number} {
	declareXVar p $name $number
}
proc declareIVar {a m name number} {
	declareXVar i $a$name $m$number
}
proc declareMVar {a m name number addr} {
#	puts "declareMVar:  ($a) ($m) ($name) ($number) ($addr)"
	declareXVar m $a$name $m$number

	# NOTE: M-variables must be written to the PMAC.
	set ::Vars(m$m$number) "$a$name $addr"
}
proc declareQVar {a m name number} {
	declareXVar q $a$name $m$number
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
#
# Complex declaration procedures for variables.
#
proc declareICVar {a m name number} {
	# For Channel-Specific Servo IC I-Vars.
	set servoIC [expr 2 + (($m - 1) / 4)]
	set channel [expr 1 + (($m - 1) % 4)]

	set iNumber 7$servoIC$channel$number
	declareIVar $a "" $name $iNumber
}

proc declareDPVar {a m name type} {
	# For float'able M-Vars to be placed in DPRAM.
	variable DPRAM_BaseAddr
	set addr [requestDPRAM]

	if [string equal $type double] {set dpType F} \
	else                           {set dpType DP}

	declareMVar $a "" $name [requestMVar] "${dpType}:DLR#$addr"
	set ::DPVars($a$name) [list [expr 0x$addr - $DPRAM_BaseAddr] $type]
}

proc declareMPtr {a m name type base stride {offset 0} {size 1} {form U}} {
#	puts "declareMPtr:  ($a) ($m) ($name) ($type) ($base) ($stride)"

	set number [requestMVar]
	if { $size == 1 } {set form ""} \
	else              {set form ",$form"}

	if { [string equal $type D] || [string equal $type d]
	||   [string equal $type L] || [string equal $type l] } {
		declareMVar $a "" $name $number \
		"$type:\$[format %04X [expr $base + ($m-1)*$stride]]"
	}

	if { [string equal $type x] || [string equal $type y]
	||   [string equal $type X] || [string equal $type Y] } {
		declareMVar $a "" $name $number \
		"$type:\$[format %04X [expr $base + ($m-1)*$stride]],$offset,$size$form"
	}
}

proc declareMStar {a m name} {

	set number [requestMVar]
	declareMVar $a "" $name [requestMVar] *
}
