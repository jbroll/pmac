#!/bin/sh
#
to=$1;  shift

while true ; do
    $*
    sleep $to
done
