#!/data/mmti/bin/tclkit8.6
#

set setup    mmirs

set ::makeClients 0
set ::progDir     /data/mmti/src/pmac/serv/programs

#source starbase_25Oct2006.tcl

lappend auto_path $::env(MMTITCL)
lappend auto_path /data/mmti/src/pmac/pmacio/lib
lappend auto_path /data/mmti/pkg/tcllib-1.10/modules

load   /data/mmti/lib/libtclsignal.so

    set ::exit 0
    signal trap SIGINT { set ::exit 1 }


package require recv
package require clk

source /data/mmti/src/msg/msg.tcl
source /data/mmti/src/pmac/pmacio/pmacio.tcl
source  /data/mmti/src/pmac/serv/pmac.tcl



switch [lindex $argv 0] {
    -server  -
    -program {
	set ::PMAC [pmac:connect pmacbino]
	pmac:flush $::PMAC
     }
}

source /data/mmti/src/pmac/serv/preprocess.tcl

namespace eval preprocess {
    source /data/mmti/src/pmac/serv/pmacVars.tcl
    source /data/mmti/src/pmac/serv/axisDefs.tcl

    source ${::setup}.conf
    set definition [set [string toupper $::setup]]

    config $::setup $definition
    pcode  . $::progDir
    runlst $definition

    compile
}

switch [lindex $argv 0] {
    -vars	{ 
	foreach { name value } [array get ::PMAC_VARS] {
		puts "[format %-25s $name]	[join $value]"
	}
     }
    -code 	{ puts $::PMAC_CODE; exit }
    -program 	{
	pmac:write $::PMAC $::PMAC_CODE
	exit
     }
    -save 	{ 
	pmac:write $::PMAC "SAVE"
	after 5000
	pmac:command $::PMAC p0
	exit
     }
    -server {
	puts $::PMAC_LIST
	puts "Mapping [string length $::PMAC_SCAN] vars"

	set env(MEGA) .:2345

	namespace eval $::setup {
	    namespace export {\[a-z]*}

	    variable PSERV [string toupper $::setup]

	    msg_server $PSERV

	    eval $ServCode

	    source /data/mmti/src/pmac/serv/comm/update.tcl
	    source /data/mmti/src/pmac/serv/comm/introspection.tcl

	    msg_srvproc $PSERV command { args } { pmac:command $::PMAC {*}$args }

	    publishVars
	    updateVars 1000

	    msg_register $PSERV abortCS   {} { pmac:abortCS   $::PMAC }
	    msg_register $PSERV killCS    {} { pmac:killCS    $::PMAC }
	    msg_register $PSERV setMBrake {} { pmac:setMBrake $::PMAC }
	    msg_register $PSERV setCSAmp  {} { pmac:setCSAmp  $::PMAC }


	    foreach { msgtag procname } $::ServProcs {
		    msg_srvproc $PSERV $msgtag args [list $procname {*}\$args]
	    }
	    foreach { msgtag varname } $::ServVars {
		    msg_publish $PSERV $msgtag $varname
	    }

		proc xcode-on-csbusy { cslist code } {
		    while { 1 } {
			set busy 0
			foreach cs $cslist { if { [set ::$::{setup}::${cs}Busy] } { set busy 1; break } }

			if { $busy } $code

			puts "Break $cslist"
			break;
		    }
		}
		proc reply-to-cslist { cslist sock msgid } {
		    set errrors {}
		    foreach cs $cslist { 
			if { [set error [set ::${setup}::${cs}Error]] } {
			    lappend errors $::ErrorMap($error)
			}
		    }

		    # compute error reply?
		    #
		    if { $errors eq {} } {
			msg_ack $sock $msgid
		    } else {
			msg_nak $sock $msgid $errors
		    }
		}

		proc moves-on-cslist { cslist args } {
		    xcode-on-csbusy $cslist { error "cs $cs busy" }
		    {*}$args
		    xcode-on-csbusy $cslist { puts "Yield $cslist"; yield; continue } 
		}
		
		proc setup-cs-handle { cslist } {
		    foreach cs $cslist {
			if { [set ::${cs}Handler] ne {} } { error "required cs in use" }
		    }
		    foreach cs $cslist { set ::${cs}Handler [info coroutine] }
	 	}
		proc clear-cs-handle { cslist } { foreach cs $cslist { set ::${cs}Handler {} } }

		proc ::pmac::moveTest { cs args } {
		    puts $args
		    after [expr [lindex $args 1]*1000] "pmac:command $::PMAC [preprocess::${cs}Busy]=0"
		    set ::${::setup}::${cs}Busy 1
	 	}

		proc handle-cs-move { sock msgid args } {
		    foreach { axis pos } $args {
			lappend cslist   [preprocess::${axis}Coord]
		    }

		    if { [catch {
		        xcode-on-csbusy $cslist { error "cs $cs busy" }
		        setup-cs-handle $cslist
			moves-on-cslist $cslist {*}$args
		        clear-cs-handle $cslist
		    } reply] } {
			msg_nak $sock $msgid $reply
		    } else {
		    	reply-to-cslist $cslist $sock $msgid
		    } 
		}

		proc handle-cs-busy { cName args } {
		    if { [set ::${::setup}::${cName}Buff] eq [set ::${::setup}::${cName}Busy] } { return }

		    set  ::${::setup}::${cName}Buff [set ::${::setup}::${cName}Busy]

		    if { [info coroutine] eq {} && [info commands [set ::${cName}Handler]] ne {} } {
			[set ::${cName}Handler]
		    }
		}


	    foreach { cName Axes } [set ::preprocess::[string toupper $::setup]] {
		set ::${cName}Handler {}
		set    ::${::setup}::${cName}Buff 0
		trace variable ${cName}Busy w "::${::setup}::handle-cs-busy $cName"

	        set AxisArgs {}
	        set AxisNames {}
		foreach { mName mNumber } $Axes {
		    lappend AxisNames $mName
		    lappend AxisVars  \$$mName
		    append AxisArgs  "$cName$mName \$$mName "
		}

		msg_register $PSERV $cName $cName

		proc ::$PSERV.$cName [subst { server sock msgid cmd $AxisNames }] [subst {
			if { \[info commands ::${cName}-coro] ne {} } { 
			    error "command busy"
			}
			coroutine ::${cName}-coro ::${::setup}::handle-cs-move \$sock \$msgid ::pmac::move $AxisArgs
		}]

		proc ::$cName $AxisNames "moves-on-cslist $cName pmac::move $AxisArgs"
	    }

	    msg_srvproc $PSERV csclear { cName } {
		set ::${cName}Handler {}
		catch { rename ::${cName}-coro {} }
	    }

	    msg_up     $PSERV
	}

	vwait forever
    }
    default {
	puts stderr {
	server [options]
		-vars		- print PMAC variable definitions
		-code		- print PMAC code
		-program	- program PMAC
		-save		- save current program to PMAC NVRAM
		-server		- run server
	}
    }
}

