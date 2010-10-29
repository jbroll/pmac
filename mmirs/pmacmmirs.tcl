#!/bin/env tclkit8.6
#
set top /data/mmti/src/pmac

source $top/serv/server.tcl
source $top/mmirs/mmirs.conf
source $top/mmirs/mmirs-sim.tcl
source $top/mmirs/mmirs-sources.tcl

source $top/mmirs/shim.tcl
source $top/mmirs/detents.tcl

#
# Environment
#
if { $::env(HOST) eq "chomp" } {
    set pmac pmacbino
} else {
    set pmac pmacmmirs
}

  msg_server PMACMMIRS
  pmac::server  [lindex $argv 0] mmirs PMACMMIRS $pmac



    # Backwards compatible interface just calls entries in the standard msg interface.
    #
    msg_register PMACMMIRS wfsg
    #
    proc ::PMACMMIRS.wfsg { server sock msgid cmd which what args } {
	switch $which {
	 1 -
	 2 {
	  switch $what {
	    xy     { return [::PMACMMIRS.wfsg${which}  $server $sock $msgid wfsg$which {*}$args Abs] }
	    xyrel  { return [::PMACMMIRS.wfsg${which}  $server $sock $msgid wfsg$which {*}$args Inc] }
	    select { return [::PMACMMIRS.wfsg${which}S $server $sock $msgid wfsg$which {*}$args] }
	    focus  { return [::PMACMMIRS.wfsg${which}F $server $sock $msgid wfsg$which {*}$args] }
	    home   {
		switch $args {
		    x 	    { return [::PMACMMIRS.wfsg${which}X $server $sock $msgid wfsg$which home] }
		    y 	    { return [::PMACMMIRS.wfsg${which}Y $server $sock $msgid wfsg$which home] }
		    select  { return [::PMACMMIRS.wfsg${which}S $server $sock $msgid wfsg$which home] }
		    focus   { return [::PMACMMIRS.wfsg${which}F $server $sock $msgid wfsg$which home] }
		}
	        error "wrong args: wfsg $which home x|y|select|"	
	    }
	    error "wrong args: wfsg $which xy|xyrel|select|focus|home args"	
	  }
 	 } 
	 error "wrong args: wfsg 1|2 what args"	
	}

	error "wrong args: wfsg which what ..."	
    }

    shim ::wfsg1X-check { args } { ::wfsg?X-check 1 {*}$args } 
    shim ::wfsg2X-check { args } { ::wfsg?X-check 2 {*}$args } 


    proc ::wfsg?X-check { which where args } {
	switch -- $where {
	    home {
		if { ![set ::mmirs::wfsg${which}YHomed] } {
		    error "wfsg$which Y not homed before X"
		}
	    }
	}
	shim:next wfsg${which}X-check $where {*}$args
    }

    shim     mosWheel-check { args } {
	if { $::mmirs::IndexToggle == 1 } { error "Index Toggle" }

	shim:next mosWheel-check {*}$args
    }
    shim     mosWheel { where { wait wait } { type Det } } { detwheel     mosWheel $where $wait $type }
    shim   grismWheel { where { wait wait } { type Det } } { detwheel   grismWheel $where $wait $type }
    shim  dekkerWheel { where { wait wait } { type Det } } { detwheel  dekkerWheel $where $wait $type }
    shim filter1Wheel { where { wait wait } { type Det } } { detwheel filter1Wheel $where $wait $type }
    shim filter2Wheel { where { wait wait } { type Det } } { detwheel filter2Wheel $where $wait $type }

    msg_srvcoro PMACMMIRS { detwheel  detwheel-proc } { wheel where { type Det } } { 
	if { ![::${wheel}Wheel-check $where $type] } { return }

	::pmac::cs-try mmirs $wheel {
	    ::detwheel ${wheel}Wheel $where wait Det
	}
    }

    proc ::detwheel { wheel where wait type } {
	if { ![::$wheel-check $where $type] } { return }

	if { $where eq "home" } {
	    return [shim:next ::$wheel $where $wait $type]
	}

	switch [string totitle $type] {
	 Dex -
	 Abs -
	 Inc { return [shim:next ::$wheel $where $wait $type] }
	 Det {}
	 default {
	    error "unknown move type : $type"
	 }
	}

	if { $where eq "report" } {
		set prevHomed    [set mmirs::${wheel}Homed]

		set ::mmirs::${wheel}Homed 1
		set ::mmirs::${wheel}DetentCalib 1

		set preMLm [set ::mmirs::${wheel}MLimBit]
		set preHLm [set ::mmirs::${wheel}HLimBit]
		set prePos [format %.4f [set ::mmirs::${wheel}Actual]]

		# find next detent position, move there
		global MoveLookup_DATA
		set fromPos  $StatusVars(${wheel}Pos)
		set toPos    ""
		set detTol   [set mmirs::${fullName}DetentTol]

		set matchstr "$wheel,*_[string toupper $axName]"
		foreach {detName detPos} [array get MoveLookup_DATA $matchstr] {
			if {abs($fromPos - $detPos) < $detTol} continue
			if {$detPos < $fromPos} { set detPos [expr $detPos + 360] }
			if {$toPos eq ""} { set toPos $detPos ; continue }
			if {($detPos - $fromPos) < ($toPos - $fromPos)} { set toPos $detPos }
		}

		set mmirs::${fullName}MvDetents 1
		set retval [$wheel [$self Mod360 $toPos]]
		mmirs::updateVars

		# post
		set pstPos [format %.4f [$self Mod360 [set mmirs::${fullName}Actual]]]
		set pstMLm [set mmirs::${fullName}MLimBit]
		set pstHLm [set mmirs::${fullName}HLimBit]

		set detALA [format %.4f [$self Mod360 [set mmirs::${fullName}DetentAwayLimA]]]
		set detNLA [format %.4f [$self Mod360 [set mmirs::${fullName}DetentNearLimA]]]
		set detTlA [format %.4f [set mmirs::${fullName}DetentTolA]]
		set detNLB [format %.4f [$self Mod360 [set mmirs::${fullName}DetentNearLimB]]]
		set detALB [format %.4f [$self Mod360 [set mmirs::${fullName}DetentAwayLimB]]]
		set detTlB [format %.4f [set mmirs::${fullName}DetentTolB]]
		set detTol [format %.4f [set mmirs::${fullName}DetentTol]]

		set mmirs::${fullName}DetentCalib 0
		set mmirs::${fullName}Homed $prevHomed
		set ::WaitFlag $prevWaitFlag

		# report
		return [list $retval "preM:" $preMLm "preH:" $preHLm "prePos:" $prePos \
		"pstPos:" $pstPos "pstM:" $pstMLm "pstH:" $pstHLm "dALimA:" $detALA "dNLimA:" $detNLA \
		"dTolA:" $detTlA "dNLimB:" $detNLB "dALimB:" $detALB "dTolB:" $detTlB "dTol:" $detTol]
	}

	if { [set from [lookup mmirs $wheel [set ::mmirs::${wheel}Name]]] eq {} } {
	    set from [set ::mmirs::${wheel}Actual]
	}
	set to   [lookup mmirs $wheel $where]

	set ndetents [::detents $from $to [lookup-list mmirs $wheel pos -]]

	if { !$ndetents } { return }

	set mmirs::${wheel}MvDetents $ndetents

	shim:next ::$wheel $where $wait Det
    }

    set ::BafflePos 6

    msg_srvcoro PMACMMIRS dettest { wheel } { 
	setlist {axName fullName} [$self GetAndCheck Detent Axis $wheel]

	# move to the next detent, verify both high
	$self move wheel $wheel report

	set broken ""

	if ![getVar ${fullName}DetentFlag ] {lappend broken primary  }
	if ![getVar ${fullName}DetentFlag2] {lappend broken redundant}

	if {$broken ne ""} {
		set broken [join $broken ", "]
		error "$wheel detent(s) broken low: $broken"
	}

	# move out of detent, verify both low
	$self move wheel $wheel simple 2

	set broken ""

	if [getVar ${fullName}DetentFlag ] {lappend broken primary  }
	if [getVar ${fullName}DetentFlag2] {lappend broken redundant}

	if {$broken ne ""} {
		set broken [join $broken ", "]
		error "$wheel detent(s) broken high: $broken"
	}
    }

    msg_srvcoro PMACMMIRS focusice { where } { ::pmac::cs-try mmirs focus { ::focus $where } } 
    msg_srvcoro PMACMMIRS grismice { where } { ::pmac::cs-try mmirs grism { ::grismWheel $where } } 

    proc ::focus { where } {
	set focusPos $::mmirs::focusCamActual
	set focusTol $::mmirs::focusCamTol
	set LVDTPos  $::mmirs::LVDTmm
	
	if { $where eq "home"
	  || abs($focusPos - $where)   > $focusTol
	  || abs($focusPos - $LVDTPos) > $focusTol } {
	    return [::focusCam $where]
	}
    }

    msg_srvcoro PMACMMIRS mosdek { where } {
	switch -regexp $where {
	 {.*,.*} {
	    set mospos [lindex [split $where ,] 0]
	    set dekpos [lindex [split $where ,] 1]
	 }
	 home {
	    set mospos home
	    set dekpos home
	 }
	 dark {
	    set mospos open
	    set dekpos dark
	 }
	 openmos {
	    set mospos open
	    set dekpos  mos
	 }
	 open -
	 image {
	    set mospos open
	    set dekpos open
	 }
	 default {
	    switch -regexp $where {
	     {^[1-9]+pixel$}   -
	     {^slit[1-9]$}     { set dekpos long }
	     {^[1-9]+pixel-*}  {
		foreach { where dekpos } [split $where -] { break }
	     }
	     default        { set dekpos mos }
	    }

	    lookup mmirs mosWheel $where
	    set mospos $where
	 }
	}

	set movemos    [mosWheel-check $mospos]
	set movedek [dekkerWheel-check $dekpos]

	if { !$movemos && !$movedek } {
	    return
	}

	set cs {}
	if { $movemos } { lappend cs mos    }
	if { $movedek } { lappend cs dekker }

	::pmac::cs-try mmirs $cs {
	    if { $movemos } {    ::mosWheel $mospos NoWait }
	    if { $movedek } { ::dekkerWheel $dekpos NoWait }

	    ::pmac::cs-while-not-done mmirs mos dekker
	}
    }

    msg_srvcoro PMACMMIRS filter { where } {
	switch -regexp $where {
	 {.*,.*} {
	    set f1pos [lindex [split $where ,] 0]
	    set f2pos [lindex [split $where ,] 1]
	 }
	 home {
	    set f1pos home
	    set f2pos home
	} 
	open {
	    set f1pos open
	    set f2pos open
	} 
	default {
	    if { [lookup-check mmirs filter1Wheel $where] } {
		set f1pos $where
		set f2pos open
	    } elseif { [lookup-check mmirs filter2Wheel $where] } {
		set f1pos open
		set f2pos $where
	    } else {
		error "Position '$where' not defined for 'filter'."
	    }
	 }
	}

	set movef1 [filter1Wheel-check $f1pos]
	set movef2 [filter2Wheel-check $f2pos]

	if { !$movef1 && !$movef2 } {
	    return
	}

	set cs {}
	if { $movef1 } { lappend cs filter1 }
	if { $movef2 } { lappend cs filter2 }

	if { !$movef1 && !$movef2 } {
	    return
	}

	::pmac::cs-try mmirs $cs {
	    if { $movef1 } { ::filter1Wheel $f1pos NoWait }
	    if { $movef2 } { ::filter2Wheel $f2pos NoWait }

	    ::pmac::cs-while-not-done mmirs filter1 filter2
	}
    }

    # Backwards compatible interface just calls entries in the standard msg interface.
    #
    msg_register PMACMMIRS gatevalve
    #
    proc ::PMACMMIRS.gatevalve { server sock msgid cmd args } {
	::PMACMMIRS.gateValve $server $sock $msgid $cmd {*}$args
    }
    shim ::gateValve { where { wait wait } { type Dbl } } { shim:next ::gateValve $where $wait $type }

if { 0 } {
    msg_srvcoro PMACMMIRS gatevalve { where } {
	if { $::mmirs::gatevalveUseHtr } {
	    set HTRSRV [::preprocess::gateValveHEATERSRV]
	    set HTRTgt [::preprocess::gateValveHEATERTgt]
	    set HTROff [::preprocess::gateValveHEATEROff]

	    if ![info exists ::gateheaterTemp] {
		    msg_client    $HTRSRV
		    msg_subscribe $HTRSRV gateheaterTemp ::gateheaterTemp
	    }

	    if {($to eq "home" || $to eq "close") && $::mmirs::ILockGVClosed ne "1"} {
		    if {[msg_get $HTRSRV gateheaterSetpt] != $HTRTgt} \
			    { msg_set $HTRSRV gateheaterSetpt $HTRTgt }
		    while {$::gateheaterTemp < ($HTRTgt - 1.0)} \
			    { vwait ::gateheaterTemp }
	    }
	    if {$to eq "open"} {
		    msg_set $HTRSRV gateheaterSetpt $HTROff
	    }
	}

	::pmac::cs-try mmirs gate { gateValve $where }
    }
}


    shim ::wfsg1Focus { args } { ::wfsg-Focus 1 {*}$args }
    shim ::wfsg2Focus { args } { ::wfsg-Focus 2 {*}$args }

    proc ::wfsg1F     { args } { ::wfsg-Focus 1 {*}$args }
    proc ::wfsg2F     { args } { ::wfsg-Focus 2 {*}$args }

    proc ::wfsg-Focus { which where args } {
	switch $where {
	 home {	::wfsgFocus-home $which }
	 default {
	    shim:next ::wfsg${which}Focus $where {*}$args
	 }
	}
    }
    proc ::wfsgFocus-home { which } {
	set ::mmirs::wfsg${which}FocusHomed 1

	set max 3
	set here [expr $max * 2]

	set ::mmirs::wfsg${which}FocusiPFMDirInvrt 0
	catch { ::pmac::cs-try mmirs wfsg${which}F { shim:next ::wfsg${which}Focus $here wait Inc } online } reply

	set here [expr -($here)]

	# Run down the back side of the cam.
	#
	set ::mmirs::wfsg${which}FocusiPFMDirInvrt 1
	catch { ::pmac::cs-try mmirs wfsg${which}F { shim:next ::wfsg${which}Focus $here wait Inc } no     } reply

	set home [expr $max / 2.0]
	set ::mmirs::wfsg${which}FocusiPFMDirInvrt 0
	if { [catch { ::pmac::cs-try mmirs wfsg${which}F { shim:next ::wfsg${which}Focus $home wait Inc } } reply] } {
	    puts $reply
	    set ::mmirs::wfsg${which}FocusHomed 0
	    error $reply
	}
	pmac:command $::PMAC "&[preprocess::wfsg${which}FocusCNumber][preprocess::wfsg${which}FocusAxisLetter]=0.0"
    }

    proc ::updatepair { wheel wheels args } {
	foreach { w1 w2 } $wheels break

	set x [set ::mmirs::${w1}WheelName],[set ::mmirs::${w2}WheelName]

	set x [string map  { open,mos openmos ,open {} ,slit {} ,mos {} open, {} } $x]

	set ::mmirs::${wheel}Name $x
    }

    proc ::updatebusy { wheel wheels args } {
	foreach { w1 w2 } $wheels break

	if { [set ::mmirs::${w1}Busy] || [set ::mmirs::${w2}Busy] } {
	    set ::mmirs::${wheel}Busy 1
	} else {
	    set ::mmirs::${wheel}Busy 0
	}
    }

    proc ::updatehome { wheel wheels args } {
	foreach { w1 w2 } $wheels break

	if { [set ::mmirs::${w1}Homed] && [set ::mmirs::${w2}Homed] } {
	    set ::mmirs::${wheel}Homed 1
	} else {
	    set ::mmirs::${wheel}Homed 0
	}
    }

    foreach { name wheels } { mosdek { mos     dekker  } 
			      filter { filter1 filter2 } } {
	set list {}
	foreach wheel $wheels {
	    set i 0
	     set List {}
	    foreach item [lookup-list mmirs ${wheel}Wheel name X] {
		incr i
		if { [string index $item 0] eq "." } { continue }

		switch -regexp [set slit [lookup mmirs ${wheel}Wheel $item R 1]] {
		 {^[1-9]+pixel$} {
		    set ::mmirs::${wheel}WheelNameS$i ${slit}-short
		    set ::mmirs::${wheel}WheelNameL$i ${slit}-long

		    lappend List [list ${item}-short ::mmirs::${wheel}WheelNameS$i]
		    lappend List [list ${item}-long  ::mmirs::${wheel}WheelNameL$i]
		 } 
		 default {
		    lappend List [list $item ::mmirs::${wheel}WheelName$i]
		 }
		}
	    }

	    lappend list {*}$List
	    trace variable ::mmirs::${wheel}WheelName w "::updatepair $name [list $wheels]"
	    trace variable ::mmirs::${wheel}Busy      w "::updatebusy $name [list $wheels]"
	    trace variable ::mmirs::${wheel}Homed     w "::updatehome $name [list $wheels]"
	}
	set list [lsort -index 0 -uniq $list]

	msg_publish PMACMMIRS ${name}NName ::mmirs::${name}NName 
	msg_publish PMACMMIRS ${name}Name  ::mmirs::${name}Name 
	msg_publish PMACMMIRS ${name}Busy  ::mmirs::${name}Busy 
	msg_publish PMACMMIRS ${name}Homed ::mmirs::${name}Homed 

	set n [set ::mmirs::${name}NName [llength $list]]

	set i 0
	foreach item $list {
	    foreach { value variable } $item break

	    incr i
	    msg_publish PMACMMIRS ${name}Name$i $variable
	}

	updatepair $name $wheels
	updatebusy $name $wheels
    }

    foreach name { Homed Pos Name } {
	msg_publish PMACMMIRS gatevalve$name ::mmirs::gateValve$name
    }
    msg_publish PMACMMIRS gatevalveBusy ::mmirs::gateBusy

    set ::mmirs::gatevalveUseHtr 0
    msg_publish gatevalveUseHtr ::mmirs::gatevalveUseHtr

    foreach wfs { 1 2 } { 
	msg_publish PMACMMIRS wfsg${wfs} ::mmirs::wfsg${wfs}SelectName

	foreach { axis cs } { X {} Y {} Focus F Select S } { 
	    msg_publish PMACMMIRS wfsg${wfs}${axis}Busy ::mmirs::wfsg${wfs}${cs}Busy
	}
    }
    msg_publish PMACMMIRS pickoff        ::mmirs::pickoffStageName
    msg_publish PMACMMIRS gatevalve      ::mmirs::gateValveName

    foreach wheel { mos dekker grism filter1 filter2 } {
	msg_publish PMACMMIRS ${wheel}ID ::mmirs::${wheel}Name
    }

    set ::tA 0
    msg_publish PMACMMIRS tA tA

    proc ::update-tA { args } { set ::tA [expr (288 - $::mmirs::pickoffStageActual) * (405.0 / 288)] } 

    trace variable ::mmirs::pickoffStageActual w { update-tA }

    msg_publish PMACMMIRS WaitFlag 	         WaitFlag	; # Not used


    msg_publish PMACMMIRS dimContinuum       dimContinuum	; # Don't know what all these are for.
    msg_publish PMACMMIRS brightContinuum brightContinuum
    msg_publish PMACMMIRS penray                   penray
    msg_publish PMACMMIRS mosToggleSwitch mosToggleSwitch
    msg_publish PMACMMIRS mosDirty 	         mosDirty


#source dewar

msg_allow  PMACMMIRS *
msg_up     PMACMMIRS

vwait forever

