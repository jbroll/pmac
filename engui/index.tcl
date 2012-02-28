
set ::index 0 
set ::IndexActiveState 1

proc index.fault { valu } { set ::index $value }
proc index.color { valu } { lindex { green red } 	   [expr { $valu == $::IndexActiveState }] }
proc index.label { valu } { lindex { "IndexToggle Ok" "IndexToggle Pressed!" } [expr { $valu == $::IndexActiveState }] }

layout.define index { server } { @ $server:IndexToggle!index.label,INDEX -background $server:IndexToggle!index.color,red }

