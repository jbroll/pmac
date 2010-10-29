
		# - - - - - - - - - - - - - - - - - - - - - - - - - - - - #
		method ConcurrentMove { axes cmds } {
			global WaitFlag

			set tmpWF $WaitFlag
			set WaitFlag false

			foreach line [split $cmds "\n"] {
				set line [string trim $line]
				if {$line eq ""} continue
				uplevel $line
			}

			set WaitFlag $tmpWF
			if $WaitFlag {
				foreach waitax $axes {
					controller::waitcs [preprocess::${waitax}Coord]
				}
			}

			return
		}
	# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
	namespace eval ::concurrent {
		variable cIndex 0

		proc run { code } {

			variable cIndex
			set CStart $cIndex
			set CNum   $CStart
			set CRet   { }

			foreach line [split $code "\n"] {
				set line [string trim $line]
				if {$line eq ""} continue

				set ::concurrent::r$CNum ""
				set ::concurrent::c$CNum false
				after 1 "set ::concurrent::r$CNum \[$line] ; set ::concurrent::c$CNum true"

				incr CNum
				incr cIndex
			}

			while {$CNum > $CStart} {
				incr CNum -1

				if { ![set ::concurrent::c$CNum] } {
					vwait ::concurrent::c$CNum
				}
				lappend CRet [set ::concurrent::r$CNum]
			}

			return [lreverse $CRet]
		}
	}  
