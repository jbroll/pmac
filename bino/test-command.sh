#!/bin/sh
#
 while true ; do
    x=`echo p0 | ./pmacio pmacbino`

    if [ "$x" != 100 ] ; then
	echo Error!! $x
	exit
    fi
    #../serv/server.tcl bino -program
    echo -n .
 done
