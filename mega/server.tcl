#!/data/mmti/bin/tclkit8.6
#

set setup    mega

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
source  /data/mmti/src/pmac/serv/common.tcl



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
    -server {
	puts "Mapping [string length $::PMAC_SCAN] vars"

	set env(MEGA) .:2345

	namespace eval $::setup {
	    namespace export {\[a-z]*}

	    variable PSERV [string toupper $::setup]

	    msg_server $PSERV

	    eval $ServCode

	    source comm/update.tcl
	    source comm/introspection.tcl

	    msg_srvproc $PSERV command { args } { controller::command {*}$args }

	    msg_register $PSERV abortCS   {} controller::abortCS
	    msg_register $PSERV killCS    {} controller::killCS
	    msg_register $PSERV setMBrake {} controller::setMBrake
	    msg_register $PSERV setCSAmp  {} controller::setCSAmp


	    foreach { msgtag procname } $::ServProcs {
		    msg_srvproc $PSERV $msgtag args [list $procname {*}\$args]
	    }
	    foreach { msgtag varname } $::ServVars {
		    msg_publish $PSERV $msgtag $varname
	    }


	    msg_up     $PSERV
	}

	vwait forever
    }
}

