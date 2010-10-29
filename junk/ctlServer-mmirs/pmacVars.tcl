# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
proc PMACVariables {{axis_name ""} {axis_number ""}} {

	variable PMACVarTarget

	set PMACVarTarget(axis_name)   $axis_name
	set PMACVarTarget(axis_number) $axis_number

	# If axis_name and axis_number given, run PMACAxisVariables.
	if {$axis_name ne "" && $axis_number ne ""} {

		eval [axsub $axis_name $::PMACAxisVariables]

	# Otherwise, run PMACGlobalVariables.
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
	DPVar   HomeFlagTrig    pmac    int
	DPVar   HomeAgainst     pmac    int

	DPVar   MLimPos         map     double
	DPVar   PLimPos         map     double
	DPVar   HLimPos         map     double
	DPVar   ULimPos         map     double

	DPVar   TriggerFlagM    pmac    int
	DPVar   TriggerFlagP    pmac    int
	DPVar   TriggerFlagH    pmac    int
	DPVar   TriggerFlagU    pmac    int

	MPtr    MLimBit         ZStatus X 0x%AXIS_LIMADDR% 0x0 "[expr ([%AXIS_NAME%Scale] < 0) ? 17 : 18]"
	MPtr    PLimBit         ZStatus X 0x%AXIS_LIMADDR% 0x0 "[expr ([%AXIS_NAME%Scale] < 0) ? 18 : 17]"
	MPtr    HLimBit         ZStatus X 0x%AXIS_LIMADDR% 0x0 "[expr ([%AXIS_NAME%Scale] < 0) ? 19 : 16]"
	MPtr    ULimBit         ZStatus X 0x%AXIS_LIMADDR% 0x0 "[expr ([%AXIS_NAME%Scale] < 0) ? 16 : 19]"

	# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
	DPVar   AxisEnable      serv    int
	DPVar   FeedRate        serv    double
	DPVar   AccTime         serv    int
	DPVar   AccSCur         serv    int
	DPVar   Tol             map     double
	DPVar   HasLimits       serv    int
	DPVar   HasCamLimits    serv    int
	DPVar   LimitFlip       pmac    int

	DPVar   HomeSpeed       map     double
	DPVar   FlagSpeed       map     double
	DPVar   HomeOff         map     double
	DPVar   HomeDir         map     int
	DPVar   HomeToMLimit    map     int
	DPVar   HomeToPLimit    map     int
	DPVar   HomeToHLimit    map     int
	DPVar   HomeToULimit    map     int
	DPVar   HomeToFlags     map     int
	DPVar   LimNudge        map     double  ;# max dist needed to move the stage out of a limit
	DPVar   LimBuffer       map     double  ;# software buffer away from the hardware limit (defaults to LimNudge)
	DPVar   Homed           map     int
	DPVar   HomePos         map     double

	DPVar   TolScale        map     int
	DPVar   AxisPos         map     int
	DPVar   Feedback        map     int
	DPVar   Desired         map     double
	DPVar   DesiredDir      pmac    double
	DPVar   Check           map     int
	DPVar   IntegSave       pmac    int
	DPVar   PropSave        pmac    int
	DPVar   DerivSave       pmac    int
	DPVar   VelSave         pmac    int
	DPVar   Range           pmac    int

	DPVar   SkipChecks      pmac    int
	DPVar   HasTrigger      pmac    int
	DPVar   TriggerDesired  pmac    double
	DPVar   TriggerPostMv   pmac    double
	DPVar   TriggerMove     pmac    int
	DPVar   TriggerDir      pmac    int
	DPVar   TriggerNear     pmac    double
	DPVar   TriggerMax      pmac    double
	DPVar   TriggerSpeed    pmac    double
	DPVar   TriggerSCur     pmac    int
	DPVar   TriggerType     pmac    int
	DPVar   TriggerAway     pmac    int


	# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
	MPtr    ServoCntr       copy            Y 0x00000 0x00
	MPtr    CommandedCts    {pmac factor}   D 0x00088 0x80
	MPtr    ActualCts       {pmac factor}   D 0x0008B 0x80
	MPtr    TargetCts       {pmac factor}   D 0x000C7 0x80
	MPtr    BiasCts         {pmac factor}   D 0x000CC 0x80
	MPtr    JogDistanceReg  pmac            L 0x000D7 0x80
	MPtr    Encoder         {copy gather}   X "[format 0x7%X%X%02X [expr 0x8 + ((%AXIS_NUMBER% - 1) / 8)] [expr 0x2 + ((%AXIS_NUMBER% - 1) / 4) % 2] [expr 0x1 + 0x8 * ((%AXIS_NUMBER% - 1) % 4)]]" 0x0 0 24 S
	MPtr    DAC             {copy gather}   Y "[format 0x7%X%X%02X [expr 0x8 + ((%AXIS_NUMBER% - 1) / 8)] [expr 0x2 + ((%AXIS_NUMBER% - 1) / 4) % 2] [expr 0x2 + 0x8 * ((%AXIS_NUMBER% - 1) % 4)]]" 0x0 8 16 S
	MPtr    PosCapture      copy            X "[format 0x7%X%X%02X [expr 0x8 + ((%AXIS_NUMBER% - 1) / 8)] [expr 0x2 + ((%AXIS_NUMBER% - 1) / 4) % 2] [expr 0x3 + 0x8 * ((%AXIS_NUMBER% - 1) % 4)]]" 0x0 0 24 S
	MPtr    HFlag           copy            Y 0x78400 0x0  "[expr %AXIS_NUMBER% - 1]"
	MPtr    MLimBitGather   {copy gather}   X 0x%AXIS_LIMADDR% 0x0 "[expr ([%AXIS_NAME%Scale] < 0) ? 17 : 18]"
	MPtr    PLimBitGather   {copy gather}   X 0x%AXIS_LIMADDR% 0x0 "[expr ([%AXIS_NAME%Scale] < 0) ? 18 : 17]"

# This is setup specific
#
	DPVar   Commanded       {map gather}    double
	DPVar   Actual          {map gather}    double
	DPVar   Target          {map gather}    double
	DPVar   AmpEnbl         serv            int
	DPVar   EncoderEnbl     serv            int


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
	MPtr    HomeFlag        ZStatus X 0x%AXIS_LIMADDR% 0x0 16
	MPtr    Enc3rdCh        ZStatus X 0x%AXIS_LIMADDR% 0x0 14


	# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
	QVar    LimTMP          pmac    [requestQVar]
}
#	MPtr    AmpFault        ZStatus X 0x%AXIS_LIMADDR% 0x0 15

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
set ::PMACGlobalVariables {

	DPVar   PosCount        map     int
	DPVar   BrakeTimeout    map     int
	DPVar   DelayLoop       map     int
	DPVar   GatherData      map     int
	DPVar   Check           map     int
	DPVar   ProgramRunning  map     int
	DPVar   CopyDone        map     int
	DPVar   StowedSafe      map     int
	DPVar   PMACError       map     int

	DPVar   dbg0            map     double
	DPVar   dbg1            map     double
	DPVar   dbg2            map     double
	DPVar   dbg3            map     double
	DPVar   dbg4            map     double
	DPVar   dbg5            map     double
	DPVar   dbg6            map     double
	DPVar   dbg7            map     double
	DPVar   dbg8            map     double
	DPVar   dbg9            map     double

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

	DPVar   GatherSlurp     map     int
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
	# Analog-to-Digital Signal Board Variables
	global AtoDMap AtoDList AtoDScale
	array set AtoDScale_tmp {}
	set AtoDList ""

	if [info exists AtoDMap] {
		foreach {addr vars} [array get AtoDMap] {
			foreach var $vars {

				if [regexp spare $var] continue

				DPVar   AtoD_$var       map     int

				lappend AtoDList AtoD_$var
				set AtoDScale_tmp([string toupper $var]) 1.0
			}
		}
	}

	if [file readable $::setupDir/AtoDScale.tab] {
		starbase_init ADS
		starbase_read ADS $::setupDir/AtoDScale.tab

		starbase_foreachcol ADS {
			set AtoDScale_tmp([starbase_colname ADS $col]) \
				[starbase_get ADS 1 $col]
		}
	}
	set AtoDScale [array get AtoDScale_tmp]

	MVar    AtoD_Switch1    pmac    [requestMVar]   Y:DLR#78C05,0,4
	MVar    AtoD_Switch2    pmac    [requestMVar]   Y:DLR#78D05,0,4

	MVar    AtoD_Input1     pmac    [requestMVar]   Y:DLR#78E00,8,16,U
	MVar    AtoD_Input2     pmac    [requestMVar]   Y:DLR#78E01,8,16,U
	MVar    AtoD_Input3     pmac    [requestMVar]   Y:DLR#78E02,8,16,U
	MVar    AtoD_Input4     pmac    [requestMVar]   Y:DLR#78E03,8,16,U

	MVar    AtoD_sleeptime  pmac    [requestMVar] *
	MVar    AtoD_waketime   pmac    [requestMVar] *
	var     AtoD_muxdelay   100


	# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
	# Miscellaneous
	MPtr    GStatus         copy    Y 0x78400 0x0  0 24 U
	MPtr    BrakePower      GStatus Y 0x78400 0x0 12 ;#NOTE: wrong value
	MPtr    EncoderPower    GStatus Y 0x78400 0x0 12
	MPtr    ServoPower      GStatus Y 0x78400 0x0 13
	MPtr    EStop           copy    Y 0x78D02 0x0  1
	MPtr    ServoClock      copy    X 0x0 0x0  0 24 S
	DPVar   BrakeOverride   map     int
	DPVar   AmpOverride     map     int
	
	MVar    HaveMVarsLoaded pmac    [requestMVar] *
	MVar    HavePLCsLoaded  pmac    [requestMVar] *

	MVar    ClockIn_msec    pmac    [requestMVar] *
	MVar    ClockIn_sec     pmac    [requestMVar] *

	eval [foreachCoord {
		MVar    InPosition${cNumber}            pmac    [requestMVar]   Y:DLR#02[format %x [expr ${cNumber} - 1]]3F,17,1
		IVar    PrgStepModeCtl${cNumber}        serv    [expr 5+${cNumber}/10][expr ${cNumber}%10]53
		DPVar   MoveTime${cNumber}              map     int
		DPVar   MoveTimeS${cNumber}             pmac    int
		DPVar   CSBusy${cNumber}                map     int
		DPVar   CSTriggerMove${cNumber}         pmac    int
	}]

	eval [foreachCoord {
		IVar    CSCountdownTimer${cNumber}      copy    [expr 5+${cNumber}/10][expr ${cNumber}%10]11
		IVar    CountdownTimer${cNumber}        copy    [expr 5+${cNumber}/10][expr ${cNumber}%10]12
	}]

	# NOTE: we need at least 1 active coordinate system (not too hard)
	var BrakeTimer [CountdownTimer1]
	var EStopErrorState 0

	var LOW   0
	var HIGH  1
	var SCALE [expr 96.0 * 32.0]
	var CYCLES_PER_MSEC 2.259

	var IHighTrig 1
	var FHighTrig 2
	var MHomeLimTrig 2
	var PHomeLimTrig 2
	var HHomeLimTrig 2
	var UHomeLimTrig 2
	var IHighFHighTrig 3
	var FolWarningTrig 3
	;# ...

	var MHomeLimFlag 2
	var PHomeLimFlag 1
	var HHomeLimFlag 0
	var UHomeLimFlag 3

	var MLimitFlip -1
	var PLimitFlip  1
	var HLimitFlip -1
	var ULimitFlip  1

	var GatherSize  [expr [GAT_MaxAddr] - [GAT_BaseAddr]]
}
