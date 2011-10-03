
namespace eval nirmos {}


set   ::nirmos::maskArmLimits(Names)     { MLimBit -105 PLimBit 105 HLimBit 10 ULimBit 280 Load 0 Engage 200 		}
set   ::nirmos::maskElevLimits(Names)    { MLimBit   -1 PLimBit 800 HLimBit 10 ULimBit 280 }
set   ::nirmos::maskGateLimits(Names)    { MLimBit   -1 PLimBit 500 HLimBit 10 ULimBit 280 }
set   ::nirmos::maskPinsLimits(Names)    { MLimBit   -1 PLimBit 3.5                        AreLocked 0 AreUnLocked 3 	}
set   ::nirmos::maskShieldLimits(Names)  { MLimBit   -1 PLimBit 200 HLimBit 10 ULimBit 280 }

set   ::nirmos::topBrake1Limits(Names)   { MLimBit   -1 ULimBit 3.0 PLimBit 3.5 }
set   ::nirmos::topBrake2Limits(Names)   { MLimBit   -1 ULimBit 3.0 PLimBit 3.5 }
set   ::nirmos::botBrake1Limits(Names)   { MLimBit   -1 ULimBit 3.0 PLimBit 3.5 }
set   ::nirmos::botBrake2Limits(Names)   { MLimBit   -1 ULimBit 3.0 PLimBit 3.5 }
set   ::nirmos::grismBrake1Limits(Names) { MLimBit   -1 ULimBit 3.0 PLimBit 3.5 }
set   ::nirmos::grismBrake2Limits(Names) { MLimBit   -1 ULimBit 3.0 PLimBit 3.5 }

set   ::nirmos::tiltArcLimits(Names)     { MLimBit   -1 PLimBit 60 }
set   ::nirmos::tiltBrake1Limits(Names)  { MLimBit   -1 ULimBit 3.0 PLimBit 3.5 }
set   ::nirmos::tiltBrake2Limits(Names)  { MLimBit   -1 ULimBit 3.0 PLimBit 3.5 }
set   ::nirmos::tiltThermLimits(Names)   { MLimBit   -1 ULimBit 3.0 PLimBit 3.5 }

set   ::nirmos::pupilArmLimits(Names)    { MLimBit   -1 PLimBit 1000 }
set   ::nirmos::pupilMaskLimits(Names)   { MLimBit   -1 PLimBit 1000 }
set   ::nirmos::fiberArmLimits(Names)    { MLimBit   -1 PLimBit 2000 }


proc ::nirmos::sim-post  {} {}

proc ::nirmos::sim-setup {} {
    set ::nirmos::maskPinsLock     1
    set ::nirmos::maskPinsUnlock   0
}

proc check-frame-and-deployed { setup changer arm select args } {
    set ::${setup}::${changer}FrameSense 		\
	[expr $::${setup}::${arm}Engage			\
	   && [set $::${setup}::${select}Name] ne {}	\
	   && [string range [set ::${setup}::${select}Name] 0 3] ne "slot"]

    set ::${setup}::${changer}FrameDeployed		\
    	[expr $::${setup}::${arm}Load && $::${setup}::maskSelected ne {}]
}
trace add variable ::nirmos::maskArmActual write [list check-frame-and-deployed nirmos mask maskArm maskElev]


proc ::nirmos::sim-update {} {}

