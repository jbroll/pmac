
try {
    package require sha1
} on error message {
    namespace eval sha1 {
	proc sha1 { x } { return 12345 }
    }
}

lappend auto_path /data/mmti/lib/tcllib1.13/modules

source $top/serv/pmac.tcl
source $top/serv/pmac-sim.tcl

source $top/serv/lookup.tcl
source $top/serv/preprocess.tcl
source $top/serv/axisDefs.tcl
source $top/serv/pmacVars.tcl
source $top/serv/transtab.tcl
source $top/serv/set-x.tcl

source $top/pmacio/pmacio.tcl
source $top/cartoon/2d.tcl



source /data/mmti/src/mmtitcl/starbase.tcl
source /data/mmti/src/mmtitcl/template.tcl

source /data/mmti/src/msg/msg.tcl

proc debug-ex { args } { puts $args }


namespace eval preprocess {
    source $top/serv/programs/functions.pcode  
    source $top/serv/programs/home.pcode  
    source $top/serv/programs/move.pcode  
    source $top/serv/programs/plcs.pcode  
    source $top/serv/programs/pre_post.pcode  
    source $top/serv/programs/programs.pcode
    source $top/serv/programs/errors.pcode  
}

set ::exit 0

proc ::pmac::axes { setup definition } {
    set definition  [regsub -all -line -- {((^[ \t]*)|([ \t]+))#.*$} $definition  { }]	; # Remove comments
    set ::preprocess::$setup $definition
}

proc ::pmac::compile { setup } {
    set ::setup $setup

    namespace eval ::$setup {}

    set definition [set preprocess::[string toupper $setup]]

    preprocess::config $setup $definition
    preprocess::runlst $definition
    lappend preprocess::runList {*}$preprocess::Programs

    preprocess::compile
}

proc ::pmac::axset { axis defs } {
	set ::preprocess::$axis-setup $defs
}
proc ::pmac::axdef { axis defs } {
	set ::preprocess::$axis-defs  $defs
}

proc ::pmac::program {} {
    set pmacclr "close\nclose\nclose\n"

    foreach cs { 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 } {
	append pmacclr "&$cs\n"
	foreach mo { 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32 } {
	    append pmacclr "#$mo->0\n"
	}
    }
    foreach plc { 0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 } {
	append pmacclr "open plc $plc\nclear\nclose\n"
    }
    append pmacclr "close\n"

    pmac:write $::PMAC $pmacclr
    after 250
    pmac:write $::PMAC $::PMAC_CODE
    after 250
}


	proc ::updatename { setup cs axis tol args } {
	    set act  [set ::${setup}::${cs}${axis}Actual]

	    if { abs([set ::${setup}::${cs}${axis}NameLast] - $act) < $tol/2 } {
		return
	    }

	    set ::${setup}::${cs}${axis}Slot [::lookup-pos $setup $cs$axis $act $tol]
	    set ::${setup}::${cs}${axis}Name [::lookup $setup $cs$axis [set ::${setup}::${cs}${axis}Slot] R]
	    set ::${setup}::${cs}${axis}NameLast $act
	}

	proc ::updatehmd { setup cs axis args } {
	    set hmd [set ::${setup}::${cs}${axis}Homed]

	    if { [set ::${setup}::${cs}${axis}HomedLast] eq $hmd } {
		return
	    }

	    set homed 1
	    foreach axis [preprocess::${cs}Axes] {
		if { [set ::${setup}::${cs}${axis}Homed] eq {} || ![set ::${setup}::${cs}${axis}Homed] } {
		    set homed 0
		    break
		}
	    }

	    set ::${setup}::${cs}Homed $homed
	    set ::${setup}::${cs}${axis}HomedLast $hmd
	}

	proc ::updatepos { setup cs actual1 actual2 axes args } {
	    try {
		set xpos [set $actual1]
		set ypos [set $actual2]

		if { $xpos == "" || $ypos == "" } {
		    return
		}

		set $actual1 [format %.3f $xpos]
		set $actual2 [format %.3f $ypos]

		foreach { xpos ypos } [transform-apply $setup $cs rev [list $xpos $ypos]] break

		foreach $axes [list [format %.3f $xpos] [format %.3f $ypos]] break
	    } on error message {
		puts "update position $cs $message"
	    }
	}
	proc ::formatpos { axis args } {
	    set ${axis}Actual [format %.3f [set ${axis}Actual]]
	    set ${axis}Pos    [set ${axis}Actual]
	}

	proc ::seterrmsg { setup cs status name indx op } {
	    upvar $name value
	    if { [set ::${setup}::${cs}LastError] == $value } {
		return
	    }

	    try { set ::${setup}::${status} $::ErrorMap($value)
		  set ::Error                $::ErrorMap($value)
	    } on error message {
		  set ::${setup}::${status} $message
		  set ::Error $message
	    }

	    set ::${setup}::${cs}LastError $value
	}

	proc ::tcl::mathfunc::mod360 { angle } {
	    while { $angle >= 360 } { set angle [expr $angle - 360] }
	    while { $angle <    0 } { set angle [expr $angle + 360] }

	    return  $angle
	}
	proc ::circle-dir { start finis } {
	    return [expr (mod360($start - $finis) >= mod360($finis - $start)) * 2 - 1]
	}



proc ::pmac::start  { option setup server pmac } {
    switch $option {
	-sim {
	    pmac::sim-post $setup
	}
    }
}

proc ::pmac::simulator { setup } {
    return [set ::${setup}::simulator]
}

proc ::pmac::server { option setup server pmac } {
    pmac::compile $setup

    switch $option {
	-sim {
	    pmac::simulate $setup

	    set ::${setup}::simulator 1
	}
        default {
	    set ::${setup}::simulator 0

	    lappend ::auto_path /data/mmti/tcl $::top/pmacio/lib
	    package require recv

	    if { [catch { load   /data/mmti/lib/libtclsignal.so } reply] } {
		puts "error loading libtclsignal.so: $reply"
	    }
	}
    }
    switch $option {
	-vars	{ 
	    foreach { name value } [array get ::PMAC_VARS] {
		    puts "[format %-25s $name]	[join $value]"
	    }
	    exit
	 }
	-code 	{ puts $::PMAC_CODE; exit }
	-sim     -
	-save    -
	-reset   -
	-server  -
	-program -
	-server+program {
	    puts -nonewline "Connecting..."
	    flush stdout
	    set start [clock seconds]
	    set ::PMAC [pmac:connect $pmac]
	    pmac:flush $::PMAC
	    puts "Connected in [expr [clock seconds] - $start]"
	    set ::PMAC_DEBUG 0
	 }
	default {
	    puts stderr "
	    [file tail $::argv0] \[option]
		    -vars		- print PMAC variable definitions
		    -code		- print PMAC code
		    -program		- program PMAC
		    -save		- save current program to PMAC NVRAM
		    -sim		- run simulator
		    -server		- run server
	    "
	    exit
	}
    }

    switch $option {
	-server+program {
	    after 1000
	    pmac::program
	}
	-program {
	    after 1000
	    pmac::program
	    exit
	}
	-save	 {
	    try { pmac:command $::PMAC "save"
	    } on error message {
		puts $message
	    }
	    exit
	}
	-reset {
	    try { pmac:sendline $::PMAC "$$$"
	    } on error message {
		puts $message
	    }
	    exit
	}
    }

    set hash [expr 0x$::PMAC_HASH + 0]
    set sha1 [pmac:command $::PMAC [preprocess::SHA1]]

    if { $sha1 != $hash } {
	puts stderr "WARNING! : PMAC programs don't match!! : expect $hash : got $sha1"
	puts stderr ""
    }



    set ::Match [expr $sha1 == $hash]
    set ::PMAC_SHA1 $sha1

    set PSERV $server

    puts "Mapping [string length $::PMAC_SCAN] vars"

    foreach { name } [array names ::PMAC_VARS] {
	set place [lindex $::PMAC_VARS($name) 0]

	set bits {}
	if { [info exists ::PMAC_BITS($name)] } {
		set bits $::PMAC_BITS($name)
	}

	msg_publish $PSERV $name ::${setup}::$name \
			"::pmac::setvalue ::${setup}::$name $place [list $bits]"
	set ::${setup}::${name}Prev -9999
    }


    msg_srvproc $PSERV pmac { args } { pmac:command $::PMAC $args }
    msg_publish $PSERV PMAC_SHA1 PMAC_SHA1
    msg_publish $PSERV PMAC_HASH PMAC_HASH
    msg_publish $PSERV Match Match

    # Generic instrument check process. Shim this with any additional instrument-specific checks.
    #

    proc ::$setup-check {} [subst {
	try {
	    #puts "IN GENERIC setup-check..."

	    set errMsg {}

            if {  \$::${setup}::EStop == \$::${setup}::EStopErrorState } { 
		# FB 1004: actually error out for this
		set errMsg "EStop is pressed"
		puts \$errMsg
		error \$errMsg
	        #return 0
	    }

            if { !\$::Match } { 
		# FB 1004: actually error out for this
	        set errMsg "PMAC program does not match" 
		puts \$errMsg
		error \$errMsg
	        #return 0
	    }

	    return 1

	} on error message {
			puts "Check : $setup \$message"
			error \$message
	}
    }]

#
# For each axis there is a registered msg command: "$CS$Axis"
#
# When called by the client this chain is followed:
#
# $PSERV.$CS$Axis
#  $setup-check   ;# general instrument check
#    $CS$Axis-proc
#	$CS$Axis-check
#	    the default looks up position names as a check.
#
#	cs-try
#	    $CS$Axis $desired
#	        pmac::move ...
#	    
#	
# The server can redefine the $CS$Axis-check and $CS$Axis procs
# as needed.  A very similar chain is followed for the coordinate
# system level move.
#
# The procs below are called for "low-level" moves instantiated by humans for debugging,
# for example, by clicking "Go" or "Abs" moves in bbx. Higher-level commands involving multiple
# moves, for example, deploying a mask, filter, or grating, are defined in the instrument-specific
# code in ../<instrument>, e.g., ../bino/mask.tcl.  Those commands do not call this code, so 
# changes or additions made here may also need to be made there as well.

	foreach { cName Axes } [set ::preprocess::[string toupper $setup]] {
	    set cNumber [preprocess::${cName}CSNumber]
	    set ::${cName}Handler {}
	    set ::${setup}::${cName}BrakeTimeout 300
	    set ::${setup}::${cName}LastDone 0
	    trace variable ::${setup}::${cName}Done w "::pmac::cs-handle-done $setup $cName"

	    set AxisLook   {}
	    set AxisNames  {}
	    set AxisArgs   {}
	    set CSAxArgs   {}

	    set ::${setup}::${cName}Homed 0
	    msg_publish $PSERV ${cName}Status ::${setup}::${cName}Status
	    msg_publish $PSERV ${cName}Homed  ::${setup}::${cName}Homed

	    foreach { Axis Motor } $Axes {
		lappend AxisNames $Axis 
		append  AxisLook "set $Axis \[::lookup $setup $cName$Axis \$$Axis]\n"
		append  AxisArgs "\$$Axis "
		append  CSAxArgs "$cName$Axis \$$Axis "

		# Construct a msg command for each axis motion.  It is a coroutine so that
		# motions will execute in parallel and preserve a simple logic and 
		# error return path to the caller.
		#
		msg_srvcoro $PSERV [list $cName$Axis $cName$Axis-proc] { desired args } [subst {

		    # FB 1049: try to catch programming error of not giving -check procs a 
		    # return value .  -check procs may error out on their own.
		    # This replaces:
		    # if { !\[$setup-check] } { return }
		    # if { !\[$cName$Axis-check \$desired {*}\$args] } { return }
		    #
		    set sRetVal \[$setup-check]
		    if { \$sRetVal eq {} } {
			error "Programmer error: $setup-check needs return value"
		    }
		    if { !\$sRetVal } { return }

		    set aRetVal \[$cName$Axis-check \$desired {*}\$args] 
		    if { \$aRetVal eq {} } {
			error "Programmer error: $cName$Axis-check needs return value"
		    }
		    if { !\$aRetVal } { return }

		    ::pmac::cs-try $setup $cName { ::$cName$Axis \$desired wait {*}\$args }
		}]


		# Construct a global command for each axis motion.  Callable from any interal 
		# routine, including the above msg entry point.
		#
		proc ::$cName$Axis [list desired { wait wait } [list type [::preprocess::${cName}${Axis}MoveType]]] [subst {
		    if { \$desired eq "home" } {
			pmac::home $setup $cName $Axis
		    } else {
			set desired \[::lookup $setup $cName$Axis \$desired]

			if { \$type eq "" } { set type [::preprocess::${cName}${Axis}MoveType] }

			set type \[string totitle \$type]

			puts "pmac::move $setup $cName MoveAxis\${type}${cName}${Axis} $cName$Axis \$desired"
			pmac::move $setup $cName MoveAxis\${type}${cName}${Axis} $cName$Axis \$desired
		    }
		    if { \$wait eq "wait" } {
			::pmac::cs-while-not-done $setup $cName
		    }
		}]

		# Construct a proc to check if a move is OK
		#
		proc ::$cName$Axis-check [list $Axis [list type [::preprocess::${cName}${Axis}MoveType]]] [subst {
		    try {
			if { \$$Axis eq "home" } {
			    return 1
			}
			set $Axis \[::lookup $setup $cName$Axis \$$Axis]

			switch \$type {
			    inc -
			    Inc {
				if { !\$$Axis } {
				    puts "$Axis : null move to \$$Axis requested"
				    return 0
				}
			    }
			    default {
				if { abs(\$::${setup}::${cName}${Axis}Actual - \$$Axis) < \$::${setup}::${cName}${Axis}Tol } {
				    puts "$cName$Axis : null move to \$$Axis requested"
				    return 0
				}
			    }
			}
			return 1
		    } on error message {
			puts "Check : $cName$Axis \$message : \$$Axis"
			error \$message
		    }
		}]

		::lookupTable $setup $cName$Axis

		set ::${setup}::${cName}${Axis}Pos          0.0
		set ::${setup}::${cName}${Axis}PosTar       0.0

		set ::${setup}::${cName}${Axis}PosLast     -99999
		set ::${setup}::${cName}${Axis}NameLast    -99999
		set ::${setup}::${cName}${Axis}HomedLast   -1

		msg_publish $PSERV ${cName}${Axis}Pos    ::${setup}::${cName}${Axis}Pos 
		msg_publish $PSERV ${cName}${Axis}PosTar ::${setup}::${cName}${Axis}PosTar 

		if { [llength [preprocess::${cName}Axes]] == 2 && [preprocess::${cName}Trans] } {
		    set axes [preprocess::${cName}Axes]
		    set axi1 ::${setup}::${cName}[lindex $axes 0]
		    set axi2 ::${setup}::${cName}[lindex $axes 1]
		    trace variable ::${setup}::${cName}${Axis}Actual w "updatepos  ${setup} ${cName} ${axi1}Actual ${axi2}Actual { ${axi1}Pos ${axi2}Pos }"
		} else {
		    trace variable ::${setup}::${cName}${Axis}Actual w "formatpos  ::${setup}::${cName}${Axis}"
		}
		trace variable ::${setup}::${cName}${Axis}Homed  w "updatehmd  ${setup} ${cName} ${Axis}"
		if { [llength [lookup-list $setup $cName$Axis name]] } {
		    trace variable ::${setup}::${cName}${Axis}Actual w "updatename ${setup} ${cName} ${Axis} 0.1"
		}

		set i 0
		set ::${setup}::${cName}${Axis}Names {}
		set Names {}

		::pmac::updatenames $setup $cName $Axis file

		foreach name [lookup-list $setup $cName$Axis name X] pos [lookup-list $setup $cName$Axis pos X] {
		    incr i
		    set name [::lookup $setup $cName$Axis $name R]

		    msg_publish $PSERV ${cName}${Axis}Name$i ::${setup}::${cName}${Axis}Name${i}
		    set ::${setup}::${cName}${Axis}Name${i} $name
		    lappend Names $name

		    msg_publish $PSERV ${cName}${Axis}Pos$i  ::${setup}::${cName}${Axis}Pos${i} 	\
				"::pmac::setvalue ::${setup}::${cName}${Axis}Pos${i} &${cNumber}Q${i} {}"
		    set ::${setup}::${cName}${Axis}Pos${i}  $pos
		}

		set ::${setup}::${cName}${Axis}NName $i
		set ::${setup}::${cName}${Axis}Names $Names

		msg_publish $PSERV ${cName}${Axis}NName ::${setup}::${cName}${Axis}NName 		\
			    "::pmac::setvalue ::${setup}::${cName}${Axis}NName &${cNumber}Q0 {}"

		msg_publish $PSERV ${cName}${Axis}Slot  ::${setup}::${cName}${Axis}Slot 
		msg_publish $PSERV ${cName}${Axis}Name  ::${setup}::${cName}${Axis}Name 

		lookupTable-check $setup $cName $Axis

		msg_publish $PSERV ${cName}${Axis}Names ::${setup}::${cName}${Axis}Names
	    }



	    if { [llength [preprocess::${cName}Axes]] == 1 } {
		set i 0
		set j 0
		foreach name [lookup-list $setup $cName$Axis name X] pos [lookup-list $setup $cName$Axis pos X] {
		    incr j
		    if { [string index $name 0] eq "." } { continue }

		    incr i

		    msg_publish $PSERV ${cName}Name$i ::${setup}::${cName}${Axis}Name${j}
		    msg_publish $PSERV ${cName}Pos$i  ::${setup}::${cName}${Axis}Pos${j} 
		}
		set ::${setup}::${cName}NName $i

		msg_publish $PSERV ${cName}Names ::${setup}::${cName}Names
		msg_publish $PSERV ${cName}NName ::${setup}::${cName}NName 
		msg_publish $PSERV ${cName}Name  ::${setup}::${cName}${Axis}Name 
		msg_publish $PSERV ${cName}Pos   ::${setup}::${cName}${Axis}Actual 

		msg_srvcoro $PSERV [list $cName $cName-proc] "$AxisNames args" [subst {

		    # FB 1049: try to catch programming error of not giving -check procs a 
		    # return value .  -check procs may error out on their own.
		    # This replaces:
		    # if { !\[$setup-check] } { return }
		    # if { !\[$cName$Axis-check $AxisArgs {*}\$args] } { return }
		    #
		    set sRetVal \[$setup-check]
		    if { \$sRetVal eq {} } {
			error "Programmer error: $setup-check needs return value"
		    }
		    if { !\$sRetVal } { return }

		    set aRetVal \[$cName$Axis-check $AxisArgs {*}\$args] 
		    if { \$aRetVal eq {} } {
			error "Programmer error: $cName$Axis-check needs return value"
		    }
		    if { !\$aRetVal } { return }

		    ::pmac::cs-try $setup $cName { ::$cName$Axis $AxisArgs wait {*}\$args }
		}]
	    } else {
		msg_srvcoro $PSERV [list $cName $cName-proc] "$AxisNames args" [subst {

		    # FB 1049: try to catch programming error of not giving -check procs a 
		    # return value .  -check procs may error out on their own.
		    # This replaces:
		    # if { !\[$setup-check] } { return }
		    # if { !\[$cName-check $AxisArgs {*}\$args] } { return }
		    #
		    set sRetVal \[$setup-check]
		    if { \$sRetVal eq {} } {
			error "Programmer error: $setup-check needs return value"
		    }
		    if { !\$sRetVal } { return }

		    set aRetVal \[$cName$Axis-check $AxisArgs {*}\$args] 
		    if { \$aRetVal eq {} } {
			error "Programmer error: $cName$Axis-check needs return value"
		    }
		    if { !\$aRetVal } { return }

		    ::pmac::cs-try $setup $cName { ::$cName $AxisArgs wait {*}\$args }
		}]

		if { [llength [preprocess::${cName}Axes]] == 2 && [preprocess::${cName}Trans] } {
		    transform-check $setup $cName $::env(MMTIETC)/$setup/$cName.transform

		    set ax0 [lindex $AxisNames 0]
		    set ax1 [lindex $AxisNames 1]

		    set transform [subst -nocommands {
			transform-check $setup $cName

			if { \$type eq {Inc} } {
			    set $ax0 [expr \$::${setup}::${cName}${ax0}Pos + \$$ax0]
			    set $ax1 [expr \$::${setup}::${cName}${ax1}Pos + \$$ax1]
			}
			set ::${setup}::${cName}${ax0}PosTar \$$ax0
			set ::${setup}::${cName}${ax1}PosTar \$$ax1

		    	foreach [list $ax0 $ax1] [transform-apply $setup $cName fwd [list \$$ax0 \$$ax1]] {}

			set type Abs
		    }]

		} else {
		    set transform {}
		}

		proc ::$cName "$AxisNames { wait wait } { type Abs } " [subst {
		    $AxisLook

		    $transform

		    if { \$type eq "" } { set type Abs }

		    set type [string totitle \$type]

		    pmac::move $setup $cName Move\${type}${cName} $CSAxArgs

		    if { \$wait eq "wait" } {
			::pmac::cs-while-not-done $setup $cName
		    }
		}]

		proc ::$cName-check "$AxisNames { type Abs }" [subst {
		    $AxisLook

		    if { \$type eq "" } { set type Abs }
		    switch \$type {
			inc -
			Inc {}
			default {
			    set null 1
			    foreach Axis { $AxisNames } {
				upvar ::${setup}::${cName}\${Axis}Pos Pos
				upvar ::${setup}::${cName}\${Axis}Tol Tol


				if { abs(\$Pos - \[set \$Axis]) >= \$Tol } {
				    set null 0
				}
			    }
			    if { \$null } {
				puts "$cName : null move to $CSAxArgs requested"
				return 0
			    }
			}
		    }

		    return 1
		}]
	    }

	    msg_publish $PSERV ${cName}MoveType ${setup}::${cName}MoveType
	    msg_publish $PSERV ${cName}ErrMsg   ${setup}::${cName}ErrMsg

	    set ::${setup}::${cName}LastError -100
	    trace variable ::${setup}::${cName}Error w "::seterrmsg $setup $cName ${cName}ErrMsg"
	}

	    msg_srvproc $PSERV abort { args } [subst {
		foreach cs \$args {
		    pmac::abort \$cs
		    csclear     \$cs
		}
	    }]
	    msg_srvproc $PSERV csclear { cs } [subst {
		set ::${setup}::\${cs}Busy   0
		set ::${setup}::\${cs}Done   1

		return {}
	    }]

	    msg_srvproc $PSERV  cs-online { cslist } { pmac::cs-online  $setup {*}$cslist }
	    msg_srvproc $PSERV cs-offline { cslist } { pmac::cs-offline $setup {*}$cslist }

	    ::pmac::update $setup $::PMAC_LIST $::PMAC_SCAN 250

	    msg_publish $PSERV Error      ::Error
	    msg_publish $PSERV pmac-debug ::PMAC_DEBUG

	    msg_srvproc $PSERV live { op name } {
		switch $op {
		 1 -
		 add { puts "live add $name"

		    if { [set n [lsearch $::LIVE $name]] <= -1 } {
			lappend ::LIVE $name
		    }
		 }
		 0 -
		 del { puts "live del $name"

		    if { [set n [lsearch $::LIVE $name]] >  -1 } {
			set ::LIVE [lreplace $::LIVE $n $n]
		    }
		 }
		}
	    }

	    msg_srvproc $PSERV unmap {Var} {

		if {[catch {set value [preprocess::$Var]}]
		&&  [catch {set value [set         $Var]}]} {
			set value "Error: $Var not defined."
		}

		return $value
	    }


	    set ::LIVE {}
	    proc ::live-run { setup } {
                set n     20
                set first  0

		#pmac::allowset 0

                while { $first < [llength $::LIVE] } {
                        set names [lrange $::LIVE $first [expr $first + $n-1]]

                    set vars {}
                    set pmac {}
                    foreach { name } $names {
                        lappend vars ::${setup}::$name
                        lappend pmac [preprocess::$name]
                    }
                    foreach $vars [pmac:command $::PMAC $pmac] {}
		    incr first $n
		}

		#pmac::allowset 1
		after 750 ::live-run $setup
	    }

	    #::live-run $setup
	    set EStopErrorState 1
}
