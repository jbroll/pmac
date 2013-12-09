#!/data/mmti/bin/tclkit
#

set    sock  [socket 192.168.1.87 4003]
puts  $sock "$argv\r"
flush $sock
puts [gets $sock]
close $sock
