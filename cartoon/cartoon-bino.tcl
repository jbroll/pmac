#!//data/mmti/bin.linux/tclkit8.6
#
package require Tk

source /data/mmti/src/msg/msg.tcl

source wheel.tcl
source 2d.tcl
source ngon.tcl
source canvas.tcl
source canvas-msg.tcl


set env(XX) .:1234
msg_client XX

namespace import canvas::rmov canvas::amov canvas::draw
namespace import canvas-msg::*


canvas .c -width 600 -height 600
grid [canvas::init .c]

proc grating { n x y sx sy } {
    csys .c $x $y g$n -scale [list $sx $sy] {
     oval .c   0 0 100 100 
     rect .c   0 0  90  10 -fill grey  -outline black
     oval .c -50 0   5   5 -fill green -outline red

     csys .c 0 0 g${n}track1 -rot 15 { rect .c 110 0  90 10   -fill grey -outline black }
     csys .c 0 0 g${n}track2 -rot 30 { rect .c 110 0  90 10   -fill grey -outline black }
     csys .c 0 0 g${n}track3 -rot 45 { rect .c 110 0  90 10   -fill grey -outline black }
     csys .c 0 0 g${n}track4 -rot 60 { rect .c 110 0  90 10   -fill grey -outline black }
    }
}

proc shutter { n x y sx sy rot } {
    csys .c $x $y s$n -rot $rot -scale [list $sx $sy] {
     csys .c  15 0 s${n}track1 { rect .c   0 0  30   5  -fill grey -outline black }
     csys .c -15 0 s${n}track2 { rect .c   0 0  30   5  -fill grey -outline black }
    }
}

proc stack { name x y sx sy } {
    csys .c $x $y $name -scale [list $sx $sy] {
     rect .c   -200   0 120  10  -fill grey -outline black
     rect .c   -200  15 120  10  -fill grey -outline black
     rect .c   -200  30 120  10  -fill grey -outline black
     rect .c   -200  45 120  10  -fill grey -outline black
     rect .c   -200  60 120  10  -fill grey -outline black
     rect .c   -200  75 120  10  -fill grey -outline black
     rect .c   -200  90 120  10  -fill grey -outline black
     rect .c   -200 105 120  10  -fill grey -outline black
     rect .c   -200 120 120  10  -fill grey -outline black
     rect .c   -200 135 120  10  -fill grey -outline black
    }
}
 

grating 1  130 -200  1 -1
grating 2 -130 -200 -1 -1

shutter 1  50 -100 1 1 -35
shutter 2 -50 -100 1 1  35

stack   flt 0 100  1 1 
stack   msk 0  90 -1 1 


csys .c 0 200 fp {
 rect .c 0 0 150 150   -fill {} -outline black

 txti .c 0 -50 WFS     -fill black
 rect .c 0 -50 25 25   -fill {} -outline black

 txti .c 0 50 SOG      -fill black
 rect .c 0 50 25 25    -fill {} -outline black

 rect .c -90 0 25 150  -fill {} -outline black
 rect .c -90 0 25 25   -fill {} -outline black
 txti .c -90 0 G1     

 rect .c  90 0 25 150  -fill {} -outline black
 rect .c  90 0 25 25   -fill {} -outline black
  txti .c  90 0 G2     -tag xxx
}

