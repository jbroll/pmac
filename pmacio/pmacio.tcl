
 set ::PMAC_DEBUG 0

 set Host2PMAC		0x40
 set PMAC2Host		0xC0

 set PMAC_SENDLINE	0xB0
 set PMAC_GETLINE	0xB1
 set PMAC_FLUSH		0xB3
 set PMAC_GETMEM	0xB4
 set PMAC_SETMEM	0xB5
 set PMAC_READY	        0xC2
 set PMAC_GETBUFFER	0xC5
 set PMAC_WRITEBUFFER	0xC6

 array set PMAC_ERROR {
	ERR001	"Command not allowed during program execution"
	ERR002	"Password error"
	ERR003	"Data error unrecognized command"
	ERR004	"Illegal character"
	ERR005	"Command not allowed unless buffer is open"
	ERR006	"No room in buffer for command"
	ERR007	"Buffer already in use"
	ERR008	"MACRO auxiliary communications error"
	ERR009	"Program structure error"
	ERR010	"Both overtravel limits set : Cable unplugged?"
	ERR011	"Previous move not completed"
	ERR012	"A motor in the CS is open loop"
	ERR013	"A motor in the CS is not activated"
	ERR014	"No motors in the CS"
	ERR015	"Not pointing at a valid program buffer"
	ERR016	"Running improperly structured program"
	ERR017	"Trying to resume after H or Q"
	ERR018	"Attempt to phase during move"
	ERR019	"Illegal position change command from CC buffer"
 }

 proc pmac:connect { pmac } {
    set sock [socket $pmac 1025]
    fconfigure $sock -translation binary -encoding binary

    return $sock
 }

 proc pmac:flush { sock } {
    pmac:packet $sock $::Host2PMAC $::PMAC_FLUSH 
    read $sock 1
 }

 proc pmac:ready { sock } {
	set x 0
	pmac:packet $sock $::PMAC2Host $::PMAC_READY 0 2
	binary scan [read   $sock 2] c x

	return $x
 }

 proc pmac:wait { sock } {
    while { ![pmac:ready $sock] } { after 25 }
 }

 proc pmac:getbuf { sock { map {} } } {
    pmac:packet $sock $::PMAC2Host $::PMAC_GETBUFFER 0 1400
    set reply [string trim [string map $map [string range [recv $sock] 0 end]]]

    if { $::PMAC_DEBUG } { puts stderr "< pmac: $reply" }

    set reply
 }

 proc pmac:sendline { sock line } {
    set line [string map { \t {} } $line]

    if { $::PMAC_DEBUG } { puts stderr "> pmac: $line"  }

    pmac:packet $sock $::Host2PMAC $::PMAC_SENDLINE  0 [string length $line] $line
    binary scan [read $sock 1] c reply
 }

 proc pmac:command { sock line { map { \r " " \006 {} } } } {
    pmac:sendline $sock $line
    pmac:wait     $sock
    pmac:getbuf   $sock $map
 }

 proc pmac:wbuff { sock data here } {
    pmac:packet $sock $::Host2PMAC $::PMAC_WRITEBUFFER  0 [string length $data] $data
    binary scan [read $sock 4] scc line code error

    if { ($error & 0xFF) == 0x80 } {
	error "pmac:write : error $code at line [expr $here + $line]"
    }
 }

 proc pmac:error { line } {
    if { [set err [string first "\a" $line]] >= 0 } {
	set error [string range $line $err+1 $err+6]

	if { ![info exists ::PMAC_ERROR($error)] } {
	    error "unknown PMAC comms error $line"
	}
	error $::PMAC_ERROR($error)
    }

    return $line
 }

 proc pmac:write { sock Data } {

    set data {}
    set Here 0
    set here 0
    foreach line [split [string map { \t {} } $Data] \n] {
	if { [string length $data] + [string length $line] + 1 > 1000 } {
	    pmac:wbuff $sock $data $Here
	    incr   Here $here
	    set data {}
	    set here 0

	    after 10
	}

	append data $line "\0"
	incr here
    }
    pmac:wbuff $sock $data $Here
 }

 proc pmac:setmem { sock start length } {
    pmac:packet $sock $::Host2PMAC $::PMAC_SETMEM $start $offset $data
 }

 proc pmac:packet  { sock type requ { offset 0 } { size 0 } { data {} } } {
    puts -nonewline $sock [binary format ccSSS $type $requ $offset 0 $size]
    puts -nonewline $sock $data
    flush $sock
 }

 proc pmac:getmem { sock start length } {
    pmac:packet $sock $::PMAC2Host $::PMAC_GETMEM $start $length
    recv   $sock
 }

 proc pmac:mapmem { sock start length scan vars } {
    binary scan [pmac:getmem $sock $start $length] $scan {*}$vars
 }
