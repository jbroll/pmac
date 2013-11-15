
set msg_stat(Up)	green
set msg_stat(Down)	red
set msg_stat(Hung)	yellow
set msg_stat(Up+)	lightgreen
set msg_stat(Down+)	pink
set msg_stat(Hung+)	paleyellow

proc updateserverstat { w label var index op } {

    upvar $var S

    set l [string length $label]

    set width [$w cget -width]

    puts "; server state: $S(connection)"

    $w configure 										\
	    -text [format %.${width}s [format "%-[expr $width-5]s %s" $label $S(connection)]] 	\
            -bg    $::msg_stat($S(connection))							\
	    -activebackground $::msg_stat($S(connection)+)
}

proc msg_stat { w server label command { width 15 } { timeout 5000 } { updaterate 10000 }  } {
    set server [string toupper $server]
    puts -nonewline "msg_stat: server is $server"
    upvar #0 $server S

    if { ![info exists ::$server] } {
        msg_client $server
    }
    button $w -command $command -justify l -anchor w -width $width

    msg_keepalive $server $timeout $updaterate
    trace variable S(connection) w "updateserverstat $w $label"
    updateserverstat $w $label S connection w
    return $w
}

