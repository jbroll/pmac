
		proc msg_srvcoro { server name args body } {
		    msg_register $server $name $name
		    proc $server.$name [list server sock msgid cmd {*}$args] [subst {
			coroutine ::$server.$name-coro apply { $args } {
			        if { \[catch { $body } reply] } {
				    msg_nak \$sock \$msgid \$reply
				} else {
				    msg_ack \$sock \$msgid \$reply
				}
			} [dollar $args]
		    }]
		}

		msg_srvcoro $PSERV blink { x y z } { puts $x }
		puts [info body $PSERV.blink]

