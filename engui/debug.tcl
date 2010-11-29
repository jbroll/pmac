
proc debug { server } {
    msg_subscribe $server dbg0		  dbg0		{}	.1
    msg_subscribe $server dbg1		  dbg1		{}	.1
    msg_subscribe $server dbg2		  dbg2		{}	.1
    msg_subscribe $server dbg3		  dbg3		{}	.1
    msg_subscribe $server dbg4		  dbg4		{}	.1
    msg_subscribe $server dbg5		  dbg5		{}	.1
    msg_subscribe $server dbg6		  dbg6		{}	.1
    msg_subscribe $server dbg7		  dbg7		{}	.1
    msg_subscribe $server dbg8		  dbg8		{}	.1
    msg_subscribe $server dbg9		  dbg9		{}	.1


    return {
	      @ 0: = dbg0
	    & @ 1: = dbg1
	    & @ 2: = dbg2
	    & @ 3: = dbg3
	    & @ 4: = dbg4
	    & @ 5: = dbg5
	    & @ 6: = dbg6
	    & @ 7: = dbg7
	    & @ 8: = dbg8
	    & @ 9: = dbg9
    }
}

