
proc estop.color { valu } { lindex { green red } 	           [expr { $valu == $::EStopErrorState }] }
proc estop.label { valu } { lindex { "EStop Ok      " "ESTOP Pressed!" } [expr { $valu == $::EStopErrorState }] }

layout.define estop  { server } { @ ::wEStop $server:EStop!estop.label,ESTOP -width 15 -background $server:EStop!estop.color,red }

proc update-estop { args } { $::wEStop configure -text [estop.label $::EStop] -background [estop.color $::EStop] }

