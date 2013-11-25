#!/data/mmti/bin/tclkit8.6
#
lappend auto_path lib

package require recv 1.0

source pmacio.tcl

source /data/mmti/src/msg/msg.tcl
load   /data/mmti/lib/libtclsignal.so

set sock [pmac:connect pmacbino]

pmac:flush $sock

puts [pmac:command $sock "p0=0 p1=0 p2=0 p3=0"]
puts [pmac:write   $sock "p0=9\np1=34\np2=35\np3=36"]

puts [pmac:command $sock "p1 p2 p3"]

exit

#puts [string length [pmac:getmem $sock 0 1024]]

set exit 0
signal trap SIGINT { set ::exit 1 }

set env(XXX) .:3456
set N 256

msg_server XXX
msg_allow  XXX *

for { set i 1 } { $i <= $N } { incr i } {
	set mem [expr 0x63500 + $i-1]

    lappend defs "m$i->F:$mem"
    lappend adds "m$i=m$i+1"

    msg_publish XXX m$i m$i

    append  scan f
    lappend vars ::m$i
}

pmac:write $sock [join $defs \n]

puts [pmac:command $sock "m250->"]

proc update { sock } {
    if { $::exit } {
	puts stderr Exit!!
	exit
    }

    puts Update
    pmac:mapmem $sock [expr 0x3500*4] 1024 $::scan $::vars

    after 1000 [list update $sock]

pmac:command $sock "m1=m1+1"

#    pmac:write $sock [join $::adds \n]
}

update $sock
msg_up XXX

vwait forever

