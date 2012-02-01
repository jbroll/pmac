


set ::estop 1

proc estop.fault { valu } { set ::estop $value }
proc estop.color { valu } { lindex { green red } 	   [expr { $valu == $::EStopErrorState }] }
proc estop.label { valu } { lindex { "EStop Ok" "ESTOP Pressed!" } [expr { $valu == $::EStopErrorState }] }

layout.define estop  { server } { @ $server:EStop!estop.label,ESTOP -background $server:EStop!estop.color,red }

