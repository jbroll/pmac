
namespace eval nirmos {}


set   ::nirmos::maskArmLimits(Names)     { MLimBit -105 PLimBit 105 HLimBit 10 ULimBit 280 Load 0 Engage 200 		}
set   ::nirmos::maskElevLimits(Names)    { MLimBit   -1 PLimBit 800 HLimBit 10 ULimBit 280 }
set   ::nirmos::maskGateLimits(Names)    { MLimBit   -1 PLimBit 500 HLimBit 10 ULimBit 280 }
set   ::nirmos::maskPinsLimits(Names)    { MLimBit   -1 PLimBit 3.5                        AreLocked 0 AreUnLocked 3 	}
set   ::nirmos::maskShieldLimits(Names)  { MLimBit   -1 PLimBit 181 HLimBit 10 ULimBit 280 }

set   ::nirmos::topBrake1Limits(Names)   { MLimBit   -1 ULimBit 5.0 PLimBit 5.5 }
set   ::nirmos::topBrake2Limits(Names)   { MLimBit   -1 ULimBit 5.0 PLimBit 5.5 }
set   ::nirmos::botBrake1Limits(Names)   { MLimBit   -1 ULimBit 5.0 PLimBit 5.5 }
set   ::nirmos::botBrake2Limits(Names)   { MLimBit   -1 ULimBit 5.0 PLimBit 5.5 }
set   ::nirmos::grismBrake1Limits(Names) { MLimBit   -1 ULimBit 5.0 PLimBit 5.5 }
set   ::nirmos::grismBrake2Limits(Names) { MLimBit   -1 ULimBit 5.0 PLimBit 5.5 }

set   ::nirmos::tiltArcLimits(Names)     { MLimBit   -1 PLimBit 60 }
set   ::nirmos::tiltBrake1Limits(Names)  { MLimBit   -1 ULimBit 5.0 PLimBit 5.5 }
set   ::nirmos::tiltBrake2Limits(Names)  { MLimBit   -1 ULimBit 5.0 PLimBit 5.5 }
set   ::nirmos::tiltThermLimits(Names)   { MLimBit   -1 ULimBit 5.0 PLimBit 5.5 }

set   ::nirmos::pupilArmLimits(Names)    { MLimBit   -1 PLimBit 1000 }
set   ::nirmos::pupilMaskLimits(Names)   { MLimBit   -1 PLimBit 1000 }
set   ::nirmos::fiberArmLimits(Names)    { MLimBit   -1 PLimBit 2000 }


proc ::nirmos::sim-setup {} {
    set ::nirmos::maskPinsLock     1
    set ::nirmos::maskPinsUnlock   0

}
proc ::nirmos::sim-post  {} {
    trace add variable ::nirmos::maskElevName  write [list check-frame-and-deployed nirmos mask maskArm maskElev]
    trace add variable ::nirmos::maskSelected  write [list check-frame-and-deployed nirmos mask maskArm maskElev]

    check-frame-and-deployed nirmos mask maskArm maskElev
}



proc check-frame-and-deployed { setup changer arm select args } {

    set maskName [set ::${setup}::${select}Name]

    set ::${setup}::${changer}FrameSense 			\
	[expr { $maskName ne [set ::${setup}::maskSelected]	\
	     && $maskName ne {}					\
	     && $maskName ne "empty"				\
	     && $maskName ne "open"				\
	     && [string range $maskName 0 3] ne "slot" }]

    set ::${setup}::${changer}FrameDeployed		\
    	[expr { [set ::${setup}::${arm}Load] && [set ::${setup}::${changer}Selected] ne {} }]
}


proc ::nirmos::sim-update {} {}

