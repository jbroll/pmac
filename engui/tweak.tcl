
proc iota { fr to { in 1 } } {
    for { set res {} } { $fr <= $to } { incr fr $in } {lappend res $fr }
    set res
}


set ServoItems {
    iIntegGain iFolErrorTmp iOutputCmdLim
    iBigStepLim iPropGain iHomeOffset
    iMaxAcc iInPosCounts iPosFeedback
    iMaxVel iFrictionFeed iDeadFactor
    iHomeAccSCur iPosCapChan iPWMScale
    iIntegMode iFlagMode iHomeSpeed
    iFolError iDerivGain iPSoftLimit
    iHomeMaxAcc iAccelFeed iDecodeCtl
    iFolWarning iRolloverRng iJogSpeed
    iVelFeedback iMSoftLimit iMotorScale
    iTriggerSpdS iHomeFlag iOutputInvrt
    iTriggerType iMotorActive iFlagAddr
    iHardware1T iHoldDecel iPFMDirInvrt
    iOutputMode iInPosBand iJogCalcTime
    iHomeTrig iErrDecel iHomeAccTime
    iDeadSize iEncGateIndx iVelFeed
}

set DetentItems {
    MvDetents
    DetentStart DetentDir DetentSettle
    DetentTol DetentSpeed DetentCurPos
    DetentWidth DetentBcklsh DetentHomeStp
    DetentHomeWid DetentPrePos DetentFlag
    DetentNearLimA DetentAwayLimA
    DetentNearLimB DetentAwayLimB DetentTolA
    DetentTolB DetentMax DetentFlag2
    DetentExtTrig DetentEntTrig DetentCapFlag
    DetentCenter DetentCalib
    TriggerMove TriggerSCur TriggerFAway
    TriggerDesired TriggerFlagH TriggerFlagM
    TriggerFlagP TriggerFlagU TriggerMax
    TriggerFNear TriggerWidth TriggerDir
    TriggerSpeed TriggerType TriggerPostMv
    TriggerAway TriggerNear
}

set MoveItems {
    FeedRate
    AccSCur
    ActualCts
    Target
    Brake

    Desired
    Commanded
    Tol
    DesiredDir
    HomeAfter
    LimNudge

    HasLimits
    HomeSpeed

    ULimPos
    PLimPos
    MLimPos
    HLimPos
    Range
    LastLimPos



    HasCamLimits
    SkipChecks
    DAC

    AccTime

    HomeOff
    HomePos

    FlagSpeed
    CommandedCts
    HomeFlagTrig


    HomeToULimit
    HomeToPLimit
    HomeToHLimit
    HomeToMLimit
    LimitFlip
    EncoderEnbl
    HomeToFlags
    Actual
    HasTrigger
    PosCapture
    Enc3rdCh
    JogDistanceReg
    BrakeSave
    LimBuffer
    IndexFRate
}

set ::LIVE {}

proc setlive { server w } {
	set var [$w cget -variable]
	set op   [set ::$var]
	set name [string range $var 1 end]

	switch $op {
	 add { puts "live add $name"

	    if { [set n [lsearch $::LIVE $name]] <= -1 } {
		lappend ::LIVE $name
	    }
	 }
	 del { puts "live del $name"

	    if { [set n [lsearch $::LIVE $name]] >  -1 } {
		set ::LIVE [lreplace $::LIVE $n $n]
	    }
	 }
	}

	msg_cmd $server "live $op $name"
}

proc by3items { ax items } {
    : { 1 2 3 } $items {
		                &     ~ $1  << -variable _$ax$1 = $ax$1
	    [? { "$2" ne {} } { @ { } ~ $2  << -variable _$ax$2 = $ax$2 }] 
	    [? { "$3" ne {} } { @ { } ~ $3  << -variable _$ax$3 = $ax$3 }]
    }
}

proc tweak { server cs ax } {
    if { ![winfo exists .$ax] } {

	array set Wheels {
	 	    mosWheel Wheel
		 dekkerWheel Wheel
		  grismWheel Wheel
		filter1Wheel Wheel
		filter2Wheel Wheel
	}


	try { set nnames [msg_get $server ${ax}NName] 
	} on error message { set nnames 10 }

	foreach name $::MoveItems {
	    msg_subscribe $server $ax$name $ax$name
	}
	foreach name $::ServoItems {
	    msg_subscribe $server $ax$name $ax$name
	}
	foreach name $::DetentItems {
	    msg_subscribe $server $ax$name $ax$name
	}

	set     NamedItems [list NName NPos]
	lappend NamedItems {*}[: n [iota 1 $nnames] { Name$n Pos$n }]
	foreach name $NamedItems {
	    msg_subscribe $server $ax$name $ax$name
	}

	set VarOptions [subst {
	    -entry.width 12
	    -entry.state disabled
	    -entry.disabledforeground black
	    -entry.disabledbackground white
	    -checkbutton.anchor w
	    -checkbutton.command "setlive $server %w"
	    -checkbutton.onvalue  add
	    -checkbutton.offvalue del
	}]
	layout -in [toplevel .$ax] {
	    notebook {
		page Move {
			-sticky news 

		    $VarOptions
		    [by3items $ax $::MoveItems]
		}
		[? { [info exists Wheels($ax)] } {
		    page Detent {
			    -sticky news 

			$VarOptions
			[by3items $ax $::DetentItems]
		    }
		}]
		page Servo {
			-sticky news 

		    $VarOptions
		    [by3items $ax $::ServoItems]
		}
		page Names {
			-sticky news 

		    -entry.width 12
		    -entry.state disabled
		    -entry.disabledforeground black
		    -entry.disabledbackground white
		    -label.anchor w

		    [: { 1 2 } $NamedItems { & @ $1 << = $ax$1 @ { } @ $2 = $ax$2 }]
		}
	    }
	}
    } else {
	raise .$ax
    }
}

