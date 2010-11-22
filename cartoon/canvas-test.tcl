#!//data/mmti/bin.linux/tclkit8.6
#
package require Tk

source canvas.tcl

namespace import canvas::*

grid [canvas .c -width 600 -height 600]

canvas::init .c

set points {}

oval .c 0 0 200 200 -fill lightgreen -outline black -tag c {
    # This code block is executed "in" the coordinates of the
    # circle

    # Draw a pentagon - tag it "gon"
    #
    ngon .c 0 0 200 200 -sides 5 -tag gon -fill red

    # Access the points of the penagon by the tag
    #
    foreach { x y } [lrange [coords .c gon] 0 end-2] {

	# Draw a box at each point - record the box ids
	#
	lappend points [rect .c $x $y 30 30 -fill cyan {
	    txti .c 0 0 Box

	    # The text is draw in this box coordintaes and rotated
	    # by the sum of its and its parent rotations.
	    #
	    txti .c 30 0 Box -rot 90 -rmode parent
	}]
    }
}

# This text is explicitly placed in the "gon" (pentagon) coordinates by 
# the "-in" option - by default text is not rotated.
#
txti .c  50 0 "Some Text" -in gon -tag xxx

# This text is rotated by the total rotation of all containing items.
#
txti .c -50 0 "Other Text" -in gon -rmode tot

proc run {} {
    # Rotate the outer circle forward 1 deg each go.
    #
    rmov .c c 0 0 1

    # Rotate each box backward each go
    #
    foreach point $::points {
	rmov .c $point 0 0 -2
    }

    draw .c	; # Redraw!
    after 100 run
}

run
