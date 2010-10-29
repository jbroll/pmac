namespace eval ::tracer {
    variable count 0
    proc callback {command dummy} {
	variable count
	if {[incr count] > 0} {
	    puts TRACE-$count:$command
	}
    }
    proc source args {
	uplevel 2 [list source {*}$args]
    }
    proc tracedSource args {
	variable count -3
	trace add execution ::tracer::source enterstep ::tracer::callback
	catch {source {*}$args} msg opts
	trace remove execution ::tracer::source enterstep ::tracer::callback
	return -options $opts $msg
    }
    proc tracedScript {} {
	global argv argc argv0
	set argv0 [lindex $argv 0]
	set argv [lrange $argv 1 end]
	incr argc -1
	uplevel 1 [list ::tracer::tracedSource $argv0]
    }
}
tracer::tracedScript
