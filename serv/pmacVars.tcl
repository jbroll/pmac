# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
proc ::preprocess::PMACVariables { { axis_name "" } { axis_number "" } } {
	set ::PMACVarTarget(axis_name)   $axis_name
	set ::PMACVarTarget(axis_number) $axis_number

	if { $axis_name ne "" && $axis_number ne "" } {
	    eval [axsub $axis_name $::PMACAxisVariables]
	} else {
	    eval $::PMACGlobalVariables
	}

	return ""
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
set ::PMACAxisVariables {
	IVar    iMotorActive    serv    00
	IVar    iDACOut         serv    02
	IVar    iPosFeedback    serv    03
	IVar    iVelFeedback    serv    04
	IVar    iMotorScale     serv    08

	IVar    iFolError       serv    11
	IVar    iFolWarning     serv    12
	IVar    iPSoftLimit     serv    13
	IVar    iMSoftLimit     serv    14
	IVar    iErrDecel       serv    15
	IVar    iMaxVel         serv    16
	IVar    iMaxAcc         serv    17

	IVar    iHomeMaxAcc     serv    19
	IVar    iHomeAccTime    serv    20
	IVar    iHomeAccSCur    serv    21
	IVar    iJogSpeed       serv    22
	IVar    iHomeSpeed      serv    23
	IVar    iFlagMode       serv    24
	IVar    iFlagAddr       serv    25
	IVar    iHomeOffset     serv    26
	IVar    iRolloverRng    serv    27
	IVar    iInPosBand      serv    28

	IVar    iPropGain       serv    30
	IVar    iDerivGain      serv    31
	IVar    iVelFeed        serv    32
	IVar    iIntegGain      serv    33
	IVar    iIntegMode      serv    34
	IVar    iAccelFeed      serv    35

	IVar    iIntegLim       serv    63
	IVar    iDeadFactor     serv    64
	IVar    iDeadSize       serv    65
	IVar    iPWMScale       serv    66
	IVar    iBigStepLim     serv    67
	IVar    iFrictionFeed   serv    68
	IVar    iOutputCmdLim   serv    69

	IVar    iInPosCounts    serv    88
	IVar    iTriggerSpdS    serv    90
	IVar    iJogCalcTime    serv    92
	IVar    iHoldDecel      serv    95
	IVar    iTriggerType    serv    97

	ICVar   iDecodeCtl      serv     0
	ICVar   iPosCapChan     serv     1
	ICVar   iHomeTrig       serv     2
	ICVar   iHomeFlag       serv     3
	ICVar   iEncGateIndx    serv     4
	ICVar   iEncGateDemx    serv     5
	ICVar   iOutputMode     serv     6
	ICVar   iOutputInvrt    serv     7
	ICVar   iPFMDirInvrt    serv     8
	ICVar   iHardware1T     serv     9


	# - - - - - - - - - - - - - - - - - - - - - - - - - - - #

	PVar	LimitFlip       pmac
	PVar    SkipChecks      pmac

	PVar	FeedRate        pmac
	PVar	AccTime         pmac
	PVar	AccSCur         pmac
	PVar	Tol             pmac
	PVar	HasLimits       pmac
	PVar	HasCamLimits    pmac
	PVar	HomeSpeed       pmac
	PVar	FlagSpeed       pmac

	PVar	HomeOff         pmac
	PVar	HomeAfter       pmac

	PVar	HomeToMLimit    pmac
	PVar	HomeToPLimit    pmac
	PVar	HomeToHLimit    pmac
	PVar	HomeToULimit    pmac

	PVar	LimNudge        pmac  ;# max dist needed to move the stage out of a limit
	PVar	LimBuffer       pmac  ;# software buffer away from the hardware limit (defaults to LimNudge)
	PVar    HasTrigger      pmac
	PVar	TriggerDesired  pmac
	PVar	TriggerPostMv   pmac
	PVar	TriggerMove     pmac
	PVar	TriggerDir      pmac
	PVar	TriggerNear     pmac
	PVar	TriggerMax      pmac
	PVar	TriggerSpeed    pmac
	PVar	TriggerSCur     pmac
	PVar	TriggerType     pmac
	PVar	TriggerAway     pmac

	MStar	TriggerFlagM   	pmac
	MStar	TriggerFlagP   	pmac
	MStar	TriggerFlagH   	pmac
	MStar	TriggerFlagU   	pmac

        PVar 	ULimitFlip   pmac
        PVar 	HLimitFlip   pmac

        PVar	MLimitMove   pmac
        PVar 	PLimitMove   pmac
        PVar 	ULimitMove   pmac
        PVar 	HLimitMove   pmac

	PVar	LastLimPos	pmac

	MStar	Brake		copy
	MStar	BrakeSave	pmac

	DPVar	Homed           map	int
	DPVar	HomePos         map     double

	DPVar   MLimPos         map     double
	DPVar   PLimPos         map     double
	DPVar   HLimPos         map     double
	DPVar   ULimPos         map     double

	PVar    Range           pmac

	# - - - - - - - - - - - - - - - - - - - - - - - - - - - #

	PVar   DesiredDir       pmac 

	# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
	MPtr    CommandedCts    {pmac factor}   D 0x00088 0x80
	MPtr    ActualCts       {pmac factor}   D 0x0008B 0x80
	MPtr    TargetCts       {pmac factor}   D 0x000C7 0x80
	MPtr    BiasCts         {pmac factor}   D 0x000CC 0x80
	MPtr    JogDistanceReg  pmac            L 0x000D7 0x80
	MPtr    DAC             {pmac gather}   Y "[format 0x7%X%X%02X [expr 0x8 + ((%AXIS_NUMBER% - 1) / 8)] [expr 0x2 + ((%AXIS_NUMBER% - 1) / 4) % 2] [expr 0x2 + 0x8 * ((%AXIS_NUMBER% - 1) % 4)]]" 0x0 8 16 S
	MPtr    PosCapture      pmac            X "[format 0x7%X%X%02X [expr 0x8 + ((%AXIS_NUMBER% - 1) / 8)] [expr 0x2 + ((%AXIS_NUMBER% - 1) / 4) % 2] [expr 0x3 + 0x8 * ((%AXIS_NUMBER% - 1) % 4)]]" 0x0 0 24 S

	#MPtr    Encoder         {pmac gather}   X "[format 0x7%X%X%02X [expr 0x8 + ((%AXIS_NUMBER% - 1) / 8)] [expr 0x2 + ((%AXIS_NUMBER% - 1) / 4) % 2] [expr 0x1 + 0x8 * ((%AXIS_NUMBER% - 1) % 4)]]" 0x0 0 24 S
	#MPtr    HFlag           copy            Y 0x78400 0x0  "[expr %AXIS_NUMBER% - 1]"
	#MPtr    MLimBitGather   {pmac gather}   X 0x%AXIS_LIMADDR% 0x0 "[expr ([%AXIS_NAME%Scale] < 0) ? 17 : 18]"
	#MPtr    PLimBitGather   {pmac gather}   X 0x%AXIS_LIMADDR% 0x0 "[expr ([%AXIS_NAME%Scale] < 0) ? 18 : 17]"


	DPVar  Actual           {map gather}    double
	PVar   Commanded        pmac
	PVar   Target           pmac

	MStar	AmpEnbl		pmac

	PVar    Desired         pmac
	PVar   EncoderEnbl      pmac


	# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
	MPtr    XStatus         copy    X 0x000B0 0x80  0 24 U
	MPtr    YStatus         copy    Y 0x000C0 0x80  0 24 U
	MPtr    ZStatus         copy    X 0x%AXIS_LIMADDR% 0x0 0 24 U

	MPtr    PLimit          XStatus X 0x000B0 0x80 "[expr ([%AXIS_NAME%Scale] < 0) ? 22 : 21]"
	MPtr    MLimit          XStatus X 0x000B0 0x80 "[expr ([%AXIS_NAME%Scale] < 0) ? 21 : 22]"
	MPtr    Moving          XStatus X 0x000B0 0x80 17
	MPtr    OLop            XStatus X 0x000B0 0x80 18

	MPtr    VelZero         XStatus X 0x000B0 0x80 13
	MPtr    StopLim         YStatus Y 0x000C0 0x80 11
	MPtr    AmpFault        YStatus Y 0x000C0 0x80  3
	MPtr    FolErr          YStatus Y 0x000C0 0x80  2
	MPtr    InPos           YStatus Y 0x000C0 0x80  0

	MPtr    Enc3rdCh        ZStatus X 0x%AXIS_LIMADDR% 0x0 14
	MPtr    MLimBit         ZStatus X 0x%AXIS_LIMADDR% 0x0 "[expr ([%AXIS_NAME%Scale] < 0) ? 17 : 18]"
	MPtr    PLimBit         ZStatus X 0x%AXIS_LIMADDR% 0x0 "[expr ([%AXIS_NAME%Scale] < 0) ? 18 : 17]"
	MPtr    HLimBit         ZStatus X 0x%AXIS_LIMADDR% 0x0 "[expr ([%AXIS_NAME%Scale] < 0) ? 19 : 16]"
	MPtr    ULimBit         ZStatus X 0x%AXIS_LIMADDR% 0x0 "[expr ([%AXIS_NAME%Scale] < 0) ? 16 : 19]"
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
set ::PMACGlobalVariables {
	PVar   PosCount        pmac
	PVar   DelayLoop       pmac
	PVar   GatherData      pmac

	DPVar   dbg0           map     double
	DPVar   dbg1           map     double
	DPVar   dbg2           map     double
	DPVar   dbg3           map     double
	DPVar   dbg4           map     double
	DPVar   dbg5           map     double
	DPVar   dbg6           map     double
	DPVar   dbg7           map     double
	DPVar   dbg8           map     double
	DPVar   dbg9           map     double

	IVar    PMACCardNumber  serv     0
	IVar    SerialPortMode  serv     1
	IVar    CtlPanelDisabl  serv     2
	IVar    IOHandshakeCtl  serv     3
	IVar    CommIntegrity   serv     4
	IVar    PMACPLCsActive  serv     5
	IVar    ErrorReporting  serv     6
	IVar    ProgListingFrm  serv     9
	IVar    ServoInterTime  serv    10
	IVar    MoveCalculTime  serv    11
	IVar    DPRAMServoData  serv    48
	IVar    DPRAMBgrndData  serv    49
	IVar    CPUFrequency    serv    52
	IVar    DPRAMBufferMax  serv    59


	# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
	# Array and Sequence Move Variables
	# NOTE: use Q-Vars for simplicity
	var SeqArrayLength 110
	var SeqArrayStart  400

	QVar    SeqCommand      pmac    [requestQVar]
	QVar    SeqArgument     pmac    [requestQVar]
	QVar    SeqArrayPtr     pmac    [requestQVar]

	set ::CommandVars {
		DWELL
		END
		FEEDRATE
		MOVE
		MOVEA
		MOVEB
		MOVEC
		MOVEU
		MOVEV
		MOVEW
		MOVEX
		MOVEY
		MOVEZ
		MOVECS
		SCURVE
		SETTIMER
		WAITTIMER
	}

	var CommandEND 0 ;# force END as 0
	set cmdnum     1

	foreach cmdname $::CommandVars {
		if {$cmdname eq "END"} continue

		var Command$cmdname $cmdnum
		incr cmdnum
	}


	# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
	# Gather Variables
	var GAT_PMACOffset 0x60000
	var GAT_BaseAddr   0x60450
	var GAT_MaxAddr    0x634FF ;# axisDefs.tcl DPRAM block starts at 0x3500

	PVar    GatherSlurp     pmac    int
	IVar    iGatherMode     serv    5000
	#MVar   mGatherMode     serv    [requestMVar] *
	IVar    iGatherPeriod   serv    5049
	#MVar   mGatherPeriod   serv    [requestMVar] *
	IVar    iGatherMask1    serv    5050
	MVar    mGatherMask1    serv    [requestMVar] *
	IVar    iGatherMask2    serv    5051
	MVar    mGatherMask2    serv    [requestMVar] *
	while {![catch {set gNumber [requestGatVar]}]} {
		IVar iGather${gNumber} serv ${gNumber}
		MVar mGather${gNumber} serv ${gNumber} *
	}


	# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
#	# Analog-to-Digital Signal Board Variables
#	global AtoDMap AtoDList AtoDScale
#	array set AtoDScale_tmp {}
#	set AtoDList ""
#
#	if [info exists AtoDMap] {
#		foreach {addr vars} [array get AtoDMap] {
#			foreach var $vars {
#
#				if [regexp spare $var] continue
#
#				DPVar   AtoD_$var       map     int
#
#				lappend AtoDList AtoD_$var
#				set AtoDScale_tmp([string toupper $var]) 1.0
#			}
#		}
#	}
#
#	if [file readable AtoDScale.tab] {
#		starbase_init ADS
#		starbase_read ADS AtoDScale.tab
#
#		starbase_foreachcol ADS {
#			set AtoDScale_tmp([starbase_colname ADS $col]) \
#				[starbase_get ADS 1 $col]
#		}
#	}
#	set AtoDScale [array get AtoDScale_tmp]
#
	MVar    AtoD_Switch1    pmac    [requestMVar]   Y:DLR#78C05,0,4
	MVar    AtoD_Switch2    pmac    [requestMVar]   Y:DLR#78D05,0,4

	MVar    AtoD_Input1     pmac    [requestMVar]   Y:DLR#78E00,8,16,U
	MVar    AtoD_Input2     pmac    [requestMVar]   Y:DLR#78E01,8,16,U
	MVar    AtoD_Input3     pmac    [requestMVar]   Y:DLR#78E02,8,16,U
	MVar    AtoD_Input4     pmac    [requestMVar]   Y:DLR#78E03,8,16,U

	PVar    AtoD_sleeptime  pmac
	PVar    AtoD_waketime   pmac
	var     AtoD_muxdelay   100


	# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
	# Miscellaneous
	MPtr    GStatus         copy    Y 0x78400 0x0  0 24 U
	MPtr    BrakePower      GStatus Y 0x78400 0x0 12 ;#NOTE: wrong value
	MPtr    EncoderPower    GStatus Y 0x78400 0x0 12
	MPtr    ServoPower      GStatus Y 0x78400 0x0 13
	PVar    EStopped        pmac

	PVar    BrakeOverride   map     int
	PVar    AmpOverride     map     int
	
	MVar    HaveMVarsLoaded pmac    [requestMVar] *
	MVar    HavePLCsLoaded  pmac    [requestMVar] *

	MVar    ClockIn_msec    pmac    [requestMVar] *
	MVar    ClockIn_sec     pmac    [requestMVar] *

	eval [foreachCoord {
		PVar   ${cName}Busy		pmac 
		DPVar  ${cName}Done		map 	int
		MVar   ${cName}InPosition	pmac    [requestMVar]   Y:DLR#02[format %x [expr ${cNumber} - 1]]3F,17,1
		MVar   ${cName}Running		pmac	[requestMVar]	X:DLR#02[format %x [expr ${cNumber} - 1]]40,0,1

		PVar   ${cName}Check		pmac 
		IVar   ${cName}PrgStepModeCtl   pmac    [expr 5+${cNumber}/10][expr ${cNumber}%10]53
		DPVar  ${cName}Error		map 	int
		PVar   ${cName}TriggerMove	pmac

		PVar   ${cName}Timeout		pmac
		IVar   ${cName}TimeoutTimer	pmac    [expr 5+${cNumber}/10][expr ${cNumber}%10]11
		PVar   ${cName}MoveStart	pmac
		PVar   ${cName}MoveTime		pmac 

		IVar   ${cName}BrakeTimer	pmac    [expr 5+${cNumber}/10][expr ${cNumber}%10]12
		PVar   ${cName}BrakeTimeout	pmac
		PVar   ${cName}BrakeOverride	pmac
		PVar   ${cName}BrakeTmp		pmac

	}]


	PVar	EStopErrorState		pmac

	var LOW   0
	var HIGH  1
	var SCALE [expr 96.0 * 32.0]
	var CYCLES_PER_MSEC 2.259

	var IHighTrig 1
	var FHighTrig 2

	var MHomeLimTrig 2
	var PHomeLimTrig 2
	var HHomeLimTrig 3
	var UHomeLimTrig 2

	var IHighFHighTrig 3
	var FolWarningTrig 3

	var MHomeLimFlag 2
	var PHomeLimFlag 1
	var HHomeLimFlag 0
	var UHomeLimFlag 3

	var MLimitFlip -1
	var PLimitFlip  1
	var HLimitFlip  1
	var ULimitFlip  1

	#var GatherSize  [expr [GAT_MaxAddr] - [GAT_BaseAddr]]
	var GatherSize   6000
}
