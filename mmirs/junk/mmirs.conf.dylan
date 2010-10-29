#
# Configuration
#
set MMIRS {
	dekker  {Wheel    1}
	mos     {Wheel    2}
	filter1 {Wheel    3}
	filter2 {Wheel    4}
	grism   {Wheel    5}
	pickoff {Stage   16}
	wfsg1   {X        6  Y  7  Focus  9}
	wfsg1S  {elect    8}
	gate    {Valve   10}
	focus   {Cam     11}
	wfsg2   {X       12  Y 13  Focus 15}
	wfsg2S  {elect   14}
}

#set ::AvoidCS { 6 } ;# CS6 broken on MMIRS PMAC

#
# Environment
#
set ::PMACSERVER  PMACMMIRS
set ::env(PMACIO) pmacmmirs

#
# PMAC Variables
#
append ::PMACAxisVariables {

	DPVar   DetentOverride  map     int
	DPVar   DetentStart     pmac    double
	DPVar   DetentCurPos    pmac    double
	DPVar   DetentPrePos    pmac    double
	DPVar   DetentHomeStp   pmac    int
	DPVar   DetentHomeWid   pmac    double
	DPVar   DetentWidth     pmac    double
	DPVar   DetentBcklsh    pmac    double
	DPVar   DetentEntTrig   pmac    int
	DPVar   DetentExtTrig   pmac    int
	DPVar   DetentCapFlag   pmac    int
	DPVar   DetentNearLimA  map     double
	DPVar   DetentAwayLimA  map     double
	DPVar   DetentNearLimB  map     double
	DPVar   DetentAwayLimB  map     double
	DPVar   DetentTolA      map     double
	DPVar   DetentTolB      map     double
	DPVar   DetentTol       map     double
	DPVar   DetentCenter    map     double
	DPVar   DetentMax       pmac    double
	DPVar   DetentSpeed     pmac    double
	DPVar   DetentSettle    pmac    int
	DPVar   DetentCalib     pmac    int
	DPVar   DetentDir       pmac    int
	DPVar   HasDetents      pmac    int
	DPVar   MvDetents       map     int

	DPVar   TravelMAX       map     double

	DPVar   iFolErrorTmp	pmac	double
	DPVar   TriggerWidth	pmac	double
	DPVar   TriggerFNear    pmac    int
	DPVar   TriggerFAway    pmac    int
	DPVar   IndexFRate      pmac    double

	MPtr    DetentFlag      pmac    X "[format 0x78%X%02X [expr 0x2 + (%AXIS_NUMBER% - 1) / 4] [expr ((%AXIS_NUMBER% - 1) % 4) * 0x8]]" 0x0 18
	MPtr    DetentFlag2     pmac    X "[format 0x78%X%02X [expr 0x2 + (%AXIS_NUMBER% - 1) / 4] [expr ((%AXIS_NUMBER% - 1) % 4) * 0x8]]" 0x0 16
	MPtr    Brake           copy    Y "[format 0x78%X03 [expr 0xC + (%AXIS_NUMBER% - 1) / 4]]" 0x0  "[expr (%AXIS_NUMBER% - 1) % 4 + 4]"
}

set ::LVDT_NUM_AVG 100
#set ::LVDT_CONVERT 7257.0 ;# <-- empirically, as of 2009.02.02 (was 6185.0)
set ::LVDT_CONVERT 7112.0 ;# <-- empirically, as of 2009.03.19 (was 7257.0)
set ::WFSENC_CONVERT 1066.67 ;# spec

append ::PMACGlobalVariables {

	MPtr    LVDT            pmac    Y 0x79215 0x0 8 16 S
	DPVar   LVDTraw         map     int
	DPVar   LVDTadu         map     int
	DPVar   LVDTmm          map     double

	MVar    LVDT_counter    pmac    [requestMVar] *
	MVar    LVDT_sum        pmac    [requestMVar] *
	MVar    LVDT_sleeptime  pmac    [requestMVar] *
	MVar    LVDT_waketime   pmac    [requestMVar] *

	MPtr    wfsg2Xraw       pmac    X 0x79219 0x0 0 24 S
	DPVar   wfsg2Xmm        map     double
	MPtr    wfsg1LEDEnbl    copy    Y 0x78C05 0x0  3
	MPtr    wfsg2LEDEnbl    copy    Y 0x78C05 0x0  4

	MPtr    EStop           copy    Y 0x78C00 0x0  0
	# TODO: use GVCompressFlag, maybe PLC? Error?
	MPtr    GVCompressFlag  copy    X 0x79208 0x0  16

	MPtr    IndexToggle     copy    Y 0x78C00 0x0  1
	MPtr    IndexButton     copy    Y 0x78C00 0x0  2
	DPVar   IndexTainted    map     int
	DPVar   IndexFRBackup   pmac    double
	DPVar   IndexBypass     pmac    double

	MPtr    ILockGVClosed   copy    Y 0x78C05 0x0  1
	MPtr    ILockGVClosing  copy    Y 0x78C05 0x0  2
	MPtr    ILockGVEnbld    copy    Y 0x78C01 0x0  0
	MPtr    ILockFault      copy    Y 0x78C01 0x0  1

	MPtr    MOSHeaterOn     copy    Y 0x78C01 0x0  2
	DPVar   MOSHeaterCycle  map     double
	MVar    MOSHtr_uptime   pmac    [requestMVar] *
	MVar    MOSHtr_downtime pmac    [requestMVar] *
	MVar    MOSHtr_state    pmac    [requestMVar] *
	MPtr    CamHeaterOn     copy    Y 0x78C01 0x0  3
	DPVar   CamHeaterCycle  map     double
	MVar    CamHtr_uptime   pmac    [requestMVar] *
	MVar    CamHtr_downtime pmac    [requestMVar] *
	MVar    CamHtr_state    pmac    [requestMVar] *

	var EStopErrorState 1
        var CompressFlagBit 2
}

#
# Server Run Code
#
set ::ServCode {

	set ::ErrorFlag false
	set ::WaitFlag  true

	mmirsctl go.mmirs
	go.mmirs make status vars
	go.mmirs make lamps vars

	lappend ::ServProcs gatevalve [go.mmirs pointer "move gate valve"]
	lappend ::ServProcs wfsg      [go.mmirs pointer "move wfs guider"]
	lappend ::ServProcs mosdek    [go.mmirs pointer "move mosdek"]
	lappend ::ServProcs filter    [go.mmirs pointer "move filter"]
	lappend ::ServProcs grismice  [go.mmirs pointer "move grism"]
	lappend ::ServProcs focusice  [go.mmirs pointer "move focus"]
	lappend ::ServProcs detwheel  [go.mmirs pointer "move wheel"]

	lappend ::ServProcs dettest   [go.mmirs pointer "test detents"]
	lappend ::ServProcs fakeflags [go.mmirs pointer "fake flags"]
}

#
# MMIRS High Level Control Object
#
set ::ServCodePrefix {

	package require snitStarbase
	package require math::transform

	snit::type mmirsctl {

		variable StatusVars    -array { }
		variable FakeFlags     -array { }
		variable Starbases     -array { }
		variable Transforms    -array { }
		variable MOSMaskOffset 180
		variable MOSMaskList   { }

		method pointer fname {
			return [eval mymethod $fname]
		}


		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		#
		# STATUS MAPPED VARIABLES
		#
		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		# create system status variables
		method {make status vars} { } {
			# wheel named position variables
			foreach wheel {dekker mos filter1 filter2 grism} {
				set StatusVars(${wheel}NName) 0  ; lappend ::ServVars ${wheel}NName [myvar StatusVars(${wheel}NName)]
				set StatusVars(${wheel}Name)  "" ; lappend ::ServVars ${wheel}Name  [myvar StatusVars(${wheel}Name)]
				set StatusVars(${wheel}ID)    "" ; lappend ::ServVars ${wheel}ID    [myvar StatusVars(${wheel}ID)]

				set inventory { }
				foreach name [array names ::MoveLookup_DATA -regexp "^${wheel},"] {
					if [regexp {_WHEEL$} $name] continue

					set tag [lindex [split $name ","] end]
					if [regexp {^(empty|home)} $tag] continue

					lappend inventory [list $tag $::MoveLookup_DATA($name)]
				}

				set i 1
				foreach posduo [lsort -index 1 -real $inventory] {
					set name [lindex $posduo 0]
					set pos  [lindex $posduo 1]

					set StatusVars(${wheel}Name$i) $name ; lappend ::ServVars ${wheel}Name$i [myvar StatusVars(${wheel}Name$i)]
					set StatusVars(${wheel}ID$i)   $name ; lappend ::ServVars ${wheel}ID$i   [myvar StatusVars(${wheel}ID$i)]
					set StatusVars(${wheel}Pos$i)  $pos  ; lappend ::ServVars ${wheel}Pos$i  [myvar StatusVars(${wheel}Pos$i)]

					lappend ::MoveLookup_DATAr($wheel)      $pos
					set     ::MoveLookup_DATAr($wheel,$pos) $name
					incr    StatusVars(${wheel}NName)
					incr    i
				}
			}

			foreach {combo wheels} {
				filter {filter1 filter2}
				mosdek {mos dekker}
			} {
				foreach {tag init} {Name "" ID ""} {
					set StatusVars($combo$tag) $init ; lappend ::ServVars $combo$tag [myvar StatusVars($combo$tag)]
				}
				set StatusVars(${combo}NName) 0 ; lappend ::ServVars ${combo}NName [myvar StatusVars(${combo}NName)]

				set comboNames { }
				foreach wheel $wheels {
					for {set i 1} {$i <= $StatusVars(${wheel}NName)} {incr i} {

						if {[lsearch $comboNames $StatusVars(${wheel}Name$i)] >= 0} \
							continue
						if {$combo eq "mosdek" && $wheel eq "dekker"
						&& [regexp {(slit|mos).?} $StatusVars(${wheel}Name$i)]} \
							continue
						lappend comboNames $StatusVars(${wheel}Name$i)

						set j [incr StatusVars(${combo}NName)]
						set StatusVars(${combo}Name$j) $StatusVars(${wheel}Name$i) ; lappend ::ServVars ${combo}Name$j [myvar StatusVars(${combo}Name$j)]
						set StatusVars(${combo}ID$j)   $StatusVars(${wheel}ID$i)   ; lappend ::ServVars ${combo}ID$j   [myvar StatusVars(${combo}ID$j)]
						set StatusVars(${combo}Pos$j)  $StatusVars(${wheel}Pos$i)  ; lappend ::ServVars ${combo}Pos$j  [myvar StatusVars(${combo}Pos$j)]
					}
				}
			}

			# stage homed, position and busy variables
			foreach {var cs axis} {
				dekker      dekker   Wheel
				mos         mos      Wheel
				filter1     filter1  Wheel
				filter2     filter2  Wheel
				grism       grism    Wheel
				gatevalve   gate     Valve
				focus       focus    Cam
				pickoff     pickoff  Stage
				wfsg1X      wfsg1    X
				wfsg1Y      wfsg1    Y
				wfsg1Focus  wfsg1    Focus
				wfsg1Select wfsg1S   elect
				wfsg2X      wfsg2    X
				wfsg2Y      wfsg2    Y
				wfsg2Focus  wfsg2    Focus
				wfsg2Select wfsg2S   elect
			} {
				set StatusVars(${var}Busy)  0      ; lappend ::ServVars ${var}Busy  [myvar StatusVars(${var}Busy)]
				set StatusVars(${var}Pos)   0.0000 ; lappend ::ServVars ${var}Pos   [myvar StatusVars(${var}Pos)]
				set StatusVars(${var}Homed) 0      ; lappend ::ServVars ${var}Homed [myvar StatusVars(${var}Homed)]

				# TODO: change back to 'after idle' with tcl8.5
				after 10000 [mymethod UpdatePos] $var $cs $axis
				after 10100 [mymethod UpdateStatus] $var $cs $axis
				after 10200 [list trace variable ::mmirs::${cs}${axis}Actual w "[mymethod UpdatePos] $var $cs $axis"]
				after 10300 [list trace variable ::mmirs::${cs}${axis}Homed w "[mymethod UpdateStatus] $var $cs $axis"]
				after 10400 [list trace variable ::mmirs::CSBusy[::preprocess::${cs}${axis}Coord] w "[mymethod UpdateStatus] $var $cs $axis"]
			}
			after 10500 [list trace variable ::mmirs::gateValveMLimBit w [list [mymethod UpdateStatus] gatevalve gate valve]]
			after 10500 [list trace variable ::mmirs::gateValvePLimBit w [list [mymethod UpdateStatus] gatevalve gate valve]]

			foreach combo {
				filter mosdek wfsg1 wfsg2
			} {
				foreach {tag init} {Busy 0 Homed 0} {
					set StatusVars($combo$tag) $init ; lappend ::ServVars $combo$tag [myvar StatusVars($combo$tag)]
				}
			}

			# etc status variables
			set StatusVars(wfsg1Status) "" ; lappend ::ServVars wfsg1 [myvar StatusVars(wfsg1Status)]
			set StatusVars(wfsg2Status) "" ; lappend ::ServVars wfsg2 [myvar StatusVars(wfsg2Status)]

			set StatusVars(pickoffStatus)   "" ; lappend ::ServVars pickoff   [myvar StatusVars(pickoffStatus)]
			set StatusVars(gatevalveStatus) "" ; lappend ::ServVars gatevalve [myvar StatusVars(gatevalveStatus)]

			set StatusVars(mosToggleSwitch) false ; lappend ::ServVars mosToggleSwitch [myvar StatusVars(mosToggleSwitch)]
			set StatusVars(mosDirty)        false ; lappend ::ServVars mosDirty        [myvar StatusVars(mosDirty)]

			set StatusVars(gatevalveUseHtr) false ; lappend ::ServVars gatevalveUseHtr [myvar StatusVars(gatevalveUseHtr)]

			set StatusVars(tA) 0.0000 ; lappend ::ServVars tA [myvar StatusVars(tA)]
			lappend ::ServVars fltnname [myvar StatusVars(filterName)] ;# this is retarded

			# TODO: change back to 'after idle' with tcl8.5
			after 10000 [mymethod UpdateToggleStatus]
			after 10200 [list trace variable ::mmirs::IndexTainted w [mymethod UpdateToggleStatus]]
			after 10100 [list trace variable ::mmirs::IndexToggle  w [mymethod UpdateToggleStatus]]
			after 10300 [list trace variable ::mmirs::IndexToggle  w [mymethod ScanMOSMaskInit]]
			after 10300 [list trace variable ::mmirs::IndexButton  w [mymethod ScanMOSMaskStore]]
		}

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		# propogate position updates
		method UpdatePos {var cs axis args} {
			set fullName $cs$axis

			# update msg-position variable
			if [::preprocess::${fullName}IsRotary] {
				set pos [$self Mod360 [set ::mmirs::${fullName}Actual]]
				set StatusVars(${var}Pos) [format %0.4f $pos]

			} elseif [regexp {wfsg(.)(X|Y)} $fullName -> id axis] {

				if {![info exists Starbases(wfsg$id)]} {
					set Starbases(wfsg$id) [snitStarbase %AUTO% -file $::env(MMTIETC)/mmirs/pmacctl/wfsg${id}.transform]
					set Transforms(wfsg$id) [math::transform %AUTO%]
					$Transforms(wfsg$id) from snitStarbase $Starbases(wfsg$id)
				} elseif {[$Starbases(wfsg$id) update]} {
					$Transforms(wfsg$id) from snitStarbase $Starbases(wfsg$id)
				}

				set xpos [set ::mmirs::wfsg${id}XActual]
				set ypos [set ::mmirs::wfsg${id}YActual]
				setlist {xpos ypos} [$Transforms(wfsg$id) apply inverse [list $xpos $ypos]]
				set StatusVars(wfsg${id}XPos) [format %0.4f $xpos]
				set StatusVars(wfsg${id}YPos) [format %0.4f $ypos]

			} else {
				set pos [set ::mmirs::${fullName}Actual]
				set StatusVars(${var}Pos) [format %0.4f $pos]
			}

			if {$var eq "pickoff" && $::mmirs::pickoffStageHomed} {
				set StatusVars(tA) [expr (288 - $StatusVars(pickoffPos)) * (405.0 / 288)]
			}
		}

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		# propogate busy & status updates
		method UpdateStatus {var cs axis args} {
			set fullName  $cs$axis
			set pmacCoord [::preprocess::${fullName}Coord]
			set pos       [set StatusVars(${var}Pos)]

			set StatusVars(${var}Busy)  [set ::mmirs::CSBusy$pmacCoord]
			set StatusVars(${var}Homed) [set ::mmirs::${fullName}Homed]

			# update msg-position-name variable
			if [regexp " $cs " " dekker mos filter1 filter2 grism "] {
				set tol [set ::mmirs::${fullName}DetentTol]

				set newName ""
				if {!$StatusVars(${var}Busy) && $StatusVars(${var}Homed)} {
					foreach tablepos $::MoveLookup_DATAr($cs) {
						if {abs($tablepos - $pos) < $tol} {
							set newName $::MoveLookup_DATAr($cs,$tablepos)
						}
					}
				}

				if {$StatusVars(${cs}Name) ne $newName} {
					set StatusVars(${cs}Name) $newName
				}
			}

			# update msg-combo-status variables
			if [regexp "^filter.$" $cs] {
				set StatusVars(filterBusy)  [expr $StatusVars(filter1Busy) | $StatusVars(filter2Busy)]
				set StatusVars(filterHomed) [expr $StatusVars(filter1Homed) & $StatusVars(filter2Homed)]
				if {$StatusVars(filter1Name) eq "open"} {
					set StatusVars(filterName) $StatusVars(filter2Name)
					set StatusVars(filterID)   $StatusVars(filter2ID)
				} else {
					set StatusVars(filterName) $StatusVars(filter1Name)
					set StatusVars(filterID)   $StatusVars(filter1ID)
				}

			} elseif [regexp "^(mos|dekker)$" $cs] {
				set StatusVars(mosdekBusy)  [expr $StatusVars(mosBusy) | $StatusVars(dekkerBusy)]
				set StatusVars(mosdekHomed) [expr $StatusVars(mosHomed) & $StatusVars(dekkerHomed)]
				if {$StatusVars(mosName) eq "open"} {
					set StatusVars(mosdekName)  $StatusVars(dekkerName)
					set StatusVars(mosdekID)    $StatusVars(dekkerID)
				} else {
					set StatusVars(mosdekName)  $StatusVars(mosName)
					set StatusVars(mosdekID)    $StatusVars(mosID)
				}

			} elseif [regexp {^wfsg(.).?$} $cs -> gnum] {
				set StatusVars(wfsg${gnum}Busy)  [expr \
					$StatusVars(wfsg${gnum}XBusy)     | $StatusVars(wfsg${gnum}YBusy)      | \
					$StatusVars(wfsg${gnum}FocusBusy) | $StatusVars(wfsg${gnum}SelectBusy) ]
				set StatusVars(wfsg${gnum}Homed) [expr \
					$StatusVars(wfsg${gnum}XHomed)     & $StatusVars(wfsg${gnum}YHomed)      & \
					$StatusVars(wfsg${gnum}FocusHomed) & $StatusVars(wfsg${gnum}SelectHomed) ]
			}

			# update etc-status variables
			if [regexp {^wfsg(.).?$} $cs -> gnum] {
				if $StatusVars(wfsg${gnum}Busy) {
					set StatusVars(wfsg${gnum}Status) "moving"
				} elseif {abs( $StatusVars(wfsg${gnum}SelectPos) - [::preprocess::wfsg${gnum}SelectWFS] ) < 1} {
					set StatusVars(wfsg${gnum}Status) "wfs"
				} elseif {abs( $StatusVars(wfsg${gnum}SelectPos) - [::preprocess::wfsg${gnum}SelectGUIDE] ) < 1} {
					set StatusVars(wfsg${gnum}Status) "guide"
				} else {
					set StatusVars(wfsg${gnum}Status) ""
				}

			} elseif {$var eq "pickoff"} {
				if $StatusVars(pickoffBusy) {
					set StatusVars(pickoffStatus) "moving"
				} elseif {abs( $StatusVars(pickoffPos) - $::MoveLookup_DATA(pickoff,out) ) < 1} {
					set StatusVars(pickoffStatus) "out"
				} elseif {abs( $StatusVars(pickoffPos) - $::MoveLookup_DATA(pickoff,in) ) < 1} {
					set StatusVars(pickoffStatus) "in"
				} else {
					set StatusVars(pickoffStatus) ""
				}

			} elseif {$var eq "gatevalve"} {
				if $StatusVars(gatevalveBusy) {
					set StatusVars(gatevalveStatus) "moving"
				} elseif [set mmirs::gateValveMLimBit] {
					set StatusVars(gatevalveStatus) "open"
				} elseif [set mmirs::gateValvePLimBit] {
					set StatusVars(gatevalveStatus) "closed"
				} else {
					set StatusVars(gatevalveStatus) ""
				}
			}
		}

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		# update toggle switch notifiers
		method UpdateToggleStatus args {
			if [set mmirs::IndexToggle] {
				set StatusVars(mosToggleSwitch) true
			} else {
				set StatusVars(mosToggleSwitch) false
			}

			if [set mmirs::IndexTainted] {
				set StatusVars(mosDirty) true
			} else {
				set StatusVars(mosDirty) false
			}
		}

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		# create lamps status variables
		method {make lamps vars} { } {

			# lamps act -only- to relate on/off state
			# lamps cannot be commanded (use CALMMIRS or lamps tab in MMICE)

			variable CALSRV
			set CALSRV [::preprocess::pickoffStageCALSRV]
			msg_client $CALSRV

			foreach {name targets} {
				brightContinuum {lamp1 lamp2}
				dimContinuum    {lamp3 lamp4}
				penray          {lamp5 lamp6}
			} {
				set StatusVars($name) off ; lappend ::ServVars $name [myvar StatusVars($name)]

				foreach tgt $targets {
					variable $name-$tgt
					set $name-$tgt off

					# TODO: change back to 'after idle' with tcl8.5
					after 10100 msg_subscribe $CALSRV $tgt [myvar $name-$tgt] \
						[list [mymethod docal powserv $name $targets]]
				}
			}
		}


		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		#
		# REDUNDANT-FLAG FAKING PROGRAMS
		#
		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		method {fake flags} args {

			set args [join $args]
			if {[llength $args] != 2} \
			{error "wrong # args: should be \"fakeflags <axis> \[on|off]\""}

			setlist {axis onoff} $args

			# determine which axis (fullName) we're targeting
			foreach {cs axes} $::preprocess::MMIRS {
				foreach {ax axnum} $axes {

					if {[string tolower $axis] \
					ne  [string tolower $cs$ax]} continue

					setlist {ctl fullName} [list $cs $cs$ax]
					break
				}
			}

			# make sure that the axis exists, and that it has redundant flags
			if ![info exists fullName] \
			{error "axis $axis not found in MMIRS definition"}

			if ![llength [info procs ::preprocess::${fullName}RedundantFlags]] \
			{error "axis $axis has no redundant flags to fake"}

			set redundantFlags [::preprocess::${fullName}RedundantFlags]

			# find references to this axis' flags, reassign the offender
			if {$onoff eq "on"} {
				setlist {offender fakeonto} [list "" ""]

				# foreach pair of redundant flags, check that they agree
				foreach fpair $redundantFlags {
					setlist {flag1 flag2} $fpair
					setlist {flag1 flag2} [list $fullName$flag1 $fullName$flag2]

					set values [controller::command "$::ReverseVars($flag1) $::ReverseVars($flag2)"]
					setlist {fval1 fval2} [regsub -all {<CR>|<ACK>} $values " "]

					if {$fval1 eq $fval2} \
						continue

					# find the offender and the flag to fake it onto
					if {$fval2 eq "1"} {
						setlist {offender fakeonto} [list $flag1 $flag2]
					} else {
						setlist {offender fakeonto} [list $flag2 $flag1]
					}

					set offender [unmap $offender]
					set fakeonto [unmap $fakeonto]
					set pointers [controller::command "$offender-> $fakeonto->"]
					setlist {oldmap newmap} [regsub -all {<CR>|<ACK>} $pointers " "]

					# add the offender to the bypass list, re-assign it
					if {$oldmap eq $newmap} continue
					set FakeFlags($offender) [list $oldmap $newmap]

					controller::command "$offender->$newmap"
				}

			# reassign any offenders to their original flags
			} else {
				# foreach flag associated with this axis
				foreach fpair $redundantFlags {
					foreach flag $fpair {

						set mvar [unmap $fullName$flag]

						# if it is bypassed, re-assign it to the original setup
						if ![info exists FakeFlags($mvar)] continue
						setlist {oldmap newmap} $FakeFlags($mvar)

						controller::command "$mvar->$oldmap"

						array unset FakeFlags $mvar
					}
				}
			}
		}


		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		#
		# LINEAR-AXIS MOVE PROGRAMS
		#
		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		method {move gate valve} args {

			set args [join $args]
			if {[llength $args] != 1} \
			{error "wrong # args: should be \"gatevalve \[home|open|close|<position>]\""}

			setlist {to}           $args
			setlist {ctl fullName} [list gate gateValve]

			# verify gate valve plate temperature
			if $StatusVars(gatevalveUseHtr) {
				set HTRSRV [::preprocess::gateValveHEATERSRV]
				set HTRTgt [::preprocess::gateValveHEATERTgt]
				set HTROff [::preprocess::gateValveHEATEROff]

				if ![info exists ::gateheaterTemp] {
					msg_client    $HTRSRV
					msg_subscribe $HTRSRV gateheaterTemp ::gateheaterTemp
				}

				if {($to eq "home" || $to eq "close") && $mmirs::ILockGVClosed ne "1"} {
					if {[msg_get $HTRSRV gateheaterSetpt] != $HTRTgt} \
						{ msg_set $HTRSRV gateheaterSetpt $HTRTgt }
					while {$::gateheaterTemp < ($HTRTgt - 1.0)} \
						{ vwait ::gateheaterTemp }
				}
				if {$to eq "open"} {
					msg_set $HTRSRV gateheaterSetpt $HTROff
				}
			}

			# stop here if home request
			if {$to eq "home"} {return [$ctl home]}

			if !$StatusVars(gatevalveHomed) {error "motor not homed"}

			# if open/close, we want special position -1/1
			if {$to eq "open" } {set to -1}
			if {$to eq "close"} {set to  1}

			# send the move request
			return [$ctl $to]
		}

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		method {docal powserv} {name targets gvar args} {

			set onoff off
			foreach tgt $targets {

				variable $name-$tgt
				if {[set $name-$tgt] eq "on"} {
					set onoff on
				}
			}

			set StatusVars($name) $onoff
		}

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		method {move wfs guider} args {

			set syntax "wfsg \[1|2] \[home|xyrel <pos> <pos>|xy <pos> <pos>|x <pos>|y <pos>|focus <pos>|wfs|guide]"

			set args [join $args]
			if {[llength $args] < 2} \
				{ error "wrong # args: should be \"$syntax\"" }
			if ![regexp {^[12]$} [lindex $args 0]] \
				{ error "bad wfsg id number: should be \"$syntax\"" }

			setlist {id to}    $args
			setlist {ctl ctlS} [list wfsg${id} wfsg${id}S]
			set topos [lrange $args 2 end]

			if {![info exists Starbases(wfsg$id)]} {
				set Starbases(wfsg$id) [snitStarbase %AUTO% -file $::env(MMTIETC)/mmirs/pmacctl/wfsg${id}.transform]
				set Transforms(wfsg$id) [math::transform %AUTO%]
				$Transforms(wfsg$id) from snitStarbase $Starbases(wfsg$id)

			} elseif {[$Starbases(wfsg$id) update]} {
				$Transforms(wfsg$id) from snitStarbase $Starbases(wfsg$id)
			}

			set xpos - ; set ypos - ; set fpos - ; set spos -
			switch [string tolower $to] {
				home {
					set topos [string tolower $topos]
					set BusyVar "::mmirs::CSBusy[::preprocess::${ctl}FocusCoord]"

					if {$topos eq "" || $topos eq "focus"} { ;# Focus Home
						# move to retrace, to cam, to center (home) position
						foreach {invert poscalc} {
							0 {$curpos - $travelMax * 2}
							1 {$curpos - $travelMax * 2}
							0 {$curpos + $travelMax / 2.0}
						} {
							set curpos [set ::mmirs::${ctl}FocusActual]
							set travelMax [set ::mmirs::${ctl}FocusTravelMAX]

							set ::mmirs::${ctl}FocusiPFMDirInvrt $invert
							set ::mmirs::${ctl}FocusDesired [expr $poscalc]
							set $BusyVar 1

							catch { $ctl - - home }
							if [set $BusyVar] { vwait $BusyVar }
						}
					}

					# Y must ALWAYS home before X due to mechanical idiocy
					if {$topos eq "" || $topos eq "y"} { ;# Y Home
						set $BusyVar 1
						$ctl - home -
						if [set $BusyVar] { vwait $BusyVar }
					}

					if {$topos eq "" || $topos eq "x"} { ;# X Home
						if ![set mmirs::wfsg${id}YHomed] {
							$self move wfs guider $id home y
						}
						set $BusyVar 1
						$ctl home - -
						if [set $BusyVar] { vwait $BusyVar }
					}

					set BusyVar "::mmirs::CSBusy[::preprocess::${ctlS}electCoord]"

					if {$topos eq "" || $topos eq "select"} { ;# Select Home
						set $BusyVar 1
						$ctlS home
						if [set $BusyVar] { vwait $BusyVar }
					}

					return
					}

				xyrel     {
					setlist {xpos ypos} $topos
					set xpos [expr $xpos + $StatusVars(wfsg${id}XPos)]
					set ypos [expr $ypos + $StatusVars(wfsg${id}YPos)]
					}

				xy        {
					setlist {xpos ypos} $topos
					}

				x         {
					set xpos $topos
					set ypos $StatusVars(wfsg${id}YPos)
					}

				y         {
					set xpos $StatusVars(wfsg${id}XPos)
					set ypos $topos
					}

				focus     { set fpos $topos }
				select    { set spos $topos }
				wfs       { set spos [::preprocess::${ctl}SelectWFS] }
				guide     { set spos [::preprocess::${ctl}SelectGUIDE] }

				default { error "unrecognized command: should be \"$syntax\"" }
			}

 			if {"$xpos$ypos" ne "--"} {
				setlist {xpos ypos} [$Transforms(wfsg$id) apply to [list $xpos $ypos]]

				# watch out for mechanical constraints
				if {($id == 1 && $xpos < -69 && $ypos > 61) \
				||  ($id == 2 && $xpos < -69 && $ypos > 66)} {
					puts "wfsg boundary caught!"
					set mmirs::PMACError [::preprocess::ErrMoveRange]
					return
				}
			}
			return [list [$ctl $xpos $ypos $fpos] [$ctlS $spos]]
		}


		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		#
		# DETENT-WHEEL MOVE PROGRAMS
		#
		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		method Mod360 { val } {
			while {$val <    0.0 } { set val [expr $val + 360] }
			while {$val >  360.0 } { set val [expr $val - 360] }
			if    {$val >  359.99} { set val 0.0 } ;# annoying rounding errors

			return $val
		}

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		method {move filter} args {
			global MoveLookup_DATA

			set to [lindex $args 0]

			if {$to eq "home"} {
				set f1pos home
				set f2pos home
			} elseif [regexp {open|image} $to] {
				set f1pos open
				set f2pos open
			} elseif [info exists MoveLookup_DATA(filter1,$to)] {
				set f1pos $to
				set f2pos open
			} elseif [info exists MoveLookup_DATA(filter2,$to)] {
				set f1pos open
				set f2pos $to
			} else {
				error "Position '$to' not defined for 'filter'."
			}

			return [$self ConcurrentMove {
				filter1Wheel filter2Wheel
			} {
				$self move wheel filter1 $f1pos
				$self move wheel filter2 $f2pos
			}]
		}

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		method {move grism} args {
			$self move wheel grism [lindex $args 0]
		}

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		method {move focus} args {
			set focusPos [set ::mmirs::focusCamActual]
			set focusTol [set ::mmirs::focusCamTol]
			set LVDTPos  [set ::mmirs::LVDTmm]
			set desired  [lindex $args 0]
			
			if {$desired eq "home"
			||  abs( $focusPos - $desired ) > $focusTol
			||  abs( $focusPos - $LVDTPos ) > $focusTol} {
				return [focus $desired]
			}
		}

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		method {move mosdek} args {
			global MoveLookup_DATA

			set mospos [lindex $args 0]

			if {$mospos eq "home"} {
				set dekpos "home"
			} elseif {$mospos eq "dark"} {
				set mospos "open"
				set dekpos "dark"
			} elseif [regexp {open|image} $mospos] {
				set mospos "open"
				set dekpos "open"
			} elseif ![info exists MoveLookup_DATA(mos,$mospos)] {
				error "Position '$mospos' not defined for 'mosdek'."
			} elseif {[lsearch {
				1pixel 2pixel 3pixel 4pixel 5pixel 6pixel 12pixel
				} $mospos] >= 0} {
				set dekpos "slit"
			} else {
				set dekpos "mos"
			}

			return [$self ConcurrentMove {
				mosWheel dekkerWheel
			} {
				$self move wheel mos    $mospos
				$self move wheel dekker $dekpos
			}]
		}

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		# respond to IndexToggle switch
		#
		#TODO: This almost works. Results 2009-12-08,
		#ScanMosMaskInit (::mmirs::IndexToggle {} w) (1)
		#ScanMosMaskStore (::mmirs::IndexButton {} w) (1)
		#::mmirs::go.mmirs scan mos helper: 356411 at 183.4869
		#ScanMosMaskStore (::mmirs::IndexButton {} w) (1)
		#ScanMosMaskStore (::mmirs::IndexButton {} w) (1)
		#::mmirs::go.mmirs scan mos helper: 356411 at 221.2154
		#ScanMosMaskStore (::mmirs::IndexButton {} w) (1)
		#ScanMosMaskInit (::mmirs::IndexToggle {} w) (0)
		method ScanMOSMaskInit args {
			puts "ScanMosMaskInit ($args) ($mmirs::IndexToggle)"

			set BCRSRV [::preprocess::mosWheelBCRSRV]

			# connect to barcode server
			if $mmirs::IndexToggle {

				# generate the latest mos wheel mask list
				set matchlst { }
				foreach {detname detpos} [array get MoveLookup_DATA "mos,*_WHEEL"] {
					lappend matchlst $detname $detpos
				}

				set MOSMaskList $matchlst

				# init server state
				msg_client $BCRSRV
				msg_cmd $BCRSRV start
				msg_cmd $BCRSRV clear

			# disconnect
			} else {
				msg_cmd $BCRSRV stop
				msg_close $BCRSRV
			}
		}

		method ScanMOSMaskStore args {
			puts "ScanMosMaskStore ($args) ($mmirs::IndexToggle)"
			# ignore presses without index switch
			if !$mmirs::IndexToggle return

			set BCRSRV  [::preprocess::mosWheelBCRSRV]
			set barcode [msg_cmd $BCRSRV readbcr]

			# match barcode against position table
			if {$barcode ne ""} {
				set curpos [$self Mod360 [expr [set mmirs::mosWheelActual] + 180]]
				puts "$self scan mos helper: $barcode at $curpos"
				msg_cmd $BCRSRV clear

				foreach {detname detpos} $MOSMaskList {
					if {abs($detpos - $curpos) < 3} { ;# don't be too picky
					puts "$self scan mos helper: replace $detname at $detpos with $barcode"
						#TODO

						# replace current lookup barcode with the new barcode
						#MoveLookup_DATA.remove( $detname )
						#MoveLookup_DATA.add( $barcode, $detpos )
						#SRV.mosName${i} = $barcode

						# write updates to starbase table in $MMTIETC/mmirs/pmacctl/mos.tab
					}
				}
			}
		}

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		method {test detents} args {

			if {[llength $args] != 1} \
			{error "wrong # args: should be \"detwheeltest <wheel>\""}


			set wheel [lindex $args 0]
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

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		method {move wheel} args {

			set args [join $args]
			if {[llength $args] != 2 && [lindex $args 1] ne "simple"} \
			{error "wrong # args: should be \"detwheel <wheel> <to>\""}


			setlist {wheel to} $args
			setlist {axName fullName} [$self GetAndCheck Detent Axis $wheel]

			# if 'report', examine and report on the next detent
			if {[string tolower $to] eq "report"} {
				# pre
				set prevWaitFlag $::WaitFlag
				set prevHomed    [set mmirs::${fullName}Homed]

				set mmirs::${fullName}Homed 1
				set mmirs::${fullName}DetentCalib 1
				set ::WaitFlag 1

				set preMLm [set mmirs::${fullName}MLimBit]
				set preHLm [set mmirs::${fullName}HLimBit]
				set prePos [format %.4f [$self Mod360 [set mmirs::${fullName}Actual]]]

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

			# if 'simple', issue a basic (detent-less) move request
			if {[string tolower $to] eq "simple"} {
				set to            [lindex $args end]
				set prevDOverride [set mmirs::${fullName}DetentOverride]
				set prevHomed     [set mmirs::${fullName}Homed]
				set prevWaitFlag  $::WaitFlag

				set mmirs::${fullName}DetentOverride 1
				set mmirs::${fullName}Homed 1
				set ::WaitFlag 1

				set retval [$wheel $to]

				set ::WaitFlag $prevWaitFlag
				set mmirs::${fullName}Homed $prevHomed
				set mmirs::${fullName}DetentOverride $prevDOverride

				return $retval
			}

			# stop here if home request
			if {[string tolower $to] eq "home"} \
			{return [$wheel home]}

			if !$StatusVars(${wheel}Homed) \
			{error "motor not homed"}

			# if numeric, send as a detent offset position
			if ![catch {expr $to + 0}] {
				set mmirs::${fullName}DetentCalib 0
				return [$wheel $to]
			}

			# find positions, determine direction
			global MoveLookup_DATA

			if ![info exists MoveLookup_DATA($wheel,$to)] \
			{error "Position '$to' not defined for '$wheel'."}

			set fromPos   $StatusVars(${wheel}Pos)
			set toPos     $MoveLookup_DATA($wheel,$to)
			set direction 1
			if {$fromPos > 359.0   } {set fromPos 0.0}
			if {$toPos   < $fromPos} {set toPos   [expr $toPos + 360.0]}

			if {[expr $fromPos + 180.0] < $toPos} {
				set direction -1
				if {$toPos > $fromPos} {set toPos [expr $toPos - 360.0]}
			}

			# stop if already there
			set detTol [set mmirs::${fullName}DetentTol]

			if {[expr abs( $fromPos - $toPos )] < $detTol} \
				return

			# figure out how many detents we'll see
			set matchstr "$wheel,*_[string toupper $axName]"
			set detCount 0

			foreach {detName detPos} [array get MoveLookup_DATA $matchstr] {
				# skip if we're currently at this detent, add if we're going to it
				if {[expr abs($fromPos - $detPos)] < $detTol} \
					continue
				if {$detName eq [regsub {\*} $matchstr $to]} {
					incr detCount
					continue
				}

				# push detent up (or down) if it's wrapped under (or over)
				if {$direction == 1 && $detPos < $fromPos} {
					set detPos [expr $detPos + 360.0]
				} elseif {$direction != 1 && $detPos > $fromPos} {
					set detPos [expr $detPos - 360.0]
				}

				# add to count if it's between
				if {$direction == 1 && $detPos > $fromPos && $detPos < $toPos} {
					incr detCount
				} elseif {$direction != 1 && $detPos < $fromPos && $detPos > $toPos} {
					incr detCount
				}
			}

			# finally, send the move request
			# this is negative (-) if reverse, then # of detents
			set prevDOverride [set mmirs::${fullName}DetentOverride]

			set mmirs::${fullName}DetentOverride 0
			set mmirs::${fullName}MvDetents [expr $direction * $detCount]
			set retval [$wheel [$self Mod360 $toPos]]

			set mmirs::${fullName}DetentOverride $prevDOverride
			return $retval
		}

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		method {GetAndCheck Detent Axis} wheel {

			# determine which axis
			set cs ""; set axdef ""
			foreach {cs axdef} $::preprocess::MMIRS {
				if {$cs eq $wheel} break
			}
			set axName   [lindex $axdef 0]
			set fullName ${cs}$axName

			# resolve requirements
			if {$cs ne $wheel} \
			{error "Could not find coordinate system '$wheel'."}

			if {[llength $axdef] > 2} \
			{error "Can only move-detent a single axis wheel."}

			if ![::preprocess::${fullName}IsRotary] \
			{error "Axis '$fullName' must be defined 'IsRotary'."}

			if ![set mmirs::${fullName}HasDetents] \
			{error "Axis '$fullName' must be defined 'HasDetents'."}

			# pass back axis references
			return [list $axName $fullName]
		}

		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		method ConcurrentMove { axes cmds } {
			global WaitFlag

			set tmpWF $WaitFlag
			set WaitFlag false

			foreach line [split $cmds "\n"] {
				set line [string trim $line]
				if {$line eq ""} continue
				uplevel $line
			}

			set WaitFlag $tmpWF
			if $WaitFlag {
				foreach waitax $axes {
					controller::waitcs [preprocess::${waitax}Coord]
				}
			}

			return
		}
	}

	# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
	namespace eval ::concurrent {
		variable cIndex 0

		proc run { code } {

			variable cIndex
			set CStart $cIndex
			set CNum   $CStart
			set CRet   { }

			foreach line [split $code "\n"] {
				set line [string trim $line]
				if {$line eq ""} continue

				set ::concurrent::r$CNum ""
				set ::concurrent::c$CNum false
				after 1 "set ::concurrent::r$CNum \[$line] ; set ::concurrent::c$CNum true"

				incr CNum
				incr cIndex
			}

			while {$CNum > $CStart} {
				incr CNum -1

				if { ![set ::concurrent::c$CNum] } {
					vwait ::concurrent::c$CNum
				}
				lappend CRet [set ::concurrent::r$CNum]
			}

			return [lreverse $CRet]
		}
	}  

}

set ::ServCode $::ServCodePrefix$::ServCode
set ::ServCodePrefix ""
